import 'dart:typed_data';

String updatePlatformKey() => 'unsupported';

enum UpdateInstallResult { installed, notSupported, failed }

Future<UpdateInstallResult> installAndRelaunch(
  Uint8List bytes,
  String fileName,
) async => UpdateInstallResult.notSupported;
