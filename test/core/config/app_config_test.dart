import 'package:flutter_test/flutter_test.dart';
import 'package:tebyan_mobile/core/config/app_config.dart';

void main() {
  test('development shell has no fabricated backend default', () {
    final config = AppConfig.parse(environment: 'development', apiBaseUrl: '');
    expect(config.apiBaseUri, isNull);
    expect(
      () => config.requiredApiBaseUri,
      throwsA(isA<ConfigurationException>()),
    );
  });

  test(
    'normalizes a configured API base and permits local HTTP only in development',
    () {
      final config = AppConfig.parse(
        environment: 'development',
        apiBaseUrl: 'http://localhost:8000/api',
      );
      expect(
        config.requiredApiBaseUri.toString(),
        'http://localhost:8000/api/',
      );
      expect(
        AppConfig.parse(
          environment: 'production',
          apiBaseUrl: 'https://lms.example.test/api/',
        ).environment,
        AppEnvironment.production,
      );
    },
  );

  test('rejects unsafe or incomplete non-development configurations', () {
    for (final environment in ['staging', 'production']) {
      for (final url in ['', 'http://lms.example.test/api']) {
        expect(
          () => AppConfig.parse(environment: environment, apiBaseUrl: url),
          throwsA(isA<ConfigurationException>()),
        );
      }
    }
    for (final url in [
      'not-a-url',
      '/api',
      'https://user:secret@example.test/api',
      'https://example.test/api?token=secret',
      'https://example.test/api#fragment',
      'https://example.test',
      'https://example.test/api/v1',
      'ftp://example.test/api',
    ]) {
      expect(
        () => AppConfig.parse(environment: 'development', apiBaseUrl: url),
        throwsA(isA<ConfigurationException>()),
        reason: url,
      );
    }
    expect(
      () => AppConfig.parse(environment: 'unknown', apiBaseUrl: ''),
      throwsA(isA<ConfigurationException>()),
    );
  });

  test(
    'website URL is optional, resolves pages and needs HTTPS outside dev',
    () {
      expect(
        AppConfig.parse(environment: 'development', apiBaseUrl: '').websiteUri,
        isNull,
      );
      expect(
        AppConfig.parse(
          environment: 'production',
          apiBaseUrl: 'https://api.tibyan.example/api',
          websiteUrl: 'https://tibyan.example',
        ).websitePage('register').toString(),
        'https://tibyan.example/register',
      );
      for (final url in [
        'http://tibyan.example',
        'https://u:p@tibyan.example',
        'https://tibyan.example/?ref=x',
        'javascript:alert(1)',
      ]) {
        expect(
          () => AppConfig.parse(
            environment: 'production',
            apiBaseUrl: 'https://api.tibyan.example/api',
            websiteUrl: url,
          ),
          throwsA(isA<ConfigurationException>()),
          reason: url,
        );
      }
    },
  );
}
