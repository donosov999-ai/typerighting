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
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:url_launcher/url_launcher.dart';

import '../features/competition_page.dart' show competitionCopy;
import '../features/today_page.dart' show shellText;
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
    this.content = const {},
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
  static const signedInKey = 'coachSignedIn';

  /// Null — switched off by the build flag.
  static TypeFreeCoach? fromEnvironment({
    required bool Function() isKids,
    required bool wasSignedIn,
    required Future<void> Function(bool signedIn) remember,
    Map<String, dynamic> content = const {},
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
    final auth = AccountCoachAuth(
      account,
      openUrl: (u) => launchUrl(u, mode: LaunchMode.externalApplication),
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
        await remember(false);
      },
    );
    coach = TypeFreeCoach(
      CoachClient(AccountCoachTransport(account), appId: coachAppId),
      auth: auth,
      isKids: isKids,
      content: content,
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

  CoachStrings strings(String language) =>
      language == 'ru' ? CoachStrings.ru : CoachStrings.en;

  Future<void> openTeacher(BuildContext context, String language) =>
      Navigator.of(context).push<void>(
        MaterialPageRoute(
          builder: (_) => TeacherCabinetScreen(
            client: client,
            strings: strings(language),
            auth: auth,
            frame: typeFreeCoachFrame(language),
            eventTitle: (e) =>
                coachEventTitle(e, language: language, content: content),
            metricsLine: typefreeMetricsLine(language),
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
            child: body,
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

/// Account → Permissions lines, 7 languages (ru en es de fr it pt).
const coachCopy = <String, List<String>>{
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
