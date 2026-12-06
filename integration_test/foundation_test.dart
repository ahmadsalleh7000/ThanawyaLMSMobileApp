import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:tebyan_mobile/app/bootstrap.dart';
import 'package:tebyan_mobile/app/dependencies.dart';
import 'package:tebyan_mobile/app/tebyan_app.dart';
import 'package:tebyan_mobile/features/settings/domain/app_preferences.dart';
import 'package:tebyan_mobile/features/settings/presentation/preferences_controller.dart';

/// Real plugins on a device: secure storage and preferences survive a fresh
/// app scope, and the restored locale/theme apply to whatever screen opens
/// first (login, or the "not configured" notice without an API_BASE_URL).
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('native storage and localization survive a new app scope', (
    tester,
  ) async {
    bootstrap();
    await tester.pumpAndSettle();
    var container = ProviderScope.containerOf(
      tester.element(find.byType(TebyanApp)),
    );
    final repository = container.read(preferencesRepositoryProvider);
    final previousPreferences = await repository.load();
    final tokens = container.read(tokenStoreProvider);
    final previousToken = await tokens.read();
    try {
      await tokens.write('foundation-integration-test-token');
      expect(await tokens.read(), 'foundation-integration-test-token');
      await tokens.clear();
      expect(await tokens.read(), isNull);

      await repository.save(
        const AppPreferences(
          language: AppLanguage.arabic,
          theme: AppThemePreference.dark,
        ),
      );
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
      bootstrap();
      await tester.pumpAndSettle();
      container = ProviderScope.containerOf(
        tester.element(find.byType(TebyanApp)),
      );
      final screen = tester.element(find.byType(Scaffold).first);
      expect(Directionality.of(screen), TextDirection.rtl);
      expect(Theme.of(screen).brightness, Brightness.dark);
      expect(
        (await container.read(
          preferencesControllerProvider.future,
        )).preferences.language,
        AppLanguage.arabic,
      );
    } finally {
      await repository.save(previousPreferences);
      if (previousToken == null) {
        await tokens.clear();
      } else {
        await tokens.write(previousToken);
      }
    }
  });
}
