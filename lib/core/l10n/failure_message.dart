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
