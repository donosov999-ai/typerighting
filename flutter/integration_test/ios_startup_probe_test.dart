import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:typefree_flutter_foundation/data/legacy_account.dart';
import 'package:typefree_flutter_foundation/data/local_repository.dart';
import 'package:typefree_flutter_foundation/data/platform_store.dart';
import 'package:typefree_flutter_foundation/main.dart' as app;

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('startup probe: storage, credentials and app entry are bounded', (
    tester,
  ) async {
    debugPrint('STARTUP_PROBE store');
    final repo = LocalRepository(await openPlatformStore());
    await repo.load().timeout(const Duration(seconds: 10));
    debugPrint('STARTUP_PROBE credentials');
    await const SecureLegacyCredentialStore()
        .read()
        .timeout(const Duration(seconds: 10));
    debugPrint('STARTUP_PROBE main');
    await app.main().timeout(const Duration(seconds: 30));
    debugPrint('STARTUP_PROBE runApp returned');
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(tester.takeException(), isNull);
  });
}
