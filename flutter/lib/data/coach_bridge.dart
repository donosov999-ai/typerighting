/// Teacher cabinet in TypeFree (contract ecosystem.coach/2, TeamOps epic
/// 892cd2c3, task 71f5fd3f). The look and logic of the cabinet live in the
/// shared package `ecosystem_coach` (pinned copy, packages/PIN.md); this file
/// only gives it TypeFree's data:
///   · a finished training (history row) → [coachProjection] → `result_submit`,
///     only within the scopes and from the moment the student consented —
///     what is not consented never leaves the device; a failure never touches
///     the training;
///   · the package screens from Account → Permissions;
///   · incoming links `pro.typefree.app://auth/callback` (sign-in return) and
///     `pro.typefree.app://coach/invite?code=<48 hex>` (invitation).
/// Built only with `--dart-define=TYPEFREE_COACH=true` (server: personal-nzt,
/// migration ecosystem_coach_v2). Google sign-in on every platform, iPhone
/// included (Denis 11.11: never hide a feature for a store rule; Sign in with
/// Apple is added before the App Store submission, not instead of Google).
/// Kids profile: no cabinet, no invitations, nothing sent (consent only
/// through an adult account, architecture §1.6).
library;

import 'dart:async';

import 'package:ecosystem_account/ecosystem_account.dart';
import 'package:ecosystem_coach/ecosystem_coach.dart' hide coachScopes;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:url_launcher/url_launcher.dart';

import '../features/competition_page.dart' show competitionCopy;
import '../features/today_page.dart' show shellText;
import 'coach_projection.dart';
import 'coach_steps.dart';
import 'coach_strings.dart';
import 'ui_locale_preview.dart';
import '../design_system/templates.dart' show TypeFreeTokens;

const coachScheme = 'pro.typefree.app';
const _accountBrowser = MethodChannel('pro.typefree.app/account_browser');

/// Consent the student gave TypeFree, merged over all their teachers: the
/// union of scopes (the server still filters per teacher) from the earliest
/// grant. Null — no teacher sees TypeFree, nothing is sent.
({Set<String> scopes, int since})? typefreeConsent(CoachDashboard d) {
  final scopes = <String>{};
  DateTime? since;
  for (final coach in d.coaches) {
    for (final app in coach.apps) {
      if (app.appId != coachAppId || !app.scopes.contains('completion')) {
        continue;
      }
      scopes.addAll(app.scopes.where(coachScopes.contains));
      final t = app.grantedAt;
      if (t != null && (since == null || t.isBefore(since))) since = t;
    }
  }
  if (scopes.isEmpty || since == null) return null;
  return (scopes: scopes, since: since.millisecondsSinceEpoch);
}

/// The projection map → the package event (same keys, see CoachEvent.toJson).
CoachEvent coachEventOf(Map<String, Object?> p) => CoachEvent(
  eventId: p['event_id'] as String,
  kind: p['kind'] as String,
  mode: p['mode'] as String?,
  exerciseRef: p['exercise_ref'] as String?,
  assignmentId: p['assignment_id'] as String?,
  step: p['step'] as int?,
  occurredAt: DateTime.parse(p['occurred_at'] as String),
  metrics: (p['metrics'] as Map?)?.cast<String, Object?>() ?? const {},
  errors: (p['errors'] as Map?)?.cast<String, Object?>() ?? const {},
);

