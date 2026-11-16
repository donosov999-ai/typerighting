import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:typefree_flutter_foundation/data/legacy_account.dart';
import 'package:typefree_flutter_foundation/data/legacy_account_api.dart';

class FakeTransport implements LegacyRpcTransport {
  final calls = <Map<String, dynamic>>[];
  final responses = <String, LegacyRpcResult>{};

  @override
  Future<LegacyRpcResult> call(
    String function,
    Map<String, dynamic> body,
  ) async {
    calls.add({'function': function, 'body': body});
    return responses[function] ?? const LegacyRpcResult(ok: true);
  }
}

class MemoryCredentials implements LegacyCredentialStore {
  LegacyCredentials? value;

  @override
  Future<LegacyCredentials?> read() async => value;

  @override
  Future<void> write(LegacyCredentials credentials) async {
    value = credentials;
  }

  @override
  Future<void> clear() async {
    value = null;
  }
}

void main() {
  test(
    'link merges server and local, syncs, then stores credentials',
    () async {
      final transport = FakeTransport();
      transport.responses['tr_register'] = const LegacyRpcResult(
        ok: true,
        progress: {'tr_span_best': '8', 'tr_history': '[{"t":1,"wpm":40}]'},
      );
      final credentials = MemoryCredentials();
      final service = LegacyAccountService(transport, credentials);
      final result = await service.link(
        nick: 'Alex',
        pin: '1234',
        register: true,
        local: {'tr_span_best': '12', 'tr_history': '[{"t":2,"wpm":45}]'},
      );
      expect(result.ok, isTrue);
      expect(result.progress['tr_span_best'], '12');
      expect(
        (jsonDecode(result.progress['tr_history']!) as List).map((r) => r['t']),
        [1, 2],
      );
      expect(credentials.value?.nick, 'Alex');
      expect(transport.calls.map((c) => c['function']), [
        'tr_register',
        'tr_sync',
      ]);
      expect(transport.calls[1]['body'], {
        'p_nick': 'Alex',
        'p_pin': '1234',
        'p_progress': result.progress,
      });
    },
  );

  test(
    'failed sync does not leave credentials for a different account',
    () async {
      final transport = FakeTransport();
      transport.responses['tr_login'] = const LegacyRpcResult(ok: true);
      transport.responses['tr_sync'] = const LegacyRpcResult(
        ok: false,
        error: 'net',
      );
      final credentials = MemoryCredentials();
      final service = LegacyAccountService(transport, credentials);
      final result = await service.link(
        nick: 'Alex',
        pin: '1234',
        register: false,
        local: const {},
      );
      expect(result.ok, isFalse);
      expect(credentials.value, isNull);
    },
  );

  test('autoSync requires a session and merges after login', () async {
    final transport = FakeTransport();
    final credentials = MemoryCredentials();
    final service = LegacyAccountService(transport, credentials);
    expect((await service.autoSync(const {})).error, 'no_session');
    expect(transport.calls, isEmpty);

    credentials.value = const LegacyCredentials(nick: 'Alex', pin: '1234');
    transport.responses['tr_login'] = const LegacyRpcResult(
      ok: true,
      progress: {'tr_compete': '{"a":40}'},
    );
    final result = await service.autoSync({'tr_compete': '{"a":45}'});
    expect(result.ok, isTrue);
    expect(result.progress['tr_compete'], '{"a":45}');
    expect(transport.calls.map((c) => c['function']), ['tr_login', 'tr_sync']);
  });

  test('push preserves remote keys unknown to this Flutter build', () async {
    final transport = FakeTransport();
    transport.responses['tr_login'] = const LegacyRpcResult(
      ok: true,
      progress: {'tr_future': 'keep', 'tr_span_best': '8'},
    );
    final credentials = MemoryCredentials()
      ..value = const LegacyCredentials(nick: 'Alex', pin: '1234');
    final service = LegacyAccountService(transport, credentials);
    final result = await service.push({'tr_span_best': '12'});
    expect(result.ok, isTrue);
    expect(result.progress, {'tr_future': 'keep', 'tr_span_best': '12'});
    expect(transport.calls.map((c) => c['function']), ['tr_login', 'tr_sync']);
    expect(transport.calls.last['body']['p_progress'], result.progress);
  });

  test(
    'logout is local; delete clears credentials only on server success',
    () async {
      final transport = FakeTransport();
      final credentials = MemoryCredentials()
        ..value = const LegacyCredentials(nick: 'Alex', pin: '1234');
      final service = LegacyAccountService(transport, credentials);

      transport.responses['tr_account_delete'] = const LegacyRpcResult(
        ok: false,
        error: 'net',
      );
      expect((await service.delete()).ok, isFalse);
      expect(credentials.value, isNotNull);

      transport.responses['tr_account_delete'] = const LegacyRpcResult(
        ok: true,
      );
      expect((await service.delete()).ok, isTrue);
      expect(credentials.value, isNull);

      credentials.value = const LegacyCredentials(nick: 'Alex', pin: '1234');
      await service.logout();
      expect(credentials.value, isNull);
      expect(transport.calls.map((c) => c['function']), [
        'tr_account_delete',
        'tr_account_delete',
      ]);
    },
  );

  test(
    'Supabase transport uses the RPC contract without real network',
    () async {
      late http.Request request;
      final client = MockClient((req) async {
        request = req;
        return http.Response(
          jsonEncode({
            'ok': true,
            'progress': {'tr_span_best': '9'},
          }),
          200,
        );
      });
      final transport = SupabaseLegacyRpcTransport(client: client);
      final result = await transport.call('tr_login', {
        'p_nick': 'Alex',
        'p_pin': '1234',
      });
      expect(result.ok, isTrue);
      expect(result.progress, {'tr_span_best': '9'});
      expect(request.url.path, '/rest/v1/rpc/tr_login');
      expect(request.method, 'POST');
      expect(jsonDecode(request.body), {'p_nick': 'Alex', 'p_pin': '1234'});
      expect(request.headers['apikey'], startsWith('sb_publishable_'));
    },
  );

  test('HTTP and response failures become a non-ok result', () async {
    for (final response in [
      http.Response('{}', 500),
      http.Response('not json', 200),
      http.Response('{"ok":true,"progress":{"x":1}}', 200),
    ]) {
      final transport = SupabaseLegacyRpcTransport(
        client: MockClient((_) async => response),
      );
      expect((await transport.call('tr_login', const {})).ok, isFalse);
    }
  });
}
