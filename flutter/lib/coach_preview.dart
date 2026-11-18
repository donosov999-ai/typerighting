/// Teacher cabinet stand: the six cabinet screens in TypeFree's frame and
/// theme, on a stand-in server (made-up names, no network, no account).
/// For screenshots and design review only — the app entry point is main.dart.
///
///   flutter build ios --simulator --debug -t lib/coach_preview.dart
///   xcrun simctl openurl DEVICE 'pro.typefree.app://preview?screen=2&lang=ru'
///
/// screen: 1 sign-in · 2 teacher cabinet with students · 3 a student's
/// trainings · 4 invite with its link · 5 consent · 6 my teachers.
library;

import 'dart:async';

import 'package:app_links/app_links.dart';
import 'package:ecosystem_coach/ecosystem_coach.dart';
import 'package:flutter/material.dart';

import 'data/coach_bridge.dart';
import 'data/coach_steps.dart';
import 'data/coach_strings.dart';
import 'features/today_page.dart' show shellText;
import 'data/coach_projection.dart';
import 'design_system/templates.dart';
import 'main.dart' show Resources, PreferenceStore;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final resources = await Resources.load();
  final appearance = AppearanceController(
    resources.registry,
    PreferenceStore(),
    existingInstall: true,
    legacyDark: true,
  );
  runApp(
    _Stand(
      appearance: appearance,
      content: resources.content,
      course: resources.course,
    ),
  );
}

class _Stand extends StatefulWidget {
  const _Stand({
    required this.appearance,
    required this.content,
    required this.course,
  });
  final AppearanceController appearance;
  final Map<String, dynamic> content, course;
  @override
  State<_Stand> createState() => _StandState();
}

class _StandState extends State<_Stand> {
  final _nav = GlobalKey<NavigatorState>();
  StreamSubscription<Uri>? _sub;
  int _screen = const int.fromEnvironment('COACH_SCREEN', defaultValue: 2);
  String _lang = const String.fromEnvironment('COACH_LANG', defaultValue: 'ru');

  @override
  void initState() {
    super.initState();
    _sub = AppLinks().uriLinkStream.listen((u) {
      if (u.host != 'preview') return;
      setState(() {
        _screen = int.tryParse(u.queryParameters['screen'] ?? '') ?? _screen;
        _lang = u.queryParameters['lang'] ?? _lang;
        _invited = false;
      });
      _nav.currentState?.pushAndRemoveUntil(
        PageRouteBuilder<void>(pageBuilder: (_, _, _) => _page()),
        (_) => false,
      );
    }, onError: (Object _) {});
  }

  @override
  void dispose() {
    unawaited(_sub?.cancel());
    super.dispose();
  }

