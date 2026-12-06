import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../core/config/app_config.dart';
import '../core/l10n/generated/app_localizations.dart';
import '../core/network/api_client.dart';
import '../core/storage/secure_token_store.dart';
import '../core/storage/token_store.dart';
import '../features/auth/presentation/session_controller.dart';
import '../features/push/presentation/push_sync.dart';
import '../features/settings/domain/app_preferences.dart';
import '../features/settings/presentation/preferences_controller.dart';
import 'router/app_router.dart';

final appConfigProvider = Provider<AppConfig>(
  (ref) => throw StateError('AppConfig must be supplied by bootstrap.'),
);

final tokenStoreProvider = Provider<TokenStore>(
  (ref) => SecureTokenStore(
    const FlutterSecureStorage(
      iOptions: IOSOptions(
        accessibility: KeychainAccessibility.unlocked_this_device,
      ),
      aOptions: AndroidOptions(resetOnError: false),
    ),
  ),
);

final apiClientProvider = Provider<Dio>((ref) {
  final client = createApiClient(
    config: ref.watch(appConfigProvider),
    tokenStore: ref.watch(tokenStoreProvider),
    onUnauthorized: (token) =>
        ref.read(sessionControllerProvider.notifier).handleUnauthorized(token),
    languageCode: () => appLanguageCode(ref),
  );
  ref.onDispose(() => client.close(force: true));
  return client;
});

/// The language the user sees: their choice, else the device language.
String appLanguageCode(Ref ref) {
  final language = ref
      .read(preferencesControllerProvider)
      .value
      ?.preferences
      .language;
  return switch (language) {
    AppLanguage.arabic => 'ar',
    AppLanguage.english => 'en',
    _ =>
      WidgetsBinding.instance.platformDispatcher.locale.languageCode == 'ar'
          ? 'ar'
          : 'en',
  };
}

/// The app-wide messenger, so non-widget code (push) can show banners.
final rootMessengerKeyProvider = Provider(
  (_) => GlobalKey<ScaffoldMessengerState>(),
);

/// Mounted by the app root: push registration plus "tap opens the feed".
final pushSyncProvider = Provider<void>((ref) {
  void openFeed() => ref.read(appRouterProvider).go(AppPaths.notifications);
  final sync = PushSync(
    ref,
    onOpened: openFeed,
    onForeground: (message) {
      final messenger = ref.read(rootMessengerKeyProvider).currentState;
      if (messenger == null) return;
      final l10n = AppLocalizations.of(messenger.context);
      final text = [
        message.title,
        message.body,
      ].whereType<String>().where((part) => part.trim().isNotEmpty).join('\n');
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(text.isEmpty ? l10n.newNotification : text),
            action: SnackBarAction(label: l10n.open, onPressed: openFeed),
          ),
        );
    },
  )..start(() => appLanguageCode(ref));
  ref.listen(
    preferencesControllerProvider.select((s) => s.value?.preferences.language),
    (_, _) => sync.refreshLocale(appLanguageCode(ref)),
  );
});
