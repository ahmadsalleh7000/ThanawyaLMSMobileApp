import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../domain/app_preferences.dart';
import '../domain/preferences_repository.dart';

/// The composition root supplies the concrete repository, tests supply fakes.
final preferencesRepositoryProvider = Provider<PreferencesRepository>(
  (ref) =>
      throw StateError('PreferencesRepository must be supplied by bootstrap.'),
);

final preferencesControllerProvider =
    AsyncNotifierProvider<PreferencesController, PreferencesState>(
      PreferencesController.new,
      retry: (retryCount, error) => null,
    );

final class PreferencesState {
  const PreferencesState({
    required this.preferences,
    this.isSaving = false,
    this.saveFailed = false,
  });
  final AppPreferences preferences;
  final bool isSaving;
  final bool saveFailed;
}

final class PreferencesController extends AsyncNotifier<PreferencesState> {
  @override
  Future<PreferencesState> build() async => PreferencesState(
    preferences: await ref.watch(preferencesRepositoryProvider).load(),
  );

  Future<void> setTheme(AppThemePreference theme) =>
      _save(state.requireValue.preferences.copyWith(theme: theme));
  Future<void> setLanguage(AppLanguage language) =>
      _save(state.requireValue.preferences.copyWith(language: language));

  Future<void> _save(AppPreferences next) async {
    final previous = state.requireValue.preferences;
    if (state.requireValue.isSaving) return;
    state = AsyncData(PreferencesState(preferences: previous, isSaving: true));
    try {
      await ref.read(preferencesRepositoryProvider).save(next);
      if (ref.mounted) state = AsyncData(PreferencesState(preferences: next));
    } catch (_) {
      if (ref.mounted) {
        state = AsyncData(
          PreferencesState(preferences: previous, saveFailed: true),
        );
      }
    }
  }
}
