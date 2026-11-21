import 'dart:convert';
import 'dart:io';

import 'package:ecosystem_coach/ecosystem_coach.dart' hide coachScopes;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:typefree_flutter_foundation/data/coach_bridge.dart';
import 'package:typefree_flutter_foundation/data/coach_projection.dart';
import 'package:typefree_flutter_foundation/data/coach_steps.dart';
import 'package:typefree_flutter_foundation/data/local_repository.dart';
import 'package:typefree_flutter_foundation/design_system/templates.dart';
import 'package:typefree_flutter_foundation/features/course_page.dart';
import 'package:typefree_flutter_foundation/features/exam_page.dart';
import 'package:typefree_flutter_foundation/features/today_page.dart'
    show shellText;
import 'package:typefree_flutter_foundation/main.dart';

import 'practice_flow_test.dart' show AppearanceMemory;
import 'storage_transfer_test.dart' show MemoryStore;

/// Teacher cabinet v2 (coach/3) — TypeFree's part: the catalog of lesson
/// steps and opening a step in the trainer. The server counts a training for
/// a step when its mode or exercise_ref equals the step's ref, so the refs
/// must be exactly what TypeFree sends.
void main() {
  late Resources resources;
  String tr(String k, String lang) {
    if (k == 'mode.practice') return shellText(lang, 'practice');
    final v = (resources.content['dict'] as Map)[k];
    return v is Map ? '${v[lang] ?? v['en']}' : k;
  }

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    resources = await Resources.load();
  });

  test('catalog: 8 modes, every course lesson and library text, '
      'in every language, refs unique', () {
    for (final lang in ['ru', 'en', 'es', 'de', 'fr', 'it', 'pt']) {
      final kinds = typefreeStepKinds(
        language: lang,
        content: resources.content,
        course: resources.course,
        tr: (k) => tr(k, lang),
      );
      final lessons = (resources.course['lessons'] as Map)[lang] as List;
      final texts = (resources.content['catalog'] as Map)[lang] as List;
      // 8 modes + the teacher's own text + lessons + texts.
      expect(kinds.length, 9 + lessons.length + texts.length, reason: lang);
      expect(kinds.firstWhere((k) => k.ref == 'custom').editableData, isTrue);
      expect(kinds.map((k) => k.ref).toSet().length, kinds.length);
      expect(kinds.every((k) => k.appId == 'typerighting'), isTrue);
      expect(
        kinds.every((k) => k.title.isNotEmpty && k.group.isNotEmpty),
        isTrue,
      );
    }
    final ru = typefreeStepKinds(
      language: 'ru',
      content: resources.content,
      course: resources.course,
      tr: (k) => tr(k, 'ru'),
    );
    expect(ru.firstWhere((k) => k.ref == 'exam').unit, CoachStepUnit.minutes);
    expect(
      ru.firstWhere((k) => k.ref == 'course-1').title,
      startsWith('Урок 1 · '),
    );
  });

  test('refs are what a finished training sends (mode / exercise_ref)', () {
    const since = 0;
    Map<String, Object?> sent(Map<String, dynamic> row) => coachProjection(
      {'id': 'x', 't': 1, 'language': 'ru', ...row},
      scopes: const {'completion', 'history'},
      consentSince: since,
    )!;
    for (final (ref, _, _) in typefreeModes) {
      expect(sent({'mode': ref, 'exercise': 'any'})['mode'], ref);
    }
    expect(
      sent({'mode': 'course', 'exercise': 'course-12'})['exercise_ref'],
      'course-12',
    );
    final text =
        ((resources.content['catalog'] as Map)['ru'] as List).first as Map;
    expect(
      sent({'mode': 'practice', 'exercise': text['id']})['exercise_ref'],
      text['id'],
    );
    // `minutes` steps: the server sums time_seconds — sent with completion.
    expect(
      (sent({'mode': 'exam', 'exercise': 'exam', 'elapsedMs': 61400})['metrics']
          as Map)['time_seconds'],
      61,
    );
  });

  test('web catalog JSON: every ref once, titles in 7 languages for modes '
      'and lessons', () {
    final json = typefreeStepCatalogJson(
      content: resources.content,
      course: resources.course,
      tr: tr,
    );
    final refs = json.map((e) => e['ref']).toList();
    expect(refs.toSet().length, refs.length);
    final exam = json.firstWhere((e) => e['ref'] == 'exam');
    expect((exam['title'] as Map).keys.toSet(), {
      'en',
      'ru',
      'es',
      'de',
      'fr',
      'it',
      'pt',
    });
    expect(exam['unit'], 'minutes');
    expect(jsonEncode(json).length, lessThan(200 * 1024));
    // TYPEFREE_CATALOG_OUT=<path> flutter test test/coach_steps_test.dart
    // writes the file the coordinator seeds teach.asibots.pro with.
    final out = Platform.environment['TYPEFREE_CATALOG_OUT'];
    if (out != null) {
      File(out)
          .writeAsStringSync(const JsonEncoder.withIndent('  ').convert(json));
    }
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

    expect(await app.openCoachRef('course-3'), isTrue);
    await tester.pump(const Duration(milliseconds: 300));
    expect(
      tester.widget<CoursePage>(find.byType(CoursePage)).initialLessonId,
      3,
    );

    expect(await app.openCoachRef('exam'), isTrue);
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(ExamPage), findsOneWidget);

    final text = ((res.content['catalog'] as Map)['ru'] as List)[5] as Map;
    expect(await app.openCoachRef(text['id'] as String), isTrue);
    await tester.pump(const Duration(milliseconds: 300));
    expect(app.section, AppSection.practice);
    expect(app.exercises[app.index]['id'], text['id']);

    expect(await app.openCoachRef('no-such-ref'), isFalse);

    // coach/3.2: the teacher's own text from step data.
    expect(await app.openCoachRef('custom'), isFalse); // no text — nothing
    expect(
      await app.openCoachRef('custom', {'text': 'текст преподавателя'}),
      isTrue,
    );
    await tester.pump(const Duration(milliseconds: 300));
    expect(app.section, AppSection.practice);
    expect(app.custom, 'текст преподавателя');
  });

  testWidgets('«More» groups the teacher cabinet and assignments', (
    tester,
  ) async {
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
    final coach = TypeFreeCoach(
      CoachClient(_NoServer(), appId: 'typerighting'),
      isKids: () => false,
    );
    await tester.pumpWidget(
      TypeFreeApp(
        resources: res,
        repository: repo,
        appearance: AppearanceController(
          res.registry,
          AppearanceMemory(),
          existingInstall: true,
        ),
        phone: false,
        coach: coach,
        initialSection: AppSection.more,
      ),
    );
    await tester.pump();
    expect(find.text('Настройки'), findsWidgets);
    expect(find.text('Кабинет преподавателя'), findsNothing);
    await tester.tap(find.byKey(const ValueKey('more-teaching')));
    await tester.pumpAndSettle();
    expect(find.text('Кабинет преподавателя'), findsOneWidget);
    expect(find.text('Мои задания'), findsWidgets);
  });
}

class _NoServer implements CoachTransport {
  @override
  Future<Object?> call(String action, Map<String, Object?> payload) async =>
      throw const CoachException('coach_unavailable');
}
