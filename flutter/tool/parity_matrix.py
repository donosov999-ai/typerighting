from pathlib import Path
import hashlib
import json
import re
import subprocess
import sys

ROOT = Path(__file__).resolve().parents[1]
DOCS = ROOT / 'docs'
REFERENCE = Path('/Users/denisonosov/Downloads/Helper codex/typefree-flutter-design-20261024')
OUTPUT = DOCS / 'parity-matrix.json'
REPORT = DOCS / 'PARITY_MATRIX.md'
RUNS = DOCS / 'parity-runs.json'

TEST_MAP = {
    1: ['today_test.dart', 'appearance_test.dart'],
    2: ['device_language_test.dart', 'course_test.dart', 'progress_period_test.dart'],
    3: ['today_test.dart', 'speed_home_test.dart'],
    4: ['companion_flow_test.dart'],
    5: ['typing_parity_test.dart', 'practice_flow_test.dart'],
    6: ['typing_parity_test.dart', 'typing_missed_test.dart', 'practice_flow_test.dart'],
    7: ['typing_parity_test.dart', 'exam_parity_test.dart', 'progress_metrics_test.dart'],
    8: ['keyboard_guide_test.dart'],
    9: ['keyboard_guide_test.dart', 'adaptive_test.dart'],
    10: ['trainer_options_test.dart', 'practice_flow_test.dart'],
    11: ['digits_toggle_test.dart'],
    12: ['practice_flow_test.dart', 'storage_transfer_test.dart'],
    13: ['practice_flow_test.dart', 'trainer_options_test.dart'],
    14: ['practice_flow_test.dart', 'trainer_options_test.dart'],
    15: ['adaptive_test.dart', 'adaptive_flow_test.dart', 'key_statistics_test.dart', 'migration_heat_flow_test.dart'],
    16: ['learning_parity_test.dart', 'learning_flow_test.dart', 'adaptive_test.dart'],
    17: ['learning_flow_test.dart', 'kids_flow_test.dart'],
    18: ['course_test.dart'],
    19: ['kids_parity_test.dart', 'kids_flow_test.dart'],
    20: ['memorize_parity_test.dart', 'memorize_flow_test.dart'],
    21: ['memorize_parity_test.dart', 'memorize_flow_test.dart'],
    22: ['recall_parity_test.dart', 'recall_flow_test.dart'],
    23: ['competition_parity_test.dart', 'competition_flow_test.dart'],
    24: ['competition_parity_test.dart', 'competition_flow_test.dart', 'competition_online_test.dart'],
    25: ['online_api_test.dart', 'competition_online_test.dart'],
    26: ['online_api_test.dart', 'competition_online_test.dart'],
    27: ['online_api_test.dart', 'competition_online_test.dart'],
    28: ['exam_parity_test.dart', 'exam_flow_test.dart'],
    29: ['online_api_test.dart', 'exam_flow_test.dart'],
    30: ['progress_metrics_test.dart', 'progress_period_test.dart', 'legacy_view_test.dart', 'history_import_test.dart'],
    31: ['achievements_page_test.dart', 'progress_metrics_test.dart', 'legacy_view_test.dart'],
    32: ['settings_flow_test.dart', 'trainer_options_test.dart'],
    33: ['typefree_sound_test.dart', 'settings_flow_test.dart'],
    34: ['typefree_sound_test.dart', 'settings_flow_test.dart'],
    35: ['appearance_test.dart', 'settings_flow_test.dart'],
    36: ['synapse_panel_test.dart', 'appearance_test.dart'],
    37: ['legacy_account_test.dart', 'legacy_account_api_test.dart', 'legacy_account_page_test.dart'],
    38: ['legacy_account_test.dart', 'legacy_account_api_test.dart', 'legacy_account_page_test.dart', 'webview_migration_test.dart', 'storage_transfer_test.dart', 'history_import_test.dart'],
    39: ['coach_bridge_test.dart', 'account_pages_test.dart'],
    40: ['coach_bridge_test.dart', 'account_pages_test.dart'],
    41: ['session_log_test.dart'],
    42: ['desktop_update_test.dart'],
    43: ['content_selection_test.dart', 'library_page_test.dart'],
    44: ['content_selection_test.dart', 'library_page_test.dart'],
    45: ['content_selection_test.dart'],
    46: ['content_selection_test.dart'],
    47: ['coach_bridge_test.dart', 'coach_steps_test.dart'],
    48: ['coach_bridge_test.dart'],
    49: ['coach_bridge_test.dart', 'coach_steps_test.dart'],
    50: ['coach_steps_test.dart', 'coach_bridge_test.dart'],
    51: ['coach_bridge_test.dart', 'coach_steps_test.dart', 'practice_flow_test.dart'],
    52: ['coach_bridge_test.dart', 'coach_projection_test.dart'],
    53: ['coach_bridge_test.dart', 'coach_steps_test.dart'],
    54: ['coach_bridge_test.dart'],
    55: ['coach_bridge_test.dart', 'coach_steps_test.dart'],
    56: ['storage_transfer_test.dart', 'history_import_test.dart', 'transfer_page_test.dart', 'webview_migration_test.dart'],
    57: ['account_pages_test.dart', 'coach_bridge_test.dart', 'transfer_page_test.dart'],
    58: ['appearance_test.dart', 'settings_flow_test.dart', 'practice_flow_test.dart'],
    59: ['synapse_panel_test.dart', 'result_card_test.dart', 'appearance_test.dart'],
}

