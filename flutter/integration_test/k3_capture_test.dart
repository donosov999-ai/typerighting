import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:typefree_flutter_foundation/data/local_repository.dart';
import 'package:typefree_flutter_foundation/data/online_api.dart';
import 'package:typefree_flutter_foundation/design_system/templates.dart';
import 'package:typefree_flutter_foundation/features/competition_page.dart';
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
  @override
  Future<bool> submit(Map<String, dynamic> row) async => true;

  @override
  Future<List<dynamic>> top(
    String discipline,
    String language,
    int limit,
  ) async => [];
}

const _k3Path = '/tmp/k3_actual.png';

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

  testWidgets('capture K3 challenge created', (tester) async {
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
    raw.responses['tr_replay_save'] = '12345678-1234-1234-1234-123456789012';
    raw.responses['tr_challenge_create'] =
        '12345678-1234-1234-1234-123456789012';
    await tester.pumpWidget(
      TypeFreeApp(
        resources: resources,
        repository: repository,
        appearance: appearance,
        online: TypeFreeOnlineService(raw, FakeLeaderboardTransport()),
        socialEnabled: true,
        initialSection: AppSection.compete,
        phone: false,
      ),
    );
    for (var i = 0; i < 60; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }

    await tester.tap(find.byKey(const ValueKey('competition-sprint')));
    for (var i = 0; i < 30; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }

    final state = tester.state<CompetitionPageState>(
      find.byType(CompetitionPage),
    );
    final pattern = state.engine!.typing.pattern;
    debugPrint('K3 pattern length=${pattern.length}');
    var text = '';
    for (var i = 0; i < pattern.length; i++) {
      text += pattern[i];
      await tester.enterText(
        find.byKey(const ValueKey('competition-input')),
        text,
      );
      await tester.pump(const Duration(milliseconds: 50));
    }
    for (var i = 0; i < 120; i++) {
      await tester.pump(const Duration(milliseconds: 50));
      if (find
          .byKey(const ValueKey('competition-challenge'))
          .evaluate()
          .isNotEmpty) {
        break;
      }
    }
    debugPrint(
      'K3 result=${state.engine?.result} saved=${state.saved} error=${state.error}',
    );

    await tester.tap(find.byKey(const ValueKey('competition-challenge')));
    await tester.pump();
    expect(find.text('Вызов другу'), findsOneWidget);
    await tester.tap(
      find.byKey(const ValueKey('competition-challenge-create')),
    );
    for (var i = 0; i < 120; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }

    await _save(binding, 'k3_actual', _k3Path);
  });
}
