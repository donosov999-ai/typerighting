import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';

import '../data/world_competitions.dart';
import '../data/ui_locale_preview.dart';

const typeracerUrl = 'https://play.typeracer.com/';
const _languages = ['ru', 'en', 'es', 'de', 'fr', 'it', 'pt'];
const _copy = <String, List<String>>{
  'title': [
    'Мировые соревнования',
    'World competitions',
    'Competiciones mundiales',
    'Weltweite Wettbewerbe',
    'Compétitions mondiales',
    'Competizioni mondiali',
    'Competições mundiais',
  ],
  'external': [
    'TypeRacer · внешняя площадка',
    'TypeRacer · external service',
    'TypeRacer · servicio externo',
    'TypeRacer · externer Dienst',
    'TypeRacer · service externe',
    'TypeRacer · servizio esterno',
    'TypeRacer · serviço externo',
  ],
  'participation': [
    'Для участия откроется TypeRacer. Результаты TypeFree не отправляются в их зачёт.',
    'Participation opens TypeRacer. TypeFree results are not submitted to its rankings.',
    'La participación abre TypeRacer. Los resultados de TypeFree no se envían a su clasificación.',
    'Zur Teilnahme wird TypeRacer geöffnet. TypeFree-Ergebnisse werden nicht an dessen Rangliste gesendet.',
    'La participation ouvre TypeRacer. Les résultats de TypeFree ne sont pas envoyés à son classement.',
    'La partecipazione apre TypeRacer. I risultati di TypeFree non vengono inviati alla sua classifica.',
    'A participação abre o TypeRacer. Os resultados do TypeFree não são enviados para a classificação.',
  ],
  'unconfigured': [
    'Сервис пока не подключён. Перейти к соревнованиям можно на официальном сайте.',
    'The service is not configured yet. You can still open the official competitions site.',
    'El servicio aún no está configurado. Puedes abrir el sitio oficial de competiciones.',
    'Der Dienst ist noch nicht eingerichtet. Die offizielle Wettbewerbsseite kann geöffnet werden.',
    'Le service n’est pas encore configuré. Vous pouvez ouvrir le site officiel des compétitions.',
    'Il servizio non è ancora configurato. Puoi aprire il sito ufficiale delle competizioni.',
    'O serviço ainda não está configurado. Você pode abrir o site oficial das competições.',
  ],
  'loadError': [
    'Не удалось загрузить соревнования. Проверьте подключение.',
    'Could not load competitions. Check your connection.',
    'No se pudieron cargar las competiciones. Comprueba la conexión.',
    'Wettbewerbe konnten nicht geladen werden. Verbindung prüfen.',
    'Impossible de charger les compétitions. Vérifiez la connexion.',
    'Impossibile caricare le competizioni. Controlla la connessione.',
    'Não foi possível carregar as competições. Verifique a conexão.',
  ],
  'retry': [
    'Повторить',
    'Retry',
    'Reintentar',
    'Erneut versuchen',
    'Réessayer',
    'Riprova',
    'Tentar novamente',
  ],
  'empty': [
    'Соревнования не найдены.',
    'No competitions found.',
    'No se encontraron competiciones.',
    'Keine Wettbewerbe gefunden.',
    'Aucune compétition trouvée.',
    'Nessuna competizione trovata.',
    'Nenhuma competição encontrada.',
  ],
  'participate': [
    'Участвовать на TypeRacer',
    'Participate on TypeRacer',
    'Participar en TypeRacer',
    'Bei TypeRacer teilnehmen',
    'Participer sur TypeRacer',
    'Partecipa su TypeRacer',
    'Participar no TypeRacer',
  ],
  'results': [
    'Результаты игрока',
    'Player results',
    'Resultados del jugador',
    'Ergebnisse des Spielers',
    'Résultats du joueur',
    'Risultati del giocatore',
    'Resultados do jogador',
  ],
  'ownership': [
    'Публичный поиск по имени не подтверждает владение аккаунтом.',
    'A public name search does not verify account ownership.',
    'La búsqueda pública no verifica la propiedad de la cuenta.',
    'Eine öffentliche Namenssuche bestätigt nicht den Kontobesitz.',
    'Une recherche publique ne vérifie pas la propriété du compte.',
    'La ricerca pubblica non conferma la proprietà dell’account.',
    'A pesquisa pública não confirma a propriedade da conta.',
  ],
  'username': [
    'Имя игрока TypeRacer',
    'TypeRacer username',
    'Usuario de TypeRacer',
    'TypeRacer-Benutzername',
    'Identifiant TypeRacer',
    'Nome utente TypeRacer',
    'Utilizador do TypeRacer',
  ],
  'show': [
    'Показать результаты',
    'Show results',
    'Mostrar resultados',
    'Ergebnisse anzeigen',
    'Afficher les résultats',
    'Mostra risultati',
    'Mostrar resultados',
  ],
  'invalidUsername': [
    'Введите имя латинскими буквами, цифрами или с подчёркиванием.',
    'Use Latin letters, digits or underscore.',
    'Usa letras latinas, números o guion bajo.',
    'Lateinische Buchstaben, Ziffern oder Unterstrich verwenden.',
    'Utilisez des lettres latines, chiffres ou un tiret bas.',
    'Usa lettere latine, numeri o trattino basso.',
    'Use letras latinas, números ou sublinhado.',
  ],
  'resultsError': [
    'Результаты недоступны. Попробуйте позже.',
    'Results unavailable. Try again later.',
    'Resultados no disponibles. Inténtalo más tarde.',
    'Ergebnisse nicht verfügbar. Später erneut versuchen.',
    'Résultats indisponibles. Réessayez plus tard.',
    'Risultati non disponibili. Riprova più tardi.',
    'Resultados indisponíveis. Tente novamente mais tarde.',
  ],
  'noResults': [
    'Результатов не найдено.',
    'No results found.',
    'No se encontraron resultados.',
    'Keine Ergebnisse gefunden.',
    'Aucun résultat trouvé.',
    'Nessun risultato trovato.',
    'Nenhum resultado encontrado.',
  ],
  'openError': [
    'Не удалось открыть TypeRacer.',
    'Could not open TypeRacer.',
    'No se pudo abrir TypeRacer.',
    'TypeRacer konnte nicht geöffnet werden.',
    'Impossible d’ouvrir TypeRacer.',
    'Impossibile aprire TypeRacer.',
    'Não foi possível abrir o TypeRacer.',
  ],
  'updated': [
    'Обновлено',
    'Updated',
    'Actualizado',
    'Aktualisiert',
    'Mis à jour',
    'Aggiornato',
    'Atualizado',
  ],
  'unauthorized': [
    'Сервис не принял авторизацию. Попробуйте позже.',
    'The service did not accept authorization. Try again later.',
    'El servicio no aceptó la autorización. Inténtalo más tarde.',
    'Der Dienst hat die Autorisierung abgelehnt. Später erneut versuchen.',
    'Le service a refusé l’autorisation. Réessayez plus tard.',
    'Il servizio non ha accettato l’autorizzazione. Riprova più tardi.',
    'O serviço não aceitou a autorização. Tente novamente mais tarde.',
  ],
  'forbidden': [
    'Доступ к данным TypeRacer ограничен.',
    'Access to TypeRacer data is restricted.',
    'El acceso a los datos de TypeRacer está restringido.',
    'Der Zugriff auf TypeRacer-Daten ist eingeschränkt.',
    'L’accès aux données TypeRacer est limité.',
    'L’accesso ai dati di TypeRacer è limitato.',
    'O acesso aos dados do TypeRacer está restrito.',
  ],
  'rateLimited': [
    'Слишком много запросов. Данные появятся после паузы.',
    'Too many requests. Data will be available after a pause.',
    'Demasiadas solicitudes. Los datos estarán disponibles después de una pausa.',
    'Zu viele Anfragen. Die Daten sind nach einer Pause verfügbar.',
    'Trop de requêtes. Les données seront disponibles après une pause.',
    'Troppe richieste. I dati saranno disponibili dopo una pausa.',
    'Muitas solicitações. Os dados estarão disponíveis após uma pausa.',
  ],
  'invalidResponse': [
    'TypeRacer вернул неподдерживаемый ответ.',
    'TypeRacer returned an unsupported response.',
    'TypeRacer devolvió una respuesta no compatible.',
    'TypeRacer hat eine nicht unterstützte Antwort gesendet.',
    'TypeRacer a renvoyé une réponse non prise en charge.',
    'TypeRacer ha restituito una risposta non supportata.',
    'O TypeRacer retornou uma resposta incompatível.',
  ],
};

