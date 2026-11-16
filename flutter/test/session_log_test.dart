import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:typefree_flutter_foundation/data/legacy_account.dart';
import 'package:typefree_flutter_foundation/data/legacy_account_api.dart';
import 'package:typefree_flutter_foundation/data/local_repository.dart';
import 'package:typefree_flutter_foundation/data/session_log.dart';

import 'legacy_account_api_test.dart' show MemoryCredentials;
import 'storage_transfer_test.dart' show MemoryStore;

class SequenceTransport implements LegacyRpcTransport {
  SequenceTransport(this.results);
  final List<LegacyRpcResult> results;
  final calls = <Map<String, dynamic>>[];

  @override
  Future<LegacyRpcResult> call(
    String function,
    Map<String, dynamic> body,
  ) async {
    calls.add({'function': function, 'body': body});
    final index = calls.length - 1;
    return index < results.length
        ? results[index]
        : const LegacyRpcResult(ok: true);
  }
}

Map<String, dynamic> session(String id) => {
  'id': id,
  't': 1700000000000,
  'mode': 'practice',
  'language': 'ru',
  'wpm': 52.4,
  'accuracy': 97.5,
  'elapsedMs': 41000,
  'len': 160,
  'errors': 3,
  'errKeys': {'KeyA': 2, 'KeyB': 1},
};

Future<LocalRepository> repository() async {
  final result = LocalRepository(MemoryStore());
  await result.load();
  return result;
}

SessionLogService service(
  LocalRepository repository,
  LegacyRpcTransport transport,
  LegacyCredentialStore credentials, {
  bool enabled = true,
}) => SessionLogService(
  repository: repository,
  transport: transport,
  credentials: credentials,
  enabled: enabled,
  appVersion: '2.60.4',
  platform: () => 'app-test',
);

void main() {
  test(
    'session row follows the legacy RPC shape and stable device ID',
    () async {
      final repo = await repository();
      final transport = SequenceTransport([]);
      final credentials = MemoryCredentials()
        ..value = const LegacyCredentials(nick: 'Alex', pin: '1234');
      final log = service(repo, transport, credentials);
      await log.record(session('session-a'));
      await log.record(session('session-b'));

      expect(transport.calls, hasLength(2));
      final first = transport.calls.first['body'] as Map<String, dynamic>;
      final second = transport.calls.last['body'] as Map<String, dynamic>;
      expect(
        transport.calls.every((c) => c['function'] == 'tr_session_record'),
        isTrue,
      );
      expect(first['p_client'], 'session-a');
      expect(second['p_client'], 'session-b');
      expect(first['p_device'], second['p_device']);
      expect(first['p_device'], matches(RegExp(r'^[a-f0-9-]{36}$')));
      expect(first['p_wpm'], 52);
      expect(first['p_acc'], 97.5);
      expect(first['p_duration_ms'], 41000);
      expect(first['p_chars'], 160);
      expect(first['p_errors'], 3);
      expect(first['p_err_keys'], {'KeyA': 2, 'KeyB': 1});
      expect(first['p_nick'], 'Alex');
      expect(first['p_pin'], '1234');
      expect(first['p_played_at'], '2023-11-14T22:13:20.000Z');
      expect(repo.data['prefs'][sessionQueueKey], isEmpty);
    },
  );

  test('offline row stays queued and retry does not duplicate it', () async {
    final repo = await repository();
    final transport = SequenceTransport([
      const LegacyRpcResult(ok: false, error: 'net'),
      const LegacyRpcResult(ok: true),
    ]);
    final log = service(repo, transport, MemoryCredentials());
    await log.record(session('offline-a'));
    expect(repo.data['prefs'][sessionQueueKey], hasLength(1));
    expect(transport.calls.single['body']['p_nick'], isNull);

    expect(await log.flush(), 1);
    expect(repo.data['prefs'][sessionQueueKey], isEmpty);
    expect(await log.flush(), 0);
    expect(transport.calls, hasLength(2));
  });

  test('permanent rejection removes only the rejected head', () async {
    final repo = await repository();
    final transport = SequenceTransport([
      const LegacyRpcResult(ok: false, error: 'range'),
    ]);
    final log = service(repo, transport, MemoryCredentials());
    await log.record(session('bad-range'));
    expect(repo.data['prefs'][sessionQueueKey], isEmpty);
    expect(await log.flush(), 0);
    expect(transport.calls, hasLength(1));
  });

  test('disabled debug logging neither queues nor sends', () async {
    final repo = await repository();
    final transport = SequenceTransport([]);
    final log = service(repo, transport, MemoryCredentials(), enabled: false);
    await log.record(session('debug-only'));
    expect(repo.data['prefs'][sessionQueueKey], isNull);
    expect(transport.calls, isEmpty);
  });

  test('malformed queue is preserved and does not reach the network', () async {
    final repo = await repository();
    await repo.transaction((doc) {
      (doc['prefs'] as Map)[sessionQueueKey] = 'broken';
    });
    final transport = SequenceTransport([]);
    final log = service(repo, transport, MemoryCredentials());
    await log.record(session('not-written'));
    expect(repo.data['prefs'][sessionQueueKey], 'broken');
    expect(transport.calls, isEmpty);
  });

  test('queue retains only the latest 200 rows', () async {
    final repo = await repository();
    await repo.transaction((doc) {
      (doc['prefs'] as Map)[sessionQueueKey] = [
        for (var i = 0; i < 200; i++)
          {'client': 'client-$i', 'device': 'device'},
      ];
    });
    final transport = SequenceTransport([
      const LegacyRpcResult(ok: false, error: 'net'),
    ]);
    final log = service(repo, transport, MemoryCredentials());
    await log.record(session('newest'));
    final queue = repo.data['prefs'][sessionQueueKey] as List;
    expect(queue, hasLength(200));
    expect(queue.first['client'], 'client-1');
    expect(queue.last['client'], 'newest');
  });

  test('concurrent flush calls share one in-flight sender', () async {
    final repo = await repository();
    await repo.transaction((doc) {
      (doc['prefs'] as Map)[sessionQueueKey] = [
        {'client': 'queued', 'device': 'device'},
      ];
    });
    final transport = BlockingTransport();
    final log = service(repo, transport, MemoryCredentials());
    final first = log.flush();
    await Future<void>.delayed(Duration.zero);
    expect(await log.flush(), 0);
    transport.release.complete();
    expect(await first, 1);
    expect(transport.calls, 1);
  });
}

class BlockingTransport implements LegacyRpcTransport {
  final release = Completer<void>();
  var calls = 0;

  @override
  Future<LegacyRpcResult> call(
    String function,
    Map<String, dynamic> body,
  ) async {
    calls++;
    await release.future;
    return const LegacyRpcResult(ok: true);
  }
}
