import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';

import 'ui_locale_preview.dart';

import 'update_platform_stub.dart'
    if (dart.library.ffi) 'update_platform_native.dart'
    as update_platform;

export 'update_platform_stub.dart'
    if (dart.library.ffi) 'update_platform_native.dart';

const updateManifestUrl =
    'https://github.com/donosov999-ai/typerighting/releases/latest/download/latest.json';

/// Embedded minisign public key from src-tauri/tauri.conf.json (base64 of the
/// whole minisign public-key file, including the untrusted comment).
const updatePublicKey =
    'dW50cnVzdGVkIGNvbW1lbnQ6IG1pbmlzaWduIHB1YmxpYyBrZXk6IDNFMEJCMTNCREFCQzRCMUYKUldRZlM3emFPN0VMUGliMjIvbUhBYkg0STgraC9Lamx5NDlmeUgzczVyYVY5blFJc3NSMWZySCsK';

class MinisignException implements Exception {
  const MinisignException(this.message);
  final String message;
  @override
  String toString() => 'MinisignException: $message';
}

/// Parses a minisign public-key file (base64-encoded string as stored in
/// tauri.conf.json) and returns the raw 32-byte Ed25519 public key.
Uint8List minisignPublicKeyBytes(String encoded) {
  final text = utf8.decode(base64Decode(encoded));
  final lines = text.split('\n');
  if (lines.length < 2) {
    throw const MinisignException('Invalid minisign public key format');
  }
  final raw = base64Decode(lines[1]);
  if (raw.length != 42 || raw[0] != 0x45 || raw[1] != 0x64) {
    throw const MinisignException('Unsupported minisign public key algorithm');
  }
  return Uint8List.fromList(raw.sublist(10));
}

/// Parses a minisign signature file and returns (keyId, signature bytes,
/// trusted comment).
({Uint8List keyId, Uint8List signature, String trustedComment})
minisignParseSignature(String encoded) {
  final lines = encoded.split('\n');
  String? trustedComment;
  String? signatureLine;
  for (var i = 0; i < lines.length; i++) {
    if (lines[i].startsWith('trusted comment: ')) {
      trustedComment = lines[i].substring('trusted comment: '.length);
      for (var j = i + 1; j < lines.length; j++) {
        if (lines[j].trim().isNotEmpty) {
          signatureLine = lines[j].trim();
          break;
        }
      }
      break;
    }
  }
  if (trustedComment == null || signatureLine == null) {
    throw const MinisignException('Invalid minisign signature format');
  }
  final raw = base64Decode(signatureLine);
  if (raw.length != 74 || raw[0] != 0x45 || raw[1] != 0x64) {
    throw const MinisignException('Unsupported minisign signature algorithm');
  }
  return (
    keyId: Uint8List.fromList(raw.sublist(2, 10)),
    signature: Uint8List.fromList(raw.sublist(10)),
    trustedComment: trustedComment,
  );
}

/// Verifies a minisign signature for [data]. [publicKeyEncoded] is the base64
/// public-key file (same as [updatePublicKey]); [signatureEncoded] is the
/// signature file content from latest.json.
Future<bool> verifyMinisign(
  String publicKeyEncoded,
  String signatureEncoded,
  Uint8List data,
) async {
  try {
    final publicKeyBytes = minisignPublicKeyBytes(publicKeyEncoded);
    final parsed = minisignParseSignature(signatureEncoded);
    final publicKey = SimplePublicKey(
      publicKeyBytes,
      type: KeyPairType.ed25519,
    );
    final signature = Signature(parsed.signature, publicKey: publicKey);
    final message = Uint8List.fromList([
      ...data,
      ...utf8.encode(parsed.trustedComment),
      0x0a,
    ]);
    return await Ed25519().verify(message, signature: signature);
  } on Object {
    return false;
  }
}

