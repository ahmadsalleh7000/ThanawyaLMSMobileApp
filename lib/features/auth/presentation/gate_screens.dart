import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_status_view.dart';
import '../../../core/widgets/async_body.dart';
import '../../../core/widgets/brand_mark.dart';
import '../../../core/widgets/responsive_content.dart';
import '../domain/app_user.dart';
import 'session_controller.dart';

/// Shown while a stored session is restored, or when restoring failed.
class SplashScreen extends ConsumerWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(sessionControllerProvider);
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      body: switch (session) {
        AsyncError(:final error) => ErrorRetryView(
          error: error,
          onRetry: ref.read(sessionControllerProvider.notifier).retry,
        ),
        _ => Center(
          child: Semantics(
            label: l10n.loading,
            liveRegion: true,
            child: const Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                BrandMark(),
                SizedBox(height: AppSpacing.lg),
                SizedBox(width: 120, child: LinearProgressIndicator()),
              ],
            ),
          ),
        ),
      },
    );
  }
}

/// Signed in, but the mobile learning experience is not available to them.
class RestrictedScreen extends ConsumerWidget {
  const RestrictedScreen({super.key, required this.user});
  final AppUser user;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final (title, message) = user.paymentOnly
        ? (l10n.reviewPendingTitle, l10n.reviewPendingMessage)
        : (l10n.webOnlyRoleTitle, l10n.webOnlyRoleMessage);
    return Scaffold(
      body: Center(
        child: ResponsiveContent(
          maxWidth: AppDimensions.formMaxWidth,
          child: AppStatusView(
            title: title,
            message: message,
            icon: user.paymentOnly
                ? Icons.hourglass_top_rounded
                : Icons.desktop_windows_outlined,
            action: OutlinedButton.icon(
              onPressed: () =>
                  ref.read(sessionControllerProvider.notifier).logout(),
              icon: const Icon(Icons.logout_rounded),
              label: Text(l10n.signOut),
            ),
          ),
        ),
      ),
    );
  }
}