class TypeFreeCoach {
  TypeFreeCoach(
    this.client, {
    this.auth,
    required this.isKids,
    this.content = const {},
    this.course = const {},
    CoachRole initialRole = CoachRole.student,
    this.rememberRole,
    this.outbox,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now,
       role = ValueNotifier(initialRole);

  static const enabled = bool.fromEnvironment('TYPEFREE_COACH');
  static const _url = String.fromEnvironment(
    'TYPEFREE_SUPABASE_URL',
    defaultValue: 'https://iuvvheeocobhiothfgei.supabase.co',
  );
  // A Supabase publishable key is public by design (the database rights
  // decide access) — the same personal-nzt key PsyGames ships.
  static const _key = String.fromEnvironment(
    'TYPEFREE_SUPABASE_PUBLISHABLE_KEY',
    defaultValue: 'sb_publishable_A2vJ5DjemTZIKrKX6XGqvQ_WaiuAkk1',
  );
  static const signedInKey = 'coachSignedIn';
  static const roleKey = 'coachRole';

  /// Null — switched off by the build flag.
  static TypeFreeCoach? fromEnvironment({
    required bool Function() isKids,
    required bool wasSignedIn,
    required Future<void> Function(bool signedIn) remember,
    Map<String, dynamic> content = const {},
    Map<String, dynamic> course = const {},
    CoachRole initialRole = CoachRole.student,
    Future<void> Function(CoachRole role)? rememberRole,
    CoachOutbox? outbox,
  }) {
    if (!enabled) return null;
    final account = EcosystemAccount(
      appId: coachAppId,
      url: _url,
      publishableKey: _key,
      callback: Uri.parse('$coachScheme://auth/callback'),
      vault: const _Vault(),
    );
    late final TypeFreeCoach coach;
    late final AccountCoachAuth auth;
    auth = AccountCoachAuth(
      account,
      openUrl: (url) async {
        if (kIsWeb || defaultTargetPlatform != TargetPlatform.iOS) {
          return launchUrl(url, mode: LaunchMode.externalApplication);
        }
        final callback = await _accountBrowser.invokeMethod<String>(
          'authenticate',
          url.toString(),
        );
        // Cancellation ends the attempt without showing a sign-in error.
        return callback == null || await auth.complete(Uri.parse(callback));
      },
      googleAvailable: true,
      // Apple: iPhone/iPad (profile with Sign in with Apple). The macOS
      // build for the site is ad-hoc signed, no entitlement — Google/e-mail.
      appleAvailable: defaultTargetPlatform == TargetPlatform.iOS,
      onSignedIn: () async {
        await remember(true);
        unawaited(coach.refreshConsent());
      },
      onSignedOut: () async {
        coach._consent = null;
        await coach.outbox?.write(const []);
        await remember(false);
      },
    );
    coach = TypeFreeCoach(
      CoachClient(AccountCoachTransport(account), appId: coachAppId),
      auth: auth,
      isKids: isKids,
      content: content,
      course: course,
      initialRole: initialRole,
      rememberRole: rememberRole,
      outbox: outbox,
    );
    // Before the first sign-in the cabinet never goes online.
    if (wasSignedIn) {
      unawaited(
        auth.restore().then((ok) async {
          if (ok) await coach.refreshConsent();
        }),
      );
    }
    return coach;
  }

  final CoachClient client;
  final CoachAuth? auth;
  final bool Function() isKids;

  /// TypeFree's catalog and dictionary (Resources.content): training titles.
  final Map<String, dynamic> content;

  /// The typing course (Resources.course): lessons for the step catalog.
  final Map<String, dynamic> course;

  /// Student (home shows assignments) or teacher (home leads to the
  /// cabinet) — Denis 11.11: the two interfaces never mix.
  final ValueNotifier<CoachRole> role;
  final Future<void> Function(CoachRole role)? rememberRole;

  /// Ticks after every submitted training: the assignments card re-reads
  /// the progress the server counted.
  final results = ValueNotifier<int>(0);

  /// Trainings that could not be sent (offline): they go on the next chance.
  final CoachOutbox? outbox;
  String? lastCoachComment;
  bool get syncPending => outbox?.read().isNotEmpty ?? false;

  void setRole(CoachRole r) {
    role.value = r;
    unawaited(rememberRole?.call(r));
  }

  /// A word of TypeFree's dictionary in [language] (English fallback).
  String word(String key, String language) {
    if (key == 'mode.practice') return shellText(language, 'practice');
    final v = (content['dict'] as Map?)?[key];
    return v is Map ? '${v[language] ?? v['en'] ?? key}' : key;
  }

  /// The steps a teacher can put into a TypeFree lesson ([coach_steps.dart]).
  CoachStepCatalog catalog(String language) => typefreeStepCatalog(
    language: language,
    content: content,
    course: course,
    tr: (k) => word(k, language),
  );

  CoachV2Strings v2Strings(String language) => typefreeCoachV2Strings(language);
  final DateTime Function() _clock;
  ({Set<String> scopes, int since})? _consent;
  DateTime? _checked;

  ({Set<String> scopes, int since})? get consent => _consent;

  /// Re-read the student's consents (after sign-in, after «My teachers»).
  Future<void> refreshConsent() async {
    _checked = _clock();
    try {
      _consent = typefreeConsent(await client.dashboard());
    } on Object {
      // Offline / signed out: keep what we knew.
      return;
    }
    // Revoke first: no consent — the queue is purged, nothing is sent later.
    if (_consent == null) {
      await outbox?.write(const []);
    } else {
      await flushOutbox();
    }
  }

  /// Send what waited offline, oldest first. Stops at the first network
  /// failure (the rest stays); an answer of the server other than
  /// «unavailable» drops that event (the server will never take it).
  /// Re-sending is safe: the server keeps one event per (app, student, id).
  Future<void> flushOutbox() async {
    final box = outbox;
    if (box == null || _consent == null || auth?.signedIn == false) return;
    final queue = box.read();
    if (queue.isEmpty) return;
    var i = 0, sent = 0;
    for (; i < queue.length; i++) {
      try {
        await client.submit(coachEventOf(queue[i]));
        sent++;
      } on CoachException catch (e) {
        if (e.code == 'coach_unavailable') break;
      } on Object {
        break;
      }
    }
    await box.write(queue.sublist(i));
    if (sent > 0) results.value++;
  }

  /// A finished training. Fire-and-forget: errors are swallowed, the row is
  /// already saved locally.
  Future<void> submitSession(Map<String, dynamic> row) async {
    if (isKids() || auth?.signedIn == false) return;
    final checked = _checked;
    if (_consent == null &&
        (checked == null ||
            _clock().difference(checked) > const Duration(minutes: 10))) {
      await refreshConsent();
    }
    final c = _consent;
    if (c == null) return;
    // coach/3: the server keeps an event without `history` when it matches
    // an open assignment and drops it otherwise — so every consented
    // training goes, and the server decides (no assignment list locally).
    final p = coachProjection(
      row,
      scopes: {...c.scopes, 'history'},
      consentSince: c.since,
    );
    if (p == null) return;
    await flushOutbox();
    try {
      await client.submit(coachEventOf(p));
      results.value++;
    } on CoachException catch (e) {
      if (e.code == 'coach_unavailable') await outbox?.add(p);
    } on Object {
      // No network: keep it for the next chance. The training itself is
      // saved locally either way.
      await outbox?.add(p);
    }
  }

  /// Delete the shared account (all four apps; local trainings stay).
  /// True — the server confirmed. Either way the session is gone and a new
  /// sign-in is needed (the package retires it on any outcome).
  Future<bool> deleteAccount() async {
    final a = auth;
    if (a is! AccountCoachAuth) return false;
    var ok = false;
    try {
      await a.account.deleteAccount(confirmAllApps: true);
      ok = true;
    } on Object {
      ok = false;
    }
    _consent = null;
    try {
      await a.signOut();
    } on Object {
      a.refresh();
    }
    return ok;
  }

  CoachStrings strings(String language) => typefreeCoachStrings(language);

  /// Cabinet v2: groups, lessons, assignments, reports (the package).
  Future<void> openTeacher(BuildContext context, String language) =>
      Navigator.of(context).push<void>(
        MaterialPageRoute(
          builder: (_) => TeacherCabinetV2(
            client: client,
            catalog: catalog(language),
            auth: auth,
            strings: strings(language),
            v2: v2Strings(language),
            frame: typeFreeCoachFrame(language),
            lang: language,
            header: roleSwitch(language),
            stepDataEditor: (c, step) => editOwnText(c, language, step),
          ),
        ),
      );

  Future<void> openAssignments(
    BuildContext context,
    String language, {
    required void Function(String ref, Map<String, Object?> data) onOpen,
  }) => Navigator.of(context).push<void>(
    MaterialPageRoute(
      builder: (route) => typeFreeCoachFrame(language)(
        route,
        coachLine(language, 'assignmentsMenu'),
        StudentAssignmentsPanel(
          client: client,
          catalog: catalog(language),
          auth: auth,
          strings: v2Strings(language),
          refresh: results,
          onStart: (task, i) {
            lastCoachComment = task.comment;
            onOpen(task.lesson.steps[i].kind.ref, task.lesson.steps[i].data);
          },
          onOpen: (task) => unawaited(
            openAssignmentDetails(context, language, onOpen: onOpen),
          ),
        ),
        const [],
      ),
    ),
  );

  Future<void> openAssignmentDetails(
    BuildContext context,
    String language, {
    required void Function(String ref, Map<String, Object?> data) onOpen,
  }) => Navigator.of(context).push<void>(
    MaterialPageRoute(
      builder: (route) => typeFreeCoachFrame(language)(
        route,
        v2Strings(language).lesson,
        StudentAssignmentDetailsPanel(
          client: client,
          catalog: catalog(language),
          auth: auth,
          strings: v2Strings(language),
          onStart: (task, i) {
            lastCoachComment = task.comment;
            onOpen(task.lesson.steps[i].kind.ref, task.lesson.steps[i].data);
          },
        ),
        const [],
      ),
    ),
  );

  /// Full-screen sign-in (Google / Apple / e-mail link) in TypeFree's frame;
  /// closes itself once signed in.
  Future<void> openSignIn(BuildContext context, String language) {
    final a = auth;
    if (a == null) return Future.value();
    return Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (route) => _SignInRoute(
          auth: a,
          child: typeFreeCoachFrame(language)(
            route,
            coachLine(language, 'accountTitle'),
            CoachSignIn(auth: a, strings: strings(language)),
            const [],
          ),
        ),
      ),
    );
  }