int compareVersions(String first, String second) {
  final a = first.split('.').map(int.tryParse).toList();
  final b = second.split('.').map(int.tryParse).toList();
  if (a.any((v) => v == null) || b.any((v) => v == null)) return 0;
  final length = max(a.length, b.length);
  for (var i = 0; i < length; i++) {
    final av = i < a.length ? a[i]! : 0;
    final bv = i < b.length ? b[i]! : 0;
    if (av != bv) return av.compareTo(bv);
  }
  return 0;
}

class DesktopUpdateInfo {
  const DesktopUpdateInfo({
    required this.version,
    required this.notes,
    required this.url,
    required this.signature,
  });

  final String version, notes, url, signature;
}

class DesktopUpdateService {
  DesktopUpdateService({
    required this.currentVersion,
    required this.platform,
    http.Client? client,
  }) : _client = client ?? http.Client(),
       _ownsClient = client == null;

  final String currentVersion, platform;
  final http.Client _client;
  final bool _ownsClient;

  Future<DesktopUpdateInfo?> check() async {
    try {
      final response = await _client
          .get(Uri.parse(updateManifestUrl))
          .timeout(const Duration(seconds: 15));
      if (response.statusCode != 200) return null;
      final manifest = jsonDecode(response.body);
      if (manifest is! Map || manifest['version'] is! String) return null;
      final version = manifest['version'] as String;
      if (compareVersions(version, currentVersion) <= 0) return null;
      final entry = (manifest['platforms'] as Map?)?[platform];
      if (entry is! Map ||
          entry['url'] is! String ||
          entry['signature'] is! String) {
        return null;
      }
      final url = Uri.tryParse(entry['url'] as String);
      if (url == null || url.scheme != 'https') return null;
      return DesktopUpdateInfo(
        version: version,
        notes: manifest['notes']?.toString() ?? '',
        url: url.toString(),
        signature: entry['signature'] as String,
      );
    } on Object {
      return null;
    }
  }

  Future<bool> download(DesktopUpdateInfo info) =>
      launchUrl(Uri.parse(info.url), mode: LaunchMode.externalApplication);

  /// Downloads the update artifact and verifies its minisign signature with
  /// the embedded [updatePublicKey]. Returns the artifact bytes only when the
  /// signature is valid; returns null on any network or verification failure.
  Future<Uint8List?> downloadAndVerify(DesktopUpdateInfo info) async {
    try {
      final response = await _client
          .get(Uri.parse(info.url))
          .timeout(const Duration(seconds: 60));
      if (response.statusCode != 200) return null;
      final bytes = response.bodyBytes;
      final ok = await verifyMinisign(updatePublicKey, info.signature, bytes);
      return ok ? bytes : null;
    } on Object {
      return null;
    }
  }

  /// Downloads, verifies and starts the platform-specific install/relaunch
  /// flow. Returns [UpdateInstallResult.failed] when the download or signature
  /// verification fails.
  Future<update_platform.UpdateInstallResult> installAndRelaunch(
    DesktopUpdateInfo info,
  ) async {
    final bytes = await downloadAndVerify(info);
    if (bytes == null) return update_platform.UpdateInstallResult.failed;
    final fileName = Uri.parse(info.url).pathSegments.last;
    return update_platform.installAndRelaunch(bytes, fileName);
  }

  void dispose() {
    if (_ownsClient) _client.close();
  }
}

String updateCopy(String language, String key) {
  final translated = uiPreviewCopy(language, 'updateCopy.$key');
  if (translated != null) return translated;
  const languages = ['ru', 'en', 'es', 'de', 'fr', 'it', 'pt'];
  const values = {
    'download': [
      'Открыть загрузку',
      'Open download',
      'Abrir descarga',
      'Download öffnen',
      'Ouvrir le téléchargement',
      'Apri il download',
      'Abrir download',
    ],
  };
  final index = languages.indexOf(language);
  return values[key]![index < 0 ? 1 : index];
}
