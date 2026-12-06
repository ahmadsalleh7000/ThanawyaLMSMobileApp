import 'package:dio/dio.dart';
import '../errors/app_failure.dart';

AppFailure mapApiFailure(DioException error) {
  if (error.error case final AppFailure failure) return failure;
  final status = error.response?.statusCode;
  final kind = switch (error.type) {
    DioExceptionType.connectionTimeout ||
    DioExceptionType.sendTimeout ||
    DioExceptionType.receiveTimeout => FailureKind.timeout,
    DioExceptionType.connectionError => FailureKind.network,
    DioExceptionType.cancel => FailureKind.cancelled,
    DioExceptionType.badCertificate => FailureKind.network,
    _ => switch (status) {
      401 => FailureKind.unauthenticated,
      403 => FailureKind.forbidden,
      404 => FailureKind.notFound,
      409 => FailureKind.conflict,
      410 => FailureKind.expired,
      413 => FailureKind.tooLarge,
      422 => FailureKind.validation,
      429 => FailureKind.rateLimited,
      final int value when value >= 500 => FailureKind.server,
      _ => FailureKind.unknown,
    },
  };
  final body = error.response?.data;
  final fields = <String, List<String>>{};
  String? code;
  String? message;
  if (body is Map<String, dynamic>) {
    code = body['code'] is String ? body['code'] as String : null;
    message = body['message'] is String ? body['message'] as String : null;
    if (body['errors'] case final Map<dynamic, dynamic> errors) {
      for (final entry in errors.entries) {
        if (entry.key is String && entry.value is List) {
          fields[entry.key as String] = (entry.value as List)
              .whereType<String>()
              .toList();
        }
      }
    }
  }
  final retrySeconds = int.tryParse(
    error.response?.headers.value('retry-after') ?? '',
  );
  return AppFailure(
    kind: kind,
    statusCode: status,
    code: code,
    // 5xx text can leak internals; only client-error explanations are kept.
    message: status != null && status >= 400 && status < 500 ? message : null,
    fieldErrors: fields,
    retryAfter: retrySeconds != null && retrySeconds >= 0
        ? Duration(seconds: retrySeconds)
        : null,
  );
}

/// Repository boundary: transport exceptions leave data layers as [AppFailure].
Future<T> apiCall<T>(Future<T> Function() request) async {
  try {
    return await request();
  } on DioException catch (error) {
    throw mapApiFailure(error);
  }
}
