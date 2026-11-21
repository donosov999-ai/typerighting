import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../data/key_statistics_store.dart';
import '../data/local_repository.dart';
import '../data/online_api.dart';
import '../design_system/templates.dart';
import '../domain/competition.dart';
import '../domain/key_statistics.dart';
import 'keyboard_guide.dart';
import 'practice_widgets.dart';
import 'world_competitions_page.dart';
import '../data/ui_locale_preview.dart';

class CompetitionPage extends StatefulWidget {
  const CompetitionPage({
    super.key,
    required this.repository,
    required this.keyStatistics,
    required this.language,
    this.uiLanguage,
    required this.profile,
    required this.keyboard,
    required this.tr,
    required this.onExit,
    required this.onSaved,
    this.clock,
    this.onTyping,
    this.online,
    this.socialEnabled = false,
  });
  final LocalRepository repository;
  final KeyStatisticsStore keyStatistics;
  final String? uiLanguage;
  final String language, profile;
  final KeyboardModel keyboard;
  final String Function(String) tr;
  final VoidCallback onExit;
  final VoidCallback? onTyping;
  final int Function()? clock;
  final TypeFreeOnlineService? online;
  final bool socialEnabled;
  final Future<void> Function(Map<String, dynamic>, List<Map<String, dynamic>>)
  onSaved;
  @override
  State<CompetitionPage> createState() => CompetitionPageState();
}

class CompetitionPageState extends State<CompetitionPage> {
  final entry = TextEditingController(),
      focus = FocusNode(),
      nickController = TextEditingController();
  CompetitionSession? engine;
  bool onlineBusy = false, onlineFailed = false, copied = false;
  bool onlineLeague = false, challengeSetup = false;
  String onlineTitle = '', challengeUrl = '', challengeFrom = '';
  num? challengeTarget;
  List<Map<String, dynamic>> onlineRows = [];
  String previous = '', id = '';
  bool ignore = false, saving = false, saved = false;
  String? error;
  RecordedHistory? captured;
  Map<String, dynamic>? point;
  Timer? ghostTimer;
  List<CompetitionTick> ghost = [];
  int ghostPosition = 0;
  int now() => widget.clock?.call() ?? DateTime.now().millisecondsSinceEpoch;
  Map<String, dynamic> get best {
    final raw = (widget.repository.data['legacy'] as Map)['tr_compete'];
    return raw is String
        ? Map<String, dynamic>.from(jsonDecode(raw) as Map)
        : {};
  }

  Map<String, dynamic>? storedReplay(String discipline) {
    Map<String, dynamic>? latest;
    for (final raw in widget.repository.data['sessions'] as List) {
      if (raw is! Map ||
          raw['t'] is! num ||
          raw['mode'] != 'compete' ||
          raw['profile'] != widget.profile ||
          raw['exercise'] != discipline ||
          raw['contentLanguage'] != competitionLanguage(widget.language)) {
        continue;
      }
      final pattern = raw['pattern'], ticks = raw['timeline'];
      if (pattern is! String ||
          pattern.isEmpty ||
          pattern.length > 16000 ||
          ticks is! List ||
          ticks.isEmpty ||
          ticks.length > 5000) {
        continue;
      }
      var previousTime = -1;
      var valid = true;
      for (final tick in ticks) {
        if (tick is! Map ||
            tick['c'] is! String ||
            (tick['c'] as String).length != 1 ||
            tick['t'] is! int ||
            (tick['t'] as int) < previousTime ||
            (tick['t'] as int) < 0) {
          valid = false;
          break;
        }
        previousTime = tick['t'] as int;
      }
      if (valid) {
        final recorded = ticks
            .map(
              (tick) => CompetitionTick(tick['c'] as String, tick['t'] as int),
            )
            .toList();
        // Partial recordings (including the 5000-key cap) cannot reproduce a
        // completed race. Keep the record but do not offer it as a full ghost.
        valid =
            competitionReplayPosition(pattern, recorded, previousTime) ==
            pattern.length;
      }
      if (valid &&
          (latest == null || (raw['t'] as num) > (latest['t'] as num))) {
        latest = Map<String, dynamic>.from(raw);
      }
    }
    return latest;
  }

  @override
  void initState() {
    super.initState();
    entry.addListener(edit);
    final prefs = widget.repository.data['prefs'] as Map;
    nickController.text =
        (prefs['certificateName_${widget.profile}'] ??
                prefs['legacyCertificateName'] ??
                'Anon')
            .toString();
  }

