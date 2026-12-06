import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/l10n/generated/app_localizations.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/widgets/brand_mark.dart';
import '../../features/notifications/presentation/notifications_controller.dart';

/// Bottom navigation on phones, a side rail on tablets and landscape.
class AppShell extends ConsumerWidget {
  const AppShell({super.key, required this.shell});
  final StatefulNavigationShell shell;

  void _select(int index) =>
      // Re-tapping the current tab returns to its first screen.
      shell.goBranch(index, initialLocation: index == shell.currentIndex);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final unread = ref.watch(unreadCountProvider);
    final items = [
      (Icons.home_outlined, Icons.home_rounded, l10n.homeTab, 0),
      (Icons.school_outlined, Icons.school_rounded, l10n.coursesTab, 0),
      (Icons.quiz_outlined, Icons.quiz_rounded, l10n.assessmentsTab, 0),
      (
        Icons.notifications_none_rounded,
        Icons.notifications_rounded,
        l10n.notificationsTab,
        unread,
      ),
      (Icons.person_outline_rounded, Icons.person_rounded, l10n.accountTab, 0),
    ];
    Widget icon(IconData data, int badge) => badge == 0
        ? Icon(data)
        : Badge(label: Text(badge > 99 ? '99+' : '$badge'), child: Icon(data));
    final wide =
        MediaQuery.sizeOf(context).width >= AppDimensions.tabletBreakpoint;
    if (!wide) {
      return Scaffold(
        body: shell,
        bottomNavigationBar: NavigationBar(
          selectedIndex: shell.currentIndex,
          onDestinationSelected: _select,
          destinations: [
            for (final (outline, filled, label, badge) in items)
              NavigationDestination(
                icon: icon(outline, badge),
                selectedIcon: icon(filled, badge),
                label: label,
                tooltip: badge > 0 ? l10n.unreadCount(badge) : label,
              ),
          ],
        ),
      );
    }
    return Scaffold(
      body: Row(
        children: [
          NavigationRail(
            selectedIndex: shell.currentIndex,
            onDestinationSelected: _select,
            leading: const Padding(
              padding: EdgeInsets.symmetric(vertical: AppSpacing.md),
              child: BrandMark(size: 40),
            ),
            destinations: [
              for (final (outline, filled, label, badge) in items)
                NavigationRailDestination(
                  icon: icon(outline, badge),
                  selectedIcon: icon(filled, badge),
                  label: Text(label),
                ),
            ],
          ),
          const VerticalDivider(width: 1),
          Expanded(child: shell),
        ],
      ),
    );
  }
}
