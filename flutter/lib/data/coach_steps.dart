/// Teacher cabinet v2 (coach/3, package ecosystem_coach 0.2, epic 892cd2c3):
/// what a teacher can put into a lesson for TypeFree. The package draws the
/// editor, library, assignments and reports; TypeFree gives only this catalog
/// and opens a step in its own trainer ([TypeFreeAppState.openCoachRef]).
///
/// The server counts progress itself (CONTRACT.md «Cabinet v2»): an event
/// counts for a step when `event.mode == ref` or `event.exercise_ref == ref`;
/// `minutes` steps sum `metrics.time_seconds`. So every `ref` here is exactly
/// what [coachProjection] sends:
///   modes   · practice, course, weak, learn, compete, memorize, recall, exam
///   lessons · `course-<id>` (exercise_ref of a course lesson)
///   texts   · `<exercise id>` (exercise_ref of a library text)
///   own     · `custom` + step data {text} (the teacher's text, coach/3.2)
/// Pure data: no I/O.
library;

import 'package:ecosystem_coach/ecosystem_coach.dart' hide coachScopes;

const _app = 'typerighting';

/// Section titles of the catalog that TypeFree's dictionary has no word for.
const _groups = <String, Map<String, String>>{
  'modes': {
    'ru': 'Режимы',
    'en': 'Modes',
    'es': 'Modos',
    'de': 'Modi',
    'fr': 'Modes',
    'it': 'Modalità',
    'pt': 'Modos',
  },
  'texts': {
    'ru': 'Тексты',
    'en': 'Texts',
    'es': 'Textos',
    'de': 'Texte',
    'fr': 'Textes',
    'it': 'Testi',
    'pt': 'Textos',
  },
};

String _group(String key, String language) =>
    _groups[key]![language] ?? _groups[key]!['en']!;

/// The eight training modes: (ref, dictionary key of the title, unit).
/// `practice`, `learn` and `exam` are counted in minutes (time at the
/// keyboard), the rest in finished trainings.
const typefreeModes = <(String, String, CoachStepUnit)>[
  ('practice', 'mode.practice', CoachStepUnit.minutes),
  ('course', 'course.title', CoachStepUnit.times),
  ('weak', 'weak.title', CoachStepUnit.times),
  ('learn', 'learn.title', CoachStepUnit.minutes),
  ('compete', 'compete.title', CoachStepUnit.times),
  ('memorize', 'mem.title', CoachStepUnit.times),
  ('recall', 'span.title', CoachStepUnit.times),
  ('exam', 'ex.title', CoachStepUnit.minutes),
];

/// The catalog for [language]: modes, every course lesson, every library
/// text. [tr] gives TypeFree's own words (dictionary keys; `mode.practice`
/// is answered by the caller with its shell word for «Practice»).
CoachStepCatalog typefreeStepCatalog({
  required String language,
  required Map<String, dynamic> content,
  required Map<String, dynamic> course,
  required String Function(String key) tr,
}) => CoachStepCatalog(
  typefreeStepKinds(
    language: language,
    content: content,
    course: course,
    tr: tr,
  ),
);

List<CoachStepKind> typefreeStepKinds({
  required String language,
  required Map<String, dynamic> content,
  required Map<String, dynamic> course,
  required String Function(String key) tr,
}) {
  final out = <CoachStepKind>[
    for (final (ref, key, unit) in typefreeModes)
      CoachStepKind(
        appId: _app,
        ref: ref,
        title: tr(key),
        group: _group('modes', language),
        unit: unit,
      ),
  ];
  // coach/3.2: the teacher's own text — the editor fills step data
  // {text, language}; TypeFree sends it as exercise «custom».
  out.add(
    CoachStepKind(
      appId: _app,
      ref: 'custom',
      title: tr('custom.title'),
      group: _group('texts', language),
      editableData: true,
    ),
  );
  final lessons = (course['lessons'] as Map?)?[language];
  if (lessons is List) {
    for (final l in lessons) {
      if (l is! Map || l['id'] is! num || l['titleKey'] is! String) continue;
      final arg = l['titleArg'];
      out.add(
        CoachStepKind(
          appId: _app,
          ref: 'course-${l['id']}',
          title:
              '${tr('course.lesson')} ${l['id']} · '
              '${tr(l['titleKey'] as String)}${arg == null ? '' : ': $arg'}',
          group: tr('course.title'),
        ),
      );
    }
  }
  final texts = (content['catalog'] as Map?)?[language];
  if (texts is List) {
    for (final t in texts) {
      if (t is! Map || t['id'] is! String || t['title'] is! String) continue;
      out.add(
        CoachStepKind(
          appId: _app,
          ref: t['id'] as String,
          title: t['title'] as String,
          group: _group('texts', language),
        ),
      );
    }
  }
  return out;
}

/// The catalog for the web cabinet (teach.asibots.pro), all 7 languages:
/// `[{ref, unit, title:{lang:…}, group:{lang:…}}]`. A library text exists in
/// one language only — its title is given in that language.
List<Map<String, Object?>> typefreeStepCatalogJson({
  required Map<String, dynamic> content,
  required Map<String, dynamic> course,
  required String Function(String key, String language) tr,
}) {
  const langs = ['en', 'ru', 'es', 'de', 'fr', 'it', 'pt'];
  final byRef = <String, Map<String, Object?>>{};
  for (final lang in langs) {
    for (final k in typefreeStepKinds(
      language: lang,
      content: content,
      course: course,
      tr: (key) => tr(key, lang),
    )) {
      final e = byRef.putIfAbsent(
        k.ref,
        () => {
          'app_id': _app,
          'ref': k.ref,
          'unit': k.unit.name,
          'title': <String, String>{},
          'group': <String, String>{},
        },
      );
      (e['title']! as Map<String, String>)[lang] = k.title;
      (e['group']! as Map<String, String>)[lang] = k.group;
    }
  }
  return byRef.values.toList();
}
