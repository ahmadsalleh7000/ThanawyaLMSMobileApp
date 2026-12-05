import 'package:flutter/material.dart';
import '../l10n/generated/app_localizations.dart';
import '../theme/app_tokens.dart';

class AppLoadingView extends StatelessWidget {
  const AppLoadingView({super.key});

  @override
  Widget build(BuildContext context) => Center(
    child: Semantics(
      liveRegion: true,
      label: AppLocalizations.of(context).loading,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: const CircularProgressIndicator(),
      ),
    ),
  );
}
