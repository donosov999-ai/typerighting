import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:typefree_flutter_foundation/data/legacy_account_api.dart';
import 'package:typefree_flutter_foundation/data/local_repository.dart';
import 'package:typefree_flutter_foundation/design_system/templates.dart';
import 'package:typefree_flutter_foundation/main.dart';

import '../test/legacy_account_api_test.dart'
    show FakeTransport, MemoryCredentials;
import '../test/practice_flow_test.dart' show AppearanceMemory;
import '../test/storage_transfer_test.dart' show MemoryStore;

const _k5Path = '/tmp/k5_actual.png';

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('capture K5 legacy account registration', (tester) async {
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
    final service = LegacyAccountService(FakeTransport(), MemoryCredentials());
    await tester.pumpWidget(
      TypeFreeApp(
        resources: resources,
        repository: repository,
        appearance: appearance,
        legacyAccount: service,
        initialSection: AppSection.account,
        phone: false,
      ),
    );
    for (var i = 0; i < 60; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(find.byKey(const ValueKey('legacy-register')), findsOneWidget);
    final bytes = await binding.takeScreenshot('k5_actual');
    await File(_k5Path).writeAsBytes(bytes as Uint8List);
  });
}
