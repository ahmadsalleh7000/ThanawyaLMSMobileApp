import 'package:flutter_riverpod/misc.dart' show ProviderException;
import '../config/app_config.dart';
import '../errors/app_failure.dart';
import 'generated/app_localizations.dart';

String failureMessage(AppLocalizations l10n, AppFailure failure) =>
    switch (failure.kind) {
      FailureKind.network => l10n.networkError,
      FailureKind.timeout => l10n.timeoutError,
      FailureKind.unauthenticated => l10n.sessionExpired,
      FailureKind.forbidden => l10n.accessDenied,
      FailureKind.notFound => l10n.notFoundMessage,
      FailureKind.conflict => l10n.conflictError,
      FailureKind.expired => l10n.expiredError,
      FailureKind.validation => l10n.validationError,
      FailureKind.tooLarge => l10n.fileTooLarge,
      FailureKind.rateLimited => l10n.rateLimitError,
      FailureKind.server => l10n.serviceError,
      FailureKind.cancelled => l10n.requestCancelled,
      _ => l10n.genericError,
    };

String errorMessage(AppLocalizations l10n, Object error) =>
    switch (unwrapError(error)) {
      final AppFailure failure => failureMessage(l10n, failure),
      ConfigurationException() => l10n.notConfiguredMessage,
      _ => l10n.genericError,
    };

/// Riverpod 3 wraps errors from failed dependencies in [ProviderException].
Object unwrapError(Object error) =>
    error is ProviderException ? unwrapError(error.exception) : error;

/// First server validation message for [field], else the localized fallback.
String? fieldError(Object? error, String field) =>
    error is AppFailure ? error.fieldErrors[field]?.firstOrNull : null;

/// Server explanation for 403/409/422 business denials, else the fallback.
String denialMessage(AppLocalizations l10n, Object error) {
  final failure = unwrapError(error);
  final explained =
      failure is AppFailure &&
      {
        FailureKind.forbidden,
        FailureKind.validation,
        FailureKind.conflict,
      }.contains(failure.kind) &&
      (failure.message?.trim().isNotEmpty ?? false);
  return explained ? failure.message! : errorMessage(l10n, error);
}
