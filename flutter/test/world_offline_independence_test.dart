import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:typefree_flutter_foundation/data/local_repository.dart';
import 'package:typefree_flutter_foundation/data/world_competitions.dart';
import 'package:typefree_flutter_foundation/design_system/templates.dart';
import 'package:typefree_flutter_foundation/main.dart';

import 'practice_flow_test.dart' show AppearanceMemory;
import 'storage_transfer_test.dart' show MemoryStore;

void main() {
  testWidgets('TypeRacer outage does not block practice or its saved result', (
    tester,
  ) async {
    final resources = (await tester.runAsync(Resources.load))!;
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
    final key = GlobalKey<TypeFreeAppState>();
    await tester.binding.setSurfaceSize(const Size(430, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      TypeFreeApp(
        key: key,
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
    expect(find.byKey(const ValueKey('world-error')), findsOneWidget);
    expect(
      find.textContaining('Не удалось загрузить соревнования'),
      findsOneWidget,
    );

    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    await key.currentState!.showSection(AppSection.practice);
    await tester.pump();
    final state = key.currentState!;
    for (var i = 0; i < 500 && !state.session.finished; i++) {
      await tester.enterText(
        find.byKey(const ValueKey('practice-input')),
        '${state.entry.text}${state.session.expected ?? ''}',
      );
      await tester.pump();
    }
    expect(state.session.finished, true);
    for (var i = 0; i < 30 && !state.saved; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(state.saved, true);
    expect((repository.data['sessions'] as List).length, 1);
  }, skip: worldApiBase.isEmpty);
}