  /// coach/3.2: the teacher writes the text of an own-text step. Returns
  /// `{text, language}` (≤ [ownTextLimit] characters, fits the 4 KB step
  /// data), or null when cancelled.
  Future<Map<String, Object?>?> editOwnText(
    BuildContext context,
    String language,
    CoachLessonStep step,
  ) async {
    final text = await showDialog<String>(
      context: context,
      builder: (_) => _OwnTextDialog(
        language: language,
        initial: step.data['text'] is String ? step.data['text'] as String : '',
        strings: v2Strings(language),
      ),
    );
    final t = text?.trim() ?? '';
    if (t.isEmpty) return null;
    return {'text': t, 'language': language};
  }

  /// Characters of the teacher's own text: ≤ 4 KB of step data even in
  /// Cyrillic (2 bytes a letter) with the JSON around it.
  static const ownTextLimit = 1800;

  /// «Student / Teacher» — in the cabinet and in Data and permissions.
  Widget roleSwitch(String language) => ValueListenableBuilder<CoachRole>(
    valueListenable: role,
    builder: (_, r, _) => CoachRoleSwitch(
      key: const ValueKey('coach-role'),
      role: r,
      onChanged: setRole,
      strings: v2Strings(language),
    ),
  );

  /// The home card. Student — «Assignments from the teacher» (empty
  /// without sign-in or assignments); teacher — the way into the cabinet.
  /// [onOpen] opens a step (`ref` + its data) in the trainer.
  Widget homeCard(
    BuildContext context,
    String language, {
    required void Function(String ref, Map<String, Object?> data) onOpen,
  }) => ValueListenableBuilder<CoachRole>(
    valueListenable: role,
    builder: (context, r, _) => CoachSkinScope(
      skin: typefreeCoachSkin,
      child: _homeCard(context, language, r, onOpen),
    ),
  );

