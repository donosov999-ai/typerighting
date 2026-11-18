import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:typefree_flutter_foundation/data/local_repository.dart';
import 'package:typefree_flutter_foundation/data/online_api.dart';
import 'package:typefree_flutter_foundation/design_system/templates.dart';
import 'package:typefree_flutter_foundation/main.dart';

import 'online_api_test.dart' show FakeRawTransport, FakeLeaderboard, uuid;
import 'practice_flow_test.dart' show AppearanceMemory;
import 'storage_transfer_test.dart' show MemoryStore;

Future<GlobalKey<TypeFreeAppState>> pumpCompetition(
  WidgetTester tester,
  TypeFreeOnlineService online,
) async {
  final resources = (await tester.runAsync(Resources.load))!;
  final repo = LocalRepository(MemoryStore());
  await repo.transaction(
    (doc) => (doc['prefs'] as Map).addAll(<String, dynamic>{
      'lang': 'en',
      'profile': 'm',
      'pet': false,
      'motion': false,
    }),
  );
  final appearance = AppearanceController(
    resources.registry,
    AppearanceMemory(),
    existingInstall: true,
  );
  addTearDown(appearance.dispose);
  await tester.binding.setSurfaceSize(const Size(1280, 900));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  final key = GlobalKey<TypeFreeAppState>();
  await tester.pumpWidget(
    TypeFreeApp(
      key: key,
      initialSection: AppSection.compete,
      resources: resources,
      repository: repo,
      appearance: appearance,
      online: online,
      socialEnabled: true,
    ),
  );
  await tester.pump();
  return key;
}

void main() {
  testWidgets('result publishes score/league/challenge and opens boards', (
    tester,
  ) async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          SystemChannels.platform,
          (call) async => null,
        );
    addTearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, null);
    });
    final raw = FakeRawTransport();
    raw.responses['tr_replay_save'] = uuid;
    raw.responses['tr_challenge_create'] = uuid;
    raw.responses['tr_league_board'] = [
      {'nick': 'League A', 'wpm': 70, 'accuracy': 99, 'rank': 1},
    ];
    final table = FakeLeaderboard();
    final key = await pumpCompetition(
      tester,
      TypeFreeOnlineService(raw, table),
    );
    final page = key.currentState!.competitionKey.currentState!;
    page.start('alpha_fwd');
    await tester.pump();
    var prefix = '';
    for (final character in page.engine!.typing.pattern.split('')) {
      prefix += character;
      tester.testTextInput.updateEditingValue(
        TextEditingValue(
          text: prefix,
          selection: TextSelection.collapsed(offset: prefix.length),
        ),
      );
      await tester.pump();
    }
    expect(page.engine!.result, isNotNull);
    expect(await page.finishAndSave(), true);
    await tester.pumpAndSettle();
    expect(page.widget.socialEnabled, isTrue);
    expect(page.widget.profile, 'm');
    expect(page.point, isNotNull);
    expect(
      raw.calls.any((c) => c['function'] == 'tr_league_submit'),
      isTrue,
      reason: '${raw.calls}',
    );

    await tester.ensureVisible(
      find.byKey(const ValueKey('competition-publish')),
    );
    await tester.tap(find.byKey(const ValueKey('competition-publish')));
    await tester.pumpAndSettle();
    expect(table.submitted.single['discipline'], 'alpha_fwd');
    expect(find.text('League A · 70 WPM · 99%'), findsNothing);

    await tester.ensureVisible(
      find.byKey(const ValueKey('competition-challenge')),
    );
    await tester.tap(find.byKey(const ValueKey('competition-challenge')));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('competition-challenge-create')),
      findsOneWidget,
    );
    await tester.tap(
      find.byKey(const ValueKey('competition-challenge-create')),
    );
    await tester.pumpAndSettle();
    expect(raw.calls.any((c) => c['function'] == 'tr_replay_save'), isTrue);
    expect(
      raw.calls.any((c) => c['function'] == 'tr_challenge_create'),
      isTrue,
    );
    expect(find.textContaining(uuid), findsOneWidget);

    await tester.ensureVisible(
      find.byKey(const ValueKey('competition-challenge-copy')),
    );
    await tester.tap(find.byKey(const ValueKey('competition-challenge-copy')));
    await tester.pumpAndSettle();
    expect(page.copied, isTrue);

    await tester.tap(find.byKey(const ValueKey('competition-challenge-back')));
    await tester.pumpAndSettle();
    await tester.ensureVisible(
      find.byKey(const ValueKey('competition-league-result')),
    );
    await tester.tap(find.byKey(const ValueKey('competition-league-result')));
    await tester.pumpAndSettle();
    expect(find.text('League A'), findsOneWidget);
    expect(page.onlineFailed, isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('incoming challenge loads discipline, target and remote replay', (
    tester,
  ) async {
    final raw = FakeRawTransport();
    raw.responses['tr_challenge_get'] = {
      'from_nick': 'Remote',
      'discipline': 'sprint',
      'lang': 'en',
      'target_wpm': 65,
      'target_acc': 97,
      'replay_id': uuid,
    };
    raw.responses['tr_replay_get'] = {
      'nick': 'Remote',
      'wpm': 65,
      'accuracy': 97,
      'timeline': [
        {'c': 'T', 't': 100},
      ],
    };
    final key = await pumpCompetition(
      tester,
      TypeFreeOnlineService(raw, FakeLeaderboard()),
    );
    final page = key.currentState!.competitionKey.currentState!;
    await page.openChallenge(uuid);
    await tester.pump();
    expect(page.engine?.discipline, 'sprint');
    expect(page.challengeTarget, 65);
    expect(page.challengeFrom, 'Remote');
    expect(page.ghost, hasLength(1));
    expect(raw.calls.map((c) => c['function']), [
      'tr_challenge_get',
      'tr_replay_get',
    ]);
    expect(page.onlineFailed, isFalse);
  });

  testWidgets('deep link routes to the incoming challenge', (tester) async {
    final raw = FakeRawTransport();
    raw.responses['tr_challenge_get'] = {
      'from_nick': 'Remote',
      'discipline': 'sprint',
      'lang': 'en',
      'target_wpm': 65,
      'replay_id': null,
    };
    final key = await pumpCompetition(
      tester,
      TypeFreeOnlineService(raw, FakeLeaderboard()),
    );
    key.currentState!.handleIncomingLink(
      Uri.parse('pro.typefree.app://compete?challenge=$uuid'),
    );
    await tester.pumpAndSettle();
    final page = key.currentState!.competitionKey.currentState!;
    expect(key.currentState!.section, AppSection.compete);
    expect(page.engine?.discipline, 'sprint');
    expect(page.challengeTarget, 65);
    expect(raw.calls.single['function'], 'tr_challenge_get');
  });
}
