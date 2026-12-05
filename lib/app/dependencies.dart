import 'package:dio/dio.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../core/config/app_config.dart';
import '../core/network/api_client.dart';
import '../core/storage/secure_token_store.dart';
import '../core/storage/token_store.dart';
import '../features/settings/domain/app_preferences.dart';
import '../features/settings/presentation/preferences_controller.dart';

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
    languageCode: () {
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
    },
  );
  ref.onDispose(() => client.close(force: true));
  return client;
});
