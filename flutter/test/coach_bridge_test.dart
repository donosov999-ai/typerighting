import 'dart:convert';

import 'package:ecosystem_coach/ecosystem_coach.dart' hide coachScopes;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:typefree_flutter_foundation/data/coach_bridge.dart';
import 'package:typefree_flutter_foundation/data/coach_projection.dart';
import 'package:typefree_flutter_foundation/data/coach_strings.dart';
import 'package:typefree_flutter_foundation/data/local_repository.dart';
import 'package:typefree_flutter_foundation/design_system/templates.dart';
import 'package:typefree_flutter_foundation/features/account_pages.dart';

import 'storage_transfer_test.dart' show MemoryStore;

/// Teacher cabinet bridge (coach/2, task 71f5fd3f): what leaves the device is
/// limited by the student's consent read from the server; kids never send;
/// links route to sign-in or the invitation screen.
class FakeTransport implements CoachTransport {
  FakeTransport(this.answers);
  final Map<String, Object? Function(Map<String, Object?>)> answers;
  final calls = <(String, Map<String, Object?>)>[];
  @override
  Future<Object?> call(String action, Map<String, Object?> payload) async {
    calls.add((action, payload));
    final a = answers[action];
    if (a == null) throw const CoachException('coach_unavailable');
    return a(payload);
  }
}

class FakeAuth extends ChangeNotifier implements CoachAuth {
  @override
  bool signedIn = true;
  @override
  bool get googleAvailable => false;
  @override
  String? get email => 'a@b.c';
  @override
  Future<void> signInWithGoogle() async {}
  @override
  bool get appleAvailable => true;
  @override
  Future<void> signInWithApple() async {}
  @override
  Future<void> sendEmailLink(String email) async {}
  @override
  Future<void> signOut() async => signedIn = false;
}

const since = '2027-01-15T08:00:00.000Z';
final sinceMs = DateTime.parse(since).millisecondsSinceEpoch;

Map<String, Object?> dashboard(List<Map<String, Object?>> apps) => {
  'profile': null,
  'students': const [],
  'coaches': [
    {'connection_id': 'c1', 'coach_name': 'T', 'apps': apps},
  ],
};

Map<String, dynamic> row({int dt = 1000, String mode = 'practice'}) => {
  'id': 'r-$dt',
  'exercise': 'home_row',
  'title': 'secret title',
  'language': 'en',
  'mode': mode,
  't': sinceMs + dt,
  'wpm': 40,
  'accuracy': 96,
  'errKeys': {'j': 2},
};

