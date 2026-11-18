import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:typefree_flutter_foundation/data/legacy_account.dart';
import 'package:typefree_flutter_foundation/data/legacy_account_api.dart';
import 'package:typefree_flutter_foundation/data/local_repository.dart';
import 'package:typefree_flutter_foundation/design_system/templates.dart';
import 'package:typefree_flutter_foundation/main.dart';

import '../test/legacy_account_api_test.dart'
    show FakeTransport, MemoryCredentials;
import '../test/practice_flow_test.dart' show AppearanceMemory;
import '../test/storage_transfer_test.dart' show MemoryStore;

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('capture I3 offline banner and dismiss it', (tester) async {
    final resources = await Resources.load();
    final repository = LocalRepository(MemoryStore());
    await repository.load();
    await repository.transaction((doc) {
      (doc['prefs'] as Map).addAll(<String, dynamic>{
        'profile': 'm',
        'pet': false,
        'lang': 'ru',
      });
    });
    final appearance = AppearanceController(
      resources.registry,
      AppearanceMemory(),
      existingInstall: true,
      legacyDark: true,
    );
    addTearDown(appearance.dispose);
    final transport = FakeTransport();
    transport.responses['tr_login'] = const LegacyRpcResult(
      ok: false,
      error: 'net',
    );
    final credentials = MemoryCredentials()
      ..value = const LegacyCredentials(nick: 'Alex', pin: '1234');
    final service = LegacyAccountService(transport, credentials);
    await tester.pumpWidget(
      TypeFreeApp(
        resources: resources,
        repository: repository,
        appearance: appearance,
        legacyAccount: service,
        initialSection: AppSection.today,
        phone: false,
      ),
    );
    for (var i = 0; i < 60; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    await service.autoSync(const {});
    await tester.pump();
    expect(find.byKey(const ValueKey('legacy-offline-banner')), findsOneWidget);
    final bytes = await binding.takeScreenshot('i3_actual');
    await File('/tmp/i3_actual.png').writeAsBytes(bytes as Uint8List);

    await tester.tap(find.byKey(const ValueKey('legacy-offline-dismiss')));
    await tester.pump();
    expect(find.byKey(const ValueKey('legacy-offline-banner')), findsNothing);
  });
}
