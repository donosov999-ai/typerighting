import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:typefree_flutter_foundation/data/legacy_account.dart';
import 'package:typefree_flutter_foundation/data/legacy_account_api.dart';
import 'package:typefree_flutter_foundation/main.dart' as app;

class MemoryCredentials implements LegacyCredentialStore {
  @override
  Future<LegacyCredentials?> read() async =>
      const LegacyCredentials(nick: 'Existing', pin: '1234');

  @override
  Future<void> write(LegacyCredentials credentials) async {}

  @override
  Future<void> clear() async {}
}

class BlockingSync implements LegacyRpcTransport {
  final loginStarted = Completer<void>();
  final release = Completer<void>();

  @override
  Future<LegacyRpcResult> call(
    String function,
    Map<String, dynamic> body,
  ) async {
    if (function == 'tr_login') {
      if (!loginStarted.isCompleted) loginStarted.complete();
      await release.future;
      return const LegacyRpcResult(ok: true, progress: {'tr_span_best': '12'});
    }
    return const LegacyRpcResult(ok: true);
  }
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('existing account sync does not block the app startup', (
    tester,
  ) async {
    final transport = BlockingSync();
    await app
        .main(
          legacyAccountOverride: LegacyAccountService(
            transport,
            MemoryCredentials(),
          ),
        )
        .timeout(const Duration(seconds: 10));
    for (var i = 0; i < 120 && !transport.loginStarted.isCompleted; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(transport.loginStarted.isCompleted, true);
    expect(find.byType(app.TypeFreeApp), findsOneWidget);
    final state = tester.state<app.TypeFreeAppState>(
      find.byType(app.TypeFreeApp),
    );
    expect(state.widget.repository.data['legacy']['tr_span_best'], isNull);
    transport.release.complete();
    for (var i = 0; i < 30; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(state.widget.repository.data['legacy']['tr_span_best'], '12');
    expect(tester.takeException(), isNull);
  });
}
