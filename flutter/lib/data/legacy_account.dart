import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

const legacyAccountStorageKey = 'typefree.legacy-account.credentials.v1';
const legacyHistoryLimit = 300;

const legacyDeviceOnlyKeys = {
  'tr_bridge',
  'tr_hardkeys',
  'tr_metro',
  'tr_metro_bpm',
  'tr_dark',
  'tr_flow',
  'tr_lang',
  'tr_acc',
  'tr_device',
  'tr_sess_queue',
  'tr_sess_debug',
  'tr_pet',
};

class LegacyCredentials {
  const LegacyCredentials({required this.nick, required this.pin});

  final String nick;
  final String pin;

  factory LegacyCredentials.fromJson(String raw) {
    final value = jsonDecode(raw);
    if (value is! Map ||
        value['nick'] is! String ||
        value['pin'] is! String ||
        (value['nick'] as String).isEmpty ||
        (value['pin'] as String).isEmpty) {
      throw const FormatException('Invalid legacy credentials');
    }
    return LegacyCredentials(nick: value['nick'], pin: value['pin']);
  }

  String toJson() => jsonEncode({'nick': nick, 'pin': pin});
}

abstract class LegacyCredentialStore {
  Future<LegacyCredentials?> read();
  Future<void> write(LegacyCredentials credentials);
  Future<void> clear();
}

class SecureLegacyCredentialStore implements LegacyCredentialStore {
  const SecureLegacyCredentialStore([
    this._storage = const FlutterSecureStorage(),
  ]);

  final FlutterSecureStorage _storage;

  @override
  Future<LegacyCredentials?> read() async {
    final raw = await _storage.read(key: legacyAccountStorageKey);
    if (raw == null) return null;
    try {
      return LegacyCredentials.fromJson(raw);
    } on FormatException {
      return null;
    }
  }

  @override
  Future<void> write(LegacyCredentials credentials) =>
      _storage.write(key: legacyAccountStorageKey, value: credentials.toJson());

  @override
  Future<void> clear() => _storage.delete(key: legacyAccountStorageKey);
}

Map<String, String> collectLegacySnapshot(Map<String, String> values) => {
  for (final entry in values.entries)
    if (entry.key.startsWith('tr_') &&
        !legacyDeviceOnlyKeys.contains(entry.key))
      entry.key: entry.value,
};

List<dynamic> _mergeHistory(List<dynamic> first, List<dynamic> second) {
  final seen = <num>{};
  final merged = <dynamic>[];
  for (final row in [...first, ...second]) {
    if (row is Map && row['t'] is num) {
      if (!seen.add(row['t'] as num)) continue;
    }
    merged.add(row);
  }
  merged.sort((a, b) {
    num timestamp(dynamic row) =>
        row is Map && row['t'] is num ? row['t'] as num : 0;
    return timestamp(a).compareTo(timestamp(b));
  });
  return merged.length > legacyHistoryLimit
      ? merged.sublist(merged.length - legacyHistoryLimit)
      : merged;
}

dynamic _deepMerge(dynamic first, dynamic second, String? key) {
  if (first is num && second is num) {
    return key == 'bt'
        ? (first < second ? first : second)
        : (first > second ? first : second);
  }
  if (first is List && second is List) {
    if (key == 'tr_history') return _mergeHistory(first, second);
    return first.length >= second.length ? first : second;
  }
  if (first is Map && second is Map) {
    final result = <String, dynamic>{};
    for (final entry in first.entries) {
      result[entry.key.toString()] = entry.value;
    }
    for (final entry in second.entries) {
      final entryKey = entry.key.toString();
      result[entryKey] = result.containsKey(entryKey)
          ? _deepMerge(result[entryKey], entry.value, entryKey)
          : entry.value;
    }
    return result;
  }
  return second ?? first;
}

String _mergeValue(String first, String second, String key) {
  try {
    final a = jsonDecode(first);
    final b = jsonDecode(second);
    return jsonEncode(_deepMerge(a, b, key));
  } on FormatException {
    final a = num.tryParse(first);
    final b = num.tryParse(second);
    if (a != null && b != null) return (a > b ? a : b).toString();
    return second.isNotEmpty ? second : first;
  }
}

Map<String, String> mergeLegacyProgress(
  Map<String, String> server,
  Map<String, String> local,
) {
  final result = Map<String, String>.from(server);
  for (final entry in local.entries) {
    result[entry.key] = result.containsKey(entry.key)
        ? _mergeValue(result[entry.key]!, entry.value, entry.key)
        : entry.value;
  }
  final rawHistory = result['tr_history'];
  if (rawHistory != null) {
    try {
      final history = jsonDecode(rawHistory);
      if (history is List) {
        result['tr_history'] = jsonEncode(_mergeHistory(const [], history));
      }
    } on FormatException {
      // Validation belongs to the storage boundary; preserve the original here.
    }
  }
  return result;
}
