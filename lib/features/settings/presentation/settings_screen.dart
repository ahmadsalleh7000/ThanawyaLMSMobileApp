import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_loading_view.dart';
import '../../../core/widgets/responsive_content.dart';
import '../domain/app_preferences.dart';
import 'preferences_controller.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final state = ref.watch(preferencesControllerProvider);
    final settings = state.value;
    final preferences = settings?.preferences;
    final controller = ref.read(preferencesControllerProvider.notifier);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.settingsTitle)),
      body: preferences == null
          ? const AppLoadingView()
          : ResponsiveContent(
              maxWidth: AppDimensions.formMaxWidth,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.preferencesDescription,
                    style: Theme.of(context).textTheme.bodyLarge,
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  if (settings!.isSaving) ...[
                    LinearProgressIndicator(semanticsLabel: l10n.saving),
                    const SizedBox(height: AppSpacing.md),
                  ],
                  if (settings.saveFailed) ...[
                    Semantics(
                      liveRegion: true,
                      child: Text(
                        l10n.preferencesSaveError,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                  ],
                  _PreferenceSection(
                    title: l10n.appearanceTitle,
                    children: [
                      for (final mode in AppThemePreference.values)
                        RadioListTile<AppThemePreference>(
                          value: mode,
                          groupValue: preferences.theme,
                          title: Text(switch (mode) {
                            AppThemePreference.system => l10n.followSystem,
                            AppThemePreference.light => l10n.lightTheme,
                            AppThemePreference.dark => l10n.darkTheme,
                          }),
                          onChanged: settings.isSaving
                              ? null
                              : (value) {
                                  if (value != null) controller.setTheme(value);
                                },
                        ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  _PreferenceSection(
                    title: l10n.languageTitle,
                    children: [
                      for (final language in AppLanguage.values)
                        RadioListTile<AppLanguage>(
                          value: language,
                          groupValue: preferences.language,
                          title: Text(switch (language) {
                            AppLanguage.system => l10n.followSystem,
                            AppLanguage.arabic => l10n.arabicLanguage,
                            AppLanguage.english => l10n.englishLanguage,
                          }),
                          onChanged: settings.isSaving
                              ? null
                              : (value) {
                                  if (value != null) {
                                    controller.setLanguage(value);
                                  }
                                },
                        ),
                    ],
                  ),
                ],
              ),
            ),
    );
  }
}

class _PreferenceSection extends StatelessWidget {
  const _PreferenceSection({required this.title, required this.children});
  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsetsDirectional.symmetric(
              horizontal: AppSpacing.md,
            ),
            child: Semantics(
              header: true,
              child: Text(
                title,
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          ...children,
        ],
      ),
    ),
  );
}
