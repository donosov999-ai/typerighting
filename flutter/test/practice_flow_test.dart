import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:typefree_flutter_foundation/main.dart';
import 'package:typefree_flutter_foundation/data/local_repository.dart';
import 'package:typefree_flutter_foundation/design_system/templates.dart';
import 'package:typefree_flutter_foundation/features/keyboard_guide.dart';
import 'package:typefree_flutter_foundation/features/practice_widgets.dart';

import 'storage_transfer_test.dart' show MemoryStore;

import 'package:typefree_flutter_foundation/data/legacy_transfer.dart';

class AppearanceMemory implements AppearanceStore {
  @override
  Future<void> save(Map<String, Object> value) async {}
}

void main() {
  for (final block in [true, false]) {
    testWidgets('Backspace keeps the practice cursor in sync (block: $block)', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(1280, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final resources = (await tester.runAsync(Resources.load))!;
      final repo = LocalRepository(MemoryStore());
      await repo.transaction((doc) {
        (doc['prefs'] as Map).addAll(<String, dynamic>{
          'lang': 'en',
          'block': block,
          'pet': false,
          'motion': false,
          'sound': false,
        });
      });
      final appearance = AppearanceController(
        resources.registry,
        AppearanceMemory(),
        existingInstall: false,
      );
      final key = GlobalKey<TypeFreeAppState>();
      await tester.pumpWidget(
        TypeFreeApp(
          key: key,
          initialSection: AppSection.practice,
          resources: resources,
          repository: repo,
          appearance: appearance,
        ),
      );
      final state = key.currentState!;
      state.custom = 'abcdefg';
      state.reset();
      await tester.pump();

      final input = find.byKey(const ValueKey('practice-input'));
      await tester.tap(input);
      await tester.pump();
      Future<void> type(String ch) async {
        final text = state.entry.text + ch;
        tester.testTextInput.updateEditingValue(
          TextEditingValue(
            text: text,
            selection: TextSelection.collapsed(offset: text.length),
          ),
        );
        await tester.pump();
      }

      Future<void> backspace() async {
        await tester.sendKeyEvent(LogicalKeyboardKey.backspace);
        await tester.pump();
      }

      void expectExpected(String expected) {
        expect(state.session.expected, expected);
        expect(
          tester.widget<KeyboardGuide>(find.byType(KeyboardGuide)).expected,
          expected,
        );
      }

      await type('a');
      await type('x');
      expectExpected(block ? 'b' : 'c');
      await backspace();
      expect(state.entry.text, 'a');
      expectExpected('b');
      expect(state.session.marks.take(2), [1, 0]);

      await type('b');
      await type('x');
      await type('z');
      expectExpected(block ? 'c' : 'e');
      await backspace();
      expectExpected(block ? 'c' : 'd');
      await backspace();
      expect(state.entry.text, 'ab');
      expectExpected('c');
      expect(state.session.marks.take(4), [1, 1, 0, 0]);

      await type('c');
      expectExpected('d');
      await backspace();
      expectExpected('c');
      for (final ch in 'cdefg'.split('')) {
        await type(ch);
      }
      expect(state.session.finished, isTrue);
      expect(state.session.errors, 3);
      await tester.pumpWidget(const SizedBox());
      appearance.dispose();
    });
  }

  testWidgets('phone practice keeps the text and input above the system keyboard', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    tester.view.padding = const FakeViewPadding(top: 44, bottom: 34);
    addTearDown(tester.view.reset);
    final resources = (await tester.runAsync(Resources.load))!;
    final repo = LocalRepository(MemoryStore());
    await repo.transaction((doc) {
      (doc['prefs'] as Map).addAll(<String, dynamic>{
        'lang': 'ru',
        'textSize': 1.15,
        'pet': false,
        'motion': false,
      });
    });
    final appearance = AppearanceController(
      resources.registry,
      AppearanceMemory(),
      existingInstall: false,
    );
    final key = GlobalKey<TypeFreeAppState>();
    await tester.pumpWidget(
      TypeFreeApp(
        key: key,
        phone: true,
        initialSection: AppSection.practice,
        resources: resources,
        repository: repo,
        appearance: appearance,
      ),
    );
    await tester.pump();
    final state = key.currentState!;
    final session = state.session;
    final guide = find.byType(KeyboardGuide);
    final input = find.byKey(const ValueKey('practice-input'));
    expect(guide, findsOneWidget);
    final compact = find.byKey(const ValueKey('compact-keyboard-guide'));
    expect(tester.getSize(compact).width, greaterThan(350));
    expect(
      find.descendant(of: guide, matching: find.byType(SingleChildScrollView)),
      findsNothing,
    );

    tester.view.viewInsets = const FakeViewPadding(bottom: 330);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(guide, findsNothing);
    expect(find.byType(NavigationBar), findsNothing);
    expect(tester.getTopLeft(find.byType(PatternView)).dy, greaterThan(100));
    expect(tester.getBottomLeft(input).dy, lessThanOrEqualTo(844 - 330));
    await tester.enterText(input, session.expected!);
    await tester.pump();
    expect(session.pos, 1);

    tester.view.resetViewInsets();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(guide, findsOneWidget);
    expect(find.byType(NavigationBar), findsOneWidget);
    expect(state.session, same(session));
    expect(tester.widget<KeyboardGuide>(guide).expected, session.expected);

    await state.showSection(AppSection.course);
    await tester.pump();
    await tester.tap(find.widgetWithText(FilledButton, 'Продолжить'));
    await tester.pump();
    expect(tester.getSize(guide).height, greaterThan(0));
    tester.view.viewInsets = const FakeViewPadding(bottom: 330);
    await tester.pump();
    expect(tester.getSize(guide).height, 0);
    expect(find.byKey(const ValueKey('course-input')), findsOneWidget);
    tester.view.resetViewInsets();
    await tester.pump();

    await state.showSection(AppSection.learn);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(guide, findsOneWidget);
    tester.view.viewInsets = const FakeViewPadding(bottom: 330);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(guide, findsNothing);
    expect(find.byKey(const ValueKey('learning-input')), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    appearance.dispose();
  });

  test('finger paths leave the home key on the correct side', () {
    const home = Rect.fromLTWH(60, 0, 30, 40);
    const target = Rect.fromLTWH(90, 46, 30, 40);
    final curve = keyboardFingerPath(home, target, left: true, straight: false)
        .computeMetrics()
        .single;
    final start = curve.getTangentForOffset(0)!.position;
    final end = curve.getTangentForOffset(curve.length)!.position;
    final middle = curve.getTangentForOffset(curve.length / 2)!.position;
    expect(start, home.bottomCenter);
    expect(middle.dx, lessThan((start.dx + end.dx) / 2));
    final direct = keyboardFingerPath(home, target, left: true, straight: true)
        .computeMetrics()
        .single;
    expect(direct.getTangentForOffset(0)!.vector.dx,
        closeTo(direct.getTangentForOffset(direct.length)!.vector.dx, .001));
    const rightHome = Rect.fromLTWH(110, 0, 30, 40);
    const rightTarget = Rect.fromLTWH(80, 46, 30, 40);
    final mirror = keyboardFingerPath(rightHome, rightTarget, left: false, straight: false)
        .computeMetrics()
        .single;
    expect(mirror.getTangentForOffset(mirror.length / 2)!.position.dx,
        closeTo(200 - middle.dx, .01));
  });

  testWidgets('changing a practice exercise does not mix unfinished session counters', (tester) async {
    final resources = (await tester.runAsync(Resources.load))!;
    final repo = LocalRepository(MemoryStore());
    await repo.transaction((doc) => (doc['prefs'] as Map).addAll(<String, dynamic>{'lang': 'en', 'pet': false, 'motion': false}));
    final appearance = AppearanceController(resources.registry, AppearanceMemory(), existingInstall: false);
    final key = GlobalKey<TypeFreeAppState>();
    await tester.binding.setSurfaceSize(const Size(1280, 900));
    await tester.pumpWidget(TypeFreeApp(key: key, initialSection: AppSection.practice, resources: resources, repository: repo, appearance: appearance));
    await tester.pump();
    final state = key.currentState!;
    await tester.enterText(find.byKey(const ValueKey('practice-input')), state.session.expected!);
    await tester.pump();
    expect(state.keyStatistics.recorder.length, 1);
    expect(state.keyStatistics.currentStats, isNotEmpty);
    state.next();
    await tester.pump();
    expect(state.keyStatistics.recorder.length, 0);
    await state.keyStatistics.flush();
    expect(repo.data['legacy']['tr_keystats'], isNotNull);
    await tester.pumpWidget(const SizedBox());
    appearance.dispose();
    await tester.binding.setSurfaceSize(null);
  });

  test('canonical keyboard keeps ISO Enter, five rows, OS Ё and context punctuation', () async {
    final res = await Resources.load();
    final win = KeyboardModel(
      Map<String, dynamic>.from(res.keyboards['windows']['qwerty'] as Map),
    );
    final mac = KeyboardModel(
      Map<String, dynamic>.from(res.keyboards['mac']['qwerty'] as Map),
    );
    expect(win.hit('ё', ru: true)?['id'], 'tilde');
    expect(mac.hit('ё', ru: true)?['id'], 'backslash');
    expect(win.hit('.', ru: true)?['id'], 'slash');
    expect(win.hit('.', ru: false)?['id'], 'period');
    expect(win.hit('A', ru: false)?['shift'], true);
    expect(win.bridge('f', 'а'), 'а');
    expect(win.bridge('А', 'f'), 'F');
    final keys = win.snapshot['keys'] as List;
    expect(keys.any((k) => k['id'] == 'space'), true);
    expect(keys.any((k) => k['id'] == 'd0'), true);
    expect(keys.firstWhere((k) => k['id'] == 'enter')['h'], greaterThan(60));
  });
  testWidgets(
    'actual practice survives theme switching then persists one real completion',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(1200, 1000));
      final store = MemoryStore(), repo = LocalRepository(MemoryStore());
      final live = LocalRepository(store);
      await live.load();
      await live.transaction((doc) {
        (doc['prefs'] as Map).addAll(<String, dynamic>{
          'pet': false,
          'motion': false,
        });
      });
      final res = (await tester.runAsync(Resources.load))!;
      final appearance = AppearanceController(
        res.registry,
        AppearanceMemory(),
        existingInstall: false,
      );
      var now = 100000;
      final key = GlobalKey<TypeFreeAppState>();
      await tester.pumpWidget(
        TypeFreeApp(
          initialSection: AppSection.practice,
          key: key,
          resources: res,
          repository: live,
          appearance: appearance,
          clock: () => now,
        ),
      );
      await tester.pump();
      final state = key.currentState!, id = state.sessionId;
      var prefix = '';
      Future<void> type(String ch) async {
        now += 150;
        prefix += ch;
        tester.testTextInput.updateEditingValue(
          TextEditingValue(
            text: prefix,
            selection: TextSelection.collapsed(offset: prefix.length),
          ),
        );
        await tester.pump(const Duration(milliseconds: 1));
      }

      await tester.tap(find.byKey(const ValueKey('practice-input')));
      await type('д');
      await type('о');
      await type('м');
      expect(state.session.pos, 3);
      final started = state.session.startedAt;
      appearance.preview('classic-blue', ThemeMode.dark);
      await appearance.apply();
      await tester.pump();
      expect(key.currentState, same(state));
      expect(state.session.pos, 3);
      expect(state.session.startedAt, started);
      expect(state.sessionId, id);
      final text = state.session.pattern;
      for (var i = 3; i < text.length; i++) {
        await type(text[i]);
      }
      await tester.pump(const Duration(milliseconds: 100));
      expect(state.session.finished, true);
      expect(state.saved, true);
      await tester.binding.setSurfaceSize(const Size(1280, 720));
      await tester.pump();
      final completionButton = tester.getRect(
        find.widgetWithText(FilledButton, state.tr('done.next')),
      );
      expect(completionButton.bottom, lessThan(664));
      expect(tester.takeException(), isNull);
      expect((live.data['sessions'] as List).length, 1);
      await state.saveResult();
      expect((live.data['sessions'] as List).length, 1);
      final reload = LocalRepository(store);
      await reload.load();
      final old = jsonDecode(
        (reload.data['legacy'] as Map)['tr_history'] as String,
      ) as List;
      expect(old.length, 1);
      expect(old.first['acc'], 100);
      final counted = text
          .split('')
          .where(
            (ch) =>
                ch != ' ' &&
                ch != '\n' &&
                state.keyboard.hit(ch, ru: true) != null,
          )
          .length;
      expect(old.first['len'], counted);
      final keys =
          jsonDecode(reload.data['legacy']['tr_keystats'] as String) as Map;
      expect(keys.values.fold<num>(0, (n, s) => n + (s['ok'] as num)), counted);
      expect(keys.containsKey('space'), false);
      expect((reload.data['sessions'] as List).single['errKeys'], isEmpty);
      expect(repo.data['sessions'], isEmpty);
      await tester.pumpWidget(const SizedBox());
      appearance.dispose();
      await tester.binding.setSurfaceSize(null);
    },
  );
  testWidgets('desktop keyboard fits and narrow controls remain reachable', (
    tester,
  ) async {
    final res = (await tester.runAsync(Resources.load))!;
    final repo = LocalRepository(MemoryStore());
    await repo.load();
    await repo.transaction((d) {
      (d['prefs'] as Map).addAll(<String, dynamic>{
        'pet': false,
        'motion': false,
      });
    });
    final appearance = AppearanceController(
      res.registry,
      AppearanceMemory(),
      existingInstall: false,
    );
    await tester.binding.setSurfaceSize(const Size(1280, 720));
    await tester.pumpWidget(
      TypeFreeApp(
        initialSection: AppSection.practice,
        resources: res,
        repository: repo,
        appearance: appearance,
      ),
    );
    await tester.pump();
    final guide = tester.getRect(find.byType(KeyboardGuide));
    expect(guide.bottom, lessThanOrEqualTo(664));
    expect(guide.width, greaterThanOrEqualTo(740));
    // B1/B2: on a tall screen the guide fills its column (up to the model's
    // 920), no fixed 820 gap at the sides.
    tester.view.physicalSize = const Size(1920, 1080);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pump();
    final card = tester.getSize(
      find
          .ancestor(of: find.byType(KeyboardGuide), matching: find.byType(Card))
          .first,
    );
    final full = tester.getSize(find.byType(KeyboardGuide)).width;
    expect(full, greaterThan(740));
    // Card margin 4+4, padding 8+8.
    expect(full, closeTo(card.width - 24 > 920 ? 920 : card.width - 24, 1));
    expect(
      tester.getRect(find.byType(KeyboardGuide)).bottom,
      lessThanOrEqualTo(1024),
    );
    tester.view.reset();
    await tester.pump();
    expect(find.text('Без пунктуации'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.binding.setSurfaceSize(const Size(390, 844));
    await tester.pump();
    expect(tester.takeException(), isNull);
    // Narrow: the options moved into a sheet behind «Параметры» (ref §6).
    await tester.tap(find.byTooltip('Параметры'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Без пунктуации'));
    await tester.pump();
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    appearance.dispose();
    await tester.binding.setSurfaceSize(null);
  });
  testWidgets(
    'real practice restores allowed legacy choices and history shows provenance',
    (tester) async {
      final res = (await tester.runAsync(Resources.load))!;
      final repo = LocalRepository(MemoryStore());
      await repo.load();
      await importTransfer(
        repo,
        createTransfer({
          'tr_lang': 'ru',
          'tr_profile': 'f',
          'tr_pet': '0',
          'tr_keyb': '1',
          'typefree_practice_bank': 'ruWords',
          'tr_progress_ruWords':
              '{"bestWpm":42,"bestAcc":97,"done":["old-1"],"lastIdx":1}',
          'tr_history': '[{"t":1700000000000,"wpm":42,"acc":97}]',
          'tr_course_ru': '{"stars":{"1":3}}',
        }, exportId: 'widget-fixture'),
      );
      final appearance = AppearanceController(
        res.registry,
        AppearanceMemory(),
        existingInstall: true,
      );
      final key = GlobalKey<TypeFreeAppState>();
      await tester.binding.setSurfaceSize(const Size(1280, 720));
      await tester.pumpWidget(
        TypeFreeApp(
          initialSection: AppSection.practice,
          key: key,
          resources: res,
          repository: repo,
          appearance: appearance,
        ),
      );
      await tester.pump();
      expect(key.currentState!.profile, 'f');
      expect(key.currentState!.index, 1);
      expect(key.currentState!.language, 'ru');
      await tester.tap(find.byIcon(Icons.insights_outlined));
      await tester.pump();
      expect(find.text('Тренировка из прежней версии'), findsOneWidget);
      expect(find.textContaining('Звёзды курса: 3'), findsOneWidget);
      expect(find.textContaining('42 WPM'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      appearance.dispose();
      await tester.binding.setSurfaceSize(null);
    },
  );
  test(
    'paste is not a physical trainer completion shortcut; IME stays supported',
    () {
      final f = PracticeCommitFormatter();
      const old = TextEditingValue(text: '');
      expect(
        f.formatEditUpdate(
          old,
          const TextEditingValue(text: 'full pasted sentence'),
        ),
        old,
      );
      const composing = TextEditingValue(
        text: 'é',
        composing: TextRange(start: 0, end: 1),
      );
      expect(f.formatEditUpdate(old, composing), composing);
    },
  );
}
