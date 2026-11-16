import 'dart:math';

import 'package:flutter/foundation.dart';

import 'legacy_account.dart';
import 'legacy_account_api.dart';
import 'local_repository.dart';

const sessionDeviceKey = 'legacySessionDevice';
const sessionQueueKey = 'legacySessionQueue';
const sessionQueueLimit = 200;

String sessionPlatformTag() {
  final shell = kIsWeb ? 'web' : 'app';
  final os = switch (defaultTargetPlatform) {
    TargetPlatform.android => 'android',
    TargetPlatform.iOS => 'ios',
    TargetPlatform.macOS => 'mac',
    TargetPlatform.windows => 'win',
    TargetPlatform.linux => 'linux',
    TargetPlatform.fuchsia => 'other',
  };
  return '$shell-$os';
}

String _uuid() {
  final random = Random.secure();
  final bytes = List<int>.generate(16, (_) => random.nextInt(256));
  bytes[6] = (bytes[6] & 0x0f) | 0x40;
  bytes[8] = (bytes[8] & 0x3f) | 0x80;
  final hex = bytes
      .map((value) => value.toRadixString(16).padLeft(2, '0'))
      .join();
  return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-'
      '${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
}

num _number(Map<String, dynamic> row, String key) {
  final value = row[key];
  return value is num && value.isFinite && value >= 0 ? value : 0;
}

num _clamp(num value, num minimum, num maximum) =>
    value.clamp(minimum, maximum);

Map<String, int> topSessionErrors(Map<String, dynamic> row) {
  final raw = row['errKeys'];
  if (raw is! Map) return {};
  final entries = [
    for (final entry in raw.entries)
      if (entry.key is String && entry.value is num && entry.value > 0)
        MapEntry(entry.key as String, (entry.value as num).toInt()),
  ]..sort((a, b) => b.value.compareTo(a.value));
  return {for (final entry in entries.take(30)) entry.key: entry.value};
}

class SessionLogService {
  SessionLogService({
    required this.repository,
    required this.transport,
    required this.credentials,
    required this.enabled,
    required this.appVersion,
    this.platform = sessionPlatformTag,
  });

  final LocalRepository repository;
  final LegacyRpcTransport transport;
  final LegacyCredentialStore credentials;
  final bool enabled;
  final String appVersion;
  final String Function() platform;

  bool _flushing = false;

  List<Map<String, dynamic>>? _readQueue([Map<String, dynamic>? document]) {
    final prefs = (document ?? repository.data)['prefs'] as Map;
    final raw = prefs[sessionQueueKey];
    if (raw == null) return [];
    if (raw is! List) return null;
    final result = <Map<String, dynamic>>[];
    for (final row in raw) {
      if (row is! Map || row['client'] is! String || row['device'] is! String) {
        return null;
      }
      result.add(Map<String, dynamic>.from(row));
    }
    return result;
  }

  Future<String> _device() async {
    final existing = repository.data['prefs'][sessionDeviceKey];
    if (existing is String && RegExp(r'^[a-f0-9-]{36}$').hasMatch(existing)) {
      return existing;
    }
    final created = _uuid();
    await repository.transaction((doc) {
      (doc['prefs'] as Map).putIfAbsent(sessionDeviceKey, () => created);
    });
    return repository.data['prefs'][sessionDeviceKey] as String;
  }

  Future<Map<String, dynamic>?> _row(Map<String, dynamic> session) async {
    final id = session['id'];
    if (id is! String || id.isEmpty) return null;
    final timestamp = _number(session, 't').toInt();
    return {
      'client': id,
      'device': await _device(),
      'played_at': DateTime.fromMillisecondsSinceEpoch(
        timestamp,
        isUtc: true,
      ).toIso8601String(),
      'mode': session['mode'].toString().substring(
        0,
        min(session['mode'].toString().length, 20),
      ),
      'lang': session['language'].toString().substring(
        0,
        min(session['language'].toString().length, 5),
      ),
      'layout': repository.data['prefs']['layout']?.toString() ?? 'auto',
      'wpm': _clamp(_number(session, 'wpm').round(), 0, 400),
      'acc': _clamp(_number(session, 'accuracy'), 0, 100),
      'duration_ms': _clamp(_number(session, 'elapsedMs').round(), 0, 3600000),
      'chars': _clamp(_number(session, 'len').round(), 0, 100000),
      'errors': _clamp(_number(session, 'errors').round(), 0, 100000),
      'score': session['score'] is num ? session['score'] : null,
      'err_keys': topSessionErrors(session),
      'app_ver': appVersion.substring(0, min(appVersion.length, 20)),
      'platform': platform(),
    };
  }

  Future<void> record(Map<String, dynamic> session) async {
    if (!enabled) return;
    final row = await _row(session);
    if (row == null) return;
    await repository.transaction((doc) {
      final queue = _readQueue(doc);
      if (queue == null) return;
      queue.add(row);
      (doc['prefs'] as Map)[sessionQueueKey] = queue.length > sessionQueueLimit
          ? queue.sublist(queue.length - sessionQueueLimit)
          : queue;
    });
    await flush();
  }

  Future<int> flush() async {
    if (!enabled || _flushing) return 0;
    _flushing = true;
    var sent = 0;
    try {
      final account = await credentials.read();
      for (;;) {
        final queue = _readQueue();
        if (queue == null || queue.isEmpty) break;
        final row = queue.first;
        final LegacyRpcResult result;
        try {
          result = await transport.call('tr_session_record', {
            'p_device': row['device'],
            'p_client': row['client'],
            'p_played_at': row['played_at'],
            'p_mode': row['mode'],
            'p_lang': row['lang'],
            'p_layout': row['layout'],
            'p_wpm': row['wpm'],
            'p_acc': row['acc'],
            'p_duration_ms': row['duration_ms'],
            'p_chars': row['chars'],
            'p_errors': row['errors'],
            'p_score': row['score'],
            'p_err_keys': row['err_keys'],
            'p_app_ver': row['app_ver'],
            'p_platform': row['platform'],
            'p_nick': account?.nick,
            'p_pin': account?.pin,
          });
        } on Object {
          break;
        }
        final permanent = const {'ids', 'range', 'date'}.contains(result.error);
        if (!result.ok && !permanent) break;
        await repository.transaction((doc) {
          final current = _readQueue(doc);
          if (current != null &&
              current.isNotEmpty &&
              current.first['client'] == row['client']) {
            current.removeAt(0);
            (doc['prefs'] as Map)[sessionQueueKey] = current;
          }
        });
        if (result.ok) sent++;
      }
    } on Object {
      // A secure-storage or malformed-queue failure leaves local work intact.
    } finally {
      _flushing = false;
    }
    return sent;
  }
}
