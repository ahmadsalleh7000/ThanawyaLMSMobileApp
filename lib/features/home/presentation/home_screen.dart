import 'package:flutter/material.dart';
import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/brand_mark.dart';
import '../../../core/widgets/responsive_content.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key, required this.onOpenSettings});
  final VoidCallback onOpenSettings;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.appName),
        actions: [
          IconButton(
            tooltip: l10n.settingsTitle,
            onPressed: onOpenSettings,
            icon: const Icon(Icons.tune_rounded),
          ),
        ],
      ),
      body: ResponsiveContent(
        maxWidth: AppDimensions.formMaxWidth,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: AppSpacing.xl),
            const BrandMark(),
            const SizedBox(height: AppSpacing.lg),
            Text(l10n.welcomeTitle, style: theme.textTheme.headlineMedium),
            const SizedBox(height: AppSpacing.md),
            Text(l10n.welcomeMessage, style: theme.textTheme.bodyLarge),
            const SizedBox(height: AppSpacing.xl),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.auto_awesome_outlined,
                      color: theme.colorScheme.secondary,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Text(l10n.makeItYours, style: theme.textTheme.titleLarge),
                    const SizedBox(height: AppSpacing.sm),
                    Text(l10n.preferencesDescription),
                    const SizedBox(height: AppSpacing.lg),
                    FilledButton.icon(
                      onPressed: onOpenSettings,
                      icon: const Icon(Icons.tune_rounded),
                      label: Text(l10n.openPreferences),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
