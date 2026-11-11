import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:typefree_flutter_foundation/data/coach_steps.dart';
import 'package:typefree_flutter_foundation/data/local_repository.dart';
import 'package:typefree_flutter_foundation/design_system/templates.dart';
import 'package:typefree_flutter_foundation/features/course_page.dart';
import 'package:typefree_flutter_foundation/features/exam_page.dart';
import 'package:typefree_flutter_foundation/main.dart';

import 'practice_flow_test.dart' show AppearanceMemory;
import 'storage_transfer_test.dart' show MemoryStore;

/// Teacher cabinet v2 — TypeFree's part: the catalog of lesson steps, the
/// check of a step from the server, and opening a step in the trainer.
/// A step's mode+ref equal what a finished training sends, so the server can
/// mark it done by itself.
void main() {
  late Resources resources;
  String tr(String k) {
    final v = (resources.content['dict'] as Map)[k];
    return v is Map ? '${v['ru'] ?? v['en']}' : k;
  }

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    resources = await Resources.load();
  });

  test('catalog: every course lesson, every library text, tests, weak, '
      'AI method, own text — in every language', () {
    for (final lang in ['ru', 'en', 'es', 'de', 'fr', 'it', 'pt']) {
      final c = typefreeStepCatalog(
        language: lang,
        content: resources.content,
        course: resources.course,
        tr: tr,
      );
      final lessons = (resources.course['lessons'] as Map)[lang] as List;
      final texts = (resources.content['catalog'] as Map)[lang] as List;
      expect(c.where((s) => s.group == 'course').length, lessons.length);
      expect(c.where((s) => s.group == 'text').length, texts.length);
      expect(c.where((s) => s.group == 'exam').length, 4);
      expect(c.map((s) => s.group).toSet(), coachStepGroups.toSet());
      // Every catalog entry passes the step check the student side runs.
      for (final s in c) {
        final json = s.toJson();
        if (s.ref == 'custom') {
          json['data'] = {'text': 'привет мир'};
        }
        expect(
          TypefreeStep.fromJson(json),
          isNotNull,
          reason: '$lang ${s.ref}',
        );
      }
    }
    final ru = typefreeStepCatalog(
      language: 'ru',
      content: resources.content,
      course: resources.course,
      tr: tr,
    );
    expect(ru.first.title, startsWith('Урок 1 · '));
    expect(
      ru.firstWhere((s) => s.group == 'exam').title,
      'Тест печати · 1 мин',
    );
  });

  test('step check: other apps, unknown modes, bad refs and long texts '
      'are refused', () {
    for (final bad in [
      {'app_id': 'psygames', 'mode': 'course', 'ref': 'course-1'},
      {'mode': 'kids', 'ref': 'x'},
      {'mode': 'course', 'ref': 'lesson-1'},
      {'mode': 'exam', 'ref': 'exam'},
      {
        'mode': 'practice',
        'ref': 'custom',
        'data': {'text': '  '},
      },
      {
        'mode': 'practice',
        'ref': 'custom',
        'data': {'text': 'а' * (coachStepText + 1)},
      },
      'not a map',
    ]) {
      expect(TypefreeStep.fromJson(bad), isNull, reason: '$bad');
    }
  });

  test('a finished training fulfils its step — same mode, ref, minutes '
      'and targets', () {
    final step = TypefreeStep.fromJson({
      'mode': 'exam',
      'ref': 'exam',
      'data': {'minutes': 3},
      'target_wpm': 40,
      'target_accuracy': 95,
    })!;
    Map<String, dynamic> row(int minutes, int wpm, int acc) => {
      'mode': 'exam',
      'exercise': 'exam',
      'durationMinutes': minutes,
      'wpm': wpm,
      'accuracy': acc,
    };
    expect(step.doneBy(row(3, 41, 96)), isTrue);
    expect(step.doneBy(row(1, 41, 96)), isFalse);
    expect(step.doneBy(row(3, 39, 96)), isFalse);
    expect(step.doneBy(row(3, 41, 94)), isFalse);
    expect(
      TypefreeStep.fromJson({'mode': 'course', 'ref': 'course-12'})!
          .doneBy({'mode': 'course', 'exercise': 'course-12'}),
      isTrue,
    );
  });

  testWidgets('opening a step lands in the right trainer page', (tester) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final res = (await tester.runAsync(Resources.load))!;
    final repo = LocalRepository(MemoryStore());
    await repo.load();
    await repo.transaction(
      (d) => (d['prefs'] as Map).addAll(<String, dynamic>{
        'pet': false,
        'profile': 'm',
        'lang': 'ru',
      }),
    );
    final key = GlobalKey<TypeFreeAppState>();
    await tester.pumpWidget(
      TypeFreeApp(
        key: key,
        resources: res,
        repository: repo,
        appearance: AppearanceController(
          res.registry,
          AppearanceMemory(),
          existingInstall: true,
        ),
        phone: false,
      ),
    );
    await tester.pump();
    final app = key.currentState!;

    expect(
      await app.openCoachStep(
        TypefreeStep.fromJson({'mode': 'course', 'ref': 'course-3'})!,
      ),
      isTrue,
    );
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(CoursePage), findsOneWidget);
    expect(
      tester.widget<CoursePage>(find.byType(CoursePage)).initialLessonId,
      3,
    );

    await app.openCoachStep(
      TypefreeStep.fromJson({
        'mode': 'exam',
        'ref': 'exam',
        'data': {'minutes': 3},
      })!,
    );
    await tester.pump(const Duration(milliseconds: 300));
    expect(tester.widget<ExamPage>(find.byType(ExamPage)).initialMinutes, 3);

    final text = ((res.content['catalog'] as Map)['ru'] as List)[5] as Map;
    await app.openCoachStep(
      TypefreeStep.fromJson({'mode': 'practice', 'ref': text['id']})!,
    );
    await tester.pump(const Duration(milliseconds: 300));
    expect(app.section, AppSection.practice);
    expect(app.exercises[app.index]['id'], text['id']);

    await app.openCoachStep(
      TypefreeStep.fromJson({
        'mode': 'practice',
        'ref': 'custom',
        'data': {'text': 'текст от преподавателя'},
      })!,
    );
    await tester.pump(const Duration(milliseconds: 300));
    expect(app.custom, 'текст от преподавателя');
    expect(app.section, AppSection.practice);
  });
}
