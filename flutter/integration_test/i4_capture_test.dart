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

class ExpiredTransport implements CoachTransport {
  @override
  Future<Object?> call(String action, Map<String, Object?> payload) async =>
      throw const CoachException('invite_expired');
}

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('capture I4 expired invite', (tester) async {
    final resources = await Resources.load();
    final appearance = AppearanceController(
      resources.registry,
      AppearanceMemory(),
      existingInstall: true,
      legacyDark: true,
    );
    addTearDown(appearance.dispose);
    final client = CoachClient(ExpiredTransport(), appId: 'typerighting');
    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: appearance.theme(Brightness.dark, profileId: 'm'),
        home: AcceptInviteScreen(
          client: client,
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
    expect(find.byKey(const Key('coach-invite-retry')), findsOneWidget);
    expect(find.byKey(const Key('coach-invite-different')), findsOneWidget);
    final bytes = await binding.takeScreenshot('i4_actual');
    await File('/tmp/i4_actual.png').writeAsBytes(bytes as Uint8List);
  });
}