String worldCopy(String language, String key) {
  final translated = uiPreviewCopy(language, 'worldCopy.$key');
  if (translated != null) return translated;
  final index = _languages.indexOf(language);
  return _copy[key]?[index < 0 ? 1 : index] ?? key;
}

class WorldCompetitionsPage extends StatefulWidget {
  const WorldCompetitionsPage({
    super.key,
    required this.language,
    this.apiBase = worldApiBase,
    this.service,
    this.client,
    this.openExternal,
  });
  final String language, apiBase;
  final WorldCompetitionsService? service;
  final http.Client? client;
  final Future<bool> Function(Uri)? openExternal;

  @override
  State<WorldCompetitionsPage> createState() => _WorldCompetitionsPageState();
}

class _WorldCompetitionsPageState extends State<WorldCompetitionsPage> {
  late final WorldCompetitionsService service;
  final user = TextEditingController();
  WorldData<WorldCompetition>? competitions;
  WorldData<WorldRaceResult>? races;
  WorldErrorKind? error, raceError;
  bool loading = false, searching = false;
  int loadGeneration = 0, searchGeneration = 0;

  String tr(String key) => worldCopy(widget.language, key);

  @override
  void initState() {
    super.initState();
    service =
        widget.service ??
        WorldCompetitionsService(
          apiBase: widget.apiBase,
          client: widget.client,
        );
    load();
  }

