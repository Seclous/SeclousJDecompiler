import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:seclous_jdecompiler/services/storage/shared_preferences_client.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// App-level key/value storage (settings that are not tied to a workspace).
final class KeyValueStoreService {
  final SharedPreferences _prefs;

  const KeyValueStoreService(this._prefs);

  String? getString(String key) => _prefs.getString(key);

  Future<void> setString(String key, String value) async {
    final success = await _prefs.setString(key, value);
    if (!success) throw StateError('Could not persist "$key"');
  }

  Future<void> remove(String key) async {
    final success = await _prefs.remove(key);
    if (!success) throw StateError('Could not remove "$key"');
  }
}

final keyValueStoreServiceProvider = Provider<KeyValueStoreService>((Ref ref) {
  final prefs = ref.watch(sharedPreferencesProvider);
  return KeyValueStoreService(prefs);
});
