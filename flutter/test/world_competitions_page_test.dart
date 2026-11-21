import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:typefree_flutter_foundation/data/local_repository.dart';
import 'package:typefree_flutter_foundation/data/world_competitions.dart';
import 'package:typefree_flutter_foundation/design_system/templates.dart';
import 'package:typefree_flutter_foundation/features/world_competitions_page.dart';
import 'package:typefree_flutter_foundation/main.dart';

import 'practice_flow_test.dart' show AppearanceMemory;
import 'storage_transfer_test.dart' show MemoryStore;

void main() {
  test('service validates responses and caches by endpoint', () async {
    var calls = 0;
    var now = DateTime.utc(2026, 11, 19).millisecondsSinceEpoch;
    final service = WorldCompetitionsService(
      apiBase: 'https://world.example',
      clock: () => now,
      client: MockClient((request) async {
        calls++;
        return http.Response(
          '{"data":[{"uid":"daily","name":"Daily Competition","starts_at":"2026-11-01T00:00:00Z","ends_at":"2026-11-02T00:00:00Z"}]}',
          200,
        );
      }),
    );
    final first = await service.competitions();
    expect(first.items.single.uid, 'daily');
    expect(first.items.single.startsAt, isNotNull);
    await service.competitions();
    expect(calls, 1);
    now += const Duration(minutes: 6).inMilliseconds;
    await service.competitions();
    expect(calls, 2);
    service.dispose();
  });

  test('TypeRacer accuracy ratio is shown as a percentage', () {
    expect(WorldRaceResult.fromJson({'wpm': 36, 'acc': 1}).accuracy, 100);
    expect(
      WorldRaceResult.fromJson({'wpm': 36, 'acc': 0.9624413146}).accuracy,
      closeTo(96.24413146, 0.000001),
    );
    expect(WorldRaceResult.fromJson({'wpm': 36, 'acc': 98.2}).accuracy, 98.2);
  });

  test('service preserves a Supabase Edge base path', () async {
    late Uri requested;
    final service = WorldCompetitionsService(
      apiBase: 'https://example.supabase.co/functions/v1/typefree-world/',
      client: MockClient((request) async {
        requested = request.url;
        return http.Response('{"data":[]}', 200);
      }),
    );
    await service.competitions();
    expect(
      requested.toString(),
      'https://example.supabase.co/functions/v1/typefree-world/api/competitions',
    );
    service.dispose();
  });

  test('service enforces its request budget', () async {
    var calls = 0;
    final service = WorldCompetitionsService(
      apiBase: 'https://world.example',
      cacheTtl: Duration.zero,
      requestLimit: 2,
      client: MockClient((request) async {
        calls++;
        return http.Response('{"data":[]}', 200);
      }),
    );
    await service.competitions();
    await service.competitions();
    await expectLater(
      service.competitions(),
      throwsA(
        isA<WorldCompetitionsException>().having(
          (e) => e.kind,
          'kind',
          WorldErrorKind.rateLimited,
        ),
      ),
    );
    expect(calls, 2);
    service.dispose();
  });

  test('service maps HTTP and malformed response errors', () async {
    for (final status in [401, 403, 429, 503]) {
      final service = WorldCompetitionsService(
        apiBase: 'https://world.example',
        client: MockClient((request) async => http.Response('{}', status)),
      );
      await expectLater(
        service.competitions(),
        throwsA(isA<WorldCompetitionsException>()),
      );
      service.dispose();
    }
    final invalid = WorldCompetitionsService(
      apiBase: 'https://world.example',
      client: MockClient((request) async => http.Response('{"data":{}}', 200)),
    );
    await expectLater(
      invalid.competitions(),
      throwsA(
        isA<WorldCompetitionsException>().having(
          (e) => e.kind,
          'kind',
          WorldErrorKind.invalidResponse,
        ),
      ),
    );
    invalid.dispose();
    final name = WorldCompetitionsService(apiBase: 'https://world.example');
    await expectLater(
      name.races('не латиница'),
      throwsA(
        isA<WorldCompetitionsException>().having(
          (e) => e.kind,
          'kind',
          WorldErrorKind.invalidUsername,
        ),
      ),
    );
    name.dispose();
  });

  testWidgets('unconfigured service remains honest and external link works', (
    tester,
  ) async {
    Uri? opened;
    await tester.pumpWidget(
      MaterialApp(
        home: WorldCompetitionsPage(
          language: 'ru',
          apiBase: '',
          openExternal: (uri) async {
            opened = uri;
            return true;
          },
        ),
      ),
    );
    await tester.pump();
    expect(find.textContaining('Сервис пока не подключён.'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('open-typeracer')));
    await tester.pump();
    expect(opened.toString(), 'https://play.typeracer.com/');
  });

  testWidgets('loads competitions and searches public player history', (
    tester,
  ) async {
    final client = MockClient((request) async {
      if (request.url.path == '/api/competitions') {
        return http.Response(
          '{"data":[{"name":"Daily Competition","starts_at":"2026-11-01T00:00:00Z","ends_at":"2026-11-02T00:00:00Z"}]}',
          200,
        );
      }
      if (request.url.path == '/api/races' &&
          request.url.queryParameters['user'] == 'odv999') {
        return http.Response(
          '{"data":[{"wpm":38.3,"acc":98.2,"t":1793520000,"nr":42}]}',
          200,
        );
      }
      return http.Response('{}', 404);
    });
    await tester.pumpWidget(
      MaterialApp(
        home: WorldCompetitionsPage(
          language: 'ru',
          service: WorldCompetitionsService(
            apiBase: 'https://world.example',
            client: client,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Daily Competition'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('world-player')),
      250,
      scrollable: find
          .descendant(
            of: find.byType(ListView),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.enterText(
      find.byKey(const ValueKey('world-player')),
      'odv999',
    );
    tester.testTextInput.hide();
    await tester.scrollUntilVisible(
      find.text('Показать результаты'),
      200,
      scrollable: find
          .descendant(
            of: find.byType(ListView),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.tap(find.text('Показать результаты'));
    await tester.pumpAndSettle();
    expect(find.text('38 WPM · 98%'), findsOneWidget);
    expect(find.textContaining('№ 42'), findsOneWidget);
  });

  testWidgets('server errors recover through retry', (tester) async {
    var calls = 0;
    final client = MockClient((request) async {
      calls++;
      if (calls == 1) return http.Response('{}', 503);
      return http.Response(
        '{"data":[{"name":"Daily Competition","starts_at":"2026-11-01T00:00:00Z","ends_at":"2026-11-02T00:00:00Z"}]}',
        200,
      );
    });
    await tester.pumpWidget(
      MaterialApp(
        home: WorldCompetitionsPage(
          language: 'ru',
          service: WorldCompetitionsService(
            apiBase: 'https://world.example',
            client: client,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      find.textContaining('Не удалось загрузить соревнования.'),
      findsOneWidget,
    );
    expect(find.text('Повторить'), findsOneWidget);
    await tester.tap(find.text('Повторить'));
    await tester.pumpAndSettle();
    expect(find.text('Daily Competition'), findsOneWidget);
    expect(find.byKey(const ValueKey('world-error')), findsNothing);
    expect(calls, 2);
  });

  testWidgets('seven languages stay usable on narrow large-text screens', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    for (final language in ['ru', 'en', 'es', 'de', 'fr', 'it', 'pt']) {
      await tester.pumpWidget(
        MaterialApp(
          home: MediaQuery(
            data: const MediaQueryData(
              size: Size(320, 800),
              textScaler: TextScaler.linear(2),
            ),
            child: WorldCompetitionsPage(
              key: ValueKey(language),
              language: language,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('world-error')),
        200,
        scrollable: find
            .descendant(
              of: find.byType(ListView),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      expect(tester.takeException(), isNull, reason: language);
      expect(find.byKey(const ValueKey('world-error')), findsOneWidget);
    }
  });

  testWidgets('real CompetitionPage opens World competitions', (tester) async {
    final resources = (await tester.runAsync(Resources.load))!;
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
    await tester.binding.setSurfaceSize(const Size(430, 900));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      TypeFreeApp(
        resources: resources,
        repository: repository,
        appearance: appearance,
        initialSection: AppSection.compete,
        phone: false,
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('world-competitions-open')));
    await tester.pumpAndSettle();
    expect(find.text('TypeRacer · внешняя площадка'), findsOneWidget);
    expect(find.byKey(const ValueKey('open-typeracer')), findsOneWidget);
  });
}
