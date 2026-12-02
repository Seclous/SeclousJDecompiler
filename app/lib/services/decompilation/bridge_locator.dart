import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;

/// Finds the bundled bridge jar (`assets/bridge/sjd-bridge.jar`, with its libraries in `lib/` next to it).
///
/// Desktop builds put Flutter assets in `data/flutter_assets/` next to the executable (Windows and
/// Linux); `flutter test` runs with the app directory as working directory.
abstract final class BridgeLocator {
  static const assetPath = 'assets/bridge/sjd-bridge.jar';

  static String defaultJarPath({String? executable, String? workingDirectory}) {
    final exeDir = p.dirname(executable ?? Platform.resolvedExecutable);
    final candidates = [
      p.joinAll([exeDir, 'data', 'flutter_assets', ...assetPath.split('/')]),
      p.joinAll([workingDirectory ?? Directory.current.path, ...assetPath.split('/')]),
    ];
    return candidates.firstWhere((c) => File(c).existsSync(), orElse: () => candidates.first);
  }
}

/// Path of the bridge jar; overridable in tests.
final bridgeJarPathProvider = Provider<String>((Ref ref) => BridgeLocator.defaultJarPath());
