import 'dart:ffi';
import 'dart:io';

import 'package:flutter/foundation.dart';

String updatePlatformKey() {
  final arm = Abi.current().toString().contains('arm64');
  return switch (defaultTargetPlatform) {
    TargetPlatform.macOS => arm ? 'darwin-aarch64' : 'darwin-x86_64',
    TargetPlatform.windows => 'windows-x86_64',
    TargetPlatform.linux => 'linux-x86_64',
    _ => 'unsupported',
  };
}

enum UpdateInstallResult { installed, notSupported, failed }

/// Writes the verified update artifact to a temporary file and starts the
/// platform-specific install/relaunch flow. Returns [UpdateInstallResult]
/// without throwing; any failure is reported as [UpdateInstallResult.failed].
Future<UpdateInstallResult> installAndRelaunch(
  Uint8List bytes,
  String fileName,
) async {
  try {
    final dir = Directory.systemTemp;
    final file = File('${dir.path}/$fileName');
    await file.writeAsBytes(bytes, flush: true);

    if (Platform.isMacOS) {
      return await _installMacOS(file);
    }
    if (Platform.isWindows) {
      return await _installWindows(file);
    }
    if (Platform.isLinux) {
      return await _installLinux(file);
    }
    return UpdateInstallResult.notSupported;
  } on Object {
    return UpdateInstallResult.failed;
  }
}

Future<UpdateInstallResult> _installMacOS(File file) async {
  final path = file.path;
  if (path.endsWith('.dmg')) {
    final mount = await Process.run('hdiutil', ['attach', path, '-nobrowse']);
    if (mount.exitCode != 0) return UpdateInstallResult.failed;
    final mountPoint = _parseDmgMountPoint(mount.stdout as String);
    if (mountPoint == null) return UpdateInstallResult.failed;
    final app = _findAppInDir(mountPoint);
    if (app == null) return UpdateInstallResult.failed;
    final target = '/Applications/${app.split('/').last}';
    final copy = await Process.run('cp', ['-R', app, target]);
    await Process.run('hdiutil', ['detach', mountPoint]);
    if (copy.exitCode != 0) return UpdateInstallResult.failed;
    await Process.run('open', [target]);
    return UpdateInstallResult.installed;
  }
  return UpdateInstallResult.notSupported;
}

Future<UpdateInstallResult> _installWindows(File file) async {
  final path = file.path;
  if (path.endsWith('.exe') || path.endsWith('.msi')) {
    final result = await Process.run(path, []);
    return result.exitCode == 0
        ? UpdateInstallResult.installed
        : UpdateInstallResult.failed;
  }
  return UpdateInstallResult.notSupported;
}

Future<UpdateInstallResult> _installLinux(File file) async {
  final path = file.path;
  if (path.endsWith('.AppImage')) {
    await Process.run('chmod', ['+x', path]);
    await Process.run(path, []);
    return UpdateInstallResult.installed;
  }
  return UpdateInstallResult.notSupported;
}

String? _parseDmgMountPoint(String hdiutilOutput) {
  final lines = hdiutilOutput.split('\n');
  for (final line in lines) {
    if (line.contains('/Volumes/')) {
      final index = line.indexOf('/Volumes/');
      return line.substring(index).trim();
    }
  }
  return null;
}

String? _findAppInDir(String mountPoint) {
  final dir = Directory(mountPoint);
  if (!dir.existsSync()) return null;
  for (final entity in dir.listSync()) {
    if (entity is Directory && entity.path.endsWith('.app')) {
      return entity.path;
    }
  }
  return null;
}

