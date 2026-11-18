import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:typefree_flutter_foundation/data/desktop_update.dart';

void main() {
  test('installAndRelaunch returns notSupported for unknown artifact', () async {
    final result = await installAndRelaunch(
      Uint8List.fromList([1, 2, 3]),
      'update.txt',
    );
    expect(result, UpdateInstallResult.notSupported);
  });

  test('service installAndRelaunch fails when download fails', () async {
    final client = MockClient(
      (_) async => http.Response('not found', 404),
    );
    final service = DesktopUpdateService(
      currentVersion: '1.0.0',
      platform: 'darwin-aarch64',
      client: client,
    );
    const info = DesktopUpdateInfo(
      version: '2.0.0',
      notes: '',
      url: 'https://example.com/update.dmg',
      signature: 'invalid',
    );
    final result = await service.installAndRelaunch(info);
    expect(result, UpdateInstallResult.failed);
  });
}
