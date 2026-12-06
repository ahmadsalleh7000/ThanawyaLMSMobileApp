enum FailureKind {
  network,
  timeout,
  unauthenticated,
  forbidden,
  notFound,
  conflict,
  expired,
  validation,
  tooLarge,
  rateLimited,
  server,
  cancelled,
  invalidRequest,
  unknown,
}

/// Transport-independent failure. Presentation chooses localized copy.
final class AppFailure implements Exception {
  AppFailure({
    required this.kind,
    this.statusCode,
    this.code,
    this.retryAfter,
    this.message,
    Map<String, List<String>> fieldErrors = const {},
  }) : fieldErrors = Map.unmodifiable(
         fieldErrors.map(
           (key, messages) =>
               MapEntry(key, List<String>.unmodifiable(messages)),
         ),
       );

  final FailureKind kind;
  final int? statusCode;
  final String? code;
  final Duration? retryAfter;

  /// Server text, localized via Accept-Language. Shown only for business
  /// denials; never branch on it.
  final String? message;
  final Map<String, List<String>> fieldErrors;

  // Excludes server messages, request URLs and validation contents.
  @override
  String toString() => 'AppFailure(${kind.name}, status: $statusCode)';
}
