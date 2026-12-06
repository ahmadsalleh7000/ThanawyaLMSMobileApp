enum AppEnvironment { development, staging, production }

/// Public build configuration. Dart defines must never contain secrets.
final class AppConfig {
  const AppConfig._({
    required this.environment,
    required this.apiBaseUri,
    this.websiteUri,
  });

  factory AppConfig.fromEnvironment() => AppConfig.parse(
    environment: const String.fromEnvironment(
      'APP_ENV',
      defaultValue: bool.fromEnvironment('dart.vm.product')
          ? 'production'
          : 'development',
    ),
    apiBaseUrl: const String.fromEnvironment('API_BASE_URL'),
    websiteUrl: const String.fromEnvironment('WEBSITE_URL'),
  );

  factory AppConfig.parse({
    required String environment,
    required String apiBaseUrl,
    String websiteUrl = '',
  }) {
    final environments = AppEnvironment.values.where(
      (value) => value.name == environment,
    );
    if (environments.isEmpty) {
      throw const ConfigurationException('Unsupported APP_ENV.');
    }
    final selected = environments.single;
    final website = _parseWebsite(websiteUrl.trim(), selected);
    final value = apiBaseUrl.trim();
    if (value.isEmpty) {
      if (selected != AppEnvironment.development) {
        throw const ConfigurationException(
          'API_BASE_URL is required for staging and production.',
        );
      }
      return AppConfig._(
        environment: selected,
        apiBaseUri: null,
        websiteUri: website,
      );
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
      websiteUri: website,
    );
  }

  /// Optional: registration and payments live on the website; without it the
  /// app names the website but shows no link.
  static Uri? _parseWebsite(String value, AppEnvironment environment) {
    if (value.isEmpty) return null;
    final uri = Uri.tryParse(value);
    if (uri == null ||
        !uri.hasAuthority ||
        uri.host.isEmpty ||
        !{'http', 'https'}.contains(uri.scheme) ||
        uri.userInfo.isNotEmpty ||
        uri.hasQuery ||
        uri.hasFragment ||
        (environment != AppEnvironment.development && uri.scheme != 'https')) {
      throw const ConfigurationException(
        'WEBSITE_URL must be an absolute HTTPS origin.',
      );
    }
    return uri;
  }

  final AppEnvironment environment;
  final Uri? apiBaseUri;
  final Uri? websiteUri;

  /// A website page such as `register`, or null when no website is set.
  Uri? websitePage(String path) => websiteUri?.resolve(path);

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
