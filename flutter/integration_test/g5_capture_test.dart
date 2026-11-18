import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:typefree_flutter_foundation/data/local_repository.dart';
import 'package:typefree_flutter_foundation/design_system/templates.dart';
import 'package:typefree_flutter_foundation/features/result_card.dart';
import 'package:typefree_flutter_foundation/main.dart';

import '../test/practice_flow_test.dart' show AppearanceMemory;
import '../test/storage_transfer_test.dart' show MemoryStore;

const _g5Path = '/tmp/g5_actual.png';

Future<void> _save(
  IntegrationTestWidgetsFlutterBinding binding,
  String name,
  String path,
) async {
  final bytes = await binding.takeScreenshot(name);
  await File(path).writeAsBytes(bytes as Uint8List);
  debugPrint('saved $path');
}

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('capture G5 practice result', (tester) async {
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
        initialSection: AppSection.practice,
        phone: false,
      ),
    );
    for (var i = 0; i < 60; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }

    final state = tester.state<TypeFreeAppState>(find.byType(TypeFreeApp));
    final pattern = state.session.pattern;
    var text = '';
    for (var i = 0; i < pattern.length; i++) {
      text += pattern[i];
      await tester.enterText(
        find.byKey(const ValueKey('practice-input')),
        text,
      );
      await tester.pump(const Duration(milliseconds: 30));
    }
    for (var i = 0; i < 120; i++) {
      await tester.pump(const Duration(milliseconds: 50));
      if (find.byType(ResultCard).evaluate().isNotEmpty) {
        break;
      }
    }
    debugPrint(
      'G5 finished=${state.session.finished} pos=${state.session.pos} pattern=${pattern.length}',
    );
    await tester.pumpAndSettle();
    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: appearance.theme(Brightness.dark, profileId: 'm'),
        home: Scaffold(
          body: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: ResultCard(
                language: 'ru',
                profile: 'm',
                tr: (key) => const {
                  'done.next': 'Следующее',
                  'done.again': 'Заново',
                  'done.title': 'Результат',
                }[key] ?? key,
                wpm: 48,
                accuracy: 97,
                errors: 0,
                saved: true,
                saving: false,
                record: false,
                syncPending: true,
                coachComment: 'Отличный темп. Сегодня рекомендую обратить внимание на сочетания ст и пр.',
                onNext: () {},
                onAgain: () {},
                onRetrySave: () {},
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    await _save(binding, 'g5_actual', _g5Path);
  });
}