  Widget _page() {
    final strings = typefreeCoachStrings(_lang);
    final frame = typeFreeCoachFrame(_lang);
    final client = CoachClient(_StandServer(), appId: 'typerighting');
    final signedIn = _StandAuth(signedIn: true);
    String title(CoachEventView e) =>
        coachEventTitle(e, language: _lang, content: widget.content);
    final catalog = typefreeStepCatalog(
      language: _lang,
      content: widget.content,
      course: widget.course,
      tr: (k) {
        if (k == 'mode.practice') return shellText(_lang, 'practice');
        final v = (widget.content['dict'] as Map?)?[k];
        return v is Map ? '${v[_lang] ?? v['en']}' : k;
      },
    );
    final v2 = typefreeCoachV2Strings(_lang);
    return switch (_screen) {
      // 9: the teacher's own-text editor · 10: student card with own text.
      9 => _OwnTextStand(
        frame: frame,
        lang: _lang,
        coach: TypeFreeCoach(client, isKids: () => false),
      ),
      10 => frame(
        context,
        _lang == 'ru' ? 'Сегодня' : 'Today',
        CoachSkinScope(
          skin: typefreeCoachSkin,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              StudentAssignmentsPanel(
                client: CoachClient(
                  _StandServer(ownText: true),
                  appId: 'typerighting',
                ),
                catalog: catalog,
                auth: signedIn,
                strings: v2,
              ),
            ],
          ),
        ),
        const [],
      ),
      // 7: cabinet v2 home (groups, assignments) · 8: student's home card.
      7 => TeacherCabinetV2(
        client: client,
        catalog: catalog,
        auth: signedIn,
        strings: strings,
        v2: v2,
        frame: frame,
        lang: _lang,
      ),
      8 => frame(
        context,
        _lang == 'ru' ? 'Сегодня' : 'Today',
        CoachSkinScope(
          skin: typefreeCoachSkin,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              StudentAssignmentsPanel(
                client: client,
                catalog: catalog,
                auth: signedIn,
                strings: v2,
              ),
            ],
          ),
        ),
        const [],
      ),
      1 => TeacherCabinetScreen(
        client: CoachClient(
          _StandServer(signedIn: false),
          appId: 'typerighting',
        ),
        auth: _StandAuth(signedIn: false),
        strings: strings,
        frame: frame,
      ),
      3 => frame(
        context,
        v2.lesson,
        CoachSkinScope(
          skin: typefreeCoachSkin,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              StudentAssignmentDetailsPanel(
                client: client,
                catalog: catalog,
                auth: signedIn,
                strings: v2,
              ),
            ],
          ),
        ),
        const [],
      ),
      12 => FutureBuilder<CoachStudentReport>(
        future: client.studentReport('anna', catalog),
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          return StudentReportScreen(
            report: snapshot.data!,
            strings: v2,
            frame: frame,
            onComment: (_, _) async {},
          );
        },
      ),
      13 => FutureBuilder<CoachAssignmentReport>(
        future: client.assignmentReport('a1', catalog),
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final report = snapshot.data!;
          return AssignmentReportScreen(
            assignment: report.assignment,
            rows: report.rows,
            strings: v2,
            frame: frame,
            onStudent: (_) {},
            onEdit: () {},
          );
        },
      ),
      14 => LessonEditorScreen(
        catalog: catalog.kinds,
        lesson: CoachLesson(
          title: 'Русские слова',
          goal: '30 WPM · 90% точности',
          steps: [
            catalog.step({
              'ref': 'course-3',
              'amount': 1,
              'unit': 'times',
            }, 'typerighting'),
            catalog.step({
              'ref': 'practice',
              'amount': 5,
              'unit': 'minutes',
            }, 'typerighting'),
          ],
        ),
        strings: v2,
        frame: frame,
        appNames: strings.appNames,
        onSave: (_) async {},
        onAssign: (_) async {},
      ),
      16 => TeacherCabinetScreen(
        client: CoachClient(
          _StandServer(noProfile: true),
          appId: 'typerighting',
        ),
        auth: signedIn,
        strings: strings,
        frame: frame,
      ),
      15 => AssignLessonScreen(
        lesson: CoachLesson(
          title: 'Русские слова',
          goal: '30 WPM · 90% точности',
          steps: [
            catalog.step({
              'ref': 'course-3',
              'amount': 1,
              'unit': 'times',
            }, 'typerighting'),
            catalog.step({
              'ref': 'practice',
              'amount': 5,
              'unit': 'minutes',
            }, 'typerighting'),
          ],
        ),
        targets: {'group:g1': '7Б', 'student:anna': 'Аня Петрова'},
        strings: v2,
        frame: frame,
        onAssign: (_, _, _) async {},
      ),
      4 => TeacherCabinetScreen(
        client: client,
        auth: signedIn,
        strings: strings,
        eventTitle: title,
        metricsLine: typefreeMetricsLine(_lang),
        // Press «Invite» once the screen is up, as a teacher would.
        frame: (context, title, body, actions) {
          final invite = actions.where(
            (a) => a.key == const Key('coach-invite'),
          );
          if (invite.isNotEmpty && !_invited) {
            _invited = true;
            WidgetsBinding.instance.addPostFrameCallback(
              (_) => invite.first.onPressed(),
            );
          }
          return frame(context, title, body, actions);
        },
      ),
      5 => AcceptInviteScreen(
        client: client,
        code: 'c0ffee' * 8,
        studentName: _lang == 'ru' ? 'Аня Петрова' : 'Anna Peters',
        auth: signedIn,
        strings: strings,
        frame: frame,
      ),
      11 => AcceptInviteScreen(
        client: CoachClient(_StandServer(expired: true), appId: 'typerighting'),
        code: 'c0ffee' * 8,
        studentName: _lang == 'ru' ? 'Аня Петрова' : 'Anna Peters',
        auth: signedIn,
        strings: strings,
        frame: frame,
      ),
      6 => MyCoachesScreen(
        client: client,
        auth: signedIn,
        strings: strings,
        frame: frame,
      ),
      _ => TeacherCabinetScreen(
        client: client,
        auth: signedIn,
        strings: strings,
        frame: frame,
        eventTitle: title,
        metricsLine: typefreeMetricsLine(_lang),
      ),
    };
  }

  bool _invited = false;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.appearance,
    builder: (c, _) => MaterialApp(
      navigatorKey: _nav,
      debugShowCheckedModeBanner: false,
      theme: widget.appearance.theme(Brightness.light),
      home: Builder(builder: (_) => _page()),
    ),
  );
}

