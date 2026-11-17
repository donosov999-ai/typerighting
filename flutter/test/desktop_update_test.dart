import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:typefree_flutter_foundation/data/desktop_update.dart';
import 'package:typefree_flutter_foundation/data/local_repository.dart';
import 'package:typefree_flutter_foundation/design_system/templates.dart';
import 'package:typefree_flutter_foundation/main.dart';

import 'practice_flow_test.dart' show AppearanceMemory;
import 'storage_transfer_test.dart' show MemoryStore;

void main() {
  test('semantic versions compare numerically and by component', () {
    expect(compareVersions('2.60.115', '2.60.114'), greaterThan(0));
    expect(compareVersions('2.61.0', '2.60.114'), greaterThan(0));
    expect(compareVersions('2.60.3', '2.60.114'), lessThan(0));
    expect(compareVersions('2.60.114', '2.60.114.0'), 0);
    expect(compareVersions('broken', '2.60.114'), 0);
  });

  test('newer manifest selects a signed platform artifact', () async {
    final client = MockClient((request) async {
      expect(request.url.toString(), updateManifestUrl);
      return http.Response(
        jsonEncode({
          'version': '2.60.115',
          'notes': 'Fixed migration',
          'platforms': {
            'darwin-aarch64': {
              'url': 'https://github.com/donosov999-ai/typerighting/releases/download/v2.60.115/TypeFree.app.tar.gz',
              'signature': 'signed-artifact',
            },
          },
        }),
        200,
      );
    });
    final service = DesktopUpdateService(
      currentVersion: '2.60.114',
      platform: 'darwin-aarch64',
      client: client,
    );
    final update = await service.check();
    expect(update?.version, '2.60.115');
    expect(update?.notes, 'Fixed migration');
    expect(update?.url, contains('TypeFree.app.tar.gz'));
    expect(update?.signature, 'signed-artifact');
  });

  test('same/older versions and invalid artifacts stay silent', () async {
    for (final manifest in [
      {'version': '2.60.114', 'platforms': {}},
      {'version': '2.60.3', 'platforms': {}},
      {
        'version': '2.60.115',
        'platforms': {'darwin-aarch64': {}},
      },
      {
        'version': '2.60.115',
        'platforms': {
          'darwin-aarch64': {
            'url': 'http://unsafe.example/update',
            'signature': 'x',
          },
        },
      },
    ]) {
      final service = DesktopUpdateService(
        currentVersion: '2.60.114',
        platform: 'darwin-aarch64',
        client: MockClient(
          (_) async => http.Response(jsonEncode(manifest), 200),
        ),
      );
      expect(await service.check(), isNull);
    }
  });

  test('network failures return no update', () async {
    final service = DesktopUpdateService(
      currentVersion: '2.60.114',
      platform: 'darwin-aarch64',
      client: MockClient((_) async => throw StateError('offline')),
    );
    expect(await service.check(), isNull);
  });

  testWidgets('newer desktop manifest shows an explicit download dialog', (
    tester,
  ) async {
    final resources = (await tester.runAsync(Resources.load))!;
    final repo = LocalRepository(MemoryStore());
    final appearance = AppearanceController(
      resources.registry,
      AppearanceMemory(),
      existingInstall: true,
    );
    final service = DesktopUpdateService(
      currentVersion: '2.60.114',
      platform: 'darwin-aarch64',
      client: MockClient(
        (_) async => http.Response(
          jsonEncode({
            'version': '2.60.115',
            'notes': 'Migration fixes',
            'platforms': {
              'darwin-aarch64': {
                'url': 'https://github.com/donosov999-ai/typerighting/releases/download/v2.60.115/TypeFree.app.tar.gz',
                'signature': 'signed',
              },
            },
          }),
          200,
        ),
      ),
    );
    await tester.pumpWidget(
      TypeFreeApp(
        resources: resources,
        repository: repo,
        appearance: appearance,
        updater: service,
        phone: false,
      ),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('2.60.115'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('desktop-update-download')),
      findsOneWidget,
    );
    await tester.pumpWidget(const SizedBox());
    appearance.dispose();
  });

  test('download label exists in all application languages', () {
    for (final language in ['ru', 'en', 'es', 'de', 'fr', 'it', 'pt']) {
      expect(updateCopy(language, 'download'), isNot('download'));
    }
  });
}
