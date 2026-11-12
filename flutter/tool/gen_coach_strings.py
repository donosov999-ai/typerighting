#!/usr/bin/env python3
"""TypeFree's own captions for the shared teacher cabinet (canon
APP_CHROME_DESIGN_STANDARD_REF.md, rule 12.11 «own skin and own texts»).

Base: the package captions (packages/ecosystem_coach — CoachStrings en/ru,
CoachV2Strings for 7 languages) and, for CoachStrings es/de/fr/it/pt that the
package lacks, the previous lib/data/coach_strings.dart values. On top: the
TypeFree wording below — a typing trainer, not games: typing lessons, speed
and accuracy, mistakes by key. Re-run after every new package pin:

    python3 tool/gen_coach_strings.py   # writes lib/data/coach_strings.dart
"""
import os
import re

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PKG = os.path.join(ROOT, 'packages/ecosystem_coach/lib/src')
OUT = os.path.join(ROOT, 'lib/data/coach_strings.dart')
LANGS = ['en', 'ru', 'es', 'de', 'fr', 'it', 'pt']


def blocks(path, cls):
    """{lang: {field: dart literal}} for `static const <lang> = <cls>(` and
    `final _<lang> = <cls>(` blocks; string fields only."""
    src = open(path, encoding='utf-8').read()
    out = {}
    for m in re.finditer(r'(?:static const (\w+)|final _(\w+)) = ' + cls + r'\((.*?)\n\s*\);', src, re.S):
        lang = m.group(1) or m.group(2)
        fields = {}
        for f in re.finditer(r"\n\s*(\w+):\s*('(?:[^'\\]|\\.)*'(?:\s*'(?:[^'\\]|\\.)*')*),", m.group(3)):
            fields[f.group(1)] = re.sub(r"'\s*'", '', f.group(2))
        out[lang] = fields
    return out


def q(s):
    return "'" + s.replace('\\', '\\\\').replace("'", "\\'") + "'"


# TypeFree wording: field → {lang: text}.
V1 = {
    'trainings': {
        'en': 'Typing sessions', 'ru': 'Тренировки печати', 'es': 'Sesiones de mecanografía',
        'de': 'Tipp-Training', 'fr': 'Séances de frappe', 'it': 'Sessioni di dattilografia',
        'pt': 'Sessões de digitação'},
    'noTrainings': {
        'en': 'No typing sessions yet', 'ru': 'Тренировок печати пока нет',
        'es': 'Aún no hay sesiones de mecanografía', 'de': 'Noch kein Tipp-Training',
        'fr': 'Pas encore de séance de frappe', 'it': 'Ancora nessuna sessione di dattilografia',
        'pt': 'Ainda não há sessões de digitação'},
    'scopeMetrics': {
        'en': 'Speed, accuracy, time', 'ru': 'Скорость, точность, время', 'es': 'Velocidad, precisión, tiempo',
        'de': 'Tempo, Genauigkeit, Zeit', 'fr': 'Vitesse, précision, temps', 'it': 'Velocità, precisione, tempo',
        'pt': 'Velocidade, precisão, tempo'},
    'scopeErrors': {
        'en': 'My frequent mistakes by key', 'ru': 'Мои частые ошибки по клавишам',
        'es': 'Mis errores frecuentes por tecla', 'de': 'Meine häufigen Fehler je Taste',
        'fr': 'Mes erreurs fréquentes par touche', 'it': 'I miei errori frequenti per tasto',
        'pt': 'Meus erros frequentes por tecla'},
    'scopeHistory': {
        'en': 'All typing sessions, not only assignments', 'ru': 'Все тренировки печати, не только задания',
        'es': 'Todas las sesiones, no solo las tareas', 'de': 'Alles Training, nicht nur Aufgaben',
        'fr': 'Toutes les séances, pas seulement les devoirs', 'it': 'Tutte le sessioni, non solo i compiti',
        'pt': 'Todas as sessões, não só as tarefas'},
    'signInHint': {
        'en': 'One account for TypeFree and the other apps of the family. Your typing practice stays on this device until you connect to a teacher.',
        'ru': 'Один аккаунт для TypeFree и других приложений семьи. Тренировки печати остаются на этом устройстве, пока вы не подключитесь к преподавателю.',
        'es': 'Una cuenta para TypeFree y las demás apps de la familia. Tu práctica de mecanografía se queda en este dispositivo hasta que te conectes con un profesor.',
        'de': 'Ein Konto für TypeFree und die anderen Apps der Familie. Dein Tipp-Training bleibt auf diesem Gerät, bis du dich mit einer Lehrkraft verbindest.',
        'fr': 'Un compte pour TypeFree et les autres apps de la famille. Ta pratique de la frappe reste sur cet appareil jusqu’à ce que tu te connectes à un enseignant.',
        'it': 'Un account per TypeFree e le altre app della famiglia. La tua pratica di dattilografia resta su questo dispositivo finché non ti colleghi a un insegnante.',
        'pt': 'Uma conta para o TypeFree e os outros apps da família. Sua prática de digitação fica neste dispositivo até você se conectar a um professor.'},
    'metricScore': {
        'en': 'WPM', 'ru': 'Скорость', 'es': 'Velocidad', 'de': 'Tempo', 'fr': 'Vitesse', 'it': 'Velocità', 'pt': 'Velocidade'},
    'warmup': {
        'en': 'Warm-up', 'ru': 'Разминка', 'es': 'Calentamiento', 'de': 'Aufwärmen', 'fr': 'Échauffement',
        'it': 'Riscaldamento', 'pt': 'Aquecimento'},
}

