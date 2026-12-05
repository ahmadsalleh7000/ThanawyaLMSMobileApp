import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:tebyan_mobile/app/bootstrap.dart';
import 'package:tebyan_mobile/app/dependencies.dart';
import 'package:tebyan_mobile/app/tebyan_app.dart';
import 'package:tebyan_mobile/features/settings/domain/app_preferences.dart';
import 'package:tebyan_mobile/features/settings/presentation/preferences_controller.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'native storage, routing and localization survive a new app scope',
    (tester) async {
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
        await repository.save(
          const AppPreferences(language: AppLanguage.english),
        );
        container.invalidate(preferencesControllerProvider);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Personalize your experience'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Dark'));
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.text('العربية'));
        await tester.tap(find.text('العربية'));
        await tester.pumpAndSettle();

        await tokens.write('foundation-integration-test-token');
        expect(await tokens.read(), 'foundation-integration-test-token');
        await tokens.clear();
        expect(await tokens.read(), isNull);

        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pumpAndSettle();
        bootstrap();
        await tester.pumpAndSettle();
        container = ProviderScope.containerOf(
          tester.element(find.byType(TebyanApp)),
        );
        expect(find.text('أهلًا بك في تِبيان'), findsOneWidget);
        expect(
          Directionality.of(tester.element(find.text('أهلًا بك في تِبيان'))),
          TextDirection.rtl,
        );
        expect(
          Theme.of(tester.element(find.text('أهلًا بك في تِبيان'))).brightness,
          Brightness.dark,
        );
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
    },
  );
}