  Widget _homeCard(
    BuildContext context,
    String language,
    CoachRole r,
    void Function(String ref, Map<String, Object?> data) onOpen,
  ) {
    {
      if (isKids()) return const SizedBox.shrink();
      final v2 = v2Strings(language);
      if (r == CoachRole.teacher) {
        final t = Theme.of(context).textTheme;
        return CoachPanel(
          key: const ValueKey('home-coach-teacher'),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.school_outlined,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        strings(language).teacherTitle,
                        style: t.titleMedium,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(v2.roleHint, style: t.bodySmall),
                const SizedBox(height: 10),
                Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: FilledButton.icon(
                    key: const ValueKey('home-coach-open'),
                    onPressed: () => openTeacher(context, language),
                    icon: const Icon(Icons.groups_outlined),
                    label: Text(v2.openCabinet),
                  ),
                ),
              ],
            ),
          ),
        );
      }
      return StudentAssignmentsPanel(
        key: const ValueKey('home-coach-tasks'),
        client: client,
        catalog: catalog(language),
        auth: auth,
        strings: v2,
        refresh: results,
        onStart: (task, i) {
          lastCoachComment = task.comment;
          onOpen(task.lesson.steps[i].kind.ref, task.lesson.steps[i].data);
        },
      );
    }
  }

  Future<void> openMyCoaches(BuildContext context, String language) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => MyCoachesScreen(
          client: client,
          strings: strings(language),
          auth: auth,
          frame: typeFreeCoachFrame(language),
        ),
      ),
    );
    unawaited(refreshConsent());
  }

  /// Incoming link: sign-in return or invitation. Not ours → false.
  /// [navigator] is read lazily: a cold start delivers the link before the
  /// first frame, so wait up to 5 s for it.
  Future<bool> handleLink(
    NavigatorState? Function() navigator,
    Uri uri,
    String language,
  ) async {
    if (uri.scheme != coachScheme) return false;
    if (uri.host == 'auth') {
      final a = auth;
      if (a is! AccountCoachAuth) return false;
      try {
        return await a.complete(uri);
      } on Object {
        return false;
      }
    }
    if (isKids()) return false;
    final link = CoachInviteLink.parse(uri, appId: coachAppId);
    if (link == null) return false;
    var nav = navigator();
    for (var i = 0; i < 50 && nav == null; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 100));
      nav = navigator();
    }
    if (nav == null) return false;
    unawaited(
      nav
          .push<void>(
            MaterialPageRoute(
              builder: (_) => AcceptInviteScreen(
                client: client,
                code: link.code,
                strings: strings(language),
                auth: auth,
                frame: typeFreeCoachFrame(language),
              ),
            ),
          )
          .then((_) => refreshConsent()),
    );
    return true;
  }
}

const _langs = ['ru', 'en', 'es', 'de', 'fr', 'it', 'pt'];
String _pick(List<String> byLang, String language) {
  final i = _langs.indexOf(language);
  return byLang[i < 0 ? 1 : i];
}

/// A training's title for the teacher in TypeFree's own words, from the
/// dictionary and catalog: «Курс печати · Урок 12», «Тест-соревнование ·
/// Алфавит А→Я». Other apps' events — the package default.
String coachEventTitle(
  CoachEventView e, {
  required String language,
  required Map<String, dynamic> content,
}) {
  if (e.appId.isNotEmpty && e.appId != coachAppId) return defaultEventTitle(e);
  String? tr(String key) {
    final v = (content['dict'] as Map?)?[key];
    return v is Map ? (v[language] ?? v['en'])?.toString() : null;
  }

  final ref = e.exerciseRef ?? '';
  final mode = switch (e.mode) {
    'practice' => shellText(language, 'practice'),
    'weak' => tr('weak.title'),
    'course' => tr('course.title'),
    'learn' => tr('learn.title'),
    'compete' => tr('compete.title'),
    'memorize' => tr('mem.title'),
    'recall' => tr('span.title'),
    'exam' => tr('ex.title'),
    _ => null,
  };
  if (mode == null) return defaultEventTitle(e);
  final minutes = e.metrics?['duration_min'];
  final detail = switch (e.mode) {
    'course' when ref.startsWith('course-') =>
      '${tr('course.lesson') ?? 'Lesson'} ${ref.substring(7)}',
    'compete' => tr('comp.$ref'),
    'practice' || 'weak' => _catalogTitle(content, ref),
    'exam' when minutes is num => '$minutes ${_pick(_minWord, language)}',
    _ => null,
  };
  return detail == null || detail.isEmpty ? mode : '$mode · $detail';
}