class _StandAuth extends ChangeNotifier implements CoachAuth {
  _StandAuth({required this.signedIn});
  @override
  final bool signedIn;
  @override
  String? get email => signedIn ? 'teacher@example.com' : null;
  @override
  bool get googleAvailable => true;
  @override
  Future<void> signInWithGoogle() async {}
  @override
  bool get appleAvailable => true;
  @override
  Future<void> signInWithApple() async {}
  @override
  Future<void> sendEmailLink(String email) async {}
  @override
  Future<void> signOut() async {}
}

/// Answers like `ecosystem_coach_v2` would, from made-up data.
class _StandServer implements CoachTransport {
  _StandServer({
    this.signedIn = true,
    this.ownText = false,
    this.expired = false,
    this.noProfile = false,
  });

  /// Student card with the teacher's own-text step (coach/3.2).
  final bool ownText;

  /// Expired invite: preview fails with invite_expired (I4).
  final bool expired;

  /// Signed out: the real transport refuses every call before the network.
  final bool signedIn;
  final bool noProfile;
  static final _now = DateTime.now().toUtc();
  static String _ago(int minutes) =>
      _now.subtract(Duration(minutes: minutes)).toIso8601String();

  static final board = <String, Object?>{
    'profile': {'name': 'Marina Sokolova'},
    'students': [
      {
        'connection_id': 's1',
        'student_name': 'Anna Peters',
        'since': _ago(60 * 24 * 9),
        'apps': [
          {
            'app_id': 'typerighting',
            'scopes': ['completion', 'metrics', 'errors', 'history'],
            'granted_at': _ago(60 * 24 * 9),
            'events': 14,
            'last_at': _ago(35),
          },
          {
            'app_id': 'psygames',
            'scopes': ['completion', 'metrics'],
            'granted_at': _ago(60 * 24 * 5),
            'events': 6,
            'last_at': _ago(60 * 26),
          },
        ],
      },
      {
        'connection_id': 's2',
        'student_name': 'Leo Martin',
        'since': _ago(60 * 24 * 3),
        'apps': [
          {
            'app_id': 'typerighting',
            'scopes': ['completion', 'metrics', 'history'],
            'granted_at': _ago(60 * 24 * 3),
            'events': 5,
            'last_at': _ago(60 * 4),
          },
        ],
      },
      {
        'connection_id': 's3',
        'student_name': 'Sofia Lee',
        'since': _ago(60 * 24),
        'apps': [
          {
            'app_id': 'typerighting',
            'scopes': ['completion'],
            'granted_at': _ago(60 * 24),
            'events': 1,
            'last_at': _ago(60 * 20),
          },
        ],
      },
    ],
    'coaches': [
      {
        'connection_id': 'c1',
        'coach_name': 'Marina Sokolova',
        'since': _ago(60 * 24 * 9),
        'apps': [
          {
            'app_id': 'typerighting',
            'scopes': ['completion', 'metrics', 'history'],
            'granted_at': _ago(60 * 24 * 9),
          },
        ],
      },
      {
        'connection_id': 'c2',
        'coach_name': 'Daniel Brooks',
        'since': _ago(60 * 24 * 2),
        'apps': [
          {
            'app_id': 'typerighting',
            'scopes': ['completion'],
            'granted_at': _ago(60 * 24 * 2),
          },
          {
            'app_id': 'psygames',
            'scopes': ['completion', 'metrics', 'errors'],
            'granted_at': _ago(60 * 24 * 2),
          },
        ],
      },
    ],
  };

  /// A TypeFree history row as the server stores it: through the real
  /// projection (all scopes granted), exactly what the app would send.
  static Map<String, Object?> _event(Map<String, dynamic> row, int ago) {
    final json = coachProjection(
      {
        ...row,
        't': _now.subtract(Duration(minutes: ago)).millisecondsSinceEpoch,
      },
      scopes: const {'completion', 'metrics', 'errors', 'history'},
      consentSince: 0,
    )!;
    return {...json, 'id': json['event_id'], 'app_id': 'typerighting'};
  }

