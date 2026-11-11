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
/// migration ecosystem_coach_v2). iOS: Google is hidden until Sign in with
/// Apple (App Store 4.8) — e-mail link stays.
/// Kids profile: no cabinet, no invitations, nothing sent (consent only
/// through an adult account, architecture §1.6).
library;

import 'dart:async';

import 'package:ecosystem_account/ecosystem_account.dart';
import 'package:ecosystem_coach/ecosystem_coach.dart' hide coachScopes;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import 'coach_projection.dart';

const coachScheme = 'pro.typefree.app';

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
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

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
  static const _googleOnIos = bool.fromEnvironment('TYPEFREE_COACH_GOOGLE_IOS');
  static const signedInKey = 'coachSignedIn';

  /// Null — switched off by the build flag.
  static TypeFreeCoach? fromEnvironment({
    required bool Function() isKids,
    required bool wasSignedIn,
    required Future<void> Function(bool signedIn) remember,
  }) {
    if (!enabled) return null;
    final account = EcosystemAccount(
      appId: coachAppId,
      url: _url,
      publishableKey: _key,
      callback: Uri.parse('$coachScheme://auth/callback'),
    );
    late final TypeFreeCoach coach;
    final auth = AccountCoachAuth(
      account,
      openUrl: (u) => launchUrl(u, mode: LaunchMode.externalApplication),
      googleAvailable:
          defaultTargetPlatform != TargetPlatform.iOS || _googleOnIos,
      onSignedIn: () async {
        await remember(true);
        unawaited(coach.refreshConsent());
      },
      onSignedOut: () async {
        coach._consent = null;
        await remember(false);
      },
    );
    coach = TypeFreeCoach(
      CoachClient(AccountCoachTransport(account), appId: coachAppId),
      auth: auth,
      isKids: isKids,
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
    }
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
    final p = coachProjection(row, scopes: c.scopes, consentSince: c.since);
    if (p == null) return;
    try {
      await client.submit(coachEventOf(p));
    } on Object {
      // No sign-in / no network / consent revoked — training is unaffected.
    }
  }

  CoachStrings strings(String language) =>
      language == 'ru' ? CoachStrings.ru : CoachStrings.en;

  Future<void> openTeacher(BuildContext context, String language) =>
      Navigator.of(context).push<void>(
        MaterialPageRoute(
          builder: (_) => TeacherCabinetScreen(
            client: client,
            strings: strings(language),
            auth: auth,
          ),
        ),
      );

  Future<void> openMyCoaches(BuildContext context, String language) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => MyCoachesScreen(
          client: client,
          strings: strings(language),
          auth: auth,
        ),
      ),
    );
    unawaited(refreshConsent());
  }

  /// Incoming link: sign-in return or invitation. Not ours → false.
  Future<bool> handleLink(
    NavigatorState? navigator,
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
    if (navigator == null || isKids()) return false;
    final link = CoachInviteLink.parse(uri, appId: coachAppId);
    if (link == null) return false;
    unawaited(
      navigator
          .push<void>(
            MaterialPageRoute(
              builder: (_) => AcceptInviteScreen(
                client: client,
                code: link.code,
                strings: strings(language),
                auth: auth,
              ),
            ),
          )
          .then((_) => refreshConsent()),
    );
    return true;
  }
}

/// Account → Permissions lines, 7 languages (ru en es de fr it pt).
const coachCopy = <String, List<String>>{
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
  const order = ['ru', 'en', 'es', 'de', 'fr', 'it', 'pt'];
  final i = order.indexOf(language);
  return coachCopy[key]![i < 0 ? 1 : i];
}
