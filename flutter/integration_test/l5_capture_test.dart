import 'dart:io';
import 'dart:typed_data';

import 'package:ecosystem_coach/ecosystem_coach.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:typefree_flutter_foundation/data/coach_bridge.dart';
import 'package:typefree_flutter_foundation/data/coach_strings.dart';
import 'package:typefree_flutter_foundation/design_system/templates.dart';
import 'package:typefree_flutter_foundation/main.dart';

import '../test/practice_flow_test.dart' show AppearanceMemory;

class PreviewTransport implements CoachTransport {
  PreviewTransport(this.expired);
  final bool expired;

  @override
  Future<Object?> call(String action, Map<String, Object?> payload) async {
    if (expired) throw const CoachException('invite_expired');
    return {
      'coach_name': 'Marina Sokolova',
      'app_id': 'typerighting',
      'expires_at': DateTime.now()
          .add(const Duration(days: 3))
          .toIso8601String(),
    };
  }
}

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  Future<void> save(String name) async {
    final bytes = await binding.takeScreenshot(name);
    await File('/tmp/$name.png').writeAsBytes(bytes as Uint8List);
  }

  Future<AppearanceController> appearance() async {
    final resources = await Resources.load();
    final value = AppearanceController(
      resources.registry,
      AppearanceMemory(),
      existingInstall: true,
      legacyDark: true,
    );
    addTearDown(value.dispose);
    return value;
  }

  testWidgets('capture L5 declined and expired invite states', (tester) async {
    final controller = await appearance();
    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: controller.theme(Brightness.dark, profileId: 'm'),
        home: AcceptInviteScreen(
          key: UniqueKey(),
          client: CoachClient(PreviewTransport(false), appId: 'typerighting'),
          code: 'c0ffee' * 8,
          strings: typefreeCoachStrings('ru'),
          frame: typeFreeCoachFrame('ru'),
        ),
      ),
    );
    for (var i = 0; i < 60; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    await tester.ensureVisible(
      find.byKey(const Key('coach-decline'), skipOffstage: false),
    );
    await tester.tap(find.byKey(const Key('coach-decline')));
    await tester.pump();
    expect(find.byKey(const Key('coach-declined')), findsOneWidget);
    await save('l5_declined_actual');

    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: controller.theme(Brightness.dark, profileId: 'm'),
        home: AcceptInviteScreen(
          key: UniqueKey(),
          client: CoachClient(PreviewTransport(true), appId: 'typerighting'),
          code: 'c0ffee' * 8,
          strings: typefreeCoachStrings('ru'),
          frame: typeFreeCoachFrame('ru'),
        ),
      ),
    );
    for (var i = 0; i < 60; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(find.byKey(const Key('coach-invite-expired')), findsOneWidget);
    await save('l5_expired_actual');
  });
}
