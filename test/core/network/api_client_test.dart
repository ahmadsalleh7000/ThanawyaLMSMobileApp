import 'dart:convert';
import 'dart:typed_data';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tebyan_mobile/core/config/app_config.dart';
import 'package:tebyan_mobile/core/errors/app_failure.dart';
import 'package:tebyan_mobile/core/network/api_client.dart';
import '../../support/fakes.dart';

class RecordingAdapter implements HttpClientAdapter {
  RequestOptions? request;
  int calls = 0;
  int status = 200;
  Object body = <String, Object?>{'data': <Object?>[]};
  Map<String, List<String>> headers = {};

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    request = options;
    calls++;
    return ResponseBody.fromString(
      jsonEncode(body),
      status,
      headers: {
        Headers.contentTypeHeader: ['application/json'],
        ...headers,
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  late MemoryTokenStore tokens;
  late RecordingAdapter adapter;
  late Dio client;
  var language = 'en';
  setUp(() {
    tokens = MemoryTokenStore();
    adapter = RecordingAdapter();
    client = createApiClient(
      config: AppConfig.parse(
        environment: 'production',
        apiBaseUrl: 'https://lms.example.test/api',
      ),
      tokenStore: tokens,
      languageCode: () => language,
    )..httpClientAdapter = adapter;
  });
  tearDown(() => client.close(force: true));

  test(
    'uses the API prefix and current secure token and locale per request',
    () async {
      await client.get<Object?>(
        'courses',
        options: Options(headers: {'authorization': 'Bearer stale'}),
      );
      expect(adapter.request!.uri.path, '/api/courses');
      expect(adapter.request!.headers['Authorization'], isNull);
      expect(adapter.request!.headers['authorization'], isNull);
      tokens.token = 'test-token';
      language = 'ar';
      await client.get<Object?>('auth/me');
      expect(adapter.request!.headers['Authorization'], 'Bearer test-token');
      expect(adapter.request!.headers['Accept-Language'], 'ar');
      expect(adapter.request!.headers['Accept'], 'application/json');
      expect(adapter.request!.followRedirects, isFalse);
      expect(adapter.request!.receiveTimeout, isNotNull);
    },
  );

  test(
    'rejects foreign origins and traversal before reading credentials or sending',
    () async {
      for (final path in [
        'https://outside.example.test/api/courses',
        'https://lms.example.test/private',
        '../private',
      ]) {
        await expectLater(
          client.get<Object?>(path),
          throwsA(
            isA<DioException>().having(
              (error) => (error.error! as AppFailure).kind,
              'failure',
              FailureKind.invalidRequest,
            ),
          ),
        );
      }
      expect(adapter.calls, 0);
      expect(tokens.reads, 0);
    },
  );

  test('maps validation and throttling without retrying mutations', () async {
    adapter.status = 422;
    adapter.body = {
      'message': 'Private server detail',
      'errors': {
        'email': ['Invalid email'],
      },
    };
    await expectLater(
      client.post<Object?>('auth/login', data: {'identity': 'test'}),
      throwsA(
        isA<DioException>().having(
          (error) => (error.error! as AppFailure).fieldErrors['email'],
          'field errors',
          ['Invalid email'],
        ),
      ),
    );
    expect(adapter.calls, 1);
    adapter.status = 429;
    adapter.headers = {
      'retry-after': ['12'],
    };
    await expectLater(
      client.post<Object?>('auth/login'),
      throwsA(
        isA<DioException>().having(
          (error) => (error.error! as AppFailure).retryAfter,
          'retry after',
          const Duration(seconds: 12),
        ),
      ),
    );
    expect(adapter.calls, 2);
  });
}