  @override
  Future<Object?> call(String action, Map<String, Object?> payload) async {
    if (!signedIn) throw const CoachException('coach_sign_in_required');
    switch (action) {
      case 'groups_list':
        return {
          'groups': [
            {
              'id': 'g1',
              'name': '7Б',
              'students': 24,
              'active_assignments': 2,
              'idle': 3,
            },
            {
              'id': 'g2',
              'name': 'Evening group',
              'students': 9,
              'active_assignments': 1,
              'idle': 0,
            },
          ],
        };
      case 'group_members':
        return {
          'group': {'name': '7Б'},
          'students': [
            {
              'connection_id': 'anna',
              'name': 'Аня Петрова',
              'last_at': _ago(60),
              'week_trainings': 8,
              'apps': ['typerighting'],
            },
            {
              'connection_id': 'leo',
              'name': 'Лев Мартин',
              'last_at': _ago(60 * 30),
              'week_trainings': 3,
              'apps': ['typerighting'],
            },
          ],
        };
      case 'assignments_list':
        return {
          'assignments': [
            {
              'id': 'a1',
              'program_id': 'p1',
              'title': 'Home row warm-up',
              'target': '7Б',
              'due_at': _ago(-60 * 24 * 2),
              'recurrence': 'weekdays',
              'steps': [
                {'ref': 'course-3', 'amount': 1, 'unit': 'times'},
                {'ref': 'practice', 'amount': 10, 'unit': 'minutes'},
              ],
              'counts': {
                'done': 14,
                'inProgress': 6,
                'notStarted': 3,
                'overdue': 1,
              },
            },
            {
              'id': 'a2',
              'program_id': 'p2',
              'title': 'Typing test 5 min',
              'target': 'Evening group',
              'due_at': _ago(-60 * 24 * 5),
              'recurrence': 'none',
              'steps': [
                {'ref': 'exam', 'amount': 5, 'unit': 'minutes'},
              ],
              'counts': {'done': 4, 'inProgress': 2, 'notStarted': 3},
            },
          ],
        };
      case 'student_report':
        return {
          'name': 'Аня Петрова',
          'weeks': [2, 4, 6, 8],
          'modes': [
            {'mode': 'course', 'count': 12, 'week': 5, 'prev_week': 3},
            {'mode': 'practice', 'count': 8, 'week': 4, 'prev_week': 4},
            {'mode': 'compete', 'count': 4, 'week': 2, 'prev_week': 1},
          ],
          'mistakes': [
            {'mode': 'practice', 'key': 'с', 'count': 7},
            {'mode': 'practice', 'key': 'т', 'count': 5},
          ],
        };
      case 'comment_list':
        return {
          'comments': [
            {
              'author': 'Marina Sokolova',
              'text': 'Отличный результат! Точность выросла. Продолжай в том же духе!',
              'at': _ago(90),
            },
          ],
        };
      case 'assignment_report':
        return {
          'title': 'Home row warm-up',
          'target': '7Б',
          'due_at': _ago(-60 * 24 * 2),
          'recurrence': 'weekdays',
          'steps': [
            {'ref': 'course-3', 'amount': 1, 'unit': 'times'},
            {'ref': 'practice', 'amount': 10, 'unit': 'minutes'},
          ],
          'rows': [
            {
              'student': 'Аня Петрова',
              'connection_id': 'anna',
              'status': 'done',
              'done': [1, 10],
              'last_at': _ago(60),
            },
            {
              'student': 'Лев Мартин',
              'connection_id': 'leo',
              'status': 'inProgress',
              'done': [1, 4],
              'last_at': _ago(60 * 30),
            },
          ],
        };
      case 'student_assignments' when ownText:
        return {
          'assignments': [
            {
              'id': 't2',
              'title': 'Диктант: осень',
              'coach_name': 'Marina Sokolova',
              'due_at': _ago(-60 * 24),
              'steps': [
                {
                  'ref': 'custom',
                  'amount': 1,
                  'unit': 'times',
                  'data': {
                    'text': 'Осень наступила, высохли цветы…',
                    'language': 'ru',
                  },
                },
                {'ref': 'practice', 'amount': 5, 'unit': 'minutes'},
              ],
              'done': [0, 2],
            },
          ],
        };
      case 'student_assignments':
        return {
          'assignments': [
            {
              'id': 't1',
              'title': 'Home row warm-up',
              'goal': '30 WPM · 90% точности',
              'coach_name': 'Marina Sokolova',
              'comment': 'Отличный темп. Сегодня рекомендую обратить внимание на сочетания ст и пр.',
              'due_at': _ago(-60 * 24),
              'steps': [
                {'ref': 'course-3', 'amount': 1, 'unit': 'times'},
                {'ref': 'practice', 'amount': 10, 'unit': 'minutes'},
                {'ref': 'weak', 'amount': 2, 'unit': 'times'},
              ],
              'done': [1, 4, 0],
            },
          ],
        };
      case 'lessons_list':
      case 'templates_list':
        return {'lessons': []};
      case 'dashboard':
        return noProfile ? {...board, 'profile': <String, Object?>{}} : board;
      case 'student_events':
        if (payload['app_id'] == 'psygames') {
          return {
            'events': [
              {
                'id': 'p1',
                'app_id': 'psygames',
                'kind': 'game',
                'mode': 'schulte',
                'exercise_ref': 'schulte:5x5',
                'occurred_at': _ago(60 * 26),
                'metrics': {'score': 120, 'time_seconds': 41},
              },
            ],
          };
        }
        return {
          'events': [
            _event({
              'id': 'e1',
              'mode': 'course',
              'exercise': 'course-12',
              'language': 'ru',
              'wpm': 52,
              'accuracy': 97,
              'errors': 3,
              'elapsedMs': 41000,
              'typed': 160,
              'stars': 3,
              'errKeys': {'k': 2, 'semicolon': 1},
            }, 35),
            _event({
              'id': 'e2',
              'mode': 'practice',
              'exercise': 'classic-ru-1',
              'language': 'ru',
              'wpm': 48,
              'accuracy': 95,
              'errors': 5,
              'elapsedMs': 64000,
              'typed': 300,
              'errKeys': {'j': 3, 'f': 2},
            }, 60 * 3),
            _event({
              'id': 'e3',
              'mode': 'compete',
              'exercise': 'alpha_fwd',
              'language': 'ru',
              'wpm': 61,
              'accuracy': 98,
              'errors': 1,
              'elapsedMs': 9500,
              'typed': 33,
              'medal': 'silver',
              'errKeys': {'q': 1},
            }, 60 * 27),
            _event({
              'id': 'e4',
              'mode': 'exam',
              'exercise': 'exam',
              'language': 'ru',
              'wpm': 45,
              'accuracy': 96,
              'errors': 9,
              'elapsedMs': 300000,
              'typed': 1100,
              'target': 40,
              'durationMinutes': 5,
              'errKeys': {'b': 4, 'n': 5},
            }, 60 * 50),
          ],
        };
      case 'invite_create':
        return {
          'code': '7f3a9c2e5b81d4f06a2e9c7b3d51f8a40c6e2b9d7a15f3c8',
          'expires_at': _now.add(const Duration(days: 7)).toIso8601String(),
        };
      case 'invite_preview':
        if (expired) throw const CoachException('invite_expired');
        return {
          'coach_name': 'Marina Sokolova',
          'expires_at': _now.add(const Duration(days: 6)).toIso8601String(),
        };
      default:
        return {'stored': false};
    }
  }
}

/// Opens the teacher's own-text editor over a lesson page, as after
/// «Add step → Your text».
class _OwnTextStand extends StatefulWidget {
  const _OwnTextStand({
    required this.frame,
    required this.lang,
    required this.coach,
  });
  final CoachFrame frame;
  final String lang;
  final TypeFreeCoach coach;
  @override
  State<_OwnTextStand> createState() => _OwnTextStandState();
}

class _OwnTextStandState extends State<_OwnTextStand> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      widget.coach.editOwnText(
        context,
        widget.lang,
        const CoachLessonStep(
          kind: CoachStepKind(
            appId: 'typerighting',
            ref: 'custom',
            title: 'Свой текст',
            editableData: true,
          ),
          data: {
            'text':
                'Осень наступила, высохли цветы, и глядят уныло голые кусты.',
          },
        ),
      );
    });
  }

  @override
  Widget build(BuildContext context) => widget.frame(
    context,
    widget.lang == 'ru' ? 'Новый урок' : 'New lesson',
    const SizedBox.shrink(),
    const [],
  );
}
