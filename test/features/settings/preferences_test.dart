import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tebyan_mobile/features/settings/data/local_preferences_repository.dart';
import 'package:tebyan_mobile/features/settings/domain/app_preferences.dart';
import 'package:tebyan_mobile/features/settings/presentation/preferences_controller.dart';
import '../../support/fakes.dart';

void main() {
  test(
    'local repository persists a single preference record and tolerates corrupt or future data',
    () async {
      final storage = MemoryPreferenceStorage();
      final repo = LocalPreferencesRepository(storage);
      const selected = AppPreferences(
        theme: AppThemePreference.dark,
        language: AppLanguage.arabic,
      );
      expect(await repo.load(), const AppPreferences());
      await repo.save(selected);
      expect(await LocalPreferencesRepository(storage).load(), selected);
      storage.values.updateAll((key, value) => '{bad-json');
      expect(await repo.load(), const AppPreferences());
      storage.values.updateAll(
        (key, value) => '{"theme":"future","language":"english"}',
      );
      expect((await repo.load()).language, AppLanguage.english);
      expect((await repo.load()).theme, AppThemePreference.system);
    },
  );

  test(
    'controller persists choices and keeps acknowledged settings on failure',
    () async {
      final repo = MemoryPreferencesRepository();
      final container = ProviderContainer(
        overrides: [preferencesRepositoryProvider.overrideWithValue(repo)],
      );
      addTearDown(container.dispose);
      await container.read(preferencesControllerProvider.future);
      final controller = container.read(preferencesControllerProvider.notifier);
      await controller.setTheme(AppThemePreference.dark);
      await controller.setLanguage(AppLanguage.arabic);
      expect(
        repo.value,
        const AppPreferences(
          theme: AppThemePreference.dark,
          language: AppLanguage.arabic,
        ),
      );
      repo.failSave = true;
      await controller.setTheme(AppThemePreference.light);
      final state = container.read(preferencesControllerProvider).requireValue;
      expect(state.preferences.theme, AppThemePreference.dark);
      expect(state.saveFailed, isTrue);
      expect(state.isSaving, isFalse);
    },
  );

  test(
    'overlapping writes cannot race or lose an acknowledged preference',
    () async {
      final repo = MemoryPreferencesRepository()..saveGate = Completer<void>();
      final container = ProviderContainer(
        overrides: [preferencesRepositoryProvider.overrideWithValue(repo)],
      );
      addTearDown(container.dispose);
      await container.read(preferencesControllerProvider.future);
      final controller = container.read(preferencesControllerProvider.notifier);
      final save = controller.setTheme(AppThemePreference.dark);
      await controller.setLanguage(AppLanguage.arabic);
      expect(repo.writes, 1);
      expect(
        container.read(preferencesControllerProvider).requireValue.isSaving,
        isTrue,
      );
      repo.saveGate!.complete();
      await save;
      expect(repo.value.theme, AppThemePreference.dark);
    },
  );
}
