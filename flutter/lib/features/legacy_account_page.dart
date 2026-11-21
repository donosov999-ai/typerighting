import 'package:flutter/material.dart';

import '../data/legacy_account_api.dart';
import '../data/legacy_account_repository.dart';
import '../data/local_repository.dart';
import '../data/ui_locale_preview.dart';

String legacyAccountCopy(String language, String key) {
  final translated = uiPreviewCopy(language, 'legacyAccountCopy.$key');
  if (translated != null) return translated;
  const languages = ['ru', 'en', 'es', 'de', 'fr', 'it', 'pt'];
  const copy = <String, List<String>>{
    'title': [
      'Вход по нику и PIN',
      'Sign in with nickname and PIN',
      'Entrar con apodo y PIN',
      'Anmelden mit Nick und PIN',
      'Connexion avec pseudo et PIN',
      'Accesso con nick e PIN',
      'Entrar com apelido e PIN',
    ],
    'nick': ['Ник', 'Nickname', 'Apodo', 'Nick', 'Pseudo', 'Nick', 'Apelido'],
    'pin': ['PIN', 'PIN', 'PIN', 'PIN', 'PIN', 'PIN', 'PIN'],
    'register': [
      'Создать аккаунт',
      'Create account',
      'Crear cuenta',
      'Konto erstellen',
      'Créer un compte',
      'Crea account',
      'Criar conta',
    ],
    'signin': [
      'Войти',
      'Sign in',
      'Entrar',
      'Anmelden',
      'Se connecter',
      'Accedi',
      'Entrar',
    ],
    'signinExisting': [
      'Войти в существующий',
      'Sign in to existing',
      'Entrar en existente',
      'Bestehendes Konto',
      'Compte existant',
      'Account esistente',
      'Conta existente',
    ],
    'nickHint': [
      'От 2 до 16 символов.',
      '2 to 16 characters.',
      'De 2 a 16 caracteres.',
      '2 bis 16 Zeichen.',
      'De 2 à 16 caractères.',
      'Da 2 a 16 caratteri.',
      'De 2 a 16 caracteres.',
    ],
    'pinHint': [
      '4–8 цифр для этого устройства.',
      '4–8 digits for this device.',
      '4–8 dígitos para este dispositivo.',
      '4–8 Ziffern für dieses Gerät.',
      '4–8 chiffres pour cet appareil.',
      '4–8 cifre per questo dispositivo.',
      '4–8 dígitos para este dispositivo.',
    ],
    'sync': [
      'Синхронизировать',
      'Sync now',
      'Sincronizar',
      'Synchronisieren',
      'Synchroniser',
      'Sincronizza',
      'Sincronizar',
    ],
    'logout': [
      'Выйти',
      'Sign out',
      'Salir',
      'Abmelden',
      'Se déconnecter',
      'Esci',
      'Sair',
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
    'delete': [
      'Удалить аккаунт',
      'Delete account',
      'Eliminar cuenta',
      'Konto löschen',
      'Supprimer le compte',
      'Elimina account',
      'Eliminar conta',
    ],
    'confirmDelete': [
      'Удалить аккаунт и его облачные данные? Локальный прогресс останется на устройстве.',
      'Delete the account and its cloud data? Local progress stays on this device.',
      '¿Eliminar la cuenta y sus datos en la nube? El progreso local permanecerá en este dispositivo.',
      'Konto und Cloud-Daten löschen? Der lokale Fortschritt bleibt auf diesem Gerät.',
      'Supprimer le compte et ses données cloud ? La progression locale reste sur cet appareil.',
      'Eliminare account e dati cloud? I progressi locali restano sul dispositivo.',
      'Eliminar a conta e os dados na nuvem? O progresso local fica neste dispositivo.',
    ],
    'offlineTitle': [
      'Сервер сейчас недоступен',
      'Server is currently unavailable',
      'Servidor no disponible',
      'Server derzeit nicht verfügbar',
      'Serveur actuellement indisponible',
      'Server non disponibile',
      'Servidor indisponível',
    ],
    'offlineBody': [
      'Практика работает локально. Ваш прогресс сохраняется на устройстве.',
      'Practice works locally. Your progress is saved on this device.',
      'La práctica funciona localmente. Tu progreso se guarda en el dispositivo.',
      'Das Training funktioniert lokal. Dein Fortschritt bleibt auf diesem Gerät.',
      'La pratique fonctionne localement. Votre progression est enregistrée sur cet appareil.',
      'La pratica funziona localmente. I tuoi progressi sono salvati sul dispositivo.',
      'A prática funciona localmente. Seu progresso é salvo neste dispositivo.',
    ],
    'success': [
      'Готово',
      'Done',
      'Listo',
      'Fertig',
      'Terminé',
      'Fatto',
      'Concluído',
    ],
    'failed': [
      'Не удалось. Проверьте данные и сеть.',
      'Failed. Check your details and network.',
      'Error. Comprueba los datos y la red.',
      'Fehlgeschlagen. Prüfe die Daten und das Netzwerk.',
      'Échec. Vérifiez les données et le réseau.',
      'Non riuscito. Controlla i dati e la rete.',
      'Falhou. Verifica os dados e a rede.',
    ],
  };
  final index = languages.indexOf(language);
  return copy[key]?[index < 0 ? 1 : index] ?? key;
}

class LegacyAccountPanel extends StatefulWidget {
  const LegacyAccountPanel({
    super.key,
    required this.service,
    required this.repository,
    required this.language,
  });

  final LegacyAccountService service;
  final LocalRepository repository;
  final String language;

  @override
  State<LegacyAccountPanel> createState() => _LegacyAccountPanelState();
}

class _LegacyAccountPanelState extends State<LegacyAccountPanel> {
  final nick = TextEditingController();
  final pin = TextEditingController();
  bool busy = false, registerMode = true;
  bool? signedIn;
  String? status;

  @override
  void initState() {
    super.initState();
    widget.service.currentNick().then((value) {
      if (!mounted) return;
      setState(() {
        signedIn = value != null;
        nick.text = value ?? '';
      });
    });
  }

  @override
  void dispose() {
    nick.dispose();
    pin.dispose();
    super.dispose();
  }

  Future<void> run(
    Future<LegacyRpcResult> Function() action, {
    bool signedInOnSuccess = true,
  }) async {
    if (busy) return;
    setState(() => busy = true);
    try {
      final result = await action();
      if (result.ok) {
        await applyLegacyAccountSnapshot(widget.repository, result.progress);
      }
      if (!mounted) return;
      setState(() {
        busy = false;
        if (result.ok) {
          signedIn = signedInOnSuccess;
          if (!signedInOnSuccess) registerMode = false;
        }
        status = legacyAccountCopy(
          widget.language,
          result.ok ? 'success' : 'failed',
        );
        if (result.ok) pin.clear();
      });
    } on Object {
      if (!mounted) return;
      setState(() {
        busy = false;
        status = legacyAccountCopy(widget.language, 'failed');
      });
    }
  }

  Future<void> link(bool register) async {
    if (nick.text.trim().length < 2 || pin.text.length < 4) {
      setState(() => status = legacyAccountCopy(widget.language, 'failed'));
      return;
    }
    await run(
      () => widget.service.link(
        nick: nick.text.trim(),
        pin: pin.text,
        register: register,
        local: legacyAccountSnapshot(widget.repository),
      ),
    );
  }

  Future<void> delete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        content: Text(legacyAccountCopy(widget.language, 'confirmDelete')),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(legacyAccountCopy(widget.language, 'cancel')),
          ),
          FilledButton(
            key: const ValueKey('legacy-delete-confirm'),
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(legacyAccountCopy(widget.language, 'delete')),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await run(widget.service.delete, signedInOnSuccess: false);
  }

  @override
  Widget build(BuildContext context) {
    if (signedIn == null) {
      return const Padding(
        padding: EdgeInsets.all(16),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          legacyAccountCopy(widget.language, 'title'),
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 10),
        if (!signedIn!) ...[
          SegmentedButton<bool>(
            style: SegmentedButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
              textStyle: const TextStyle(fontSize: 13, height: 1.1),
            ),
            segments: [
              ButtonSegment(
                value: true,
                label: Text(legacyAccountCopy(widget.language, 'register')),
              ),
              ButtonSegment(
                value: false,
                label: Text(
                  legacyAccountCopy(widget.language, 'signinExisting'),
                ),
              ),
            ],
            selected: {registerMode},
            onSelectionChanged: busy
                ? null
                : (selection) =>
                      setState(() => registerMode = selection.single),
          ),
          const SizedBox(height: 16),
          TextField(
            key: const ValueKey('legacy-nick'),
            controller: nick,
            enabled: !busy,
            autocorrect: false,
            maxLength: 16,
            decoration: InputDecoration(
              labelText: legacyAccountCopy(widget.language, 'nick'),
              helperText: legacyAccountCopy(widget.language, 'nickHint'),
              prefixIcon: const Icon(Icons.person_outline),
              border: const OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 8),
          TextField(
            key: const ValueKey('legacy-pin'),
            controller: pin,
            enabled: !busy,
            obscureText: true,
            autocorrect: false,
            maxLength: 8,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(
              labelText: legacyAccountCopy(widget.language, 'pin'),
              helperText: legacyAccountCopy(widget.language, 'pinHint'),
              prefixIcon: const Icon(Icons.lock_outline),
              border: const OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              key: ValueKey(registerMode ? 'legacy-register' : 'legacy-login'),
              onPressed: busy ? null : () => link(registerMode),
              child: Text(
                legacyAccountCopy(
                  widget.language,
                  registerMode ? 'register' : 'signin',
                ),
              ),
            ),
          ),
        ] else ...[
          InputDecorator(
            decoration: InputDecoration(
              labelText: legacyAccountCopy(widget.language, 'nick'),
              prefixIcon: const Icon(Icons.person_outline),
              border: const OutlineInputBorder(),
            ),
            child: Text(nick.text, key: const ValueKey('legacy-current-nick')),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              key: const ValueKey('legacy-sync'),
              onPressed: busy
                  ? null
                  : () => run(
                      () => widget.service.autoSync(
                        legacyAccountSnapshot(widget.repository),
                      ),
                    ),
              icon: const Icon(Icons.sync),
              label: Text(legacyAccountCopy(widget.language, 'sync')),
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              key: const ValueKey('legacy-logout'),
              onPressed: busy
                  ? null
                  : () async {
                      await widget.service.logout();
                      if (!mounted) return;
                      setState(() {
                        signedIn = false;
                        registerMode = false;
                        status = null;
                      });
                    },
              icon: const Icon(Icons.logout),
              label: Text(legacyAccountCopy(widget.language, 'logout')),
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              key: const ValueKey('legacy-delete'),
              onPressed: busy ? null : delete,
              style: OutlinedButton.styleFrom(
                foregroundColor: Theme.of(context).colorScheme.error,
                side: BorderSide(color: Theme.of(context).colorScheme.error),
              ),
              icon: const Icon(Icons.delete_outline),
              label: Text(legacyAccountCopy(widget.language, 'delete')),
            ),
          ),
        ],
        if (status != null)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(status!, key: const ValueKey('legacy-status')),
          ),
      ],
    );
  }
}
