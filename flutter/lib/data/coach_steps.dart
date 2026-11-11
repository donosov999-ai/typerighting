/// Teacher cabinet v2 (epic 892cd2c3, coordinator's letter 49188e3b): what a
/// teacher can put into a TypeFree lesson. The shared package (0.2) draws the
/// editor, library and assignment screens; TypeFree gives only its catalog of
/// steps and opens a step in its own trainer.
///
/// A step's `mode` + `ref` are exactly what TypeFree sends with a finished
/// training (`mode`, `exercise_ref` in [coachProjection]), so the server can
/// mark the step done by itself:
///   course  · `course-<lesson id>`      — a lesson of the typing course
///   practice· `<exercise id>`           — a text of the library
///   exam    · `exam` + data.minutes     — typing test for N minutes
///   weak    · `weak`                    — weak keys drill
///   learn   · `learning`                — the AI method
///   practice· `custom` + data.text      — the teacher's own text (≤ 2000)
/// Pure data: no I/O.
library;

const coachStepText = 2000;
const coachExamMinutes = [1, 3, 5, 10];
const _minutes = {'ru': 'мин', 'de': 'Min.'};

class TypefreeStepKind {
  const TypefreeStepKind({
    required this.mode,
    required this.ref,
    required this.title,
    required this.group,
    this.data = const {},
  });
  final String mode, ref, title, group;
  final Map<String, Object?> data;

  Map<String, Object?> toJson() => {
    'app_id': 'typerighting',
    'mode': mode,
    'ref': ref,
    'title': title,
    if (data.isNotEmpty) 'data': data,
  };
}

/// Groups of the catalog, in the order the editor shows them.
const coachStepGroups = ['course', 'text', 'exam', 'weak', 'learn', 'custom'];

/// The catalog for [language]: course lessons, library texts, tests, weak
/// keys, the AI method and an own-text slot. [tr] gives the app's own words
/// (dictionary keys such as `course.home`, `ex.title`).
List<TypefreeStepKind> typefreeStepCatalog({
  required String language,
  required Map<String, dynamic> content,
  required Map<String, dynamic> course,
  required String Function(String key) tr,
}) {
  final out = <TypefreeStepKind>[];
  final lessons = (course['lessons'] as Map?)?[language];
  if (lessons is List) {
    for (final l in lessons) {
      if (l is! Map || l['id'] is! num || l['titleKey'] is! String) continue;
      final arg = l['titleArg'];
      out.add(
        TypefreeStepKind(
          mode: 'course',
          ref: 'course-${l['id']}',
          title:
              '${tr('course.lesson')} ${l['id']} · ${tr(l['titleKey'] as String)}'
              '${arg == null ? '' : ': $arg'}',
          group: 'course',
        ),
      );
    }
  }
  final texts = (content['catalog'] as Map?)?[language];
  if (texts is List) {
    for (final t in texts) {
      if (t is! Map || t['id'] is! String || t['title'] is! String) continue;
      out.add(
        TypefreeStepKind(
          mode: 'practice',
          ref: t['id'] as String,
          title: t['title'] as String,
          group: 'text',
        ),
      );
    }
  }
  for (final m in coachExamMinutes) {
    out.add(
      TypefreeStepKind(
        mode: 'exam',
        ref: 'exam',
        title: '${tr('ex.title')} · $m ${_minutes[language] ?? 'min'}',
        group: 'exam',
        data: {'minutes': m},
      ),
    );
  }
  out
    ..add(
      TypefreeStepKind(
        mode: 'weak',
        ref: 'weak',
        title: tr('weak.title'),
        group: 'weak',
      ),
    )
    ..add(
      TypefreeStepKind(
        mode: 'learn',
        ref: 'learning',
        title: tr('learn.title'),
        group: 'learn',
      ),
    )
    ..add(
      TypefreeStepKind(
        mode: 'practice',
        ref: 'custom',
        title: tr('custom.title'),
        group: 'custom',
      ),
    );
  return out;
}

/// A step from a teacher's lesson, checked before it reaches the trainer.
/// Null — not a TypeFree step or malformed (the app shows nothing for it).
class TypefreeStep {
  const TypefreeStep({
    required this.mode,
    required this.ref,
    this.minutes,
    this.text,
    this.targetWpm,
    this.targetAccuracy,
  });
  final String mode, ref;
  final int? minutes, targetWpm, targetAccuracy;
  final String? text;

  static TypefreeStep? fromJson(Object? json) {
    if (json is! Map) return null;
    final app = json['app_id'];
    if (app != null && app != 'typerighting') return null;
    final mode = json['mode'], ref = json['ref'];
    if (mode is! String || ref is! String || ref.isEmpty) return null;
    final data = json['data'] is Map ? json['data'] as Map : const {};
    int? n(Object? v, int lo, int hi) =>
        v is num && v >= lo && v <= hi ? v.toInt() : null;
    final step = TypefreeStep(
      mode: mode,
      ref: ref,
      minutes: n(data['minutes'], 1, 60),
      text: data['text'] is String ? data['text'] as String : null,
      targetWpm: n(json['target_wpm'] ?? data['target_wpm'], 1, 300),
      targetAccuracy: n(
        json['target_accuracy'] ?? data['target_accuracy'],
        1,
        100,
      ),
    );
    final ok = switch (mode) {
      'course' => RegExp(r'^course-\d+$').hasMatch(ref),
      'exam' => ref == 'exam' && step.minutes != null,
      'weak' => ref == 'weak',
      'learn' => ref == 'learning',
      'practice' when ref == 'custom' =>
        (step.text ?? '').trim().isNotEmpty &&
            step.text!.length <= coachStepText,
      'practice' => true,
      _ => false,
    };
    return ok ? step : null;
  }

  /// The course lesson id for `course-<id>`.
  int? get lessonId =>
      mode == 'course' ? int.tryParse(ref.substring('course-'.length)) : null;

  /// Did a finished history row fulfil this step?
  bool doneBy(Map<String, dynamic> row) {
    if (row['mode'] != mode || row['exercise'] != ref) return false;
    if (minutes != null && row['durationMinutes'] != minutes) return false;
    final wpm = row['wpm'], acc = row['accuracy'];
    if (targetWpm != null && (wpm is! num || wpm < targetWpm!)) return false;
    if (targetAccuracy != null && (acc is! num || acc < targetAccuracy!)) {
      return false;
    }
    return true;
  }
}
