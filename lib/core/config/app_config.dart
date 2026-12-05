enum AppEnvironment { development, staging, production }

/// Public build configuration. Dart defines must never contain secrets.
final class AppConfig {
  const AppConfig._({required this.environment, required this.apiBaseUri});

  factory AppConfig.fromEnvironment() => AppConfig.parse(
    environment: const String.fromEnvironment(
      'APP_ENV',
      defaultValue: bool.fromEnvironment('dart.vm.product')
          ? 'production'
          : 'development',
    ),
    apiBaseUrl: const String.fromEnvironment('API_BASE_URL'),
  );

  factory AppConfig.parse({
    required String environment,
    required String apiBaseUrl,
  }) {
    final environments = AppEnvironment.values.where(
      (value) => value.name == environment,
    );
    if (environments.isEmpty) {
      throw const ConfigurationException('Unsupported APP_ENV.');
    }
    final selected = environments.single;
    final value = apiBaseUrl.trim();
    if (value.isEmpty) {
      if (selected != AppEnvironment.development) {
        throw const ConfigurationException(
          'API_BASE_URL is required for staging and production.',
        );
      }
      return AppConfig._(environment: selected, apiBaseUri: null);
    }
    final uri = Uri.tryParse(value);
    if (uri == null ||
        !uri.hasAuthority ||
        uri.host.isEmpty ||
        !{'http', 'https'}.contains(uri.scheme) ||
        uri.userInfo.isNotEmpty ||
        uri.hasQuery ||
        uri.hasFragment ||
        !RegExp(r'/api/?$').hasMatch(uri.path)) {
      throw const ConfigurationException(
        'API_BASE_URL must be an absolute HTTP(S) API origin ending in /api.',
      );
    }
    if (selected != AppEnvironment.development && uri.scheme != 'https') {
      throw const ConfigurationException(
        'Staging and production APIs require HTTPS.',
      );
    }
    return AppConfig._(
      environment: selected,
      apiBaseUri: uri.replace(
        path: uri.path.endsWith('/') ? uri.path : '${uri.path}/',
      ),
    );
  }

  final AppEnvironment environment;
  final Uri? apiBaseUri;

  Uri get requiredApiBaseUri =>
      apiBaseUri ??
      (throw const ConfigurationException(
        'Set API_BASE_URL before using backend services.',
      ));
}

final class ConfigurationException implements Exception {
  const ConfigurationException(this.message);
  final String message;
  @override
  String toString() => 'ConfigurationException: $message';
}