  @override
  void dispose() {
    loadGeneration++;
    searchGeneration++;
    if (widget.service == null) service.dispose();
    user.dispose();
    super.dispose();
  }

  Future<void> load() async {
    final generation = ++loadGeneration;
    setState(() {
      loading = true;
      error = null;
    });
    try {
      final result = await service.competitions();
      if (mounted && generation == loadGeneration) {
        setState(() => competitions = result);
      }
    } on WorldCompetitionsException catch (e) {
      if (mounted && generation == loadGeneration) {
        setState(() {
          competitions = null;
          error = e.kind;
        });
      }
    } on Object {
      if (mounted && generation == loadGeneration) {
        setState(() {
          competitions = null;
          error = WorldErrorKind.unavailable;
        });
      }
    } finally {
      if (mounted && generation == loadGeneration) {
        setState(() => loading = false);
      }
    }
  }

  Future<void> search() async {
    final generation = ++searchGeneration;
    setState(() {
      searching = true;
      raceError = null;
      races = null;
    });
    try {
      final result = await service.races(user.text);
      if (mounted && generation == searchGeneration) {
        setState(() => races = result);
      }
    } on WorldCompetitionsException catch (e) {
      if (mounted && generation == searchGeneration) {
        setState(() => raceError = e.kind);
      }
    } on Object {
      if (mounted && generation == searchGeneration) {
        setState(() => raceError = WorldErrorKind.unavailable);
      }
    } finally {
      if (mounted && generation == searchGeneration) {
        setState(() => searching = false);
      }
    }
  }