  @override
  void didUpdateWidget(covariant CompetitionPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.language != widget.language ||
        oldWidget.profile != widget.profile) {
      if (engine != null && engine!.result == null) {
        widget.keyStatistics.recorder.discardSession();
      }
      ghostTimer?.cancel();
      engine = null;
      ghost = [];
      clearInput();
    }
  }

  void clearInput() {
    ignore = true;
    previous = '';
    entry.clear();
    ignore = false;
  }

  void start(String discipline, {Map<String, dynamic>? replay}) {
    widget.keyStatistics.recorder.discardSession();
    ghostTimer?.cancel();
    setState(() {
      onlineTitle = '';
      onlineLeague = false;
      onlineRows = [];
      challengeSetup = false;
      challengeUrl = '';
      challengeTarget = null;
      challengeFrom = '';
      onlineFailed = false;
      copied = false;
      id =
          'compete-${DateTime.now().microsecondsSinceEpoch}-${Random().nextInt(0x7fffffff)}';
      ghost = replay == null
          ? []
          : (replay['timeline'] as List)
                .map((t) => CompetitionTick(t['c'] as String, t['t'] as int))
                .toList();
      ghostPosition = 0;
      engine = CompetitionSession(
        discipline: discipline,
        language: widget.language,
        clock: now,
        previousBest:
            (best['${discipline}_${competitionLanguage(widget.language)}']
                as num?) ??
            0,
        pattern: replay?['pattern'] as String?,
        record: (ch, ok, at) {
          final key = widget.keyboard.hit(
            ch,
            ru: competitionLanguage(widget.language) == 'ru',
          )?['id'];
          if (key is String) widget.keyStatistics.record(key, ok, at);
        },
      );
      saving = false;
      saved = false;
      error = null;
      captured = null;
      point = null;
      clearInput();
    });
    if (ghost.isNotEmpty) {
      ghostTimer = Timer.periodic(const Duration(milliseconds: 50), (_) {
        final race = engine;
        if (!mounted || race == null || race.result != null) {
          ghostTimer?.cancel();
          return;
        }
        final pos = race.startedAt == 0
            ? 0
            : competitionReplayPosition(
                race.typing.pattern,
                ghost,
                now() - race.startedAt,
              );
        if (ghostPosition != pos) setState(() => ghostPosition = pos);
      });
    }
    focus.requestFocus();
  }

  void edit() {
    if (ignore ||
        saving ||
        engine == null ||
        engine!.result != null ||
        entry.value.composing.isValid && !entry.value.composing.isCollapsed) {
      return;
    }
    final text = entry.text;
    if (text == previous) return;
    if (!text.startsWith(previous)) {
      ignore = true;
      entry.value = TextEditingValue(
        text: previous,
        selection: TextSelection.collapsed(offset: previous.length),
      );
      ignore = false;
      return;
    }
    widget.onTyping?.call();
    for (var i = previous.length; i < text.length; i++) {
      engine!.press(
        widget.keyboard.bridge(text[i], engine!.typing.expected ?? ''),
      );
      if (engine!.result != null) {
        ghostTimer?.cancel();
        unawaited(finishAndSave());
        break;
      }
    }
    previous = text;
    setState(() {});
  }

  Future<bool> finishAndSave() async {
    if (saving) return false;
    if (saved) return true;
    final race = engine, result = engine?.result;
    if (race == null || result == null) {
      try {
        await widget.keyStatistics.flush();
        return true;
      } catch (_) {
        if (mounted) {
          setState(
            () => error = competitionCopy(
              widget.uiLanguage ?? widget.language,
              'saveError',
            ),
          );
        }
        return false;
      }
    }
    captured ??= widget.keyStatistics.recorder.take(now());
    final record = captured!;
    point ??= {
      'id': id,
      'exercise': race.discipline,
      'title': widget.tr('comp.${race.discipline}'),
      'language': widget.language,
      'contentLanguage': race.language,
      'profile': widget.profile,
      'mode': 'compete',
      'difficulty': '${race.language}/${race.discipline}',
      't': now(),
      'wpm': result.wpm,
      'accuracy': result.accuracy,
      'errors': result.errors,
      'elapsedMs': result.elapsedMs,
      'len': record.len,
      'errKeys': record.errorKeys,
      'medal': result.medal,
      'pattern': race.typing.pattern,
      'timeline': race.timeline.map((t) => t.toJson()).toList(),
    };
    final earlier = List<Map<String, dynamic>>.from(
      widget.repository.data['sessions'] as List,
    );
    var fresh = false;
    if (mounted) {
      setState(() {
        saving = true;
        error = null;
      });
    }
    try {
      await widget.keyStatistics.commit((doc) {
        final rows = doc['sessions'] as List, legacy = doc['legacy'] as Map;
        if (rows.any((r) => r['id'] == id)) return;
        final records = legacy['tr_compete'] is String
            ? Map<String, dynamic>.from(
                jsonDecode(legacy['tr_compete'] as String) as Map,
              )
            : <String, dynamic>{};
        // Compare inside the transaction; an old captured snapshot cannot lower a record.
        if (result.accuracy >= 90 &&
            result.wpm > ((records[race.bestKey] as num?) ?? 0)) {
          records[race.bestKey] = result.wpm;
          legacy['tr_compete'] = jsonEncode(records);
        }
        // Retain the completed race/replay even if source pushHistory is ineligible.
        // The legacy history still follows its >=10 physical-key, positive-WPM gate.
        rows.add(point!);
        fresh = true;
        if (record.eligible(result.wpm)) {
          final history = legacy['tr_history'] is String
              ? List<dynamic>.from(
                  jsonDecode(legacy['tr_history'] as String) as List,
                )
              : <dynamic>[];
          history.add(
            record.point(result.wpm, result.accuracy, point!['t'] as int),
          );
          legacy['tr_history'] = jsonEncode(
            history.length > 300
                ? history.sublist(history.length - 300)
                : history,
          );
        }
      });
      saved = true;
      if (fresh) {
        try {
          await widget.onSaved(point!, earlier);
        } catch (_) {
          /* Optional companion. */
        }
        unawaited(submitLeague());
      }
      return true;
    } catch (_) {
      error = competitionCopy(
        widget.uiLanguage ?? widget.language,
        'saveError',
      );
      return false;
    } finally {
      saving = false;
      if (mounted) setState(() {});
    }
  }

  Future<void> openChallenge(String id) async {
    final online = widget.online;
    if (online == null || onlineBusy) return;
    setState(() {
      onlineBusy = true;
      onlineFailed = false;
    });
    final challenge = await online.challenge(id);
    final discipline = challenge?['discipline'];
    if (challenge == null || !competitionDisciplines.contains(discipline)) {
      if (mounted) {
        setState(() {
          onlineBusy = false;
          onlineFailed = true;
        });
      }
      return;
    }
    final replayId = challenge['replay_id'];
    final replay = replayId is String && replayId.isNotEmpty
        ? await online.replay(replayId)
        : null;
    start(discipline as String, replay: replay);
    if (!mounted) return;
    setState(() {
      challengeTarget = challenge['target_wpm'] as num?;
      challengeFrom = challenge['from_nick']?.toString() ?? '';
      onlineBusy = false;
    });
  }

  Future<void> submitLeague() async {
    final online = widget.online, result = point;
    if (online == null ||
        result == null ||
        !widget.socialEnabled ||
        widget.profile == 'kids') {
      return;
    }
    await online.submitLeague(
      nick: nickController.text.trim().isEmpty
          ? 'Anon'
          : nickController.text.trim(),
      discipline: result['exercise'] as String,
      language: result['contentLanguage'] as String,
      wpm: result['wpm'] as num,
      accuracy: result['accuracy'] as num,
    );
  }

  Future<void> openLeaderboard() async {
    final online = widget.online;
    if (online == null || onlineBusy) return;
    setState(() {
      onlineBusy = true;
      onlineFailed = false;
    });
    final discipline = point?['exercise'] as String? ?? 'sprint';
    final language =
        point?['contentLanguage'] as String? ??
        competitionLanguage(widget.language);
    final rows = await online.leaderboard(
      discipline: discipline,
      language: language,
    );
    if (!mounted) return;
    setState(() {
      onlineRows = rows;
      onlineTitle = competitionCopy(
        widget.uiLanguage ?? widget.language,
        'leaderboardTitle',
      );
      onlineLeague = false;
      onlineBusy = false;
    });
  }

  Future<void> openLeague() async {
    final online = widget.online;
    if (online == null || onlineBusy) return;
    setState(() {
      onlineBusy = true;
      onlineFailed = false;
    });
    final discipline = point?['exercise'] as String? ?? 'sprint';
    final language =
        point?['contentLanguage'] as String? ??
        competitionLanguage(widget.language);
    final rows = await online.leagueBoard(
      discipline: discipline,
      language: language,
    );
    if (!mounted) return;
    setState(() {
      onlineRows = rows;
      onlineTitle = competitionCopy(
        widget.uiLanguage ?? widget.language,
        'leagueTitle',
      );
      onlineLeague = true;
      onlineBusy = false;
    });
  }

  Future<void> publishLeaderboard() async {
    final online = widget.online, result = point;
    if (online == null ||
        result == null ||
        onlineBusy ||
        !widget.socialEnabled ||
        widget.profile == 'kids') {
      return;
    }
    final nick = nickController.text.trim();
    if (nick.length < 2) {
      setState(() => onlineFailed = true);
      return;
    }
    setState(() {
      onlineBusy = true;
      onlineFailed = false;
    });
    final ok = await online.submitLeaderboard({
      'name': nick,
      'discipline': result['exercise'],
      'lang': result['contentLanguage'],
      'wpm': result['wpm'],
      'accuracy': result['accuracy'],
      'ms': result['elapsedMs'],
    });
    if (!mounted) return;
    if (ok) {
      await widget.repository.transaction((doc) {
        (doc['prefs'] as Map)['certificateName_${widget.profile}'] = nick;
      });
      onlineBusy = false;
      await openLeaderboard();
    } else {
      setState(() {
        onlineBusy = false;
        onlineFailed = true;
      });
    }
  }

  Future<void> createChallenge() async {
    final online = widget.online, result = point;
    if (online == null || result == null || onlineBusy) return;
    setState(() {
      onlineBusy = true;
      onlineFailed = false;
      copied = false;
    });
    final replayId = await online.saveReplay(
      nick: nickController.text.trim().isEmpty
          ? 'Anon'
          : nickController.text.trim(),
      discipline: result['exercise'] as String,
      language: result['contentLanguage'] as String,
      wpm: result['wpm'] as num,
      accuracy: result['accuracy'] as num,
      timeline: result['timeline'] as List,
    );
    final id = await online.createChallenge(
      nick: nickController.text.trim().isEmpty
          ? 'Anon'
          : nickController.text.trim(),
      discipline: result['exercise'] as String,
      language: result['contentLanguage'] as String,
      target: result['wpm'] as num,
      accuracy: result['accuracy'] as num,
      replayId: replayId,
    );
    if (!mounted) return;
    setState(() {
      challengeUrl = id == null ? '' : TypeFreeOnlineService.challengeUrl(id);
      onlineFailed = id == null;
      onlineBusy = false;
    });
  }

  @override
  void dispose() {
    if (engine != null && engine!.result == null) {
      widget.keyStatistics.recorder.discardSession();
    }
    ghostTimer?.cancel();
    entry.removeListener(edit);
    entry.dispose();
    nickController.dispose();
    focus.dispose();
    super.dispose();
  }

  List<String> get _alpha => competitionContent(
    'alpha_fwd',
    widget.language,
  ).split('').where((c) => c.trim().isNotEmpty).toList();

  @override
  Widget build(BuildContext context) {
    final race = engine, result = engine?.result;
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1000),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (race == null && onlineTitle.isEmpty && !challengeSetup) ...[
              Text(
                widget.tr(
                  widget.socialEnabled
                      ? 'compete.intro'
                      : 'compete.intro.store',
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: OutlinedButton.icon(
                  key: const ValueKey('world-competitions-open'),
                  icon: const Icon(Icons.public),
                  label: Text(
                    worldCopy(widget.uiLanguage ?? widget.language, 'title'),
                  ),
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => WorldCompetitionsPage(
                        language: widget.uiLanguage ?? widget.language,
                      ),
                    ),
                  ),
                ),
              ),
              if (widget.socialEnabled && widget.online != null)
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    OutlinedButton(
                      key: const ValueKey('competition-board'),
                      onPressed: onlineBusy ? null : openLeaderboard,
                      child: Text(widget.tr('comp.leaderboard')),
                    ),
                    if (widget.profile != 'kids')
                      OutlinedButton(
                        key: const ValueKey('competition-league'),
                        onPressed: onlineBusy ? null : openLeague,
                        child: Text(widget.tr('comp.league')),
                      ),
                  ],
                ),
              if (widget.language != 'en' && widget.language != 'ru')
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Text(
                    competitionCopy(
                      widget.uiLanguage ?? widget.language,
                      'english',
                    ),
                  ),
                ),
              const SizedBox(height: 8),
              // E1: a tile per discipline, a preview of what is typed and
              // the personal best on the right (local, this device only).
              for (final d in competitionDisciplines)
                _DisciplineRow(
                  key: ValueKey('competition-$d'),
                  accentBadge: d == 'alpha_fwd' || d == 'sprint',
                  badge: const {
                    'alpha_fwd': 'АБ',
                    'alpha_rev': 'ЯА',
                    'words': 'Tt',
                    'digits': '123',
                  }[d],
                  title: widget.tr('comp.$d'),
                  preview: d == 'alpha_fwd'
                      ? '${_alpha.take(4).join(' ')} … ${_alpha.last}'
                      : d == 'alpha_rev'
                      ? '${_alpha.reversed.take(4).join(' ')} … ${_alpha.first}'
                      : d == 'digits'
                      ? '0 1 2 3 4 5 6 7 8 9'
                      : widget.tr('comp.hint'),
                  bestLabel: widget.tr('comp.best'),
                  best: best['${d}_${competitionLanguage(widget.language)}']
                      ?.toString(),
                  unit: widget.tr('st.wpm'),
                  onTap: () => start(d),
                  replay: storedReplay(d) == null
                      ? null
                      : IconButton(
                          key: ValueKey('stored-replay-$d'),
                          tooltip: competitionCopy(
                            widget.uiLanguage ?? widget.language,
                            'ghost',
                          ),
                          icon: const Icon(Icons.replay),
                          onPressed: () => start(d, replay: storedReplay(d)),
                        ),
                ),
            ] else if (race != null && !challengeSetup) ...[
              Wrap(
                spacing: 12,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    widget.tr('comp.${race.discipline}'),
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  OutlinedButton(
                    onPressed: saving
                        ? null
                        : () async {
                            if (await finishAndSave() && mounted) {
                              if (engine?.result == null) {
                                widget.keyStatistics.recorder.discardSession();
                              }
                              ghostTimer?.cancel();
                              setState(() => engine = null);
                            }
                          },
                    child: Text(widget.tr('nav.tomap')),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              if (result == null) ...[
                Text(widget.tr('comp.hint')),
                const SizedBox(height: 8),
                // E2: live time, speed, accuracy and the personal best.
                Builder(
                  builder: (context) {
                    final tokens = Theme.of(context)
                        .extension<TypeFreeTokens>()!;
                    final muted = Theme.of(context)
                        .colorScheme
                        .onSurfaceVariant;
                    final stats = race.typing.stats;
                    final record =
                        best['${race.discipline}_${competitionLanguage(widget.language)}'];
                    Widget cell(String label, String value) => Expanded(
                      child: Column(
                        children: [
                          Text(
                            label,
                            textAlign: TextAlign.center,
                            style: TextStyle(fontSize: 11.5, color: muted),
                          ),
                          Text(
                            value,
                            maxLines: 1,
                            style: const TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    );
                    return Container(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      decoration: BoxDecoration(
                        color: tokens['raisedSurface'],
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: tokens['border']),
                      ),
                      child: Row(
                        children: [
                          cell(
                            competitionCopy(
                              widget.uiLanguage ?? widget.language,
                              'time',
                            ),
                            '${(stats.elapsedMs / 1000).toStringAsFixed(1)} s',
                          ),
                          cell(widget.tr('st.wpm'), '${stats.wpm}'),
                          cell(widget.tr('st.accuracy'), '${stats.accuracy}%'),
                          cell(widget.tr('comp.best'), '${record ?? '—'}'),
                        ],
                      ),
                    );
                  },
                ),
                const SizedBox(height: 8),
                if (ghost.isNotEmpty) ...[
                  Text(
                    competitionCopy(
                      widget.uiLanguage ?? widget.language,
                      'ghost',
                    ),
                  ),
                  LinearProgressIndicator(
                    value: (ghostPosition / race.typing.pattern.length).clamp(
                      0.0,
                      1.0,
                    ),
                  ),
                  const SizedBox(height: 8),
                  LinearProgressIndicator(
                    value: race.typing.pos / race.typing.pattern.length,
                  ),
                ],
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: PatternView(session: race.typing),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  key: const ValueKey('competition-input'),
                  controller: entry,
                  focusNode: focus,
                  autofocus: true,
                  autocorrect: false,
                  enableSuggestions: false,
                  enableInteractiveSelection: false,
                  smartDashesType: SmartDashesType.disabled,
                  smartQuotesType: SmartQuotesType.disabled,
                  inputFormatters: [PracticeCommitFormatter()],
                  onEditingComplete: () {},
                  onSubmitted: (_) {
                    race.press('\n');
                    setState(() {});
                  },
                  decoration: InputDecoration(
                    border: const OutlineInputBorder(),
                    labelText: competitionCopy(
                      widget.uiLanguage ?? widget.language,
                      'input',
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                KeyboardGuide(
                  language: widget.language,
                  model: widget.keyboard,
                  expected: race.typing.expected,
                  ru: race.language == 'ru',
                ),
              ] else ...[
                // E3: the three big numbers, the details, record banner.
                Builder(
                  builder: (context) {
                    final tokens = Theme.of(context)
                        .extension<TypeFreeTokens>()!;
                    final scheme = Theme.of(context).colorScheme;
                    final muted = scheme.onSurfaceVariant;
                    final record =
                        best['${race.discipline}_${competitionLanguage(widget.language)}'];
                    BoxDecoration box([Color? border]) => BoxDecoration(
                      color: tokens['raisedSurface'],
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: border ?? tokens['border']),
                    );
                    Widget big(String label, String value) => Expanded(
                      child: Column(
                        children: [
                          Text(
                            label,
                            textAlign: TextAlign.center,
                            style: TextStyle(fontSize: 12, color: muted),
                          ),
                          Text(
                            value,
                            maxLines: 1,
                            style: const TextStyle(
                              fontSize: 28,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    );
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          decoration: box(),
                          child: Row(
                            children: [
                              big(widget.tr('st.wpm'), '${result.wpm}'),
                              big(
                                widget.tr('st.accuracy'),
                                '${result.accuracy}%',
                              ),
                              big(
                                widget.tr('comp.best'),
                                '${record ?? result.wpm}',
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: box(),
                          child: Column(
                            children: [
                              for (final (icon, label, value) in [
                                (
                                  Icons.schedule,
                                  competitionCopy(
                                    widget.uiLanguage ?? widget.language,
                                    'time',
                                  ),
                                  '${(result.elapsedMs / 1000).toStringAsFixed(1)} s',
                                ),
                                (
                                  Icons.keyboard_outlined,
                                  competitionCopy(
                                    widget.uiLanguage ?? widget.language,
                                    'chars',
                                  ),
                                  '${result.characters}',
                                ),
                                (
                                  Icons.error_outline,
                                  widget.tr('st.errors'),
                                  '${result.errors}',
                                ),
                                (
                                  Icons.military_tech_outlined,
                                  competitionCopy(
                                    widget.uiLanguage ?? widget.language,
                                    'medal',
                                  ),
                                  competitionCopy(
                                    widget.uiLanguage ?? widget.language,
                                    result.medal,
                                  ),
                                ),
                              ])
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 4,
                                  ),
                                  child: Row(
                                    children: [
                                      Icon(icon, size: 18, color: muted),
                                      const SizedBox(width: 8),
                                      Expanded(child: Text(label)),
                                      Text(
                                        value,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                            ],
                          ),
                        ),
                        if (result.isRecord) ...[
                          const SizedBox(height: 8),
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: box(tokens['success']),
                            child: Row(
                              children: [
                                Icon(
                                  Icons.emoji_events_outlined,
                                  color: tokens['success'],
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    widget.tr('comp.record'),
                                    style: TextStyle(
                                      fontWeight: FontWeight.w700,
                                      color: tokens['success'],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ],
                    );
                  },
                ),
                if (saving) const LinearProgressIndicator(),
                if (saved)
                  Text(
                    competitionCopy(
                      widget.uiLanguage ?? widget.language,
                      'saved',
                    ),
                  ),
                if (saved && challengeTarget != null)
                  Text(
                    '${widget.tr(result.wpm > challengeTarget! ? 'comp.beat' : 'comp.short').replaceAll('{nick}', challengeFrom)} · $challengeTarget WPM',
                  ),
                if (saved && widget.socialEnabled && widget.profile != 'kids')
                  SizedBox(
                    width: 260,
                    child: TextField(
                      key: const ValueKey('competition-nick'),
                      controller: nickController,
                      maxLength: 24,
                      decoration: InputDecoration(
                        labelText: widget.tr('acc.nick'),
                      ),
                    ),
                  ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 12,
                  runSpacing: 8,
                  children: [
                    FilledButton(
                      onPressed: saved
                          ? () => start(race.discipline)
                          : saving
                          ? null
                          : finishAndSave,
                      child: Text(
                        widget.tr(saved ? 'done.again' : 'ex.finish'),
                      ),
                    ),
                    if (saved)
                      OutlinedButton(
                        key: const ValueKey('competition-ghost'),
                        onPressed: () => start(race.discipline, replay: point),
                        child: Text(
                          competitionCopy(
                            widget.uiLanguage ?? widget.language,
                            'ghost',
                          ),
                        ),
                      ),
                    if (saved &&
                        widget.socialEnabled &&
                        widget.profile != 'kids') ...[
                      OutlinedButton(
                        key: const ValueKey('competition-publish'),
                        onPressed: onlineBusy ? null : publishLeaderboard,
                        child: Text(widget.tr('comp.publish')),
                      ),
                      OutlinedButton(
                        key: const ValueKey('competition-challenge'),
                        onPressed: onlineBusy
                            ? null
                            : () => setState(() => challengeSetup = true),
                        child: Text(widget.tr('comp.challenge')),
                      ),
                      OutlinedButton(
                        key: const ValueKey('competition-league-result'),
                        onPressed: onlineBusy ? null : openLeague,
                        child: Text(widget.tr('comp.league')),
                      ),
                    ],
                    if (saved && widget.socialEnabled)
                      OutlinedButton(
                        key: const ValueKey('competition-board-result'),
                        onPressed: onlineBusy ? null : openLeaderboard,
                        child: Text(widget.tr('comp.leaderboard')),
                      ),
                  ],
                ),
              ],
            ],
            if (challengeSetup && race != null && result != null)
              _ChallengeSetup(
                language: widget.language,
                backLabel: widget.tr('nav.back'),
                title: widget.tr('comp.${race.discipline}'),
                nick: nickController.text.trim().isEmpty
                    ? 'Anon'
                    : nickController.text.trim(),
                wpm: result.wpm,
                accuracy: result.accuracy,
                busy: onlineBusy,
                onBack: () => setState(() {
                  challengeSetup = false;
                  challengeUrl = '';
                }),
                onCreate: createChallenge,
              ),
            if (onlineBusy) const LinearProgressIndicator(),
            if (onlineFailed) Text(widget.tr('share.fail')),
            if (challengeUrl.isNotEmpty) ...[
              SelectableText(challengeUrl),
              Wrap(
                spacing: 8,
                children: [
                  TextButton(
                    key: const ValueKey('competition-challenge-copy'),
                    onPressed: () async {
                      await Clipboard.setData(
                        ClipboardData(text: challengeUrl),
                      );
                      if (mounted) setState(() => copied = true);
                    },
                    child: Text(
                      widget.tr(copied ? 'share.copied' : 'share.copy'),
                    ),
                  ),
                  TextButton(
                    key: const ValueKey('competition-challenge-open'),
                    onPressed: () => launchUrl(
                      Uri.parse(challengeUrl),
                      mode: LaunchMode.externalApplication,
                    ),
                    child: const Text('↗'),
                  ),
                ],
              ),
            ],
            if (onlineTitle.isNotEmpty) ...[
              if (race == null)
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    key: const ValueKey('competition-board-back'),
                    onPressed: () => setState(() {
                      onlineTitle = '';
                      onlineLeague = false;
                      onlineRows = [];
                    }),
                    icon: const Icon(Icons.arrow_back),
                    label: Text(widget.tr('nav.back')),
                  ),
                ),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Padding(
                    padding: EdgeInsets.only(top: 2, right: 12),
                    child: Text('🏆', style: TextStyle(fontSize: 34)),
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          onlineTitle,
                          style: Theme.of(context).textTheme.headlineSmall
                              ?.copyWith(fontWeight: FontWeight.w800),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          competitionCopy(
                            widget.uiLanguage ?? widget.language,
                            onlineLeague
                                ? 'leagueSubtitle'
                                : 'leaderboardSubtitle',
                          ),
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(
                                color: Theme.of(context)
                                    .colorScheme
                                    .onSurfaceVariant,
                              ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              if (onlineLeague && onlineRows.length >= 2) ...[
                _LeaguePodium(
                  first: onlineRows[0],
                  second: onlineRows[1],
                  language: widget.language,
                ),
                const SizedBox(height: 12),
                for (var i = 2; i < onlineRows.length; i++)
                  _OnlineRankRow(
                    key: ValueKey('competition-online-row-$i'),
                    rank: onlineRows[i]['rank'] as num? ?? i + 1,
                    name:
                        '${onlineRows[i]['name'] ?? onlineRows[i]['nick'] ?? '—'}',
                    wpm: onlineRows[i]['wpm'] as num? ?? 0,
                    accuracy: onlineRows[i]['accuracy'] as num? ?? 0,
                  ),
              ] else
                for (var i = 0; i < onlineRows.length; i++)
                  _OnlineRankRow(
                    key: ValueKey('competition-online-row-$i'),
                    rank: onlineRows[i]['rank'] as num? ?? i + 1,
                    name:
                        '${onlineRows[i]['name'] ?? onlineRows[i]['nick'] ?? '—'}',
                    wpm: onlineRows[i]['wpm'] as num? ?? 0,
                    accuracy: onlineRows[i]['accuracy'] as num? ?? 0,
                  ),
            ],
            if (error != null)
              Text(
                error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            const SizedBox(height: 20),
            if (!widget.socialEnabled || widget.online == null)
              Text(
                competitionCopy(widget.uiLanguage ?? widget.language, 'local'),
              ),
          ],
        ),
      ),
    );
  }
}

String competitionCopy(String language, String key) {
  final translated = uiPreviewCopy(language, 'competitionCopy.$key');
  if (translated != null) return translated;
  const languages = ['ru', 'en', 'es', 'de', 'fr', 'it', 'pt'];
  const values = {
    'time': ['время', 'time', 'tiempo', 'Zeit', 'temps', 'tempo', 'tempo'],
    'chars': [
      'Набрано символов',
      'Characters typed',
      'Caracteres',
      'Zeichen',
      'Caractères',
      'Caratteri',
      'Caracteres',
    ],
    'medal': [
      'Медаль',
      'Medal',
      'Medalla',
      'Medaille',
      'Médaille',
      'Medaglia',
      'Medalha',
    ],
    'gold': ['Золото', 'Gold', 'Oro', 'Gold', 'Or', 'Oro', 'Ouro'],
    'silver': [
      'Серебро',
      'Silver',
      'Plata',
      'Silber',
      'Argent',
      'Argento',
      'Prata',
    ],
    'bronze': [
      'Бронза',
      'Bronze',
      'Bronce',
      'Bronze',
      'Bronze',
      'Bronzo',
      'Bronze',
    ],
    'ribbon': [
      'Участие',
      'Participation',
      'Participación',
      'Teilnahme',
      'Participation',
      'Partecipazione',
      'Participação',
    ],
    'input': [
      'Печатайте здесь',
      'Type here',
      'Escribe aquí',
      'Hier tippen',
      'Tapez ici',
      'Digita qui',
      'Digite aqui',
    ],
    'saved': [
      'Результат сохранён на устройстве',
      'Result saved on this device',
      'Resultado guardado en este dispositivo',
      'Ergebnis auf diesem Gerät gespeichert',
      'Résultat enregistré sur cet appareil',
      'Risultato salvato sul dispositivo',
      'Resultado salvo neste dispositivo',
    ],
    'saveError': [
      'Не удалось сохранить. Повторите сохранение перед выходом.',
      'Could not save. Retry before leaving.',
      'No se pudo guardar. Reintenta antes de salir.',
      'Speichern fehlgeschlagen. Vor dem Verlassen erneut versuchen.',
      'Échec de l’enregistrement. Réessayez avant de quitter.',
      'Salvataggio non riuscito. Riprova prima di uscire.',
      'Falha ao salvar. Tente novamente antes de sair.',
    ],
    'english': [
      'Для этого языка соревнования используют английские тексты.',
      'Races use English texts for this language.',
      'Las carreras usan textos en inglés para este idioma.',
      'Rennen verwenden für diese Sprache englische Texte.',
      'Les courses utilisent des textes anglais pour cette langue.',
      'Le gare usano testi inglesi per questa lingua.',
      'As corridas usam textos em inglês neste idioma.',
    ],
    'ghost': [
      'Гонка со своим повтором',
      'Race your replay',
      'Compite con tu repetición',
      'Gegen eigene Wiederholung antreten',
      'Courir contre votre replay',
      'Gareggia con il tuo replay',
      'Corra contra seu replay',
    ],
    'challengeTitle': [
      'Вызов другу',
      'Challenge a friend',
      'Reta a un amigo',
      'Fordere einen Freund heraus',
      'Défie un ami',
      'Sfida un amico',
      'Desafie um amigo',
    ],
    'challengeSubtitle': [
      'Создайте секретную ссылку и соревнуйтесь!',
      'Create a secret link and compete!',
      '¡Crea un enlace secreto y compite!',
      'Erstelle einen geheimen Link und tritt an!',
      'Créez un lien secret et affrontez-vous !',
      'Crea un link segreto e gareggia!',
      'Crie um link secreto e compita!',
    ],
    'challengeCreate': [
      '1. Создать вызов',
      '1. Create challenge',
      '1. Crear desafío',
      '1. Herausforderung erstellen',
      '1. Créer le défi',
      '1. Crea sfida',
      '1. Criar desafio',
    ],
    'challengeOpponent': [
      '2. Результат соперника',
      '2. Opponent result',
      '2. Resultado del rival',
      '2. Ergebnis des Gegners',
      '2. Résultat de l’adversaire',
      '2. Risultato dell’avversario',
      '2. Resultado do adversário',
    ],
    'challengeExercise': [
      'Упражнение',
      'Exercise',
      'Ejercicio',
      'Übung',
      'Exercice',
      'Esercizio',
      'Exercício',
    ],
    'challengeTarget': [
      'Ваш результат и повтор будут приложены к ссылке.',
      'Your result and replay are attached to the link.',
      'Tu resultado y repetición se adjuntan al enlace.',
      'Dein Ergebnis und Replay werden dem Link angehängt.',
      'Votre résultat et votre replay sont joints au lien.',
      'Il tuo risultato e replay sono allegati al link.',
      'Seu resultado e replay são anexados ao link.',
    ],
    'challengeCreateButton': [
      'Создать секретную ссылку',
      'Create secret link',
      'Crear enlace secreto',
      'Geheimen Link erstellen',
      'Créer un lien secret',
      'Crea link segreto',
      'Criar link secreto',
    ],
    'leaderboardTitle': [
      'Общий рейтинг',
      'Overall leaderboard',
      'Clasificación general',
      'Gesamtrangliste',
      'Classement général',
      'Classifica generale',
      'Classificação geral',
    ],
    'leagueTitle': [
      'Недельная лига',
      'Weekly league',
      'Liga semanal',
      'Wochenliga',
      'Ligue hebdomadaire',
      'Lega settimanale',
      'Liga semanal',
    ],
    'leaderboardSubtitle': [
      'Лучшие результаты среди всех пользователей TypeFree',
      'The best results from all TypeFree users',
      'Los mejores resultados de todos los usuarios de TypeFree',
      'Die besten Ergebnisse aller TypeFree-Nutzer',
      'Les meilleurs résultats de tous les utilisateurs de TypeFree',
      'I migliori risultati di tutti gli utenti TypeFree',
      'Os melhores resultados de todos os usuários do TypeFree',
    ],
    'leagueSubtitle': [
      'Результаты участников за текущую неделю',
      'Results from participants for the current week',
      'Resultados de los participantes de esta semana',
      'Ergebnisse der Teilnehmer in dieser Woche',
      'Résultats des participants pour la semaine en cours',
      'Risultati dei partecipanti per la settimana corrente',
      'Resultados dos participantes na semana atual',
    ],
    'exercisesShort': [
      'упр.',
      'ex.',
      'ej.',
      'Übg.',
      'exercices',
      'esercizi',
      'exercícios',
    ],
    'local': [
      'Результаты сохраняются на этом устройстве. Онлайн-рейтинг, лига и вызовы пока недоступны.',
      'Results stay on this device. Online rankings, league and challenges are not available yet.',
      'Los resultados se guardan en este dispositivo. La clasificación, la liga y los desafíos aún no están disponibles.',
      'Ergebnisse bleiben auf diesem Gerät. Online-Rangliste, Liga und Herausforderungen sind noch nicht verfügbar.',
      'Les résultats restent sur cet appareil. Le classement en ligne, la ligue et les défis ne sont pas encore disponibles.',
      'I risultati restano su questo dispositivo. Classifica online, lega e sfide non sono ancora disponibili.',
      'Os resultados ficam neste dispositivo. Ranking online, liga e desafios ainda não estão disponíveis.',
    ],
  };
  final i = languages.indexOf(language);
  return values[key]![i < 0 ? 1 : i];
}

class _ChallengeSetup extends StatelessWidget {
  const _ChallengeSetup({
    required this.language,
    required this.backLabel,
    required this.title,
    required this.nick,
    required this.wpm,
    required this.accuracy,
    required this.busy,
    required this.onBack,
    required this.onCreate,
  });

  final String language, backLabel, title, nick;
  final num wpm, accuracy;
  final bool busy;
  final VoidCallback onBack;
  final Future<void> Function() onCreate;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final tokens = Theme.of(context).extension<TypeFreeTokens>()!;
    String copy(String key) => competitionCopy(language, key);
    Widget panel(String heading, List<Widget> children) => Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: tokens['raisedSurface'],
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: tokens['border']),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            heading,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 12),
          ...children,
        ],
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            key: const ValueKey('competition-challenge-back'),
            onPressed: onBack,
            icon: const Icon(Icons.arrow_back),
            label: Text(backLabel),
          ),
        ),
        Row(
          children: [
            const Text('⚔️', style: TextStyle(fontSize: 34)),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    copy('challengeTitle'),
                    style: Theme.of(context).textTheme.headlineSmall
                        ?.copyWith(fontWeight: FontWeight.w800),
                  ),
                  Text(
                    copy('challengeSubtitle'),
                    style: Theme.of(context).textTheme.bodySmall
                        ?.copyWith(color: scheme.onSurfaceVariant),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth >= 720
                ? (constraints.maxWidth - 12) / 2
                : constraints.maxWidth;
            return Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                SizedBox(
                  width: width,
                  child: panel(copy('challengeCreate'), [
                    Text(copy('challengeTarget')),
                    const SizedBox(height: 16),
                    InputDecorator(
                      decoration: InputDecoration(
                        labelText: copy('challengeExercise'),
                        border: const OutlineInputBorder(),
                      ),
                      child: Text(title),
                    ),
                    const SizedBox(height: 16),
                    FilledButton(
                      key: const ValueKey('competition-challenge-create'),
                      onPressed: busy ? null : () => onCreate(),
                      child: Text(copy('challengeCreateButton')),
                    ),
                  ]),
                ),
                SizedBox(
                  width: width,
                  child: panel(copy('challengeOpponent'), [
                    Row(
                      children: [
                        CircleAvatar(
                          radius: 28,
                          backgroundColor: scheme.primaryContainer,
                          foregroundColor: scheme.onPrimaryContainer,
                          child: Text(
                            nick.isEmpty ? '—' : nick.characters.first,
                            style: const TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                nick,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              Text(
                                '$wpm WPM · $accuracy%',
                                style: Theme.of(context).textTheme.bodyMedium,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ]),
                ),
              ],
            );
          },
        ),
      ],
    );
  }
}

class _LeaguePodium extends StatelessWidget {
  const _LeaguePodium({
    required this.first,
    required this.second,
    required this.language,
  });

  final Map<String, dynamic> first, second;
  final String language;

  String _name(Map<String, dynamic> row) =>
      '${row['name'] ?? row['nick'] ?? '—'}';

  String _exercises(Map<String, dynamic> row) =>
      '${row['exercises'] ?? row['runs'] ?? 0} ${competitionCopy(language, 'exercisesShort')}';

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return SizedBox(
      height: 240,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          _PodiumCard(
            rank: 2,
            name: _name(second),
            wpm: second['wpm'] as num? ?? 0,
            accuracy: second['accuracy'] as num? ?? 0,
            exercises: _exercises(second),
            height: 200,
            medalColor: const Color(0xFFB7C4D4),
            backgroundColor: scheme.surfaceContainerHighest,
            language: language,
          ),
          const SizedBox(width: 12),
          _PodiumCard(
            rank: 1,
            name: _name(first),
            wpm: first['wpm'] as num? ?? 0,
            accuracy: first['accuracy'] as num? ?? 0,
            exercises: _exercises(first),
            height: 240,
            medalColor: const Color(0xFFF4B942),
            backgroundColor: scheme.primaryContainer.withValues(alpha: 0.35),
            crown: true,
            language: language,
          ),
        ],
      ),
    );
  }
}

class _PodiumCard extends StatelessWidget {
  const _PodiumCard({
    required this.rank,
    required this.name,
    required this.wpm,
    required this.accuracy,
    required this.exercises,
    required this.height,
    required this.medalColor,
    required this.backgroundColor,
    required this.language,
    this.crown = false,
  });

  final int rank;
  final String name, exercises;
  final num wpm, accuracy;
  final double height;
  final Color medalColor, backgroundColor;
  final String language;
  final bool crown;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      width: 156,
      height: height,
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          if (crown)
            const Text('👑', style: TextStyle(fontSize: 22))
          else
            Container(
              width: 28,
              height: 28,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: medalColor,
              ),
              child: Text(
                '$rank',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: scheme.surface,
                ),
              ),
            ),
          CircleAvatar(
            radius: 28,
            backgroundColor: scheme.primaryContainer,
            foregroundColor: scheme.onPrimaryContainer,
            child: Text(
              name.isEmpty ? '—' : name.characters.first,
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
            ),
          ),
          Column(
            children: [
              Text(
                name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                '$wpm WPM',
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                ),
              ),
              Text('$accuracy%', style: Theme.of(context).textTheme.bodySmall),
              Text(exercises, style: Theme.of(context).textTheme.bodySmall),
            ],
          ),
        ],
      ),
    );
  }
}

