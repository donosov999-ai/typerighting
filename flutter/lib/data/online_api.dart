import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

abstract class RawRpcTransport {
  Future<dynamic> call(String function, Map<String, dynamic> body);
}

class SupabaseRawRpcTransport implements RawRpcTransport {
  SupabaseRawRpcTransport({http.Client? client})
    : _client = client ?? http.Client(),
      _ownsClient = client == null;

  static const _origin = 'https://iuvvheeocobhiothfgei.supabase.co';
  static const _publishableKey =
      'sb_publishable_A2vJ5DjemTZIKrKX6XGqvQ_WaiuAkk1';

  final http.Client _client;
  final bool _ownsClient;

  @override
  Future<dynamic> call(String function, Map<String, dynamic> body) async {
    try {
      final response = await _client
          .post(
            Uri.parse('$_origin/rest/v1/rpc/$function'),
            headers: {
              'apikey': _publishableKey,
              'Authorization': 'Bearer $_publishableKey',
              'Content-Type': 'application/json',
            },
            body: jsonEncode(body),
          )
          .timeout(const Duration(seconds: 15));
      if (response.statusCode < 200 || response.statusCode >= 300) return null;
      return jsonDecode(response.body);
    } on Object {
      return null;
    }
  }

  void dispose() {
    if (_ownsClient) _client.close();
  }
}

abstract class LeaderboardTransport {
  Future<bool> submit(Map<String, dynamic> row);
  Future<List<dynamic>> top(String discipline, String language, int limit);
}

class SupabaseLeaderboardTransport implements LeaderboardTransport {
  SupabaseLeaderboardTransport({http.Client? client})
    : _client = client ?? http.Client(),
      _ownsClient = client == null;

  static const _origin = 'https://iuvvheeocobhiothfgei.supabase.co';
  static const _publishableKey =
      'sb_publishable_A2vJ5DjemTZIKrKX6XGqvQ_WaiuAkk1';

  final http.Client _client;
  final bool _ownsClient;

  Map<String, String> get _headers => {
    'apikey': _publishableKey,
    'Authorization': 'Bearer $_publishableKey',
    'Content-Type': 'application/json',
  };

  @override
  Future<bool> submit(Map<String, dynamic> row) async {
    try {
      final response = await _client
          .post(
            Uri.parse('$_origin/rest/v1/typing_leaderboard'),
            headers: {..._headers, 'Prefer': 'return=minimal'},
            body: jsonEncode(row),
          )
          .timeout(const Duration(seconds: 15));
      return response.statusCode >= 200 && response.statusCode < 300;
    } on Object {
      return false;
    }
  }

  @override
  Future<List<dynamic>> top(
    String discipline,
    String language,
    int limit,
  ) async {
    try {
      final response = await _client
          .get(
            Uri.parse('$_origin/rest/v1/typing_leaderboard').replace(
              queryParameters: {
                'discipline': 'eq.$discipline',
                'lang': 'eq.$language',
                'order': 'wpm.desc',
                'limit': '$limit',
              },
            ),
            headers: _headers,
          )
          .timeout(const Duration(seconds: 15));
      if (response.statusCode < 200 || response.statusCode >= 300) return [];
      final value = jsonDecode(response.body);
      return value is List ? value : [];
    } on Object {
      return [];
    }
  }

  void dispose() {
    if (_ownsClient) _client.close();
  }
}

class TypeFreeOnlineService {
  const TypeFreeOnlineService(this._transport, [this._leaderboard]);

  static const _origin = 'https://iuvvheeocobhiothfgei.supabase.co';

  final RawRpcTransport _transport;
  final LeaderboardTransport? _leaderboard;

  Future<bool> submitLeaderboard(Map<String, dynamic> row) =>
      _leaderboard?.submit(row) ?? Future.value(false);

  Future<List<Map<String, dynamic>>> leaderboard({
    required String discipline,
    required String language,
    int limit = 10,
  }) async {
    final rows = await _leaderboard?.top(discipline, language, limit) ?? [];
    return [
      for (final row in rows)
        if (row is Map) Map<String, dynamic>.from(row),
    ];
  }

  Future<String?> saveReplay({
    required String nick,
    required String discipline,
    required String language,
    required num wpm,
    required num accuracy,
    required List<dynamic> timeline,
  }) async {
    final id = await _transport.call('tr_replay_save', {
      'p_nick': nick,
      'p_disc': discipline,
      'p_lang': language,
      'p_wpm': wpm.round(),
      'p_acc': accuracy,
      'p_timeline': timeline,
    });
    return id is String && id.length >= 36 ? id : null;
  }

  Future<Map<String, dynamic>?> replay(String id) async {
    final value = await _transport.call('tr_replay_get', {'p_id': id});
    return value is Map ? Map<String, dynamic>.from(value) : null;
  }

  Future<String?> createChallenge({
    required String nick,
    required String discipline,
    required String language,
    required num target,
    required num accuracy,
    required String? replayId,
  }) async {
    final id = await _transport.call('tr_challenge_create', {
      'p_from': nick,
      'p_disc': discipline,
      'p_lang': language,
      'p_target': target.round(),
      'p_acc': accuracy,
      'p_replay': replayId,
    });
    return id is String && id.length >= 36 ? id : null;
  }

  Future<Map<String, dynamic>?> challenge(String id) async {
    final value = await _transport.call('tr_challenge_get', {'p_id': id});
    return value is Map ? Map<String, dynamic>.from(value) : null;
  }

  Future<String?> submitLeague({
    required String nick,
    required String discipline,
    required String language,
    required num wpm,
    required num accuracy,
  }) async {
    final id = await _transport.call('tr_league_submit', {
      'p_nick': nick,
      'p_disc': discipline,
      'p_lang': language,
      'p_wpm': wpm.round(),
      'p_acc': accuracy,
    });
    return id is String ? id : null;
  }

  Future<List<Map<String, dynamic>>> leagueBoard({
    required String discipline,
    required String language,
    int limit = 20,
  }) async {
    final value = await _transport.call('tr_league_board', {
      'p_disc': discipline,
      'p_lang': language,
      'p_limit': limit,
    });
    if (value is! List) return [];
    return [
      for (final row in value)
        if (row is Map) Map<String, dynamic>.from(row),
    ];
  }

  Future<String?> registerCertificate({
    required String nick,
    required String discipline,
    required String language,
    required num wpm,
    required num accuracy,
  }) async {
    final id = await _transport.call('tr_cert_create', {
      'p_nick': nick.isEmpty ? 'Anon' : nick,
      'p_disc': discipline,
      'p_lang': language,
      'p_wpm': wpm < 0 ? 0 : wpm.round(),
      'p_acc': (accuracy * 100).round() / 100,
    });
    return id is String && id.length >= 36
        ? '$_origin/functions/v1/cert/$id'
        : null;
  }

  static String challengeUrl(String id) =>
      '$_origin/functions/v1/challenge/$id';
}
