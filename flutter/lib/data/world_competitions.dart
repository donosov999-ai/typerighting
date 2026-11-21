import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

const worldApiBase = String.fromEnvironment('TYPEFREE_WORLD_API');

enum WorldErrorKind {
  unconfigured,
  invalidUsername,
  unauthorized,
  forbidden,
  rateLimited,
  unavailable,
  invalidResponse,
}

class WorldCompetitionsException implements Exception {
  const WorldCompetitionsException(this.kind, [this.statusCode]);
  final WorldErrorKind kind;
  final int? statusCode;
}

class WorldCompetition {
  const WorldCompetition({
    this.uid,
    required this.name,
    this.startsAt,
    this.endsAt,
  });
  final String? uid;
  final String name;
  final DateTime? startsAt, endsAt;

  factory WorldCompetition.fromJson(Object? value) {
    if (value is! Map ||
        value['name'] is! String ||
        (value['name'] as String).trim().isEmpty) {
      throw const FormatException('competition');
    }
    return WorldCompetition(
      uid: value['uid']?.toString(),
      name: (value['name'] as String).trim(),
      startsAt: worldDate(value['starts_at']),
      endsAt: worldDate(value['ends_at']),
    );
  }
}

class WorldRaceResult {
  const WorldRaceResult({
    required this.wpm,
    this.accuracy,
    this.playedAt,
    this.raceNumber,
  });
  final double wpm;
  final double? accuracy;
  final DateTime? playedAt;
  final int? raceNumber;

  factory WorldRaceResult.fromJson(Object? value) {
    if (value is! Map) throw const FormatException('race');
    final wpm = worldNumber(value['wpm']);
    if (wpm == null || !wpm.isFinite) throw const FormatException('race');
    final accuracy = worldNumber(value['acc']);
    return WorldRaceResult(
      wpm: wpm,
      accuracy: accuracy != null && accuracy >= 0 && accuracy <= 1
          ? accuracy * 100
          : accuracy,
      playedAt: worldDate(value['t']),
      raceNumber: worldNumber(value['nr'])?.round(),
    );
  }
}

double? worldNumber(Object? value) =>
    value is num ? value.toDouble() : double.tryParse(value?.toString() ?? '');

DateTime? worldDate(Object? value) {
  final number = worldNumber(value);
  if (number != null) {
    return DateTime.fromMillisecondsSinceEpoch(
      (number < 100000000000 ? number * 1000 : number).round(),
    );
  }
  return DateTime.tryParse(value?.toString() ?? '');
}

class WorldData<T> {
  const WorldData({required this.items, required this.fetchedAt});
  final List<T> items;
  final DateTime fetchedAt;
}

class WorldCompetitionsService {
  WorldCompetitionsService({
    this.apiBase = worldApiBase,
    http.Client? client,
    int Function()? clock,
    this.cacheTtl = const Duration(minutes: 5),
    this.requestLimit = 30,
    this.requestWindow = const Duration(minutes: 15),
  }) : _client = client ?? http.Client(),
       _ownsClient = client == null,
       _clock = clock ?? (() => DateTime.now().millisecondsSinceEpoch);

  final String apiBase;
  final http.Client _client;
  final bool _ownsClient;
  final int Function() _clock;
  final Duration cacheTtl, requestWindow;
  final int requestLimit;
  final _cache = <String, WorldData<dynamic>>{};
  final _cacheStoredAt = <String, int>{};
  final _requests = <int>[];

  Uri? get _base {
    final parsed = Uri.tryParse(apiBase);
    if (parsed == null || !parsed.hasAuthority || parsed.userInfo.isNotEmpty) {
      return null;
    }
    if (parsed.scheme == 'https' ||
        (parsed.scheme == 'http' &&
            (parsed.host == '127.0.0.1' || parsed.host == 'localhost'))) {
      return parsed;
    }
    return null;
  }

  bool get configured => _base != null;

  Future<WorldData<WorldCompetition>> competitions() =>
      _get(path: '/api/competitions', parser: WorldCompetition.fromJson);

  Future<WorldData<WorldRaceResult>> races(String username) {
    final name = username.trim();
    if (!RegExp(r'^[A-Za-z0-9_]{1,24}$').hasMatch(name)) {
      return Future.error(
        const WorldCompetitionsException(WorldErrorKind.invalidUsername),
      );
    }
    return _get(
      path: '/api/races',
      query: {'user': name},
      parser: WorldRaceResult.fromJson,
    );
  }

  Future<WorldData<T>> _get<T>({
    required String path,
    Map<String, String>? query,
    required T Function(Object?) parser,
  }) async {
    final base = _base;
    if (base == null) {
      throw const WorldCompetitionsException(WorldErrorKind.unconfigured);
    }
    final basePath = base.path.endsWith('/') && base.path.length > 1
        ? base.path.substring(0, base.path.length - 1)
        : base.path;
    final uri = base.replace(path: '$basePath$path', queryParameters: query);
    final key = uri.toString();
    final now = _clock();
    final cached = _cache[key];
    if (cached != null &&
        now - (_cacheStoredAt[key] ?? 0) < cacheTtl.inMilliseconds) {
      return WorldData<T>(
        items: List<T>.from(cached.items),
        fetchedAt: cached.fetchedAt,
      );
    }
    _requests.removeWhere((time) => now - time >= requestWindow.inMilliseconds);
    if (_requests.length >= requestLimit) {
      throw const WorldCompetitionsException(WorldErrorKind.rateLimited);
    }
    _requests.add(now);
    try {
      final response = await _client
          .get(uri)
          .timeout(const Duration(seconds: 12));
      if (response.statusCode != 200) {
        final kind = switch (response.statusCode) {
          401 => WorldErrorKind.unauthorized,
          403 => WorldErrorKind.forbidden,
          429 => WorldErrorKind.rateLimited,
          _ => WorldErrorKind.unavailable,
        };
        throw WorldCompetitionsException(kind, response.statusCode);
      }
      final raw = jsonDecode(utf8.decode(response.bodyBytes));
      if (raw is! Map || raw['data'] is! List) {
        throw const WorldCompetitionsException(WorldErrorKind.invalidResponse);
      }
      final items = <T>[];
      try {
        for (final row in raw['data'] as List) {
          items.add(parser(row));
        }
      } on FormatException {
        throw const WorldCompetitionsException(WorldErrorKind.invalidResponse);
      }
      final fetched = worldNumber(raw['fetched_at'])?.round();
      final result = WorldData<T>(
        items: items,
        fetchedAt: DateTime.fromMillisecondsSinceEpoch(
          fetched == null ? now : fetched * 1000,
        ),
      );
      _cache[key] = result;
      _cacheStoredAt[key] = now;
      return result;
    } on WorldCompetitionsException {
      rethrow;
    } on FormatException {
      throw const WorldCompetitionsException(WorldErrorKind.invalidResponse);
    } on Object {
      throw const WorldCompetitionsException(WorldErrorKind.unavailable);
    }
  }

  void dispose() {
    if (_ownsClient) _client.close();
  }
}
