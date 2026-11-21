import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:typefree_flutter_foundation/data/local_repository.dart';
import 'package:typefree_flutter_foundation/data/world_competitions.dart';
import 'package:typefree_flutter_foundation/design_system/templates.dart';
import 'package:typefree_flutter_foundation/main.dart';

import '../test/practice_flow_test.dart' show AppearanceMemory;
import '../test/storage_transfer_test.dart' show MemoryStore;

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('live TypeRacer competitions and public player history', (
    tester,
  ) async {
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
    await tester.pumpWidget(
      TypeFreeApp(
        resources: resources,
        repository: repository,
        appearance: appearance,
        initialSection: AppSection.compete,
        phone: false,
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('world-competitions-open')));
    await tester.pumpAndSettle();
    expect(find.text('Daily Competition'), findsOneWidget);
    expect(find.byKey(const ValueKey('world-error')), findsNothing);

    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('world-player')),
      250,
      scrollable: find
          .descendant(
            of: find.byType(ListView),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.enterText(
      find.byKey(const ValueKey('world-player')),
      'odv999',
    );
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pump();
    await tester.scrollUntilVisible(
      find.text('Показать результаты'),
      200,
      scrollable: find
          .descendant(
            of: find.byType(ListView),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.tap(find.text('Показать результаты'));
    for (
      var i = 0;
      i < 30 && find.textContaining('WPM').evaluate().isEmpty;
      i++
    ) {
      await tester.pump(const Duration(milliseconds: 500));
    }
    expect(find.textContaining('WPM'), findsWidgets);
    expect(find.textContaining('%'), findsWidgets);
    expect(find.textContaining('Результаты недоступны'), findsNothing);
  }, skip: worldApiBase.isEmpty);
}
