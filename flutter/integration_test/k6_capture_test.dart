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

import '../test/legacy_account_api_test.dart' show FakeTransport, MemoryCredentials;
import '../test/practice_flow_test.dart' show AppearanceMemory;
import '../test/storage_transfer_test.dart' show MemoryStore;

const _k6Path = '/tmp/k6_actual.png';

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('capture K6 signed-in account screen on device', (tester) async {
    final resources = await Resources.load();
    final repository = LocalRepository(MemoryStore());
    await repository.load();
    await repository.transaction((doc) {
      (doc['prefs'] as Map).addAll(<String, dynamic>{
        'profile': 'm',
        'pet': false,
      });
      (doc['legacy'] as Map).addAll(<String, dynamic>{
        'tr_span_best': '12',
        'tr_history': '[{"t":1,"wpm":40,"acc":100}]',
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
    final credentials = MemoryCredentials();
    await credentials.write(
      const LegacyCredentials(nick: 'ПечатныйПуть', pin: '1234'),
    );
    final service = LegacyAccountService(transport, credentials);
    debugPrint('credentials.value=${credentials.value?.nick}');
    debugPrint('currentNick=${await service.currentNick()}');

    await tester.pumpWidget(
      TypeFreeApp(
        resources: resources,
        repository: repository,
        appearance: appearance,
        legacyAccount: LegacyAccountService(transport, credentials),
        initialSection: AppSection.account,
        phone: false,
      ),
    );
    for (var i = 0; i < 120; i++) {
      await tester.pump(const Duration(milliseconds: 50));
      if (find.byKey(const ValueKey('legacy-current-nick')).evaluate().isNotEmpty) {
        break;
      }
    }

    final bytes = await binding.takeScreenshot('k6_actual');
    await File(_k6Path).writeAsBytes(bytes as Uint8List);
    debugPrint('K6 actual saved to $_k6Path');
  });

  testWidgets('capture K6 delete confirmation dialog', (tester) async {
    final resources = await Resources.load();
    final repository = LocalRepository(MemoryStore());
    await repository.load();
    await repository.transaction((doc) {
      (doc['prefs'] as Map).addAll(<String, dynamic>{
        'profile': 'm',
        'pet': false,
      });
      (doc['legacy'] as Map).addAll(<String, dynamic>{
        'tr_span_best': '12',
        'tr_history': '[{"t":1,"wpm":40,"acc":100}]',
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
    final credentials = MemoryCredentials();
    await credentials.write(
      const LegacyCredentials(nick: 'ПечатныйПуть', pin: '1234'),
    );

    await tester.pumpWidget(
      TypeFreeApp(
        resources: resources,
        repository: repository,
        appearance: appearance,
        legacyAccount: LegacyAccountService(transport, credentials),
        initialSection: AppSection.account,
        phone: false,
      ),
    );
    for (var i = 0; i < 120; i++) {
      await tester.pump(const Duration(milliseconds: 50));
      if (find.byKey(const ValueKey('legacy-current-nick')).evaluate().isNotEmpty) {
        break;
      }
    }

    await tester.tap(find.byKey(const ValueKey('legacy-delete')));
    for (var i = 0; i < 60; i++) {
      await tester.pump(const Duration(milliseconds: 50));
      if (find.byKey(const ValueKey('legacy-delete-confirm')).evaluate().isNotEmpty) {
        break;
      }
    }

    final bytes = await binding.takeScreenshot('k6_delete_actual');
    await File('/tmp/k6_delete_actual.png').writeAsBytes(bytes as Uint8List);
    debugPrint('K6 delete actual saved');
  });
}
