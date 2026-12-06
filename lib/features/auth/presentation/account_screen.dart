import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/responsive_content.dart';
import 'session_controller.dart';

class AccountScreen extends ConsumerWidget {
  const AccountScreen({
    super.key,
    required this.onOpenSettings,
    required this.onOpenSubscription,
    required this.onOpenProfile,
    required this.onOpenCertificates,
    required this.onOpenPassword,
    required this.onOpenDeleteAccount,
    required this.onOpenNotificationSettings,
    required this.onOpenSupport,
  });
  final VoidCallback onOpenSettings;
  final VoidCallback onOpenSubscription;
  final VoidCallback onOpenProfile;
  final VoidCallback onOpenCertificates;
  final VoidCallback onOpenPassword;
  final VoidCallback onOpenDeleteAccount;
  final VoidCallback onOpenNotificationSettings;
  final VoidCallback onOpenSupport;

  Future<void> _confirmSignOut(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.signOutConfirmTitle),
        content: Text(l10n.signOutConfirmMessage),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(l10n.signOut),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await ref.read(sessionControllerProvider.notifier).logout();
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final user = ref.watch(sessionControllerProvider).value;
    if (user == null) return const SizedBox.shrink();
    return Scaffold(
      appBar: AppBar(title: Text(l10n.accountTab)),
      body: ResponsiveContent(
        maxWidth: AppDimensions.formMaxWidth,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Row(
                  children: [
                    ExcludeSemantics(
                      child: CircleAvatar(
                        radius: 32,
                        backgroundColor: theme.colorScheme.primary,
                        foregroundColor: theme.colorScheme.onPrimary,
                        child: Text(
                          user.initials,
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(user.name, style: theme.textTheme.titleLarge),
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            user.email,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          Wrap(
                            spacing: AppSpacing.xs,
                            runSpacing: AppSpacing.xs,
                            children: [
                              Chip(
                                label: Text(l10n.studentRole),
                                visualDensity: VisualDensity.compact,
                              ),
                              if (!user.emailVerified)
                                ActionChip(
                                  avatar: const Icon(
                                    Icons.mark_email_unread_outlined,
                                  ),
                                  label: Text(l10n.emailNotVerified),
                                  onPressed: onOpenProfile,
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            Card(
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(Icons.person_outline_rounded),
                    title: Text(l10n.profileTitle),
                    subtitle: Text(l10n.profileTileSubtitle),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: onOpenProfile,
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.password_rounded),
                    title: Text(l10n.changePasswordTitle),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: onOpenPassword,
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.military_tech_outlined),
                    title: Text(l10n.certificatesTitle),
                    subtitle: Text(l10n.certificatesSubtitle),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: onOpenCertificates,
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.workspace_premium_outlined),
                    title: Text(l10n.subscriptionTitle),
                    subtitle: Text(l10n.subscriptionTileSubtitle),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: onOpenSubscription,
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.tune_rounded),
                    title: Text(l10n.settingsTitle),
                    subtitle: Text(l10n.preferencesDescription),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: onOpenSettings,
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.notifications_active_outlined),
                    title: Text(l10n.notificationSettings),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: onOpenNotificationSettings,
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.support_agent_rounded),
                    title: Text(l10n.supportTitle),
                    subtitle: Text(l10n.supportSubtitle),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: onOpenSupport,
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.no_accounts_outlined),
                    title: Text(l10n.deleteAccountTitle),
                    subtitle: Text(l10n.deleteAccountSubtitle),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: onOpenDeleteAccount,
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: Icon(
                      Icons.logout_rounded,
                      color: theme.colorScheme.error,
                    ),
                    title: Text(
                      l10n.signOut,
                      style: TextStyle(color: theme.colorScheme.error),
                    ),
                    onTap: () => _confirmSignOut(context, ref),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
