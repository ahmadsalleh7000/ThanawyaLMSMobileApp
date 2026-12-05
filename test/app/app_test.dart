import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tebyan_mobile/app/router/app_router.dart';
import 'package:tebyan_mobile/app/tebyan_app.dart';
import 'package:tebyan_mobile/features/settings/domain/app_preferences.dart';
import 'package:tebyan_mobile/features/settings/presentation/preferences_controller.dart';
import '../support/fakes.dart';

Widget app(MemoryPreferencesRepository repo) => ProviderScope(
  overrides: [preferencesRepositoryProvider.overrideWithValue(repo)],
  child: const TebyanApp(),
);

void main() {
  testWidgets(
    'navigates, persists Arabic and dark appearance, and keeps route history',
    (tester) async {
      final repo = MemoryPreferencesRepository();
      await tester.pumpWidget(app(repo));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Personalize your experience'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Dark'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('العربية'));
      await tester.tap(find.text('العربية'));
      await tester.pumpAndSettle();
      expect(find.text('التفضيلات'), findsOneWidget);
      expect(
        Directionality.of(tester.element(find.text('التفضيلات'))),
        TextDirection.rtl,
      );
      expect(
        Theme.of(tester.element(find.text('التفضيلات'))).brightness,
        Brightness.dark,
      );
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      expect(find.text('أهلًا بك في تِبيان'), findsOneWidget);
      expect(repo.value.language, AppLanguage.arabic);
    },
  );

  testWidgets('recovers explicitly from a preference read failure', (
    tester,
  ) async {
    final repo = MemoryPreferencesRepository()..failLoad = true;
    await tester.pumpWidget(app(repo));
    await tester.pumpAndSettle();
    expect(find.text('We couldn’t load your preferences'), findsOneWidget);
    repo.failLoad = false;
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(find.text('Welcome to Tibyan'), findsOneWidget);
  });

  testWidgets('unknown route offers a safe return home', (tester) async {
    await tester.pumpWidget(app(MemoryPreferencesRepository()));
    await tester.pumpAndSettle();
    final container = ProviderScope.containerOf(
      tester.element(find.byType(TebyanApp)),
    );
    container.read(appRouterProvider).go('/missing');
    await tester.pumpAndSettle();
    expect(find.text('Page not found'), findsOneWidget);
    await tester.tap(find.text('Go to home'));
    await tester.pumpAndSettle();
    expect(find.text('Welcome to Tibyan'), findsOneWidget);
  });

  for (final size in [const Size(390, 844), const Size(1024, 768)]) {
    testWidgets('Arabic layout supports large text at $size', (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final repo = MemoryPreferencesRepository()
        ..value = const AppPreferences(language: AppLanguage.arabic);
      await tester.pumpWidget(app(repo));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('خصّص تجربتك'));
      await tester.tap(find.text('خصّص تجربتك'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('English'));
      expect(find.text('English'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('system appearance follows platform brightness', (tester) async {
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
    await tester.pumpWidget(app(MemoryPreferencesRepository()));
    await tester.pumpAndSettle();
    expect(
      Theme.of(tester.element(find.text('Welcome to Tibyan'))).brightness,
      Brightness.dark,
    );
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.light;
    await tester.pumpAndSettle();
    expect(
      Theme.of(tester.element(find.text('Welcome to Tibyan'))).brightness,
      Brightness.light,
    );
  });

  testWidgets(
    'home and preference controls meet Android accessibility guidelines',
    (tester) async {
      final semantics = tester.ensureSemantics();
      try {
        await tester.pumpWidget(app(MemoryPreferencesRepository()));
        await tester.pumpAndSettle();
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        await expectLater(tester, meetsGuideline(textContrastGuideline));
        await tester.tap(find.text('Personalize your experience'));
        await tester.pumpAndSettle();
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        await expectLater(tester, meetsGuideline(textContrastGuideline));
      } finally {
        semantics.dispose();
      }
    },
  );
}