  Future<void> openSite() async {
    final uri = Uri.parse(typeracerUrl);
    try {
      final ok =
          await (widget.openExternal?.call(uri) ??
              launchUrl(uri, mode: LaunchMode.externalApplication));
      if (!ok && mounted) throw StateError('launch');
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(tr('openError'))));
      }
    }
  }

  String errorText(WorldErrorKind kind, {bool results = false}) =>
      switch (kind) {
        WorldErrorKind.unconfigured => tr('unconfigured'),
        WorldErrorKind.invalidUsername => tr('invalidUsername'),
        WorldErrorKind.unauthorized => tr('unauthorized'),
        WorldErrorKind.forbidden => tr('forbidden'),
        WorldErrorKind.rateLimited => tr('rateLimited'),
        WorldErrorKind.invalidResponse => tr('invalidResponse'),
        WorldErrorKind.unavailable => tr(
          results ? 'resultsError' : 'loadError',
        ),
      };

  String formatDate(DateTime? value) {
    if (value == null) return '—';
    final d = value.toLocal();
    return '${d.day.toString().padLeft(2, '0')}.${d.month.toString().padLeft(2, '0')}.${d.year} ${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(tr('title'))),
    body: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 950),
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.public,
                          color: Theme.of(context).colorScheme.primary,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            tr('external'),
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(tr('participation')),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            if (loading)
              const Center(child: CircularProgressIndicator())
            else if (error != null)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        errorText(error!),
                        key: const ValueKey('world-error'),
                      ),
                      if (error != WorldErrorKind.unconfigured)
                        TextButton(onPressed: load, child: Text(tr('retry'))),
                    ],
                  ),
                ),
              )
            else if (competitions != null && competitions!.items.isEmpty)
              Text(tr('empty'))
            else if (competitions != null)
              LayoutBuilder(
                builder: (context, constraints) {
                  final width = constraints.maxWidth;
                  final columns = width >= 720 ? 3 : (width >= 460 ? 2 : 1);
                  final cardWidth = (width - (columns - 1) * 12) / columns;
                  return Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    children: [
                      for (final competition in competitions!.items)
                        SizedBox(
                          width: cardWidth,
                          child: Card(
                            margin: EdgeInsets.zero,
                            child: ListTile(
                              leading: const Icon(Icons.flag_outlined),
                              title: Text(competition.name),
                              subtitle: Text(
                                '${formatDate(competition.startsAt)} – ${formatDate(competition.endsAt)}',
                              ),
                            ),
                          ),
                        ),
                    ],
                  );
                },
              ),
            if (competitions != null) ...[
              const SizedBox(height: 8),
              Text(
                '${tr('updated')}: ${formatDate(competitions!.fetchedAt)}',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
            const SizedBox(height: 12),
            FilledButton.icon(
              key: const ValueKey('open-typeracer'),
              onPressed: openSite,
              icon: const Icon(Icons.open_in_new),
              label: Text(tr('participate')),
            ),
            const SizedBox(height: 28),
            Text(tr('results'), style: Theme.of(context).textTheme.titleLarge),
            Text(tr('ownership')),
            const SizedBox(height: 12),
            TextField(
              key: const ValueKey('world-player'),
              controller: user,
              autocorrect: false,
              decoration: InputDecoration(labelText: tr('username')),
              onSubmitted: (_) => search(),
            ),
            const SizedBox(height: 8),
            OutlinedButton(
              onPressed: searching || !service.configured ? null : search,
              child: Text(tr('show')),
            ),
            if (searching) const Center(child: CircularProgressIndicator()),
            if (raceError != null) Text(errorText(raceError!, results: true)),
            if (races != null && races!.items.isEmpty) Text(tr('noResults')),
            if (races != null)
              for (final race in races!.items)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.emoji_events_outlined),
                  title: Text(
                    '${race.wpm.round()} WPM${race.accuracy == null ? '' : ' · ${race.accuracy!.round()}%'}',
                  ),
                  subtitle: Text(
                    [
                      if (race.raceNumber != null) '№ ${race.raceNumber}',
                      if (race.playedAt != null) formatDate(race.playedAt),
                    ].join(' · '),
                  ),
                ),
          ],
        ),
      ),
    ),
  );
}
