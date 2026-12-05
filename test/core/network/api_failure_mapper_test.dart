import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tebyan_mobile/core/errors/app_failure.dart';
import 'package:tebyan_mobile/core/network/api_failure_mapper.dart';

void main() {
  final request = RequestOptions(path: 'test');
  test(
    'maps status families and preserves the forced-password machine code',
    () {
      final cases = {
        401: FailureKind.unauthenticated,
        403: FailureKind.forbidden,
        404: FailureKind.notFound,
        409: FailureKind.conflict,
        410: FailureKind.expired,
        413: FailureKind.tooLarge,
        422: FailureKind.validation,
        429: FailureKind.rateLimited,
        500: FailureKind.server,
        503: FailureKind.server,
      };
      for (final entry in cases.entries) {
        final failure = mapApiFailure(
          DioException(
            requestOptions: request,
            type: DioExceptionType.badResponse,
            response: Response<Object?>(
              requestOptions: request,
              statusCode: entry.key,
              data: {
                'code': 'password_change_required',
                'message': 'sensitive details',
              },
            ),
          ),
        );
        expect(failure.kind, entry.value);
        expect(failure.code, 'password_change_required');
        expect(failure.toString(), isNot(contains('sensitive')));
      }
    },
  );

  test('distinguishes timeout, cancellation and network failure', () {
    for (final entry in {
      DioExceptionType.connectionTimeout: FailureKind.timeout,
      DioExceptionType.cancel: FailureKind.cancelled,
      DioExceptionType.connectionError: FailureKind.network,
    }.entries) {
      expect(
        mapApiFailure(
          DioException(requestOptions: request, type: entry.key),
        ).kind,
        entry.value,
      );
    }
  });

  test(
    'malformed error responses remain safe and field errors are immutable',
    () {
      final failure = mapApiFailure(
        DioException(
          requestOptions: request,
          response: Response<Object?>(
            requestOptions: request,
            statusCode: 422,
            data: {
              'code': 7,
              'errors': {
                'name': ['required', 8],
                'other': 'bad shape',
              },
            },
          ),
        ),
      );
      expect(failure.code, isNull);
      expect(failure.fieldErrors, {
        'name': ['required'],
      });
      expect(
        () => failure.fieldErrors['name']!.add('changed'),
        throwsUnsupportedError,
      );
    },
  );
}
