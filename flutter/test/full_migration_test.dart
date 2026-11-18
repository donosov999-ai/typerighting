import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:typefree_flutter_foundation/data/local_repository.dart';
import 'package:typefree_flutter_foundation/data/progress_view.dart';
import 'package:typefree_flutter_foundation/data/webview_migration.dart';

import 'storage_transfer_test.dart' show MemoryStore;

void main() {
  test('full legacy store migrates history, records, settings and profile', () async {
    final repo = LocalRepository(MemoryStore());
    await repo.load();

    final legacyHistory = jsonEncode([
      {'t': 1700000000000, 'wpm': 42, 'acc': 97},
      {'t': 1700000001000, 'wpm': 45, 'acc': 98},
    ]);
    final legacyCompete = jsonEncode({'sprint_en': 55});
    final legacyProgress = jsonEncode({
      'bestWpm': 65,
      'bestAcc': 92,
      'done': ['old-1', 'old-2'],
      'lastIdx': 2,
    });

    final outcome = await importWebviewValues(repo, {
      'tr_history': legacyHistory,
      'tr_compete': legacyCompete,
      'tr_progress_ruWords': legacyProgress,
      'tr_dark': '1',
      'tr_lang': 'ru',
      'tr_profile': 'm',
      'tr_name': 'Аня Петрова',
    });

    expect(outcome.result, WebviewMigrationResult.imported);
    expect(repo.data['legacy']['tr_history'], legacyHistory);
    expect(repo.data['legacy']['tr_compete'], legacyCompete);
    expect(repo.data['legacy']['tr_progress_ruWords'], legacyProgress);
    expect(repo.data['prefs']['legacyCertificateName'], 'Аня Петрова');

    final view = ProgressView(repo.data);
    expect(view.timeline, hasLength(2));
    expect(view.timeline.map((r) => r['wpm']).toSet(), {42, 45});
  });
}