const _minWord = ['мин', 'min', 'min', 'Min.', 'min', 'min', 'min'];

String? _catalogTitle(Map<String, dynamic> content, String id) {
  final catalog = content['catalog'];
  if (id.isEmpty || catalog is! Map) return null;
  for (final items in catalog.values) {
    if (items is! List) continue;
    for (final item in items) {
      if (item is Map && item['id'] == id && item['title'] is String) {
        return item['title'] as String;
      }
    }
  }
  return null;
}

/// Metric words TypeFree adds to the package line (7 languages).
const _metricWords = <String, List<String>>{
  'typed': [
    'Знаков',
    'Characters',
    'Caracteres',
    'Zeichen',
    'Caractères',
    'Caratteri',
    'Caracteres',
  ],
  'stars': [
    'Звёзды',
    'Stars',
    'Estrellas',
    'Sterne',
    'Étoiles',
    'Stelle',
    'Estrelas',
  ],
  'target_wpm': [
    'Цель',
    'Goal',
    'Meta',
    'Ziel',
    'Objectif',
    'Obiettivo',
    'Meta',
  ],
  'completed_span': [
    'Объём памяти',
    'Memory span',
    'Amplitud de memoria',
    'Merkspanne',
    'Empan mnésique',
    'Span di memoria',
    'Amplitude de memória',
  ],
  'best_span': [
    'Рекорд',
    'Best',
    'Récord',
    'Bestwert',
    'Record',
    'Record',
    'Recorde',
  ],
};

/// The package metrics line plus TypeFree's own fields in words:
/// «Время 0:41 · WPM 52 · 97 % · Ошибки 3 · Знаков 160 · Звёзды 3 ·
/// Медаль Серебро». Unknown keys still fall to the package (humanized).
CoachMetricsLine typefreeMetricsLine(String language) => (e, s) {
  final m = e.metrics;
  if (e.appId.isNotEmpty && e.appId != coachAppId || m == null) {
    return coachMetricsLine(e, s);
  }
  const own = {
    'typed',
    'stars',
    'medal',
    'target_wpm',
    'completed_span',
    'best_span',
  };
  final base = coachMetricsLine(
    CoachEventView(
      id: e.id,
      appId: e.appId,
      kind: e.kind,
      mode: e.mode,
      exerciseRef: e.exerciseRef,
      occurredAt: e.occurredAt,
      receivedAt: e.receivedAt,
      metrics: {
        for (final x in m.entries)
          if (!own.contains(x.key)) x.key: x.value,
      },
      errors: e.errors,
    ),
    s,
  );
  final parts = [
    if (base.isNotEmpty) base,
    for (final key in [
      'typed',
      'stars',
      'target_wpm',
      'completed_span',
      'best_span',
    ])
      if (m[key] != null)
        key == 'target_wpm'
            ? '${_pick(_metricWords[key]!, language)} ${m[key]} WPM'
            : '${_pick(_metricWords[key]!, language)} ${m[key]}',
    if (m['medal'] is String)
      '${competitionCopy(language, 'medal')} '
          '${competitionCopy(language, m['medal'] as String)}',
  ];
  return parts.join(' · ');
};

/// TypeFree's sub-page frame (as «Settings → Input/Sound»): bold title, the
/// arrow back, content up to 720 px wide; screen buttons in the bottom row
/// (main action filled, secondary — text).
CoachFrame typeFreeCoachFrame(String language) =>
    (context, title, body, actions) => Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: language == 'ru' ? 'Назад' : 'Back',
          onPressed: () => Navigator.of(context).maybePop(),
          icon: const Icon(Icons.arrow_back),
        ),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: CoachSkinScope(skin: typefreeCoachSkin, child: body),
          ),
        ),
      ),
      bottomNavigationBar: actions.isEmpty
          ? null
          : SafeArea(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                child: Row(
                  children: [
                    for (final a in actions)
                      if (a.primary)
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 4),
                            child: FilledButton.icon(
                              key: a.key,
                              onPressed: a.onPressed,
                              icon: Icon(a.icon),
                              label: Text(a.label),
                            ),
                          ),
                        )
                      else
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          child: TextButton(
                            key: a.key,
                            onPressed: a.onPressed,
                            child: Text(a.label),
                          ),
                        ),
                  ],
                ),
              ),
            ),
    );

/// TypeFree's «clothes» for the shared cabinet (Denis 12.11: one code, each
/// app in its own look): cards are TypeFree's raised panels — its surface,
/// border and 14 px radius from the active template — and statuses take the
/// template's success / danger / primary colours. Without TypeFree tokens
/// (tests, foreign theme) — the package default.
const typefreeCoachSkin = CoachSkin(
  panel: _typefreePanel,
  progressColor: _typefreeProgress,
);

