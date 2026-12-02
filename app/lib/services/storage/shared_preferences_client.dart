import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

abstract final class SharedPreferencesInitializer {
  static Future<SharedPreferences> initialize() => SharedPreferences.getInstance();
}

/// Must be overridden in main.dart (needs async initialization).
final sharedPreferencesProvider = Provider<SharedPreferences>(
  (Ref ref) => throw UnimplementedError('Must be overridden in main.dart'),
);
