import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/l10n/generated/app_localizations.dart';
import '../core/theme/app_theme.dart';
import '../core/widgets/app_loading_view.dart';
import '../core/widgets/app_status_view.dart';
import '../core/widgets/responsive_content.dart';
import '../features/settings/domain/app_preferences.dart';
import '../features/settings/presentation/preferences_controller.dart';
import 'dependencies.dart';
import 'router/app_router.dart';

class TebyanApp extends ConsumerWidget {
  const TebyanApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(preferencesControllerProvider);
    // After preferences load, so the first registration has the right language.
    if (state.hasValue) ref.watch(pushSyncProvider);
    final preferences = state.value?.preferences ?? const AppPreferences();
    final locale = switch (preferences.language) {
      AppLanguage.arabic => const Locale('ar'),
      AppLanguage.english => const Locale('en'),
      AppLanguage.system => null,
    };
    final systemLocale = WidgetsBinding.instance.platformDispatcher.locale;
    final arabic = (locale ?? systemLocale).languageCode == 'ar';
    return MaterialApp.router(
      scaffoldMessengerKey: ref.watch(rootMessengerKeyProvider),
      debugShowCheckedModeBanner: false,
      onGenerateTitle: (context) => AppLocalizations.of(context).appName,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      locale: locale,
      theme: AppTheme.light(arabic: arabic),
      darkTheme: AppTheme.dark(arabic: arabic),
      themeMode: switch (preferences.theme) {
        AppThemePreference.system => ThemeMode.system,
        AppThemePreference.light => ThemeMode.light,
        AppThemePreference.dark => ThemeMode.dark,
      },
      routerConfig: ref.watch(appRouterProvider),
      builder: (context, child) {
        if (!state.hasValue) {
          if (state.hasError) {
            final l10n = AppLocalizations.of(context);
            return Scaffold(
              body: ResponsiveContent(
                child: AppStatusView(
                  title: l10n.preferencesLoadError,
                  message: l10n.genericError,
                  icon: Icons.error_outline,
                  action: FilledButton(
                    onPressed: () =>
                        ref.invalidate(preferencesControllerProvider),
                    child: Text(l10n.retry),
                  ),
                ),
              ),
            );
          }
          return const Scaffold(body: AppLoadingView());
        }
        return child ?? const SizedBox.shrink();
      },
    );
  }
}
