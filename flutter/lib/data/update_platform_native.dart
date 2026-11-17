import 'dart:ffi';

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
