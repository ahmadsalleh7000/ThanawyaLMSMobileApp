import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../core/l10n/bilingual.dart';
import '../../../core/l10n/failure_message.dart';
import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_status_view.dart';
import '../../../core/widgets/async_body.dart';
import '../domain/notifications.dart';
import 'notifications_controller.dart';

class NotificationsScreen extends ConsumerWidget {
  const NotificationsScreen({super.key});

  Future<void> _guard(
    BuildContext context,
    Future<void> Function() action,
  ) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await action();
    } catch (error) {
      messenger.showSnackBar(
        SnackBar(content: Text(errorMessage(l10n, error))),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final feed = ref.watch(notificationsProvider);
    final controller = ref.read(notificationsProvider.notifier);
    final unread = feed.value?.unreadCount ?? 0;
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.notificationsTab),
        actions: [
          if (unread > 0)
            IconButton(
              tooltip: l10n.markAllRead,
              onPressed: () => _guard(context, controller.markAllRead),
              icon: const Icon(Icons.done_all_rounded),
            ),
        ],
      ),
      body: AsyncBody(
        value: feed,
        onRetry: () => ref.invalidate(notificationsProvider),
        loading: const SkeletonList(itemHeight: 72, count: 6),
        data: (feed) => RefreshIndicator(
          onRefresh: () => ref.refresh(notificationsProvider.future),
          child: feed.items.isEmpty
              ? LayoutBuilder(
                  builder: (context, constraints) => SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    child: SizedBox(
                      height: constraints.maxHeight,
                      child: Center(
                        child: AppStatusView(
                          title: l10n.noNotificationsTitle,
                          message: l10n.noNotificationsMessage,
                          icon: Icons.notifications_none_rounded,
                        ),
                      ),
                    ),
                  ),
                )
              : NotificationListener<ScrollNotification>(
                  onNotification: (notification) {
                    if (notification.metrics.extentAfter < 400) {
                      controller.loadMore();
                    }
                    return false;
                  },
                  child: ListView.separated(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.symmetric(
                      vertical: AppSpacing.sm,
                    ),
                    itemCount: feed.items.length + (feed.hasMore ? 1 : 0),
                    separatorBuilder: (_, _) => const Divider(height: 1),
                    itemBuilder: (context, index) {
                      if (index >= feed.items.length) {
                        return const Padding(
                          padding: EdgeInsets.all(AppSpacing.lg),
                          child: Center(child: CircularProgressIndicator()),
                        );
                      }
                      final item = feed.items[index];
                      return Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(
                            maxWidth: AppDimensions.readingMaxWidth,
                          ),
                          child: _NotificationTile(
                            item: item,
                            onTap: item.isRead
                                ? null
                                : () => _guard(
                                    context,
                                    () => controller.markRead(item.id),
                                  ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
        ),
      ),
    );
  }
}

class _NotificationTile extends StatelessWidget {
  const _NotificationTile({required this.item, this.onTap});
  final AppNotification item;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    // Notification fields are English-first (`title` / `titleAr`).
    final title = context.pick(item.titleAr, item.title);
    final message = context.pick(item.messageAr, item.message);
    return Semantics(
      label: item.isRead ? null : l10n.unread,
      child: ListTile(
        onTap: onTap,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.xs,
        ),
        leading: CircleAvatar(
          backgroundColor: theme.colorScheme.primary.withValues(
            alpha: item.isRead ? 0.06 : 0.14,
          ),
          foregroundColor: theme.colorScheme.primary,
          child: Icon(
            item.isRead
                ? Icons.notifications_none_rounded
                : Icons.notifications_active_rounded,
          ),
        ),
        title: Text(
          title,
          style: item.isRead
              ? null
              : const TextStyle(fontWeight: FontWeight.w700),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (message.isNotEmpty)
              Text(message, maxLines: 3, overflow: TextOverflow.ellipsis),
            const SizedBox(height: AppSpacing.xs),
            Text(
              DateFormat.yMMMd(locale).add_jm().format(item.date),
              style: theme.textTheme.labelSmall,
            ),
          ],
        ),
        trailing: item.isRead
            ? null
            : ExcludeSemantics(
                child: Container(
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(
                    color: theme.colorScheme.primary,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
      ),
    );
  }
}
