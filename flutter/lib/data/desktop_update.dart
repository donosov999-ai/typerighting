import 'dart:async';
import 'dart:convert';
import 'dart:ffi';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';

const updateManifestUrl =
    'https://github.com/donosov999-ai/typerighting/releases/latest/download/latest.json';

String updatePlatformKey() {
  final arm = Abi.current().toString().contains('arm64');
  return switch (defaultTargetPlatform) {
    TargetPlatform.macOS => arm ? 'darwin-aarch64' : 'darwin-x86_64',
    TargetPlatform.windows => 'windows-x86_64',
    TargetPlatform.linux => 'linux-x86_64',
    _ => 'unsupported',
  };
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

  void dispose() {
    if (_ownsClient) _client.close();
  }
}

String updateCopy(String language, String key) {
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
