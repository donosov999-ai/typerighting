import 'package:flutter/material.dart';

import '../data/artifact_export.dart';
import '../data/coach_bridge.dart';
import '../data/legacy_account_api.dart';
import '../data/local_repository.dart';
import '../design_system/templates.dart';
import 'legacy_account_page.dart';
import '../data/ui_locale_preview.dart';
import 'profile_page.dart' show profileCopy;
import 'progress_page.dart' show exportHistory, progressCopy;
import 'transfer_page.dart' show transferCopy;

/// F5/F6 keep LOCAL practice independent of accounts. The optional legacy
/// nickname/PIN service and the separate shared coach account have distinct
/// credentials and deletion paths. Export and legacy-file restore work locally.
String accountCopy(String language, String key) {
  final translated = uiPreviewCopy(language, 'accountCopy.$key');
  if (translated != null) return translated;
  const langs = ['ru', 'en', 'es', 'de', 'fr', 'it', 'pt'];
  const words = <String, List<String>>{
    'account': [
      'Аккаунт',
      'Account',
      'Cuenta',
      'Konto',
      'Compte',
      'Account',
      'Conta',
    ],
    'account.d': [
      'Синхронизация между устройствами',
      'Sync between devices',
      'Sincronización entre dispositivos',
      'Synchronisierung zwischen Geräten',
      'Synchronisation entre appareils',
      'Sincronizzazione tra dispositivi',
      'Sincronização entre dispositivos',
    ],
    'data': [
      'Данные и разрешения',
      'Data and permissions',
      'Datos y permisos',
      'Daten und Berechtigungen',
      'Données et autorisations',
      'Dati e autorizzazioni',
      'Dados e permissões',
    ],
    'data.d': [
      'Где хранится прогресс, экспорт',
      'Where progress is kept, export',
      'Dónde se guarda el progreso, exportar',
      'Wo der Fortschritt liegt, Export',
      'Où sont les progrès, export',
      'Dove sono i progressi, esporta',
      'Onde fica o progresso, exportar',
    ],
    'noacc': [
      'Без аккаунта уже можно заниматься',
      'You can practise without an account',
      'Puedes practicar sin cuenta',
      'Üben geht auch ohne Konto',
      'Vous pouvez vous entraîner sans compte',
      'Puoi esercitarti senza account',
      'Pode praticar sem conta',
    ],
    'noacc.d': [
      'Основные тренировки доступны на этом устройстве и без входа.',
      'Core practice is available on this device without signing in.',
      'Las prácticas principales están disponibles en este dispositivo sin entrar.',
      'Die grundlegenden Übungen sind auf diesem Gerät auch ohne Anmeldung verfügbar.',
      'Les exercices principaux sont disponibles sur cet appareil sans connexion.',
      'Gli esercizi principali sono disponibili su questo dispositivo senza accesso.',
      'As práticas principais estão disponíveis neste dispositivo sem entrar.',
    ],
    'login': [
      'Вход по нику и PIN',
      'Sign in with nickname and PIN',
      'Entrar con apodo y PIN',
      'Anmelden mit Nick und PIN',
      'Connexion avec pseudo et PIN',
      'Accesso con nick e PIN',
      'Entrar com apelido e PIN',
    ],
    'login.d': [
      'Синхронизация прогресса TypeFree между устройствами.',
      'Sync TypeFree progress between devices.',
      'Sincroniza el progreso de TypeFree entre dispositivos.',
      'Synchronisiere TypeFree-Fortschritt zwischen Geräten.',
      'Synchronisez la progression TypeFree entre les appareils.',
      'Sincronizza i progressi TypeFree tra i dispositivi.',
      'Sincroniza o progresso do TypeFree entre dispositivos.',
    ],
    'shared': [
      'Единый аккаунт',
      'Shared account',
      'Cuenta compartida',
      'Gemeinsames Konto',
      'Compte commun',
      'Account condiviso',
      'Conta partilhada',
    ],
    'shared.d': [
      'Синхронизация прогресса между устройствами — в будущих версиях.',
      'Syncing progress between devices — in future versions.',
      'Sincronizar el progreso entre dispositivos: en próximas versiones.',
      'Fortschritt zwischen Geräten synchronisieren — in künftigen Versionen.',
      'Synchroniser les progrès entre appareils — dans de prochaines versions.',
      'Sincronizzare i progressi tra dispositivi: nelle prossime versioni.',
      'Sincronizar o progresso entre dispositivos — em versões futuras.',
    ],
    'off': [
      'Сервис не подключён',
      'Service not connected',
      'Servicio no conectado',
      'Dienst nicht verbunden',
      'Service non connecté',
      'Servizio non collegato',
      'Serviço não ligado',
    ],
    'later': [
      'Запланировано',
      'Planned',
      'Previsto',
      'Geplant',
      'Prévu',
      'Previsto',
      'Planeado',
    ],
    'local': [
      'Только локальные данные',
      'Local data only',
      'Solo datos locales',
      'Nur lokale Daten',
      'Données locales uniquement',
      'Solo dati locali',
      'Só dados locais',
    ],
    'local.d': [
      'Прогресс сохраняется на этом устройстве. Никакие данные не отправляются без вашего согласия.',
      'Progress is kept on this device. Nothing is sent without your consent.',
      'El progreso se guarda en este dispositivo. No se envía nada sin tu consentimiento.',
      'Der Fortschritt bleibt auf diesem Gerät. Ohne Zustimmung wird nichts gesendet.',
      'Les progrès restent sur cet appareil. Rien n’est envoyé sans votre accord.',
      'I progressi restano su questo dispositivo. Nulla viene inviato senza consenso.',
      'O progresso fica neste dispositivo. Nada é enviado sem o seu consentimento.',
    ],
    'perm': [
      'Разрешения',
      'Permissions',
      'Permisos',
      'Berechtigungen',
      'Autorisations',
      'Autorizzazioni',
      'Permissões',
    ],
    'cloud': [
      'История тренировок в облаке',
      'Practice history in the cloud',
      'Historial en la nube',
      'Verlauf in der Cloud',
      'Historique dans le cloud',
      'Cronologia nel cloud',
      'Histórico na nuvem',
    ],
    'coach': [
      'Доступ для тренера',
      'Access for a coach',
      'Acceso para un entrenador',
      'Zugriff für Trainer',
      'Accès pour un coach',
      'Accesso per un allenatore',
      'Acesso para treinador',
    ],
    'backup': [
      'Экспорт и восстановление',
      'Export and restore',
      'Exportar y restaurar',
      'Export und Wiederherstellung',
      'Export et restauration',
      'Esporta e ripristina',
      'Exportar e restaurar',
    ],
    'restore': [
      'Восстановить из файла',
      'Restore from a file',
      'Restaurar desde archivo',
      'Aus Datei wiederherstellen',
      'Restaurer depuis un fichier',
      'Ripristina da file',
      'Restaurar de ficheiro',
    ],
    'delete': [
      'Удалить аккаунт',
      'Delete account',
      'Eliminar cuenta',
      'Konto löschen',
      'Supprimer le compte',
      'Elimina account',
      'Eliminar conta',
    ],
    'delete.d': [
      'Удаление аккаунта не удаляет локальный прогресс на этом устройстве.',
      'Deleting an account does not delete local progress on this device.',
      'Eliminar una cuenta no elimina el progreso local de este dispositivo.',
      'Das Löschen eines Kontos löscht nicht den lokalen Fortschritt auf diesem Gerät.',
      'La suppression d’un compte ne supprime pas la progression locale sur cet appareil.',
      'L’eliminazione di un account non elimina i progressi locali su questo dispositivo.',
      'Eliminar uma conta não elimina o progresso local neste dispositivo.',
    ],
  };
  final i = langs.indexOf(language);
  return words[key]?[i < 0 ? 1 : i] ?? key;
}

