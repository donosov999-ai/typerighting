import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import 'legacy_account.dart';

class LegacyRpcResult {
  const LegacyRpcResult({
    required this.ok,
    this.error,
    this.progress = const {},
  });

  final bool ok;
  final String? error;
  final Map<String, String> progress;

  LegacyRpcResult withProgress(Map<String, String> value) =>
      LegacyRpcResult(ok: ok, error: error, progress: value);
}

abstract class LegacyRpcTransport {
  Future<LegacyRpcResult> call(String function, Map<String, dynamic> body);
}

class SupabaseLegacyRpcTransport implements LegacyRpcTransport {
  SupabaseLegacyRpcTransport({http.Client? client})
    : _client = client ?? http.Client(),
      _ownsClient = client == null;

  static const _origin = 'https://iuvvheeocobhiothfgei.supabase.co';
  static const _publishableKey =
      'sb_publishable_A2vJ5DjemTZIKrKX6XGqvQ_WaiuAkk1';

  final http.Client _client;
  final bool _ownsClient;

  @override
  Future<LegacyRpcResult> call(
    String function,
    Map<String, dynamic> body,
  ) async {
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
      if (response.statusCode < 200 || response.statusCode >= 300) {
        return const LegacyRpcResult(ok: false, error: 'net');
      }
      final value = jsonDecode(response.body);
      if (value is! Map || value['ok'] is! bool) {
        return const LegacyRpcResult(ok: false, error: 'net');
      }
      final progress = <String, String>{};
      final rawProgress = value['progress'];
      if (rawProgress != null) {
        if (rawProgress is! Map) {
          return const LegacyRpcResult(ok: false, error: 'net');
        }
        for (final entry in rawProgress.entries) {
          if (entry.key is! String || entry.value is! String) {
            return const LegacyRpcResult(ok: false, error: 'net');
          }
          progress[entry.key] = entry.value;
        }
      }
      return LegacyRpcResult(
        ok: value['ok'] as bool,
        error: value['err']?.toString(),
        progress: progress,
      );
    } on Object {
      return const LegacyRpcResult(ok: false, error: 'net');
    }
  }

  void dispose() {
    if (_ownsClient) _client.close();
  }
}

class LegacyAccountService {
  LegacyAccountService(this._transport, this._credentials);

  final LegacyRpcTransport _transport;
  final LegacyCredentialStore _credentials;
  final backendUnavailable = ValueNotifier<bool>(false);

  LegacyRpcResult _track(LegacyRpcResult result) {
    backendUnavailable.value = !result.ok && result.error == 'net';
    return result;
  }

  Future<String?> currentNick() async => (await _credentials.read())?.nick;

  Future<LegacyRpcResult> link({
    required String nick,
    required String pin,
    required bool register,
    required Map<String, String> local,
  }) async {
    final credentials = LegacyCredentials(nick: nick, pin: pin);
    final initial = await _transport.call(
      register ? 'tr_register' : 'tr_login',
      {'p_nick': nick, 'p_pin': pin},
    );
    if (!initial.ok) return _track(initial);
    final merged = mergeLegacyProgress(initial.progress, local);
    final saved = await _sync(credentials, merged);
    if (saved.ok) await _credentials.write(credentials);
    return _track(saved.withProgress(merged));
  }

  Future<LegacyRpcResult> autoSync(Map<String, String> local) async {
    final credentials = await _credentials.read();
    if (credentials == null) {
      return const LegacyRpcResult(ok: false, error: 'no_session');
    }
    final remote = await _transport.call('tr_login', {
      'p_nick': credentials.nick,
      'p_pin': credentials.pin,
    });
    if (!remote.ok) return _track(remote);
    final merged = mergeLegacyProgress(remote.progress, local);
    final saved = await _sync(credentials, merged);
    return _track(saved.withProgress(merged));
  }

  Future<LegacyRpcResult> push(Map<String, String> local) async {
    final credentials = await _credentials.read();
    if (credentials == null) {
      return const LegacyRpcResult(ok: false, error: 'no_session');
    }
    final remote = await _transport.call('tr_login', {
      'p_nick': credentials.nick,
      'p_pin': credentials.pin,
    });
    if (!remote.ok) return _track(remote);
    final merged = mergeLegacyProgress(remote.progress, local);
    final saved = await _sync(credentials, merged);
    return _track(saved.withProgress(merged));
  }

  Future<LegacyRpcResult> delete() async {
    final credentials = await _credentials.read();
    if (credentials == null) {
      return const LegacyRpcResult(ok: false, error: 'no_session');
    }
    final result = await _transport.call('tr_account_delete', {
      'p_nick': credentials.nick,
      'p_pin': credentials.pin,
    });
    if (result.ok) await _credentials.clear();
    return _track(result);
  }

  Future<void> logout() => _credentials.clear();

  Future<LegacyRpcResult> _sync(
    LegacyCredentials credentials,
    Map<String, String> progress,
  ) => _transport.call('tr_sync', {
    'p_nick': credentials.nick,
    'p_pin': credentials.pin,
    'p_progress': progress,
  });
}
