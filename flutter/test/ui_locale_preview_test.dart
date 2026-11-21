import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:typefree_flutter_foundation/data/local_repository.dart';
import 'package:typefree_flutter_foundation/data/ui_locale_preview.dart';
import 'package:typefree_flutter_foundation/design_system/templates.dart';
import 'package:typefree_flutter_foundation/main.dart';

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

    for (final locale in ['tr', 'ja', 'id', 'ko']) {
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
    await tester.ensureVisible(find.text('Practice language'));
    await tester.tap(find.text('Practice language'));
    await tester.pumpAndSettle();
    expect(find.text('Profile and language'), findsOneWidget);
    expect(find.text('Practice language'), findsOneWidget);
    await tester.ensureVisible(find.text('Interface language'));
    await tester.tap(find.text('Interface language'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Español').last);
    await tester.tap(find.text('Español').last);
    await tester.pumpAndSettle();
    expect(key.currentState!.uiLanguage, 'es');
    expect(key.currentState!.language, 'en');
    await tester.tap(find.text('Idioma de la interfaz'));
    await tester.pumpAndSettle();
    for (final text in ['Türkçe', '日本語', 'Bahasa Indonesia', '한국어']) {
      expect(find.text(text), findsOneWidget);
    }
    await tester.ensureVisible(find.text('日本語'));
    await tester.tap(find.text('日本語'));
    await tester.pumpAndSettle();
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

    await tester.ensureVisible(find.text('表示言語'));
    await tester.tap(find.text('表示言語'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('練習と同じ言語'));
    await tester.pumpAndSettle();
    expect(key.currentState!.uiLanguage, 'en');
    expect((reopened.data['prefs'] as Map).containsKey('uiLocale'), isFalse);
    expect((reopened.data['prefs'] as Map)['lang'], 'en');
  });
}