class _Box extends StatelessWidget {
  const _Box({required this.child, this.border});
  final Widget child;
  final Color? border;
  @override
  Widget build(BuildContext context) {
    final tokens = Theme.of(context).extension<TypeFreeTokens>()!;
    return Container(
      padding: const EdgeInsets.all(14),
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: tokens['raisedSurface'],
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: border ?? tokens['border']),
      ),
      child: child,
    );
  }
}

class _Line extends StatelessWidget {
  const _Line({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    this.trailing,
  });
  final IconData icon;
  final String title, subtitle;
  final Widget? trailing;
  @override
  Widget build(BuildContext context) {
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: muted),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                if (subtitle.isNotEmpty)
                  Text(subtitle, style: TextStyle(fontSize: 12, color: muted)),
                if (trailing != null) ...[const SizedBox(height: 6), trailing!],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// F5: account (honest LOCAL state).
class AccountPage extends StatelessWidget {
  const AccountPage({
    super.key,
    required this.language,
    this.coach,
    this.legacyAccount,
    this.repository,
    this.kids = false,
    this.onProfile,
  });
  final String language;

  /// The shared account (teacher cabinet build); null — local-only build.
  final TypeFreeCoach? coach;
  final LegacyAccountService? legacyAccount;
  final LocalRepository? repository;
  final bool kids;
  final VoidCallback? onProfile;
  @override
  Widget build(BuildContext context) {
    String c(String k) => accountCopy(language, k);
    final scheme = Theme.of(context).colorScheme;
    Widget badge(String text) => Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(8),
        color: scheme.primary.withValues(alpha: .15),
      ),
      child: Text(text, style: TextStyle(fontSize: 12, color: scheme.primary)),
    );
    final auth = coach?.auth;
    final sync = _Box(
      child: _Line(
        icon: Icons.cloud_outlined,
        title: c('shared'),
        subtitle: c('shared.d'),
        trailing: badge(c('off')),
      ),
    );
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 720),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (onProfile case final open?)
              _Box(
                child: InkWell(
                  onTap: open,
                  child: _Line(
                    icon: Icons.person_outline,
                    title: profileCopy(language, 'title'),
                    subtitle: profileCopy(language, 'title.d'),
                    trailing: const Icon(Icons.chevron_right),
                  ),
                ),
              ),
            if (coach == null || auth == null) ...[
              _Box(
                child: _Line(
                  icon: Icons.person_outline,
                  title: c('noacc'),
                  subtitle: c('noacc.d'),
                ),
              ),
              if (legacyAccount != null && repository != null)
                _Box(
                  child: LegacyAccountPanel(
                    service: legacyAccount!,
                    repository: repository!,
                    language: language,
                  ),
                )
              else
                _Box(
                  child: _Line(
                    icon: Icons.key_outlined,
                    title: c('login'),
                    subtitle: c('login.d'),
                    trailing: badge(c('later')),
                  ),
                ),
              sync,
            ] else if (kids)
              _Box(
                child: _Line(
                  icon: Icons.child_care_outlined,
                  title: coachLine(language, 'accountTitle'),
                  subtitle: coachLine(language, 'kids'),
                ),
              )
            else ...[
              ListenableBuilder(
                listenable: auth,
                builder: (context, _) => _Box(
                  child: auth.signedIn
                      ? _Line(
                          key: const ValueKey('account-signed-in'),
                          icon: Icons.verified_user_outlined,
                          title:
                              auth.email ?? coachLine(language, 'accountTitle'),
                          subtitle: coachLine(language, 'accountHint'),
                          trailing: Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              FilledButton.icon(
                                key: const ValueKey('account-open-cabinet'),
                                onPressed: () =>
                                    coach!.openTeacher(context, language),
                                icon: const Icon(Icons.school_outlined),
                                label: Text(coachLine(language, 'teacher')),
                              ),
                              TextButton(
                                key: const ValueKey('account-sign-out'),
                                onPressed: () => auth.signOut(),
                                child: Text(coach!.strings(language).signOut),
                              ),
                            ],
                          ),
                        )
                      : _Line(
                          icon: Icons.person_outline,
                          title: coachLine(language, 'accountTitle'),
                          subtitle: coachLine(language, 'accountHint'),
                          trailing: FilledButton.icon(
                            key: const ValueKey('account-sign-in'),
                            onPressed: () =>
                                coach!.openSignIn(context, language),
                            icon: const Icon(Icons.login),
                            label: Text(coachLine(language, 'accountMenu')),
                          ),
                        ),
                ),
              ),
              sync,
            ],
          ],
        ),
      ),
    );
  }
}

