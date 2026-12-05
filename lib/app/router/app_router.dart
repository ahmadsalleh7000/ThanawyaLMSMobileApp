import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/l10n/generated/app_localizations.dart';
import '../../core/widgets/app_status_view.dart';
import '../../core/widgets/responsive_content.dart';
import '../../features/home/presentation/home_screen.dart';
import '../../features/settings/presentation/settings_screen.dart';

enum AppRoute {
  home('/'),
  settings('/settings');

  const AppRoute(this.path);
  final String path;
}

final appRouterProvider = Provider<GoRouter>((ref) {
  final router = GoRouter(
    routes: [
      GoRoute(
        path: AppRoute.home.path,
        name: AppRoute.home.name,
        builder: (context, state) => HomeScreen(
          onOpenSettings: () => context.pushNamed(AppRoute.settings.name),
        ),
        routes: [
          GoRoute(
            path: 'settings',
            name: AppRoute.settings.name,
            builder: (context, state) => const SettingsScreen(),
          ),
        ],
      ),
    ],
    errorBuilder: (context, state) {
      final l10n = AppLocalizations.of(context);
      return Scaffold(
        body: ResponsiveContent(
          child: AppStatusView(
            title: l10n.notFoundTitle,
            message: l10n.notFoundMessage,
            icon: Icons.explore_off_outlined,
            action: FilledButton(
              onPressed: () => context.goNamed(AppRoute.home.name),
              child: Text(l10n.backHome),
            ),
          ),
        ),
      );
    },
  );
  ref.onDispose(router.dispose);
  return router;
});
