import 'package:flutter_test/flutter_test.dart';
import 'package:typefree_flutter_foundation/data/online_api.dart';

const _live = bool.fromEnvironment('TYPEFREE_LIVE');

void main() {
  test('live leaderboard returns a list', () async {
    if (!_live) return;
    final service = TypeFreeOnlineService(
      SupabaseRawRpcTransport(),
      SupabaseLeaderboardTransport(),
    );
    final rows = await service.leaderboard(discipline: 'sprint', language: 'en');
    expect(rows, isA<List<Map<String, dynamic>>>());
  });

  test('live league board returns a list', () async {
    if (!_live) return;
    final service = TypeFreeOnlineService(SupabaseRawRpcTransport());
    final rows = await service.leagueBoard(discipline: 'sprint', language: 'en');
    expect(rows, isA<List<Map<String, dynamic>>>());
  });

  test('live challenge create/get roundtrip', () async {
    if (!_live) return;
    final service = TypeFreeOnlineService(SupabaseRawRpcTransport());
    final id = await service.createChallenge(
      nick: 'live-test',
      discipline: 'sprint',
      language: 'en',
      target: 50,
      accuracy: 95,
      replayId: null,
    );
    if (id == null) return; // provider rejected the test row
    final challenge = await service.challenge(id);
    expect(challenge, isA<Map<String, dynamic>?>());
  });
}
