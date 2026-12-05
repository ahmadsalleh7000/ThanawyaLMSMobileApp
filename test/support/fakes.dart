import 'dart:async';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tebyan_mobile/core/storage/token_store.dart';
import 'package:tebyan_mobile/features/settings/domain/app_preferences.dart';
import 'package:tebyan_mobile/features/settings/domain/preferences_repository.dart';

class MemoryPreferencesRepository implements PreferencesRepository {
  AppPreferences value = const AppPreferences();
  bool failLoad = false;
  bool failSave = false;
  Completer<void>? saveGate;
  int writes = 0;

  @override
  Future<AppPreferences> load() async {
    if (failLoad) throw StateError('Preference storage unavailable');
    return value;
  }

  @override
  Future<void> save(AppPreferences preferences) async {
    writes++;
    await saveGate?.future;
    if (failSave) throw StateError('Preference write failed');
    value = preferences;
  }
}

class MemoryPreferenceStorage implements SharedPreferencesAsync {
  final values = <String, String>{};
  @override
  Future<String?> getString(String key) async => values[key];
  @override
  Future<void> setString(String key, String value) async {
    values[key] = value;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class MemoryTokenStore implements TokenStore {
  String? token;
  int reads = 0;
  @override
  Future<String?> read() async {
    reads++;
    return token;
  }

  @override
  Future<void> write(String token) async {
    this.token = token;
  }

  @override
  Future<void> clear() async {
    token = null;
  }
}