/// F6: where data lives, explicit permissions, working export and legacy-file
/// restore. Account deletion stays with the relevant account adapter.
class DataPage extends StatefulWidget {
  const DataPage({
    super.key,
    required this.language,
    required this.repository,
    this.exporter,
    this.clock,
    this.onTransfer,
    this.coach,
    this.kids = false,
  });
  final String language;
  final LocalRepository repository;
  final ArtifactExporter? exporter;
  final int Function()? clock;

  /// Teacher cabinet (coach/2); null — this build has it switched off.
  final TypeFreeCoach? coach;

  /// Kids profile: the cabinet only through an adult profile (§1.6).
  final bool kids;

  /// I5: opens «Переход на новую версию» (file from the previous version).
  final VoidCallback? onTransfer;
  @override
  State<DataPage> createState() => _DataPageState();
}

class _DataPageState extends State<DataPage> {
  /// The shared account (all four apps) — asked twice in words, never
  /// touches the trainings on this device.
  Future<void> _deleteAccount(BuildContext context) async {
    final coach = widget.coach;
    if (coach == null) return;
    String t(String k) => coachLine(widget.language, k);
    final messenger = ScaffoldMessenger.maybeOf(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(accountCopy(widget.language, 'delete')),
        content: Text(t('deleteConfirm')),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(c).pop(false),
            child: Text(t('cancel')),
          ),
          FilledButton(
            key: const ValueKey('coach-delete-confirm'),
            onPressed: () => Navigator.of(c).pop(true),
            child: Text(accountCopy(widget.language, 'delete')),
          ),
        ],
      ),
    );
    if (ok != true) return;
    final done = await coach.deleteAccount();
    messenger?.showSnackBar(
      SnackBar(content: Text(t(done ? 'deleteDone' : 'deleteFailed'))),
    );
  }

  String? status;
  bool busy = false;

  Future<void> export() async {
    if (busy) return;
    setState(() => busy = true);
    String p(String k) => progressCopy(widget.language, k);
    try {
      final r = await exportHistory(
        widget.repository,
        widget.exporter,
        widget.clock?.call() ?? DateTime.now().millisecondsSinceEpoch,
      );
      status = p(
        r == ArtifactExportOutcome.cancelled
            ? 'cancelled'
            : r == ArtifactExportOutcome.requested
            ? 'requested'
            : 'saved',
      );
    } catch (_) {
      status = p('failed');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    String c(String k) => accountCopy(widget.language, k);
    final tokens = Theme.of(context).extension<TypeFreeTokens>()!;
    final later = Text(
      c('later'),
      style: TextStyle(
        fontSize: 12,
        color: Theme.of(context).colorScheme.onSurfaceVariant,
      ),
    );
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 720),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _Box(
              border: tokens['success'],
              child: _Line(
                icon: Icons.verified_user_outlined,
                title: c('local'),
                subtitle: c('local.d'),
              ),
            ),
            Text(
              c('perm'),
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            _Box(
              child: Column(
                children: [
                  for (final (icon, key) in [
                    (Icons.cloud_sync_outlined, 'cloud'),
                    if (widget.coach == null) (Icons.school_outlined, 'coach'),
                  ])
                    _Line(
                      icon: icon,
                      title: c(key),
                      subtitle: c('off'),
                      trailing: const Switch(value: false, onChanged: null),
                    ),
                  if (widget.coach case final coach? when !widget.kids)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: coach.roleSwitch(widget.language),
                    ),
                  if (widget.coach case final coach?)
                    for (final (icon, key, open) in [
                      (Icons.school_outlined, 'teacher', coach.openTeacher),
                      (Icons.groups_outlined, 'mine', coach.openMyCoaches),
                    ])
                      InkWell(
                        key: ValueKey('coach-$key'),
                        onTap: widget.kids
                            ? null
                            : () => open(context, widget.language),
                        child: _Line(
                          icon: icon,
                          title: coachLine(widget.language, key),
                          subtitle: coachLine(
                            widget.language,
                            widget.kids ? 'kids' : '${key}Hint',
                          ),
                        ),
                      ),
                ],
              ),
            ),
            Text(
              c('backup'),
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            _Box(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  OutlinedButton.icon(
                    key: const ValueKey('data-export'),
                    onPressed: busy ? null : export,
                    icon: const Icon(Icons.download_outlined),
                    label: Text(progressCopy(widget.language, 'export')),
                  ),
                  if (status != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Text(status!, key: const ValueKey('data-status')),
                    ),
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    key: const ValueKey('data-transfer'),
                    onPressed: widget.onTransfer,
                    icon: const Icon(Icons.move_up_outlined),
                    label: Text(transferCopy(widget.language, 'entry')),
                  ),
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    onPressed: null,
                    icon: const Icon(Icons.upload_outlined),
                    label: Text(c('restore')),
                  ),
                  Align(alignment: Alignment.centerRight, child: later),
                ],
              ),
            ),
            _Box(
              border: tokens['danger'],
              child: widget.coach?.auth != null
                  ? ListenableBuilder(
                      listenable: widget.coach!.auth!,
                      builder: (context, _) => _Line(
                        icon: Icons.delete_outline,
                        title: c('delete'),
                        subtitle: coachLine(
                          widget.language,
                          widget.coach!.auth!.signedIn
                              ? 'deleteHint'
                              : 'deleteNone',
                        ),
                        trailing: widget.coach!.auth!.signedIn
                            ? OutlinedButton(
                                key: const ValueKey('coach-delete'),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: tokens['danger'],
                                ),
                                onPressed: () => _deleteAccount(context),
                                child: Text(c('delete')),
                              )
                            : null,
                      ),
                    )
                  : _Line(
                      icon: Icons.delete_outline,
                      title: c('delete'),
                      subtitle: c('delete.d'),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
