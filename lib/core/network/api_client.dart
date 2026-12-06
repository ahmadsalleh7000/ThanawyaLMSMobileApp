import 'package:dio/dio.dart';
import '../config/app_config.dart';
import '../errors/app_failure.dart';
import '../storage/token_store.dart';
import 'api_failure_mapper.dart';

const _sentTokenKey = 'tebyan.sentToken';

/// Shared transport only; feature repositories own endpoint DTOs and actions.
Dio createApiClient({
  required AppConfig config,
  required TokenStore tokenStore,
  required String Function() languageCode,
  void Function(String rejectedToken)? onUnauthorized,
}) {
  final base = config.requiredApiBaseUri;
  final client = Dio(
    BaseOptions(
      baseUrl: base.toString(),
      connectTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 30),
      sendTimeout: const Duration(seconds: 30),
      headers: {'Accept': 'application/json'},
      // Private media uses a separate client; never redirect API credentials.
      followRedirects: false,
    ),
  );
  client.interceptors.add(
    InterceptorsWrapper(
      onRequest: (options, handler) async {
        final target = options.uri.normalizePath();
        final trusted =
            target.scheme == base.scheme &&
            target.host == base.host &&
            target.port == base.port &&
            target.userInfo.isEmpty &&
            target.path.startsWith(base.path);
        if (!trusted) {
          handler.reject(
            DioException(
              requestOptions: options,
              error: AppFailure(kind: FailureKind.invalidRequest),
            ),
          );
          return;
        }
        try {
          final token = await tokenStore.read();
          options.headers['Accept-Language'] = languageCode();
          options.headers.removeWhere(
            (key, _) => key.toLowerCase() == 'authorization',
          );
          if (token != null && token.isNotEmpty) {
            options.headers['Authorization'] = 'Bearer $token';
            options.extra[_sentTokenKey] = token;
          }
          handler.next(options);
        } catch (_) {
          handler.reject(
            DioException(
              requestOptions: options,
              error: AppFailure(kind: FailureKind.unknown),
            ),
          );
        }
      },
      onError: (error, handler) {
        final sent = error.requestOptions.extra[_sentTokenKey];
        if (error.response?.statusCode == 401 && sent is String) {
          // The session owner compares this with the current token, so a
          // late response from a previous session cannot end a new one.
          onUnauthorized?.call(sent);
        }
        handler.next(error.copyWith(error: mapApiFailure(error)));
      },
    ),
  );
  return client;
}
