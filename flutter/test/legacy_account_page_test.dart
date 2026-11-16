import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:typefree_flutter_foundation/data/legacy_account.dart';
import 'package:typefree_flutter_foundation/data/legacy_account_api.dart';
import 'package:typefree_flutter_foundation/data/legacy_account_repository.dart';
import 'package:typefree_flutter_foundation/data/local_repository.dart';
import 'package:typefree_flutter_foundation/design_system/templates.dart';
import 'package:typefree_flutter_foundation/features/legacy_account_page.dart';
import 'package:typefree_flutter_foundation/main.dart';

import 'legacy_account_api_test.dart' show FakeTransport, MemoryCredentials;
import 'practice_flow_test.dart' show AppearanceMemory;
import 'storage_transfer_test.dart' show MemoryStore;

Future<({LocalRepository repository, AppearanceController appearance})>
pumpAccount(WidgetTester tester, LegacyAccountService service) async {
  final resources = (await tester.runAsync(Resources.load))!;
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
  );
  addTearDown(appearance.dispose);
  await tester.binding.setSurfaceSize(const Size(500, 1000));
  addTearDown(() => tester.binding.setSurfaceSize(null));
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
  await tester.pumpAndSettle();
  return (repository: repository, appearance: appearance);
}

void main() {
  testWidgets('registration merges progress and never writes PIN to progress', (
    tester,
  ) async {
    final transport = FakeTransport();
    transport.responses['tr_register'] = const LegacyRpcResult(
      ok: true,
      progress: {'tr_span_best': '8', 'tr_name': 'Cloud name'},
    );
    final credentials = MemoryCredentials();
    final service = LegacyAccountService(transport, credentials);
    final context = await pumpAccount(tester, service);

    await tester.enterText(find.byKey(const ValueKey('legacy-nick')), 'Alex');
    await tester.enterText(find.byKey(const ValueKey('legacy-pin')), '1234');
    await tester.tap(find.byKey(const ValueKey('legacy-register')));
    await tester.pumpAndSettle();

    expect(credentials.value?.nick, 'Alex');
    expect(context.repository.data['legacy']['tr_span_best'], '12');
    expect(
      context.repository.data['prefs']['legacyCertificateName'],
      'Cloud name',
    );
    expect(jsonEncode(context.repository.data), isNot(contains('1234')));
    expect(find.byKey(const ValueKey('legacy-current-nick')), findsOneWidget);
    expect(find.text('Alex'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('network failure keeps an existing legacy session available', (
    tester,
  ) async {
    final transport = FakeTransport();
    transport.responses['tr_login'] = const LegacyRpcResult(
      ok: false,
      error: 'net',
    );
    final credentials = MemoryCredentials()
      ..value = const LegacyCredentials(nick: 'Alex', pin: '1234');
    await pumpAccount(tester, LegacyAccountService(transport, credentials));

    expect(find.byKey(const ValueKey('legacy-current-nick')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('legacy-sync')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('legacy-status')), findsOneWidget);
    expect(find.byKey(const ValueKey('legacy-current-nick')), findsOneWidget);
    expect(credentials.value, isNotNull);
  });

  testWidgets('logout and confirmed deletion clear only legacy credentials', (
    tester,
  ) async {
    final transport = FakeTransport();
    final credentials = MemoryCredentials()
      ..value = const LegacyCredentials(nick: 'Alex', pin: '1234');
    await pumpAccount(tester, LegacyAccountService(transport, credentials));

    await tester.tap(find.byKey(const ValueKey('legacy-delete')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('legacy-delete-confirm')));
    await tester.pumpAndSettle();
    expect(credentials.value, isNull);
    expect(find.byKey(const ValueKey('legacy-login')), findsOneWidget);

    credentials.value = const LegacyCredentials(nick: 'Alex', pin: '1234');
    await tester.enterText(find.byKey(const ValueKey('legacy-pin')), '1234');
    await tester.tap(find.byKey(const ValueKey('legacy-login')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('legacy-logout')));
    await tester.pumpAndSettle();
    expect(credentials.value, isNull);
    expect(transport.calls.map((c) => c['function']), [
      'tr_account_delete',
      'tr_login',
      'tr_sync',
    ]);
  });

  test(
    'forbidden and invalid cloud values cannot mutate the repository',
    () async {
      final repository = LocalRepository(MemoryStore());
      await repository.load();
      final before = jsonEncode(repository.data);
      await expectLater(
        applyLegacyAccountSnapshot(repository, {'tr_acc': 'secret'}),
        throwsFormatException,
      );
      expect(jsonEncode(repository.data), before);
      await expectLater(
        applyLegacyAccountSnapshot(repository, {'tr_history': 'broken'}),
        throwsFormatException,
      );
      expect(jsonEncode(repository.data), before);
    },
  );

  test('legacy account copy exists in all application languages', () {
    for (final language in ['ru', 'en', 'es', 'de', 'fr', 'it', 'pt']) {
      for (final key in [
        'title',
        'register',
        'signin',
        'sync',
        'logout',
        'delete',
      ]) {
        expect(legacyAccountCopy(language, key), isNot(key));
      }
    }
  });
}