class _OnlineRankRow extends StatelessWidget {
  const _OnlineRankRow({
    super.key,
    required this.rank,
    required this.name,
    required this.wpm,
    required this.accuracy,
  });

  final num rank, wpm, accuracy;

  final String name;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final medal = switch (rank.toInt()) {
      1 => const Color(0xFFF4B942),
      2 => const Color(0xFFB7C4D4),
      3 => const Color(0xFFC98555),
      _ => null,
    };
    return SizedBox(
      height: 48,
      child: Row(
        children: [
          Container(
            width: 28,
            height: 28,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: medal ?? Colors.transparent,
            ),
            child: Text(
              '$rank',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: medal == null ? scheme.onSurface : scheme.surface,
              ),
            ),
          ),
          const SizedBox(width: 10),
          CircleAvatar(
            radius: 16,
            backgroundColor: scheme.primaryContainer,
            foregroundColor: scheme.onPrimaryContainer,
            child: Text(
              name.isEmpty ? '—' : name.characters.first,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              name,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            '$wpm WPM · $accuracy%',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}

class _DisciplineRow extends StatelessWidget {
  const _DisciplineRow({
    super.key,
    required this.badge,
    required this.accentBadge,
    required this.title,
    required this.preview,
    required this.bestLabel,
    required this.best,
    required this.unit,
    required this.onTap,
    this.replay,
  });
  final String? badge, best;
  final bool accentBadge;
  final String title, preview, bestLabel, unit;
  final VoidCallback onTap;
  final Widget? replay;
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final tokens = Theme.of(context).extension<TypeFreeTokens>()!;
    final muted = scheme.onSurfaceVariant;
    final badgeColor = accentBadge
        ? scheme.primary
        : scheme.brightness == Brightness.dark
        ? const Color(0xFF68D7F2)
        : const Color(0xFF08728D);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: tokens['raisedSurface'],
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: tokens['border']),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 8, 10),
            child: Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: badgeColor, width: 1.5),
                  ),
                  child: badge == null
                      ? Icon(Icons.bolt, color: badgeColor)
                      : Text(
                          badge!,
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            color: badgeColor,
                          ),
                        ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        preview,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 12, color: muted),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      bestLabel,
                      style: TextStyle(fontSize: 11, color: muted),
                    ),
                    Text(
                      best == null ? '—' : '$best $unit',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ],
                ),
                replay ?? const Icon(Icons.chevron_right),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
