import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:typefree_flutter_foundation/design_system/templates.dart';
import 'package:typefree_flutter_foundation/features/common_copy.dart';
import 'package:typefree_flutter_foundation/features/keyboard_guide.dart';
import 'package:typefree_flutter_foundation/features/weak_keys_page.dart';
import 'package:typefree_flutter_foundation/main.dart';

/// DESIGN_TEMPLATE_REF §6: under 740 px the five-row guide keeps its size,
/// scrolls sideways with an explicit hint and keeps the next key in view.
void main() {
  testWidgets('C6: phone gets compact ЙЦУКЕН heat rows, wide keeps the guide', (
    tester,
  ) async {
    final resources = (await tester.runAsync(Resources.load))!;
    final model = KeyboardModel(
      Map<String, dynamic>.from(
        (resources.keyboards['windows'] as Map)['qwerty'] as Map,
      ),
    );
    final theme = AppearanceController(
      resources.registry,
      _Memory(),
      existingInstall: true,
    ).theme(Brightness.dark);
    Future<void> show(double width) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: theme,
          home: Scaffold(
            body: SingleChildScrollView(
              child: Center(
                child: SizedBox(
                  width: width,
                  child: WeakKeysPage(
                    keyboard: model,
                    statistics: const {
                      'j': {'ok': 2, 'err': 8},
                    },
                    sessions: const [],
                    language: 'ru',
                    profile: 'm',
                    tr: (k) => k,
                    onGenerate: () {},
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pump();
    }

    await show(390);
    expect(find.byKey(const ValueKey('compact-heat-map')), findsOneWidget);
    expect(find.byType(KeyboardGuide), findsNothing);
    for (final l in ['Й', 'Ъ', 'Ф', 'Э', 'Я', 'Ю']) {
      expect(find.text(l), findsOneWidget, reason: l);
    }
    final o = tester.widget<Container>(
      find.ancestor(of: find.text('О'), matching: find.byType(Container)).first,
    );
    final a = tester.widget<Container>(
      find.ancestor(of: find.text('А'), matching: find.byType(Container)).first,
    );
    expect(
      (o.decoration as BoxDecoration).color,
      isNot((a.decoration as BoxDecoration).color),
      reason: 'О (key J) has stats',
    );
    expect(tester.takeException(), isNull);
    await show(900);
    expect(find.byType(KeyboardGuide), findsOneWidget);
    expect(find.byKey(const ValueKey('compact-heat-map')), findsNothing);
  });

  testWidgets('D3 finger hint comes from homeOf, both hands, RU and EN', (
    tester,
  ) async {
    final resources = (await tester.runAsync(Resources.load))!;
    final model = KeyboardModel(
      Map<String, dynamic>.from(
        (resources.keyboards['windows'] as Map)['qwerty'] as Map,
      ),
    );
    expect(
      fingerHint(model, 'ц', true, 'ru'),
      'Жми: безымянный палец левой руки',
      reason: 'ц = W → home S',
    );
    expect(fingerHint(model, 'f', false, 'en'), 'Use your left index finger');
    expect(
      fingerHint(model, 'o', false, 'en'),
      'Use your right ring finger',
      reason: 'O → home L',
    );
    expect(fingerHint(model, ' ', false, 'ru'), 'Большой палец');
    expect(fingerHint(model, null, false, 'ru'), isNull);
    for (final language in ['es', 'de', 'fr', 'it', 'pt']) {
      expect(fingerHint(model, 'k', false, language), isNotEmpty);
    }
  });

  testWidgets('narrow guide: hint, real size, follows the expected key', (
    tester,
  ) async {
    final resources = (await tester.runAsync(Resources.load))!;
    final model = KeyboardModel(
      Map<String, dynamic>.from(
        (resources.keyboards['windows'] as Map)['qwerty'] as Map,
      ),
    );
    final theme = AppearanceController(
      resources.registry,
      _Memory(),
      existingInstall: true,
    ).theme(Brightness.dark);
    Future<void> show(
      String? expected,
      double width, {
      TargetPlatform platform = TargetPlatform.android,
    }) async {
      debugDefaultTargetPlatformOverride = platform;
      await tester.pumpWidget(
        Theme(
          data: theme.copyWith(platform: platform),
          child: MaterialApp(
            theme: theme.copyWith(platform: platform),
            home: Scaffold(
              body: Center(
                child: SizedBox(
                  width: width,
                  child: KeyboardGuide(
                    model: model,
                    expected: expected,
                    ru: false,
                    language: 'en',
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.pump();
      debugDefaultTargetPlatformOverride = null;
    }

    ScrollPosition position() => tester.state<ScrollableState>(find.byType(Scrollable)).position;

    await show('p', 390);
    expect(find.byKey(const ValueKey('compact-keyboard-guide')), findsOneWidget);
    expect(find.text('${commonCopy('en', 'nextChar')}: p'), findsOneWidget);
    expect(
      tester.getSize(find.byKey(const ValueKey('compact-keyboard-guide'))).width,
      390,
      reason: 'compact guide fills the narrow column',
    );
    expect(find.byType(Scrollable), findsNothing, reason: 'compact does not scroll');

    // Desktop window between 600 and 740: wide guide that needs sideways scroll.
    await show('p', 700, platform: TargetPlatform.macOS);
    expect(
      find.text(keyboardScrollHint('en')),
      findsOneWidget,
      reason: 'narrow desktop: scroll hint',
    );
    expect(
      find.byKey(const ValueKey('compact-keyboard-guide')),
      findsNothing,
      reason: 'narrow desktop uses full guide',
    );
    expect(
      tester.getSize(find.byType(CustomPaint).last).width,
      740,
      reason: 'no shrinking',
    );
    var pos = position();
    expect(
      pos.pixels,
      greaterThan(0),
      reason: '«p» is on the right: scrolled to it',
    );
    await show('q', 700, platform: TargetPlatform.macOS);
    pos = position();
    expect(pos.pixels, 0, reason: '«q» is on the left');
    await show(null, 700, platform: TargetPlatform.macOS);
    pos = position();
    expect(pos.pixels, 0);

    // Wide desktop: guide fits, no scroll hint.
    await show('p', 900, platform: TargetPlatform.macOS);
    expect(find.text(keyboardScrollHint('en')), findsNothing);
    expect(tester.takeException(), isNull);
  });
}

class _Memory implements AppearanceStore {
  @override
  Future<void> save(Map<String, Object> value) async {}
}
