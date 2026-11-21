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
}
