import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:typefree_flutter_foundation/data/local_repository.dart';
import 'package:typefree_flutter_foundation/data/online_api.dart';
import 'package:typefree_flutter_foundation/design_system/templates.dart';
import 'package:typefree_flutter_foundation/main.dart';

import '../test/practice_flow_test.dart' show AppearanceMemory;
import '../test/storage_transfer_test.dart' show MemoryStore;

class FakeRawRpcTransport implements RawRpcTransport {
  final responses = <String, dynamic>{};

  @override
  Future<dynamic> call(String function, Map<String, dynamic> body) async =>
      responses[function];
}

class FakeLeaderboardTransport implements LeaderboardTransport {
  List<Map<String, dynamic>> rows = [];

  @override
  Future<bool> submit(Map<String, dynamic> row) async => true;

  @override
  Future<List<dynamic>> top(
    String discipline,
    String language,
    int limit,
  ) async => rows;
}

const _k1Path = '/tmp/k1_actual.png';
const _k2Path = '/tmp/k2_actual.png';

final _leaderboardRows = [
  for (final (i, name, wpm, acc) in [
    (1, 'СолнечныйКот', 612, 99),
    (2, 'ЛеснойВетер', 598, 98),
    (3, 'Горизонт', 577, 98),
    (4, 'Чай_и_Клавиши', 521, 97),
    (5, 'МорскаяПауза', 498, 97),
    (6, 'БыстрыйЛис', 476, 96),
    (7, 'СеверноеСияние', 463, 96),
    (8, 'КлавиатурныйДзен', 451, 95),
    (9, 'ТихийРитм', 438, 95),
    (10, 'ВечернийЧай', 421, 94),
  ])
    {'rank': i, 'name': name, 'wpm': wpm, 'accuracy': acc},
];

final _leagueRows = [
  for (final (i, name, wpm, acc, ex) in [
    (1, 'СолнечныйКот', 562, 99, 42),
    (2, 'ЛеснойВетер', 541, 98, 38),
    (3, 'МорскаяПауза', 518, 97, 31),
    (4, 'Горизонт', 498, 97, 28),
    (5, 'БыстрыйЛис', 476, 96, 25),
    (6, 'КлавиатурныйДзен', 452, 96, 22),
    (7, 'ТихийРитм', 441, 95, 19),
  ])
    {'rank': i, 'nick': name, 'wpm': wpm, 'accuracy': acc, 'exercises': ex},
];

Future<void> _pumpCompetition(WidgetTester tester) async {
  final resources = await Resources.load();
  final repository = LocalRepository(MemoryStore());
  await repository.load();
  await repository.transaction((doc) {
    (doc['prefs'] as Map).addAll(<String, dynamic>{
      'profile': 'm',
      'pet': false,
      'lang': 'ru',
    });
  });
  final appearance = AppearanceController(
    resources.registry,
    AppearanceMemory(),
    existingInstall: true,
    legacyDark: true,
  );
  addTearDown(appearance.dispose);
  final raw = FakeRawRpcTransport();
  raw.responses['tr_league_board'] = _leagueRows;
  final leaderboard = FakeLeaderboardTransport()..rows = _leaderboardRows;
  await tester.pumpWidget(
    TypeFreeApp(
      resources: resources,
      repository: repository,
      appearance: appearance,
      online: TypeFreeOnlineService(raw, leaderboard),
      socialEnabled: true,
      initialSection: AppSection.compete,
      phone: false,
    ),
  );
  for (var i = 0; i < 60; i++) {
    await tester.pump(const Duration(milliseconds: 16));
  }
}

Future<void> _save(
  IntegrationTestWidgetsFlutterBinding binding,
  String name,
  String path,
) async {
  final bytes = await binding.takeScreenshot(name);
  await File(path).writeAsBytes(bytes as Uint8List);
  debugPrint('saved $path');
}

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('capture K1 leaderboard and K2 weekly league', (tester) async {
    await _pumpCompetition(tester);

    await tester.tap(find.byKey(const ValueKey('competition-board')));
    for (var i = 0; i < 60; i++) {
      await tester.pump(const Duration(milliseconds: 16));
      if (find
          .byKey(const ValueKey('competition-online-row-0'))
          .evaluate()
          .isNotEmpty) {
        break;
      }
    }
    await tester.pump();
    expect(
      find.text('Лучшие результаты среди всех пользователей TypeFree'),
      findsOneWidget,
    );
    await _save(binding, 'k1_actual', _k1Path);

    await tester.tap(find.byKey(const ValueKey('competition-board-back')));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('competition-league')));
    for (var i = 0; i < 60; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    await _save(binding, 'k2_actual', _k2Path);
  });
}
