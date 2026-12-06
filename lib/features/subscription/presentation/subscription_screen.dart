import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../core/l10n/bilingual.dart';
import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/async_body.dart';
import '../../../core/widgets/external_link.dart';
import '../../../core/widgets/responsive_content.dart';
import '../domain/subscription.dart';
import 'subscription_providers.dart';

/// Read-only status; [manageUrl] opens the website, where payments happen.
class SubscriptionScreen extends ConsumerWidget {
  const SubscriptionScreen({super.key, this.manageUrl});
  final Uri? manageUrl;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.subscriptionTitle)),
      body: AsyncBody(
        value: ref.watch(subscriptionProvider),
        onRetry: () => ref.invalidate(subscriptionProvider),
        loading: const SkeletonList(itemHeight: 120, count: 2),
        data: (status) => RefreshIndicator(
          onRefresh: () => ref.refresh(subscriptionProvider.future),
          child: ResponsiveContent(
            maxWidth: AppDimensions.formMaxWidth,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _StatusCard(status: status),
                if (status.current case final period?)
                  _PeriodCard(title: l10n.subscriptionCurrent, period: period),
                if (status.upcoming case final period?)
                  _PeriodCard(title: l10n.subscriptionNext, period: period),
                if (status.pending case final pending?)
                  _PendingCard(pending: pending),
                const SizedBox(height: AppSpacing.lg),
                if (manageUrl != null)
                  FilledButton.icon(
                    onPressed: () =>
                        openExternal(context, manageUrl.toString()),
                    icon: const Icon(Icons.open_in_new_rounded),
                    label: Text(l10n.manageOnWebsite),
                  ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  l10n.paymentsOnWebsiteNote,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _StatusCard extends StatelessWidget {
  const _StatusCard({required this.status});
  final SubscriptionStatus status;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final palette = AppPalette.of(context);
    final (
      IconData icon,
      Color color,
      String title,
      String message,
    ) = switch (status.state) {
      SubscriptionState.active => (
        Icons.verified_rounded,
        palette.success,
        l10n.subscriptionActiveTitle,
        l10n.subscriptionActiveMessage,
      ),
      SubscriptionState.upcoming => (
        Icons.event_available_rounded,
        theme.colorScheme.primary,
        l10n.subscriptionUpcomingTitle,
        l10n.subscriptionUpcomingMessage,
      ),
      SubscriptionState.pendingReview => (
        Icons.hourglass_top_rounded,
        palette.streak,
        l10n.subscriptionPendingReviewTitle,
        l10n.subscriptionPendingReviewMessage,
      ),
      SubscriptionState.pendingPayment => (
        Icons.payments_outlined,
        palette.streak,
        l10n.subscriptionPendingPaymentTitle,
        l10n.subscriptionPendingPaymentMessage,
      ),
      SubscriptionState.rejected => (
        Icons.report_gmailerrorred_rounded,
        theme.colorScheme.error,
        l10n.subscriptionRejectedTitle,
        l10n.subscriptionRejectedMessage,
      ),
      SubscriptionState.expired => (
        Icons.history_rounded,
        theme.colorScheme.onSurfaceVariant,
        l10n.subscriptionExpiredTitle,
        l10n.subscriptionExpiredMessage,
      ),
      SubscriptionState.none => (
        Icons.workspace_premium_outlined,
        theme.colorScheme.onSurfaceVariant,
        l10n.subscriptionNoneTitle,
        l10n.subscriptionNoneMessage,
      ),
    };
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ExcludeSemantics(
              child: CircleAvatar(
                radius: 24,
                backgroundColor: color.withValues(alpha: 0.14),
                foregroundColor: color,
                child: Icon(icon),
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Semantics(
                    header: true,
                    liveRegion: true,
                    child: Text(title, style: theme.textTheme.titleMedium),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(message, style: theme.textTheme.bodyMedium),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PeriodCard extends StatelessWidget {
  const _PeriodCard({required this.title, required this.period});
  final String title;
  final SubscriptionPeriod period;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final date = DateFormat.yMMMd(
      Localizations.localeOf(context).toLanguageTag(),
    );
    final ends = period.endsAt;
    final daysLeft = ends?.difference(DateTime.now()).inDays.clamp(0, 9999);
    final starts = period.startsAt;
    return Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(
              AppSpacing.md,
              AppSpacing.md,
              AppSpacing.md,
              0,
            ),
            child: Semantics(
              header: true,
              child: Text(title, style: Theme.of(context).textTheme.titleSmall),
            ),
          ),
          ListTile(
            leading: const Icon(Icons.workspace_premium_rounded),
            title: Text(context.pick(period.planAr, period.planEn)),
            subtitle: Text(context.pick(period.gradeAr, period.gradeEn)),
          ),
          if (starts != null && starts.isAfter(DateTime.now()))
            ListTile(
              leading: const Icon(Icons.event_rounded),
              title: Text(l10n.subscriptionStartsOn(date.format(starts))),
            )
          else if (ends != null)
            ListTile(
              leading: const Icon(Icons.event_rounded),
              title: Text(l10n.subscriptionValidUntil(date.format(ends))),
              subtitle: Text(l10n.subscriptionDaysLeft(daysLeft!)),
            ),
        ],
      ),
    );
  }
}

class _PendingCard extends StatelessWidget {
  const _PendingCard({required this.pending});
  final PendingPayment pending;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final amount = NumberFormat.currency(
      locale: locale,
      name: pending.currency,
      symbol: '${pending.currency} ',
    ).format(pending.amount);
    final note = pending.reviewNote;
    return Card(
      child: Column(
        children: [
          ListTile(
            leading: const Icon(Icons.receipt_long_rounded),
            title: Text(l10n.subscriptionPaymentAmount),
            subtitle: Text(amount),
          ),
          if (note != null)
            ListTile(
              leading: const Icon(Icons.comment_outlined),
              title: Text(l10n.subscriptionReviewNote),
              // Written by finance staff in either language.
              subtitle: Text(note, textDirection: contentDirection(note)),
            ),
        ],
      ),
    );
  }
}