Widget _typefreePanel(BuildContext context, Widget child) {
  final t = Theme.of(context).extension<TypeFreeTokens>();
  if (t == null) return defaultCoachPanel(context, child);
  return Container(
    margin: const EdgeInsets.only(bottom: 10),
    decoration: BoxDecoration(
      color: t['raisedSurface'],
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: t['border']),
    ),
    clipBehavior: Clip.antiAlias,
    child: Material(type: MaterialType.transparency, child: child),
  );
}

Color? _typefreeProgress(BuildContext context, CoachProgress p) {
  final t = Theme.of(context).extension<TypeFreeTokens>();
  if (t == null) return null;
  return switch (p) {
    CoachProgress.done => t['success'],
    CoachProgress.inProgress => t['primary'],
    CoachProgress.notStarted => t['mutedText'],
    CoachProgress.overdue => t['danger'],
  };
}

/// Session storage: the system keychain (macOS — the legacy keychain, which
/// an app reaches without a keychain-sharing entitlement).
class _Vault implements AccountVault {
  const _Vault();
  static const _storage = FlutterSecureStorage(
    iOptions: IOSOptions(
      accessibility: KeychainAccessibility.first_unlock_this_device,
    ),
    mOptions: MacOsOptions(usesDataProtectionKeychain: false),
  );
  @override
  Future<String?> read(String key) => _storage.read(key: key);
  @override
  Future<void> write(String key, String value) =>
      _storage.write(key: key, value: value);
  @override
  Future<void> remove(String key) => _storage.delete(key: key);
}

/// The teacher's own text for a lesson step; owns its controller so it
/// outlives the closing animation.
class _OwnTextDialog extends StatefulWidget {
  const _OwnTextDialog({
    required this.language,
    required this.initial,
    required this.strings,
  });
  final String language, initial;
  final CoachV2Strings strings;
  @override
  State<_OwnTextDialog> createState() => _OwnTextDialogState();
}

class _OwnTextDialogState extends State<_OwnTextDialog> {
  late final _ctl = TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _ctl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(coachLine(widget.language, 'ownText')),
    content: SizedBox(
      width: 520,
      child: TextField(
        key: const ValueKey('coach-own-text'),
        controller: _ctl,
        autofocus: true,
        minLines: 6,
        maxLines: 12,
        maxLength: TypeFreeCoach.ownTextLimit,
        decoration: InputDecoration(
          hintText: coachLine(widget.language, 'ownTextHint'),
          border: const OutlineInputBorder(),
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.of(context).pop(),
        child: Text(widget.strings.cancel),
      ),
      FilledButton(
        key: const ValueKey('coach-own-text-save'),
        onPressed: () => Navigator.of(context).pop(_ctl.text),
        child: Text(widget.strings.save),
      ),
    ],
  );
}

/// Pops the sign-in screen as soon as the account is signed in.
class _SignInRoute extends StatefulWidget {
  const _SignInRoute({required this.auth, required this.child});
  final CoachAuth auth;
  final Widget child;
  @override
  State<_SignInRoute> createState() => _SignInRouteState();
}

class _SignInRouteState extends State<_SignInRoute> {
  @override
  void initState() {
    super.initState();
    widget.auth.addListener(_changed);
  }

  void _changed() {
    if (widget.auth.signedIn && mounted) Navigator.of(context).maybePop();
  }

