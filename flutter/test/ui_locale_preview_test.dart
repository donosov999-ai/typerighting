import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:typefree_flutter_foundation/data/local_repository.dart';
import 'package:typefree_flutter_foundation/data/ui_locale_preview.dart';
import 'package:typefree_flutter_foundation/design_system/templates.dart';
import 'package:typefree_flutter_foundation/main.dart';
import 'package:typefree_flutter_foundation/features/help_page.dart';

import 'practice_flow_test.dart' show AppearanceMemory;
import 'storage_transfer_test.dart' show MemoryStore;

void main() {
  testWidgets('preview localizes UI without switching practice language', (
    tester,
  ) async {
    final resources = (await tester.runAsync(Resources.load))!;
    final repo = LocalRepository(MemoryStore());
    await repo.load();
    await repo.transaction((doc) {
      final prefs = doc['prefs'] as Map;
      prefs['lang'] = 'en';
      prefs['pet'] = false;
    });
    final key = GlobalKey<TypeFreeAppState>();
    await tester.binding.setSurfaceSize(const Size(1100, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    const firstChapters = {
      'tr': 'Başlangıç',
      'ja': 'はじめに',
      'id': 'Memulai',
      'ko': '시작하기',
    };
    for (final MapEntry(key: locale, value: firstChapter)
        in firstChapters.entries) {
      final title = uiPreviewCopy(locale, 'settings.profileAccount')!;
      await tester.pumpWidget(
        TypeFreeApp(
          key: key,
          resources: resources,
          repository: repo,
          uiPreviewLocale: locale,
          appearance: AppearanceController(
            resources.registry,
            AppearanceMemory(),
            existingInstall: true,
          ),
          initialSection: AppSection.settings,
        ),
      );
      await tester.pump();
      expect(key.currentState!.uiLanguage, locale);
      expect(
        key.currentState!.navItems.first.$3,
        uiPreviewCopy(locale, 'shellText.today'),
      );
      expect(key.currentState!.language, 'en');
      expect((repo.data['prefs'] as Map)['lang'], 'en');
      expect(find.text(title), findsOneWidget);
      final help = find.text(helpCopy(locale, 'title'));
      await tester.scrollUntilVisible(help, 150);
      await tester.tap(help);
      await tester.pumpAndSettle();
      expect(find.text(firstChapter), findsOneWidget);
      await tester.tap(
        find.descendant(
          of: find.byType(TypeFreeHelpDialog),
          matching: find.byIcon(Icons.close),
        ),
      );
      await tester.pumpAndSettle();
    }
  });

  testWidgets('interface selection persists separately and can be reset', (
    tester,
  ) async {
    final resources = (await tester.runAsync(Resources.load))!;
    final storage = MemoryStore();
    final repo = LocalRepository(storage);
    await repo.load();
    await repo.transaction((doc) {
      final prefs = doc['prefs'] as Map;
      prefs['lang'] = 'en';
      prefs['pet'] = false;
    });
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final key = GlobalKey<TypeFreeAppState>();

    Widget app(LocalRepository repository) => TypeFreeApp(
      key: key,
      resources: resources,
      repository: repository,
      enableExtraUiLocales: true,
      appearance: AppearanceController(
        resources.registry,
        AppearanceMemory(),
        existingInstall: true,
      ),
      initialSection: AppSection.settings,
    );

    await tester.pumpWidget(app(repo));
    await tester.pump();
    final interface = find.byKey(const ValueKey('interface-language-dropdown'));
    final practice = find.byKey(const ValueKey('practice-language-dropdown'));

    Future<void> openLanguages(String title) async {
      final row = find.text(title);
      expect(row, findsOneWidget);
      await tester.ensureVisible(row);
      await tester.tap(row);
      await tester.pumpAndSettle();
    }

    Future<void> select(
      Finder dropdown,
      String label, {
      double scroll = 100,
    }) async {
      await tester.tap(dropdown);
      await tester.pumpAndSettle();
      final option = find.text(label).hitTestable();
      await tester.scrollUntilVisible(
        option,
        scroll,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.tap(option);
      await tester.pumpAndSettle();
    }

    expect(find.text('Interface language'), findsNothing);
    expect(find.text('Practice language'), findsNothing);
    await openLanguages('Languages');
    expect(
      tester.widget<DropdownButton<String>>(interface).items,
      hasLength(12),
    );
    expect(tester.widget<DropdownButton<String>>(practice).items, hasLength(7));
    await select(interface, 'Español');
    expect(key.currentState!.uiLanguage, 'es');
    expect(key.currentState!.language, 'en');
    await select(interface, '日本語');
    expect(key.currentState!.uiLanguage, 'ja');
    expect(key.currentState!.language, 'en');

    await tester.pumpWidget(const SizedBox.shrink());
    final reopened = LocalRepository(storage);
    await reopened.load();
    expect((reopened.data['prefs'] as Map)['uiLocale'], 'ja');
    await tester.pumpWidget(app(reopened));
    await tester.pump();
    expect(key.currentState!.uiLanguage, 'ja');
    expect(key.currentState!.language, 'en');

    await openLanguages('言語');
    await select(practice, 'Français');
    expect(key.currentState!.language, 'fr');
    expect(key.currentState!.uiLanguage, 'ja');
    await select(interface, '練習と同じ言語', scroll: -100);
    expect(key.currentState!.uiLanguage, 'fr');
    expect((reopened.data['prefs'] as Map).containsKey('uiLocale'), isFalse);
    expect((reopened.data['prefs'] as Map)['lang'], 'fr');
  });
}
