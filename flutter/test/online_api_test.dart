import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:typefree_flutter_foundation/data/online_api.dart';

class FakeRawTransport implements RawRpcTransport {
  final calls = <Map<String, dynamic>>[];
  final responses = <String, dynamic>{};

  @override
  Future<dynamic> call(String function, Map<String, dynamic> body) async {
    calls.add({'function': function, 'body': body});
    return responses[function];
  }
}

class FakeLeaderboard implements LeaderboardTransport {
  final submitted = <Map<String, dynamic>>[];
  String? discipline, language;
  int? limit;

  @override
  Future<bool> submit(Map<String, dynamic> row) async {
    submitted.add(row);
    return true;
  }

  @override
  Future<List<dynamic>> top(
    String discipline,
    String language,
    int limit,
  ) async {
    this.discipline = discipline;
    this.language = language;
    this.limit = limit;
    return [
      {'name': 'A', 'wpm': 65},
    ];
  }
}

const uuid = '12345678-1234-4123-8123-123456789012';

void main() {
  test(
    'replay and challenge use the legacy request and public URL contracts',
    () async {
      final transport = FakeRawTransport();
      transport.responses['tr_replay_save'] = uuid;
      transport.responses['tr_challenge_create'] = uuid;
      final service = TypeFreeOnlineService(transport);
      final replayId = await service.saveReplay(
        nick: 'Alex',
        discipline: 'sprint',
        language: 'en',
        wpm: 62.6,
        accuracy: 97.25,
        timeline: [
          {'c': 'a', 't': 12},
        ],
      );
      final challengeId = await service.createChallenge(
        nick: 'Alex',
        discipline: 'sprint',
        language: 'en',
        target: 62.4,
        accuracy: 97.25,
        replayId: replayId,
      );
      expect(replayId, uuid);
      expect(challengeId, uuid);
      expect(
        TypeFreeOnlineService.challengeUrl(challengeId!),
        endsWith('/$uuid'),
      );
      expect(transport.calls[0], {
        'function': 'tr_replay_save',
        'body': {
          'p_nick': 'Alex',
          'p_disc': 'sprint',
          'p_lang': 'en',
          'p_wpm': 63,
          'p_acc': 97.25,
          'p_timeline': [
            {'c': 'a', 't': 12},
          ],
        },
      });
      expect(transport.calls[1]['body'], {
        'p_from': 'Alex',
        'p_disc': 'sprint',
        'p_lang': 'en',
        'p_target': 62,
        'p_acc': 97.25,
        'p_replay': uuid,
      });
    },
  );

  test(
    'certificate rounds and clamps exactly like the legacy client',
    () async {
      final transport = FakeRawTransport();
      transport.responses['tr_cert_create'] = uuid;
      final service = TypeFreeOnlineService(transport);
      final url = await service.registerCertificate(
        nick: '',
        discipline: 'exam-5',
        language: 'ru',
        wpm: -2,
        accuracy: 97.256,
      );
      expect(url, endsWith('/functions/v1/cert/$uuid'));
      expect(transport.calls.single['body'], {
        'p_nick': 'Anon',
        'p_disc': 'exam-5',
        'p_lang': 'ru',
        'p_wpm': 0,
        'p_acc': 97.26,
      });
    },
  );

  test(
    'league rows and replay/challenge maps are decoded defensively',
    () async {
      final transport = FakeRawTransport();
      transport.responses['tr_league_board'] = [
        {'nick': 'A', 'wpm': 60, 'accuracy': 98, 'rank': 1},
        'invalid',
      ];
      transport.responses['tr_replay_get'] = {'timeline': []};
      transport.responses['tr_challenge_get'] = {'target_wpm': 60};
      final service = TypeFreeOnlineService(transport);
      expect(await service.leagueBoard(discipline: 'sprint', language: 'en'), [
        {'nick': 'A', 'wpm': 60, 'accuracy': 98, 'rank': 1},
      ]);
      expect(await service.replay(uuid), {'timeline': []});
      expect(await service.challenge(uuid), {'target_wpm': 60});
      expect(
        await service.submitLeague(
          nick: 'A',
          discipline: 'sprint',
          language: 'en',
          wpm: 60,
          accuracy: 98,
        ),
        isNull,
      );
    },
  );

  test('leaderboard uses the separate table transport', () async {
    final table = FakeLeaderboard();
    final service = TypeFreeOnlineService(FakeRawTransport(), table);
    expect(await service.submitLeaderboard({'name': 'A', 'wpm': 65}), isTrue);
    expect(table.submitted.single, {'name': 'A', 'wpm': 65});
    expect(await service.leaderboard(discipline: 'sprint', language: 'en'), [
      {'name': 'A', 'wpm': 65},
    ]);
    expect(table.discipline, 'sprint');
    expect(table.language, 'en');
    expect(table.limit, 10);
  });

  test(
    'raw Supabase transport decodes scalar UUID and returns null on errors',
    () async {
      late http.Request request;
      final transport = SupabaseRawRpcTransport(
        client: MockClient((req) async {
          request = req;
          return http.Response(jsonEncode(uuid), 200);
        }),
      );
      expect(await transport.call('tr_cert_create', {'x': 1}), uuid);
      expect(request.url.path, '/rest/v1/rpc/tr_cert_create');
      expect(jsonDecode(request.body), {'x': 1});

      final failed = SupabaseRawRpcTransport(
        client: MockClient((_) async => http.Response('{}', 500)),
      );
      expect(await failed.call('tr_cert_create', const {}), isNull);
    },
  );
}
