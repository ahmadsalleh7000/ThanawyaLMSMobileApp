import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../domain/app_preferences.dart';
import '../domain/preferences_repository.dart';

final class LocalPreferencesRepository implements PreferencesRepository {
  LocalPreferencesRepository(this._storage);
  static const _key = 'tebyan.preferences.v1';
  final SharedPreferencesAsync _storage;

  @override
  Future<AppPreferences> load() async {
    final encoded = await _storage.getString(_key);
    if (encoded == null) return const AppPreferences();
    try {
      final value = jsonDecode(encoded);
      if (value is! Map<String, dynamic>) return const AppPreferences();
      return AppPreferences(
        theme: AppThemePreference.values.firstWhere(
          (theme) => theme.name == value['theme'],
          orElse: () => AppThemePreference.system,
        ),
        language: AppLanguage.values.firstWhere(
          (language) => language.name == value['language'],
          orElse: () => AppLanguage.system,
        ),
      );
    } on FormatException {
      // A corrupt preference must not prevent access to the application.
      return const AppPreferences();
    }
  }

  @override
  Future<void> save(AppPreferences preferences) => _storage.setString(
    _key,
    jsonEncode({
      'theme': preferences.theme.name,
      'language': preferences.language.name,
    }),
  );
}