V2 = {
    'roleHint': {
        'en': 'In teacher mode, instead of the trainer — your groups, typing lessons and reports.',
        'ru': 'В режиме преподавателя вместо тренажёра — ваши группы, уроки печати и отчёты.',
        'es': 'En modo profesor, en lugar del entrenador: tus grupos, lecciones de mecanografía e informes.',
        'de': 'Im Lehrermodus statt des Trainers: deine Gruppen, Tipp-Lektionen und Berichte.',
        'fr': 'En mode enseignant, à la place de l’entraîneur : vos groupes, leçons de frappe et rapports.',
        'it': 'In modalità insegnante, al posto dell’allenatore: i tuoi gruppi, lezioni di dattilografia e report.',
        'pt': 'No modo professor, em vez do treinador: seus grupos, lições de digitação e relatórios.'},
    'fromTeacher': {
        'en': 'Typing lessons from your teacher', 'ru': 'Уроки печати от преподавателя',
        'es': 'Lecciones de tu profesor', 'de': 'Tipp-Lektionen deiner Lehrkraft',
        'fr': 'Leçons de frappe de ton enseignant', 'it': 'Lezioni del tuo insegnante',
        'pt': 'Lições do seu professor'},
    'lessonGoal': {
        'en': 'Goal (speed, accuracy)', 'ru': 'Цель (скорость, точность)', 'es': 'Objetivo (velocidad, precisión)',
        'de': 'Ziel (Tempo, Genauigkeit)', 'fr': 'Objectif (vitesse, précision)', 'it': 'Obiettivo (velocità, precisione)',
        'pt': 'Meta (velocidade, precisão)'},
    'byWeeks': {
        'en': 'Typing sessions by week', 'ru': 'Тренировки печати по неделям', 'es': 'Sesiones por semana',
        'de': 'Training pro Woche', 'fr': 'Séances par semaine', 'it': 'Sessioni per settimana',
        'pt': 'Sessões por semana'},
    'skills': {
        'en': 'Training modes', 'ru': 'Режимы тренировок', 'es': 'Modos de práctica', 'de': 'Trainingsmodi',
        'fr': 'Modes d’entraînement', 'it': 'Modalità di allenamento', 'pt': 'Modos de treino'},
    'mistakes': {
        'en': 'Frequent mistakes by key', 'ru': 'Частые ошибки по клавишам', 'es': 'Errores frecuentes por tecla',
        'de': 'Häufige Fehler je Taste', 'fr': 'Erreurs fréquentes par touche', 'it': 'Errori frequenti per tasto',
        'pt': 'Erros frequentes por tecla'},
    'noAssignments': {
        'en': 'No assignments yet. Build a typing lesson in the library and assign it.',
        'ru': 'Заданий пока нет. Соберите урок печати в библиотеке и назначьте его.',
        'es': 'Aún no hay tareas. Crea una lección de mecanografía en la biblioteca y asígnala.',
        'de': 'Noch keine Aufgaben. Stelle in der Bibliothek eine Tipp-Lektion zusammen und weise sie zu.',
        'fr': 'Pas encore de devoirs. Composez une leçon de frappe dans la bibliothèque et attribuez-la.',
        'it': 'Ancora nessun compito. Crea una lezione di dattilografia nella libreria e assegnala.',
        'pt': 'Ainda não há tarefas. Monte uma lição de digitação na biblioteca e atribua.'},
    'noGroups': {
        'en': 'No groups yet. Create a group and give students its link — it opens in TypeFree.',
        'ru': 'Групп пока нет. Создайте группу и дайте ученикам её ссылку — она откроется в TypeFree.',
        'es': 'Aún no hay grupos. Crea un grupo y comparte su enlace: se abre en TypeFree.',
        'de': 'Noch keine Gruppen. Lege eine Gruppe an und gib den Schülern den Link – er öffnet TypeFree.',
        'fr': 'Pas encore de groupe. Créez un groupe et donnez son lien aux élèves : il s’ouvre dans TypeFree.',
        'it': 'Ancora nessun gruppo. Crea un gruppo e dai il link agli studenti: si apre in TypeFree.',
        'pt': 'Ainda não há grupos. Crie um grupo e passe o link aos alunos: ele abre no TypeFree.'},
    'avgWeek': {
        'en': 'Typing sessions per week, average', 'ru': 'Тренировок печати в неделю, в среднем',
        'es': 'Sesiones por semana, de media', 'de': 'Training pro Woche, im Schnitt',
        'fr': 'Séances par semaine, en moyenne', 'it': 'Sessioni a settimana, in media',
        'pt': 'Sessões por semana, em média'},
    'daysIdle': {
        'en': '{n} days without typing', 'ru': '{n} дн. без печати', 'es': '{n} días sin escribir',
        'de': '{n} Tage ohne Tippen', 'fr': '{n} j sans frappe', 'it': '{n} giorni senza scrivere',
        'pt': '{n} dias sem digitar'},
}


