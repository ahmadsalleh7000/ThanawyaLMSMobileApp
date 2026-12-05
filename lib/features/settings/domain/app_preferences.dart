enum AppThemePreference { system, light, dark }

enum AppLanguage { system, arabic, english }

final class AppPreferences {
  const AppPreferences({
    this.theme = AppThemePreference.system,
    this.language = AppLanguage.system,
  });
  final AppThemePreference theme;
  final AppLanguage language;

  AppPreferences copyWith({AppThemePreference? theme, AppLanguage? language}) =>
      AppPreferences(
        theme: theme ?? this.theme,
        language: language ?? this.language,
      );

  @override
  bool operator ==(Object other) =>
      other is AppPreferences &&
      theme == other.theme &&
      language == other.language;
  @override
  int get hashCode => Object.hash(theme, language);
}
