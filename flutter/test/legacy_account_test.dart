import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:typefree_flutter_foundation/data/legacy_account.dart';

class MemoryCredentialStore implements LegacyCredentialStore {
  String? raw;

  @override
  Future<LegacyCredentials?> read() async =>
      raw == null ? null : LegacyCredentials.fromJson(raw!);

  @override
  Future<void> write(LegacyCredentials credentials) async {
    raw = credentials.toJson();
  }

  @override
  Future<void> clear() async {
    raw = null;
  }
}

void main() {
  test('numeric records use the maximum', () {
    expect(mergeLegacyProgress({'tr_span_best': '8'}, {'tr_span_best': '12'}), {
      'tr_span_best': '12',
    });
    expect(mergeLegacyProgress({'tr_span_best': '15'}, {'tr_span_best': '9'}), {
      'tr_span_best': '15',
    });
  });

  test('stars deep-merge by level and keyboard bt uses the minimum', () {
    final merged = mergeLegacyProgress(
      {
        'tr_kids': jsonEncode({
          'stars': {'1': 3, '2': 1},
        }),
        'tr_keystats': jsonEncode({
          'KeyA': {'bt': 420, 'err': 2},
        }),
      },
      {
        'tr_kids': jsonEncode({
          'stars': {'2': 3, '3': 2},
        }),
        'tr_keystats': jsonEncode({
          'KeyA': {'bt': 380, 'err': 1},
        }),
      },
    );
    expect(jsonDecode(merged['tr_kids']!), {
      'stars': {'1': 3, '2': 3, '3': 2},
    });
    expect(jsonDecode(merged['tr_keystats']!), {
      'KeyA': {'bt': 380, 'err': 2},
    });
  });

  test('history unions timestamps, sorts and keeps the latest 300', () {
    final history = jsonDecode(
      mergeLegacyProgress(
        {
          'tr_history': jsonEncode([
            {'t': 2, 'wpm': 42},
            {'t': 1, 'wpm': 40},
          ]),
        },
        {
          'tr_history': jsonEncode([
            {'t': 2, 'wpm': 42},
            {'t': 3, 'wpm': 45},
          ]),
        },
      )['tr_history']!,
    ) as List;
    expect(history.map((row) => row['t']), [1, 2, 3]);

    final longHistory = mergeLegacyProgress({}, {
      'tr_history': jsonEncode([
        for (var i = 0; i < 305; i++) {'t': i},
      ]),
    });
    final capped = jsonDecode(longHistory['tr_history']!) as List;
    expect(capped, hasLength(300));
    expect(capped.first['t'], 5);
    expect(capped.last['t'], 304);
  });

  test('longer non-history arrays and new local keys survive', () {
    final merged = mergeLegacyProgress(
      {'tr_h': '[1,2]', 'tr_name': 'Alex'},
      {'tr_h': '[1,2,3,4]', 'tr_compete': '{"wpm":40}'},
    );
    expect(jsonDecode(merged['tr_h']!), hasLength(4));
    expect(merged['tr_name'], 'Alex');
    expect(merged['tr_compete'], '{"wpm":40}');
  });

  test('cloud snapshot excludes credentials and device-only state', () {
    final snapshot = collectLegacySnapshot({
      'tr_history': '[]',
      'tr_name': 'Alex',
      'tr_acc': '{"nick":"Alex","pin":"secret"}',
      'tr_device': 'device-a',
      'tr_sess_queue': '[]',
      'tr_lang': 'ru',
      'tr_dark': '1',
      'typefree_practice_plain': '1',
    });
    expect(snapshot.keys, unorderedEquals(['tr_history', 'tr_name']));
    expect(jsonEncode(snapshot), isNot(contains('secret')));
  });

  test('credential store round trip and clear stay outside progress', () async {
    final store = MemoryCredentialStore();
    const credentials = LegacyCredentials(nick: 'Alex', pin: '1234');
    await store.write(credentials);
    expect((await store.read())?.nick, 'Alex');
    expect(store.raw, isNot(contains('tr_history')));
    await store.clear();
    expect(await store.read(), isNull);
  });

  test('invalid credential JSON is rejected', () {
    expect(() => LegacyCredentials.fromJson('{}'), throwsFormatException);
    expect(
      () => LegacyCredentials.fromJson('{"nick":"Alex","pin":""}'),
      throwsFormatException,
    );
  });
}
