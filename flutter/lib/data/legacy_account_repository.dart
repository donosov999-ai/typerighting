import 'legacy_account.dart';
import 'legacy_values.dart';
import 'local_repository.dart';

Map<String, String> legacyAccountSnapshot(LocalRepository repository) =>
    collectLegacySnapshot(
      Map<String, String>.from(repository.data['legacy'] as Map),
    );

Future<void> applyLegacyAccountSnapshot(
  LocalRepository repository,
  Map<String, String> snapshot,
) async {
  final accepted = <String, String>{};
  String? certificateName;
  for (final entry in snapshot.entries) {
    final key = entry.key;
    if (!key.startsWith('tr_') || legacyDeviceOnlyKeys.contains(key)) {
      throw const FormatException('Forbidden account snapshot key');
    }
    if (key == 'tr_name') {
      if (entry.value.length > 1000000) {
        throw const FormatException('Oversized certificate name');
      }
      certificateName = entry.value;
      continue;
    }
    if (safeLegacyKey(key) ||
        key == 'tr_progress_custom' ||
        key == 'tr_progress_custom_plain') {
      validateLegacyValue(key, entry.value);
      accepted[key] = entry.value;
    }
  }
  await repository.transaction((doc) {
    final legacy = doc['legacy'] as Map;
    legacy.addAll(accepted);
    if (certificateName != null) {
      final prefs = doc['prefs'] as Map;
      prefs.putIfAbsent('legacyCertificateName', () => certificateName);
      final profile = prefs['profile'];
      if (const ['m', 'f', 'kids'].contains(profile) &&
          certificateName.length <= 512) {
        prefs.putIfAbsent('certificateName_$profile', () => certificateName);
      }
    }
  });
}