  @override
  void dispose() {
    widget.auth.removeListener(_changed);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// Where unsent trainings wait (TypeFree keeps it in prefs.coachOutbox).
/// At most [cap] newest events: an old backlog is not worth a teacher's
/// screen and the store stays small.
class CoachOutbox {
  CoachOutbox({
    required this.read,
    required Future<void> Function(List<Map<String, Object?>>) write,
    this.cap = 200,
  }) : _save = write;
  static const key = 'coachOutbox';
  final List<Map<String, Object?>> Function() read;
  final Future<void> Function(List<Map<String, Object?>>) _save;
  final int cap;

  Future<void> write(List<Map<String, Object?>> events) =>
      _save(events.length > cap ? events.sublist(events.length - cap) : events);

  Future<void> add(Map<String, Object?> event) {
    final q = read();
    if (q.any((e) => e['event_id'] == event['event_id'])) return Future.value();
    return write([...q, event]);
  }

  /// An outbox over a plain JSON list in [prefs] (TypeFree's LocalRepository).
  static List<Map<String, Object?>> decode(Object? raw) => [
    if (raw is List)
      for (final e in raw)
        if (e is Map && e['event_id'] is String) Map<String, Object?>.from(e),
  ];
}

/// Account → Permissions lines, 7 languages (ru en es de fr it pt).
const coachCopy = <String, List<String>>{
  'ownText': [
    'Свой текст для набора',
    'Your own text to type',
    'Tu propio texto para escribir',
    'Eigener Text zum Abtippen',
    'Votre propre texte à taper',
    'Il tuo testo da digitare',
    'Seu próprio texto para digitar',
  ],
  'ownTextHint': [
    'Вставьте или напишите текст — ученик наберёт его в тренажёре',
    'Paste or write a text — the student types it in the trainer',
    'Pega o escribe un texto: el alumno lo escribirá en el entrenador',
    'Text einfügen oder schreiben – der Schüler tippt ihn im Trainer',
    'Collez ou écrivez un texte : l’élève le tapera dans l’entraîneur',
    'Incolla o scrivi un testo: lo studente lo digiterà nell’allenatore',
    'Cole ou escreva um texto: o aluno vai digitá-lo no treinador',
  ],
  'accountTitle': [
    'Аккаунт',
    'Account',
    'Cuenta',
    'Konto',
    'Compte',
    'Account',
    'Conta',
  ],
  'accountHint': [
    'Один вход для TypeFree и других приложений семьи: Google, Apple или ссылка на почту. Нужен для кабинета преподавателя.',
    'One sign-in for TypeFree and the other apps of the family: Google, Apple or an e-mail link. Needed for the teacher cabinet.',
    'Un acceso para TypeFree y las demás apps de la familia: Google, Apple o un enlace por correo. Necesario para el panel del profesor.',
    'Eine Anmeldung für TypeFree und die anderen Apps der Familie: Google, Apple oder ein E-Mail-Link. Nötig für den Lehrerbereich.',
    'Une connexion pour TypeFree et les autres apps de la famille : Google, Apple ou un lien par e-mail. Nécessaire pour l’espace enseignant.',
    'Un accesso per TypeFree e le altre app della famiglia: Google, Apple o un link via email. Serve per l’area insegnante.',
    'Um login para o TypeFree e os outros apps da família: Google, Apple ou um link por e-mail. Necessário para o painel do professor.',
  ],
  'accountMenu': [
    'Вход: Google, Apple, почта',
    'Sign in: Google, Apple, e-mail',
    'Acceso: Google, Apple, correo',
    'Anmeldung: Google, Apple, E-Mail',
    'Connexion : Google, Apple, e-mail',
    'Accesso: Google, Apple, email',
    'Login: Google, Apple, e-mail',
  ],
  'deleteHint': [
    'Удалит общий аккаунт во всех приложениях (PsyGames, Chess & Go, TypeFree, Smart Alarm) и связи с преподавателями. Тренировки на этом устройстве останутся.',
    'Deletes the shared account in all apps (PsyGames, Chess & Go, TypeFree, Smart Alarm) and the links with teachers. Trainings on this device stay.',
    'Elimina la cuenta común en todas las apps (PsyGames, Chess & Go, TypeFree, Smart Alarm) y los vínculos con profesores. Las prácticas en este dispositivo se conservan.',
    'Löscht das gemeinsame Konto in allen Apps (PsyGames, Chess & Go, TypeFree, Smart Alarm) und die Verbindungen zu Lehrern. Das Training auf diesem Gerät bleibt.',
    'Supprime le compte commun dans toutes les apps (PsyGames, Chess & Go, TypeFree, Smart Alarm) et les liens avec les enseignants. Les entraînements sur cet appareil restent.',
    'Elimina l’account comune in tutte le app (PsyGames, Chess & Go, TypeFree, Smart Alarm) e i legami con gli insegnanti. Gli allenamenti su questo dispositivo restano.',
    'Exclui a conta comum em todos os apps (PsyGames, Chess & Go, TypeFree, Smart Alarm) e as ligações com professores. Os treinos neste dispositivo ficam.',
  ],
  'deleteNone': [
    'Вы не входили в аккаунт — удалять нечего. Прогресс на устройстве остаётся вашим.',
    'You are not signed in — nothing to delete. Progress on the device stays yours.',
    'No has iniciado sesión: no hay nada que eliminar. El progreso en el dispositivo sigue siendo tuyo.',
    'Sie sind nicht angemeldet – nichts zu löschen. Der Fortschritt auf dem Gerät bleibt Ihrer.',
    'Vous n’êtes pas connecté — rien à supprimer. La progression sur l’appareil reste la vôtre.',
    'Non hai effettuato l’accesso: niente da eliminare. I progressi sul dispositivo restano tuoi.',
    'Você não entrou na conta — nada para excluir. O progresso no dispositivo continua seu.',
  ],
  'deleteConfirm': [
    'Аккаунт будет удалён во всех четырёх приложениях, преподаватели перестанут видеть ваши тренировки. Отменить нельзя. Тренировки на этом устройстве останутся.',
    'The account will be deleted in all four apps and teachers will stop seeing your trainings. This cannot be undone. Trainings on this device stay.',
    'La cuenta se eliminará en las cuatro apps y los profesores dejarán de ver tus prácticas. No se puede deshacer. Las prácticas en este dispositivo se conservan.',
    'Das Konto wird in allen vier Apps gelöscht, Lehrer sehen Ihr Training nicht mehr. Das lässt sich nicht rückgängig machen. Das Training auf diesem Gerät bleibt.',
    'Le compte sera supprimé dans les quatre apps et les enseignants ne verront plus vos entraînements. Action irréversible. Les entraînements sur cet appareil restent.',
    'L’account verrà eliminato in tutte e quattro le app e gli insegnanti non vedranno più i tuoi allenamenti. Non si può annullare. Gli allenamenti su questo dispositivo restano.',
    'A conta será excluída nos quatro apps e os professores deixarão de ver seus treinos. Não dá para desfazer. Os treinos neste dispositivo ficam.',
  ],
  'deleteDone': [
    'Аккаунт удалён.',
    'Account deleted.',
    'Cuenta eliminada.',
    'Konto gelöscht.',
    'Compte supprimé.',
    'Account eliminato.',
    'Conta excluída.',
  ],
  'deleteFailed': [
    'Не удалось подтвердить удаление. Войдите снова и повторите.',
    'Could not confirm the deletion. Sign in again and retry.',
    'No se pudo confirmar la eliminación. Inicia sesión de nuevo y reinténtalo.',
    'Löschen nicht bestätigt. Bitte erneut anmelden und wiederholen.',
    'Suppression non confirmée. Reconnectez-vous et réessayez.',
    'Eliminazione non confermata. Accedi di nuovo e riprova.',
    'Não foi possível confirmar a exclusão. Entre de novo e tente outra vez.',
  ],
  'cancel': [
    'Отмена',
    'Cancel',
    'Cancelar',
    'Abbrechen',
    'Annuler',
    'Annulla',
    'Cancelar',
  ],
  'teacher': [
    'Кабинет преподавателя',
    'Teacher cabinet',
    'Panel del profesor',
    'Lehrerbereich',
    'Espace enseignant',
    'Area insegnante',
    'Painel do professor',
  ],
  'teacherHint': [
    'Пригласить учеников и смотреть их тренировки',
    'Invite students and see their practice',
    'Invita a alumnos y ve sus prácticas',
    'Schüler einladen und ihr Training sehen',
    'Inviter des élèves et voir leurs entraînements',
    'Invita studenti e vedi i loro allenamenti',
    'Convide alunos e veja os treinos deles',
  ],
  'assignmentsMenu': [
    'Мои задания',
    'My assignments',
    'Mis tareas',
    'Meine Aufgaben',
    'Mes devoirs',
    'I miei compiti',
    'Minhas tarefas',
  ],
  'assignmentsMenuHint': [
    'Ваши упражнения и планы',
    'Your exercises and plans',
    'Tus ejercicios y planes',
    'Deine Übungen und Pläne',
    'Vos exercices et vos plans',
    'I tuoi esercizi e piani',
    'Seus exercícios e planos',
  ],
  'teaching': [
    'Преподавание и задания',
    'Teaching and assignments',
    'Enseñanza y tareas',
    'Unterricht und Aufgaben',
    'Enseignement et devoirs',
    'Insegnamento e compiti',
    'Ensino e tarefas',
  ],
  'teachingHint': [
    'Кабинет преподавателя и ваши упражнения',
    'Teacher cabinet and your exercises',
    'Panel del profesor y tus ejercicios',
    'Lehrerbereich und deine Übungen',
    'Espace enseignant et vos exercices',
    'Area insegnante e i tuoi esercizi',
    'Painel do professor e seus exercícios',
  ],
  'mine': [
    'Мои преподаватели',
    'My teachers',
    'Mis profesores',
    'Meine Lehrer',
    'Mes enseignants',
    'I miei insegnanti',
    'Meus professores',
  ],
  'mineHint': [
    'Что видит преподаватель — решаете вы, отзыв в любой момент',
    'You choose what a teacher sees and can revoke it any time',
    'Tú eliges qué ve el profesor y puedes revocarlo cuando quieras',
    'Sie bestimmen, was Lehrer sehen, jederzeit widerrufbar',
    'Vous choisissez ce que voit l’enseignant, révocable à tout moment',
    'Scegli tu cosa vede l’insegnante, revocabile in ogni momento',
    'Você escolhe o que o professor vê e pode revogar a qualquer momento',
  ],
  'kids': [
    'В детском профиле — только через взрослый профиль',
    'In the kids profile — only through an adult profile',
    'En el perfil infantil, solo mediante un perfil adulto',
    'Im Kinderprofil nur über ein Erwachsenenprofil',
    'Dans le profil enfant, uniquement via un profil adulte',
    'Nel profilo bambini solo tramite un profilo adulto',
    'No perfil infantil, só por um perfil adulto',
  ],
};

String coachLine(String language, String key) {
  final translated = uiPreviewCopy(language, 'coachLine.$key');
  if (translated != null) return translated;
  const order = ['ru', 'en', 'es', 'de', 'fr', 'it', 'pt'];
  final i = order.indexOf(language);
  return coachCopy[key]![i < 0 ? 1 : i];
}