def main():
    pkg1 = blocks(os.path.join(PKG, 'strings.dart'), 'CoachStrings')
    prev = blocks(OUT, 'CoachStrings') if os.path.exists(OUT) else {}
    pkg2 = blocks(os.path.join(PKG, 'v2_strings.dart'), 'CoachV2Strings')
    lines = [
        "/// GENERATED by tool/gen_coach_strings.py — TypeFree's own captions for the",
        '/// shared teacher cabinet in 7 languages (canon: own skin and own texts,',
        '/// Denis 12.11). Do not edit by hand: change the script and re-run it.',
        'library;', '',
        "import 'package:ecosystem_coach/ecosystem_coach.dart' hide coachScopes;", '',
        'CoachStrings typefreeCoachStrings(String language) =>',
        '    _v1[language] ?? _v1[\'en\']!;', '',
        'CoachV2Strings typefreeCoachV2Strings(String language) =>',
        '    _v2[language] ?? _v2[\'en\']!;', '',
    ]
    lines.append('final _v1 = <String, CoachStrings>{')
    for lang in LANGS:
        base = dict(pkg1.get(lang) or prev.get(lang) or {})
        if not base:
            raise SystemExit(f'no CoachStrings base for {lang}')
        for f, by in V1.items():
            base[f] = q(by[lang])
        lines.append(f"  '{lang}': CoachStrings(")
        for f, v in base.items():
            lines.append(f'    {f}: {v},')
        lines.append('    scopeExtra: CoachStrings.en.scopeExtra,')
        lines.append('    appNames: CoachStrings.en.appNames,')
        lines.append('  ),')
    lines.append('};')
    lines.append('')
    lines.append('final _v2 = <String, CoachV2Strings>{')
    for lang in LANGS:
        base = dict(pkg2[lang])
        for f, by in V2.items():
            base[f] = q(by[lang])
        lines.append(f"  '{lang}': CoachV2Strings(")
        for f, v in base.items():
            lines.append(f'    {f}: {v},')
        lines.append('  ),')
    lines.append('};')
    open(OUT, 'w', encoding='utf-8').write('\n'.join(lines) + '\n')
    print('wrote', OUT)


if __name__ == '__main__':
    main()
