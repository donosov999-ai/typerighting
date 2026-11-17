import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:typefree_flutter_foundation/coach_preview.dart' as preview;

const _l5Path = '/tmp/l5_actual.png';

Future<void> _save(
  IntegrationTestWidgetsFlutterBinding binding,
  String name,
  String path,
) async {
  final bytes = await binding.takeScreenshot(name);
  await File(path).writeAsBytes(bytes as Uint8List);
  debugPrint('saved $path');
}

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('capture L5 invite declined or expired', (tester) async {
    await preview.main();
    for (var i = 0; i < 120; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    await _save(binding, 'l5_actual', _l5Path);
  });
}