void main() {
  test('consent: union of scopes from the earliest TypeFree grant only', () {
    final d = CoachDashboard.fromJson({
      'coaches': [
        {
          'connection_id': 'a',
          'apps': [
            {
              'app_id': 'typerighting',
              'scopes': ['completion', 'metrics'],
              'granted_at': '2027-02-01T00:00:00Z',
            },
            {
              'app_id': 'psygames',
              'scopes': ['completion', 'errors', 'history'],
              'granted_at': '2026-01-01T00:00:00Z',
            },
          ],
        },
        {
          'connection_id': 'b',
          'apps': [
            {
              'app_id': 'typerighting',
              'scopes': ['completion', 'history', 'bogus'],
              'granted_at': since,
            },
          ],
        },
      ],
    });
    final c = typefreeConsent(d)!;
    expect(c.scopes, {'completion', 'metrics', 'history'});
    expect(c.since, sinceMs);
    expect(typefreeConsent(CoachDashboard.fromJson(dashboard([]))), isNull);
  });

  test('projection → package event keeps the exact JSON', () {
    final p = coachProjection(
      row(),
      scopes: coachScopes,
      consentSince: sinceMs,
      assignmentId: 'a-1',
      step: 3,
    )!;
    expect(coachEventOf(p).toJson(), p);
  });

  group('submit', () {
    late FakeTransport t;
    late List<Map<String, Object?>> apps;
    var kids = false;
    TypeFreeCoach coach() => TypeFreeCoach(
      CoachClient(t, appId: coachAppId),
      auth: FakeAuth(),
      isKids: () => kids,
    );
    setUp(() {
      kids = false;
      apps = [
        {
          'app_id': 'typerighting',
          'scopes': ['completion', 'history', 'errors'],
          'granted_at': since,
        },
      ];
      t = FakeTransport({
        'dashboard': (_) => dashboard(apps),
        'result_submit': (_) => {'stored': true},
      });
    });
    List<Map<String, Object?>> sent() => [
      for (final (a, p) in t.calls)
        if (a == 'result_submit') p,
    ];

    test(
      'within consent: scoped fields only, app_id beside the event',
      () async {
        await coach().submitSession(row());
        final p = sent().single;
        expect(p['app_id'], 'typerighting');
        final e = p['event'] as Map;
        expect(e['errors'], {'j': 2});
        expect((e['metrics'] as Map).containsKey('wpm'), isFalse);
        expect('$e'.contains('secret'), isFalse);
      },
    );

    test(
      'no TypeFree consent, before consent, or kids → nothing sent',
      () async {
        await coach().submitSession(row(dt: -1));
        kids = true;
        await coach().submitSession(row());
        kids = false;
        apps = [];
        await coach().submitSession(row());
        expect(sent(), isEmpty);
      },
    );

    test('server down → swallowed, nothing thrown', () async {
      t = FakeTransport({'dashboard': (_) => dashboard(apps)});
      await coach().submitSession(row());
      expect(t.calls.map((c) => c.$1), ['dashboard', 'result_submit']);
    });
  });

  test('repository reports each new history row once, after saving', () async {
    final repo = LocalRepository(MemoryStore());
    await repo.load();
    final seen = <String>[];
    repo.onNewSession = (r) {
      seen.add(r['id'] as String);
      throw StateError('observer failure must not break the save');
    };
    await repo.appendSession(row());
    await repo.appendSession(row()); // same id — not inserted
    await repo.transaction((d) => (d['prefs'] as Map)['x'] = 1);
    await repo.transaction((d) => (d['sessions'] as List).add(row(dt: 2)));
    expect(seen, ['r-1000', 'r-2']);
    expect((repo.data['sessions'] as List).length, 2);
  });

  testWidgets('links: invitation opens the accept screen; kids and foreign '
      'links are ignored', (tester) async {
    final t = FakeTransport({
      'invite_preview': (_) => {'coach_name': 'T', 'app_id': 'typerighting'},
      'dashboard': (_) => dashboard([]),
    });
    var kids = false;
    final coach = TypeFreeCoach(
      CoachClient(t, appId: coachAppId),
      auth: FakeAuth(),
      isKids: () => kids,
    );
    final nav = GlobalKey<NavigatorState>();
    await tester.pumpWidget(
      MaterialApp(navigatorKey: nav, home: const SizedBox()),
    );
    final code = 'a' * 48;
    final invite = Uri.parse('pro.typefree.app://coach/invite?code=$code');
    expect(
      await coach.handleLink(
        () => nav.currentState,
        Uri.parse('pro.typefree.app://coach/join/$code'),
        'en',
      ),
      isFalse,
    );
    expect(
      await coach.handleLink(
        () => nav.currentState,
        Uri.parse('com.psygames.app://coach/invite?code=$code'),
        'en',
      ),
      isFalse,
    );
    kids = true;
    expect(
      await coach.handleLink(() => nav.currentState, invite, 'en'),
      isFalse,
    );
    kids = false;
    expect(
      await coach.handleLink(() => nav.currentState, invite, 'ru'),
      isTrue,
    );
    await tester.pumpAndSettle();
    expect(find.byType(AcceptInviteScreen), findsOneWidget);
    expect(t.calls.first.$1, 'invite_preview');
  });

  testWidgets('Data and permissions: cabinet lines replace the off switch; '
      'kids see why they cannot open it', (tester) async {
    final repo = LocalRepository(MemoryStore());
    await repo.load();
    final t = FakeTransport({'dashboard': (_) => dashboard([])});
    final coach = TypeFreeCoach(
      CoachClient(t, appId: coachAppId),
      auth: FakeAuth(),
      isKids: () => false,
    );
    Future<void> show({required bool kids}) => tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(
          extensions: [
            TypeFreeTokens({for (final r in templateRoles) r: Colors.grey}),
          ],
        ),
        home: Scaffold(
          body: SingleChildScrollView(
            child: DataPage(
              language: 'ru',
              repository: repo,
              coach: coach,
              kids: kids,
            ),
          ),
        ),
      ),
    );
    await show(kids: false);
    expect(find.text('Доступ для тренера'), findsNothing);
    expect(find.text('Кабинет преподавателя'), findsOneWidget);
    expect(find.text('Мои преподаватели'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('coach-mine')));
    await tester.pumpAndSettle();
    expect(find.byType(MyCoachesScreen), findsOneWidget);
    await tester.tap(find.byIcon(Icons.arrow_back));
    await tester.pumpAndSettle();
    await show(kids: true);
    await tester.pumpAndSettle();
    expect(
      find.text('В детском профиле — только через взрослый профиль'),
      findsNWidgets(2),
    );
  });

  test('teacher sees TypeFree trainings in words, not codes', () {
    final content = {
      'dict': {
        'course.title': {'ru': 'Курс печати', 'en': 'Typing course'},
        'course.lesson': {'ru': 'Урок', 'en': 'Lesson'},
        'compete.title': {'ru': 'Тест-соревнование'},
        'comp.alpha_fwd': {'ru': 'Алфавит А→Я'},
        'ex.title': {'ru': 'Тест печати'},
      },
    };
    CoachEventView view(String mode, String ref, Map<String, Object?> m) =>
        CoachEventView(
          id: 'x',
          appId: 'typerighting',
          kind: 'typing',
          mode: mode,
          exerciseRef: ref,
          metrics: m,
          errors: const {'k': 2, ';': 1},
        );
    expect(
      coachEventTitle(
        view('course', 'course-12', const {}),
        language: 'ru',
        content: content,
      ),
      'Курс печати · Урок 12',
    );
    expect(
      coachEventTitle(
        view('exam', 'exam', const {'duration_min': 5}),
        language: 'ru',
        content: content,
      ),
      'Тест печати · 5 мин',
    );
    final line = typefreeMetricsLine('ru')(
      view('compete', 'alpha_fwd', const {
        'language': 'ru',
        'wpm': 61,
        'accuracy': 98,
        'elapsed_ms': 41000,
        'typed': 160,
        'stars': 3,
        'medal': 'silver',
        'target_wpm': 40,
        'completed_span': 5,
      }),
      CoachStrings.ru,
    );
    for (final want in [
      'Время 0:41',
      'WPM 61',
      '98 %',
      'Знаков 160',
      'Звёзды 3',
      'Цель 40 WPM',
      'Объём памяти 5',
      'Ошибки 3 (k×2, ;×1)',
    ]) {
      expect(line, contains(want));
    }
    expect(line, isNot(contains('Typed')));
    expect(line, isNot(contains('silver')));
    expect(line, isNot(contains('Language')));
  });

  testWidgets('delete account: only when signed in, asked before acting', (
    tester,
  ) async {
    final repo = LocalRepository(MemoryStore());
    await repo.load();
    final auth = FakeAuth();
    final coach = TypeFreeCoach(
      CoachClient(FakeTransport({}), appId: coachAppId),
      auth: auth,
      isKids: () => false,
    );
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(
          extensions: [
            TypeFreeTokens({for (final r in templateRoles) r: Colors.grey}),
          ],
        ),
        home: Scaffold(
          body: SingleChildScrollView(
            child: DataPage(language: 'en', repository: repo, coach: coach),
          ),
        ),
      ),
    );
    final button = find.byKey(const ValueKey('coach-delete'));
    await tester.ensureVisible(button);
    await tester.tap(button);
    await tester.pumpAndSettle();
    expect(find.textContaining('cannot be undone'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(auth.signedIn, isTrue);
    auth.signedIn = false;
    auth.notifyListeners();
    await tester.pump();
    expect(button, findsNothing);
    expect(find.textContaining('not signed in'), findsOneWidget);
  });

  test('cabinet captions in all 7 TypeFree languages (task 0507d901)', () {
    final seen = <String>{};
    for (final l in ['ru', 'en', 'es', 'de', 'fr', 'it', 'pt']) {
      final s = typefreeCoachStrings(l);
      for (final t in [
        s.teacherTitle,
        s.consentText,
        s.signInGoogle,
        s.signInApple,
        s.eventsCount,
        s.metricTime,
      ]) {
        expect(t.trim(), isNotEmpty, reason: l);
      }
      expect(s.eventsCount, contains('{n}'), reason: l);
      expect(s.lastAt, contains('{date}'), reason: l);
      seen.add(s.consentText);
    }
    expect(seen.length, 7, reason: 'each language has its own consent text');
    expect(
      typefreeCoachStrings('xx').teacherTitle,
      CoachStrings.en.teacherTitle,
    );
  });

  test('offline outbox: queued, sent when back, dropped on refusal, '
      'purged on revoke', () async {
    var online = false, refuse = false;
    var apps = <Map<String, Object?>>[
      {
        'app_id': 'typerighting',
        'scopes': ['completion', 'history'],
        'granted_at': since,
      },
    ];
    final sent = <String>[];
    final t = FakeTransport({
      'dashboard': (_) => dashboard(apps),
      'result_submit': (p) {
        if (!online) throw StateError('offline');
        if (refuse) throw const CoachException('coach_bad_request');
        sent.add(((p['event'] as Map)['event_id']) as String);
        return {'stored': true};
      },
    });
    var store = <Map<String, Object?>>[];
    final coach = TypeFreeCoach(
      CoachClient(t, appId: coachAppId),
      auth: FakeAuth(),
      isKids: () => false,
      outbox: CoachOutbox(read: () => store, write: (q) async => store = q),
    );
    await coach.refreshConsent();
    await coach.submitSession(row(dt: 1));
    await coach.submitSession(row(dt: 2));
    await coach.submitSession(row(dt: 2)); // same id — queued once
    expect(store.map((e) => e['event_id']), ['r-1', 'r-2']);
    expect(sent, isEmpty);

    online = true;
    await coach.refreshConsent(); // back online: the queue goes first
    expect(sent, ['r-1', 'r-2']);
    expect(store, isEmpty);

    online = false;
    await coach.submitSession(row(dt: 3));
    online = true;
    refuse = true;
    await coach.flushOutbox(); // the server will never take it — dropped
    expect(store, isEmpty);

    refuse = false;
    online = false;
    await coach.submitSession(row(dt: 4));
    expect(store, hasLength(1));
    online = true;
    apps = [];
    await coach.refreshConsent(); // consent revoked: nothing is sent later
    expect(store, isEmpty);
    expect(sent, ['r-1', 'r-2']);
  });

  test('own texts (canon 12.11): TypeFree wording, not games, not the '
      'package or PsyGames defaults', () {
    for (final l in ['ru', 'en', 'es', 'de', 'fr', 'it', 'pt']) {
      final v2 = typefreeCoachV2Strings(l);
      final base = CoachV2Strings.forLocale(l);
      expect(v2.roleHint, isNot(base.roleHint), reason: l);
      expect(v2.fromTeacher, isNot(base.fromTeacher), reason: l);
      expect(v2.mistakes, isNot(base.mistakes), reason: l);
      expect(
        RegExp(
          r'игр|game|juego|Spiel|jeu|gioc|jogo',
          caseSensitive: false,
        ).hasMatch(v2.roleHint),
        isFalse,
        reason: l,
      );
      expect(typefreeCoachStrings(l).scopeMetrics, isNot(contains('Очки')));
    }
    expect(
      typefreeCoachV2Strings('xx').roleHint,
      typefreeCoachV2Strings('en').roleHint,
    );
  });

  testWidgets('Account page: Google / Apple / e-mail before sign-in; '
      'e-mail, cabinet and sign-out after', (tester) async {
    final auth = FakeAuth()..signedIn = false;
    final coach = TypeFreeCoach(
      CoachClient(FakeTransport({}), appId: coachAppId),
      auth: auth,
      isKids: () => false,
    );
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(
          extensions: [
            TypeFreeTokens({for (final r in templateRoles) r: Colors.grey}),
          ],
        ),
        home: Scaffold(
          body: SingleChildScrollView(
            child: AccountPage(language: 'en', coach: coach),
          ),
        ),
      ),
    );
    expect(find.byKey(const ValueKey('account-sign-in')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('account-sign-in')));
    await tester.pumpAndSettle();
    expect(find.text('Sign in with Apple'), findsOneWidget);
    expect(find.text('Send sign-in link'), findsOneWidget);
    expect(find.textContaining('no account', findRichText: true), findsNothing);
    auth.signedIn = true;
    auth.notifyListeners(); // the sign-in screen closes itself
    await tester.pumpAndSettle();
    expect(find.text('Sign in with Apple'), findsNothing);
    expect(find.text('a@b.c'), findsOneWidget);
    expect(find.byKey(const ValueKey('account-open-cabinet')), findsOneWidget);
    expect(find.byKey(const ValueKey('account-sign-out')), findsOneWidget);
  });

  testWidgets('own-text step: the teacher writes the text, it goes into '
      'step data with the language', (tester) async {
    final coach = TypeFreeCoach(
      CoachClient(FakeTransport({}), appId: coachAppId),
      auth: FakeAuth(),
      isKids: () => false,
    );
    Map<String, Object?>? got;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (c) => TextButton(
            onPressed: () async => got = await coach.editOwnText(
              c,
              'ru',
              const CoachLessonStep(
                kind: CoachStepKind(
                  appId: 'typerighting',
                  ref: 'custom',
                  title: 'Свой текст',
                  editableData: true,
                ),
              ),
            ),
            child: const Text('go'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('go'));
    await tester.pumpAndSettle();
    expect(find.text('Свой текст для набора'), findsOneWidget);
    await tester.enterText(
      find.byKey(const ValueKey('coach-own-text')),
      '  Съешь же ещё этих мягких булок  ',
    );
    await tester.tap(find.byKey(const ValueKey('coach-own-text-save')));
    await tester.pumpAndSettle();
    expect(got, {'text': 'Съешь же ещё этих мягких булок', 'language': 'ru'});
    // 1800 Cyrillic letters still fit the 4 KB step data.
    expect(
      utf8
          .encode(
            jsonEncode({
              'text': 'ж' * TypeFreeCoach.ownTextLimit,
              'language': 'ru',
            }),
          )
          .length,
      lessThan(4096),
    );
  });
}