GAPS = {
    25: ['Leaderboard publish/read is implemented; live provider and native acceptance remain open.'],
    26: ['Weekly league submit/read is implemented; live provider and native acceptance remain open.'],
    27: ['Incoming and outgoing challenges are implemented; deep-link and live-provider acceptance remain open.'],
    29: ['Local PNG and desktop/web public certificate sharing are implemented; live provider and native acceptance remain open.'],
    37: ['Legacy nickname/PIN UI and RPC are implemented; live provider and physical-device acceptance remain open.'],
    41: ['Session logging, device isolation and offline queue are implemented; live provider and physical-device acceptance remain open.'],
    42: ['Manifest check, platform selection and explicit HTTPS download are implemented; signed automatic install/relaunch remain open.'],
    56: ['Automated transfer tests exist; native file dialogs and physical-device update acceptance remain open.'],
}

EXTRA_FUNCTIONS = {
    58: {
        'requirement': 'Switchable templates; preview/cancel/apply preserve the active session and data.',
        'source': 'DESIGN_TEMPLATE_REF.md; M4',
        'sourceStatus': 'P',
        'screenRefs': 'M4',
        'module': 'design_system',
        'acceptance': 'All functions remain available in every template; switching preserves session, history, focus and consents.',
    },
    59: {
        'requirement': 'Interactive Synapse in the header with grounded results and lifecycle/accessibility rules.',
        'source': 'DESIGN_TEMPLATE_REF.md; shared Synapse adapter',
        'sourceStatus': 'P',
        'screenRefs': 'B1,B2,B3,M1,M2,M3',
        'module': 'synapse_adapter',
        'acceptance': 'Quiet during typing, one grounded reaction per saved result, disabled/reduced-motion/background behavior.',
    },
}

CASE_FIELDS = [
    'caseId', 'functionId', 'screenId', 'sourceCommit', 'build', 'platform',
    'device', 'language', 'profile', 'template', 'theme', 'viewport', 'dpr',
    'textScale', 'input', 'network', 'initialState', 'expected', 'actual',
    'result', 'evidence', 'defect', 'checkedAt',
]

AXES = {
    'languages': ['ru', 'en', 'es', 'de', 'fr', 'it', 'pt'],
    'profiles': ['m', 'f', 'kids'],
    'themes': ['light', 'dark', 'system'],
    'textScales': [1.0, 2.0],
    'platforms': ['macos', 'windows', 'linux', 'android-phone', 'android-tablet', 'iphone', 'ipad'],
    'inputLayouts': ['qwerty', 'azerty', 'qwertz', 'auto'],
    'network': ['online', 'offline', 'interrupted'],
}


def digest(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def screen_ids(value):
    ids = []
    consumed = []
    for match in re.finditer(r'([A-M])(\d)–(?:([A-M]))?(\d)', value):
        start, end = match.group(2), match.group(4)
        ids.extend(f'{match.group(1)}{i}' for i in range(int(start), int(end) + 1))
        consumed.append(match.span())
    remainder = value
    for begin, end in reversed(consumed):
        remainder = remainder[:begin] + remainder[end:]
    ids.extend(re.findall(r'[A-M]\d', remainder))
    return list(dict.fromkeys(ids))


def load_runs():
    if not RUNS.exists():
        return []
    data = json.loads(RUNS.read_text())
    assert isinstance(data, list)
    return data


def build_functions(coverage):
    source = REFERENCE / 'FUNCTION_PARITY.md'
    rows = {}
    pattern = re.compile(r'^\| (\d{2}) \| (.+?) \| (.+?) \| (.+?) \| (.+?) \| (.+?) \|$', re.M)
    for match in pattern.finditer(source.read_text()):
        number = int(match.group(1))
        rows[number] = {
            'requirement': match.group(2),
            'source': match.group(2).split(';')[-1].strip(),
            'sourceStatus': match.group(3),
            'screenRefs': match.group(4),
            'module': match.group(5),
            'acceptance': match.group(6),
        }
    rows.update(EXTRA_FUNCTIONS)
    functions = []
    for number in range(1, 60):
        row = rows[number]
        functions.append({
            'id': number,
            **row,
            'acceptance': ('History/streak/forecast follow the source, including the 300-point history cap; verify time zones and dates.'
                           if number == 30 else row['acceptance']),
            'screens': screen_ids(row['screenRefs']),
            'tasks': coverage['functionTasks'][str(number)],
            'automatedTests': [f'test/{name}' for name in TEST_MAP[number]],
            'knownGaps': GAPS.get(number, []),
            'functionalStatus': 'not_assessed',
            'nativeStatus': 'not_run',
            'acceptanceStatus': 'open',
        })
    return functions


def evidence_is_current(path):
    if not path:
        return False
    manifest_path = Path(path).parent / 'manifest.json'
    if not manifest_path.is_file():
        return False
    source = json.loads(manifest_path.read_text()).get('sourceCommit')
    if not source:
        return False
    result = subprocess.run(
        ['git', 'diff', '--quiet', source, '--', 'lib', 'assets', 'pubspec.yaml', 'pubspec.lock'],
        cwd=ROOT,
        capture_output=True,
    )
    return result.returncode == 0


def build_screens(coverage):
    atlas_path = REFERENCE / 'SCREEN_ATLAS.md'
    atlas = []
    pattern = re.compile(r'^\| \[(\d+)\]\((\d+\.png)\) \| ([A-L]\d) \| (.+?) \|$', re.M)
    for match in pattern.finditer(atlas_path.read_text()):
        atlas.append((match.group(3), match.group(4), match.group(2)))
    for number, name in [(1, 'Практика с лицом Синапса сверху'), (2, 'Панель помощника'),
                         (3, 'Реакция на фактический результат'), (4, 'Оформление и настройки')]:
        atlas.append((f'M{number}', name, '13-synapse-templates.png'))
    design = {}
    index = DOCS.parent / 'design-acceptance/INDEX_20261028.md'
    if index.exists():
        section = index.read_text().split('## Покрытие всех', 1)[-1]
        for line in section.splitlines():
            match = re.match(r'^\| ([A-M]\d) \| .*? \| (.*?) \|$', line)
            if match:
                design[match.group(1)] = match.group(2)
    screens = []
    for sid, name, sheet in atlas:
        if sid.startswith('B') and sid in {'B1', 'B2', 'B3'}:
            sheet = '02-v2-synapse.png'
        cell = design.get(sid, '')
        if cell.startswith('готово'):
            status = 'ready_for_review'
        elif cell.startswith('черновик'):
            status = 'draft'
        elif cell.startswith('нет пакета'):
            status = 'not_packaged'
        else:
            status = 'not_assessed'
        link = re.search(r'\[[^]]+\]\(([^)]+/REPORT\.md)\)', cell)
        screens.append({
            'id': sid,
            'name': name,
            'reference': str(REFERENCE / sheet),
            'tasks': [coverage['screenTasks'][sid]],
            'designSelfStatus': status,
            'latestEvidence': str(DOCS.parent / 'design-acceptance' / link.group(1)) if link else None,
            'evidenceAppliesToCurrentSource': evidence_is_current(
                str(DOCS.parent / 'design-acceptance' / link.group(1)) if link else None,
            ),
            'denisAcceptance': 'not_accepted',
            'functionalStatus': 'not_assessed',
        })
    return screens


def build():
    coverage = json.loads((DOCS / 'full-transfer-coverage-20261026.json').read_text())
    runs = load_runs()
    data = {
        'schema': 'typefree.parity-matrix/1',
        'purpose': 'Traceability and evidence state; task coverage and screenshots do not imply completion.',
        'sources': {
            'legacyRelease': '2fa2b77f032e77b759b29b44d223c7f91578597b',
            'functionParitySha256': digest(REFERENCE / 'FUNCTION_PARITY.md'),
            'screenAtlasSha256': digest(REFERENCE / 'SCREEN_ATLAS.md'),
        },
        'requiredAxes': AXES,
        'caseFields': CASE_FIELDS,
        'functions': build_functions(coverage),
        'screens': build_screens(coverage),
        'runs': runs,
    }
    OUTPUT.write_text(json.dumps(data, ensure_ascii=False, indent=2) + '\n')
    lines = [
        '# TypeFree Flutter — проверяемая матрица паритета', '',
        'Машинный источник: `parity-matrix.json`. Проверка: `python3 tool/parity_matrix.py`.', '',
        '`PASS` автотеста, наличие пакета сравнения и готовность к согласованию — разные уровни. '
        'Ни один экран не считается принятым Денисом без отдельного подтверждения.', '',
        f"Функции: {len(data['functions'])}/59. Экраны: {len(data['screens'])}/71. Прогоны: {len(runs)}.", '',
        '## Обязательные оси', '',
        f"- Языки: {', '.join(AXES['languages'])}; профили: {', '.join(AXES['profiles'])}; темы: {', '.join(AXES['themes'])}.",
        '- Для каждого экрана: reference, actual, side-by-side, overlay 50/50, manifest и таблица расхождений.',
        '- Для каждого прогона: исходник/build, платформа, устройство, условия, expected/actual, результат и доказательства.', '',
        '## Функции', '',
        '| ID | Требование | Автотесты | Известный остаток |',
        '|---|---|---|---|',
    ]
    for item in data['functions']:
        tests = '<br>'.join(item['automatedTests']) or '—'
        gaps = '<br>'.join(item['knownGaps']) or 'Полная нативная/визуальная приёмка не закрыта.'
        lines.append(f"| {item['id']:02} | {item['requirement']} | {tests} | {gaps} |")
    lines += ['', '## Экраны и состояния', '',
              '| ID | Состояние | Самопроверка дизайна | Текущий исходник | Приёмка Дениса |',
              '|---|---|---|---|---|']
    for item in data['screens']:
        current = 'current' if item['evidenceAppliesToCurrentSource'] else 'stale/not current'
        lines.append(f"| {item['id']} | {item['name']} | {item['designSelfStatus']} | {current} | not accepted |")
    REPORT.write_text('\n'.join(lines) + '\n')
    verify()


def verify():
    data = json.loads(OUTPUT.read_text())
    assert data['schema'] == 'typefree.parity-matrix/1'
    assert [item['id'] for item in data['functions']] == list(range(1, 60))
    screen_ids_actual = [item['id'] for item in data['screens']]
    assert len(screen_ids_actual) == 71 and len(set(screen_ids_actual)) == 71
    assert set(CASE_FIELDS) == set(data['caseFields'])
    for item in data['functions']:
        assert item['tasks'] and item['acceptance'] and item['source']
        assert item['functionalStatus'] in {'not_assessed', 'missing', 'implemented_unverified', 'pass', 'fail', 'blocked'}
        for test in item['automatedTests']:
            assert (ROOT / test).is_file(), f'Missing test: {test}'
    for item in data['screens']:
        assert item['tasks'] and item['reference']
        assert item['denisAcceptance'] == 'not_accepted' or item.get('acceptedBy')
        if item['evidenceAppliesToCurrentSource']:
            assert item['latestEvidence'] and Path(item['latestEvidence']).is_file()
    for run in data['runs']:
        for field in ['runId', 'sourceCommit', 'command', 'status', 'checkedAt']:
            assert run.get(field), f'Run lacks {field}'
        assert run['status'] in {'pass', 'fail', 'blocked'}
        if run.get('evidence'):
            assert (ROOT / run['evidence']).is_file(), f"Missing run evidence: {run['evidence']}"
    print(f"PASS: matrix {len(data['functions'])}/59 functions, {len(data['screens'])}/71 screens, "
          f"{len(data['runs'])} recorded runs; completion is not implied.")


if __name__ == '__main__':
    if len(sys.argv) > 1 and sys.argv[1] == 'build':
        build()
    else:
        verify()
