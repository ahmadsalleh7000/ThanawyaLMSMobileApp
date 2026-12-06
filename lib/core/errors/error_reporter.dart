import 'package:flutter/foundation.dart';
import 'app_failure.dart';

/// Sends uncaught errors to the backend's incident log (`POST client-errors`).
/// Deduplicated and capped per session, and never throws: reporting must not
/// cause errors of its own.
final class ErrorReporter {
  ErrorReporter({
    required this.send,
    required this.enabled,
    this.appVersion = const String.fromEnvironment(
      'APP_VERSION',
      defaultValue: 'unknown',
    ),
    this.maxPerSession = 10,
  });

  final Future<void> Function(Map<String, Object?> report) send;

  /// Checked per error, e.g. "signed in and not a development build".
  final bool Function() enabled;
  final String appVersion;
  final int maxPerSession;
  final _seen = <String>{};

  void report(Object error, StackTrace? stack, {bool fatal = false}) {
    // Expected API failures (offline, 403…) are handled by screens.
    if (error is AppFailure) return;
    try {
      if (!enabled() || _seen.length >= maxPerSession) return;
      final message = _cut(error.toString(), 300);
      final trace = _cut(stack?.toString() ?? '', 4000);
      if (!_seen.add('$message|${trace.split('\n').take(3).join('|')}')) {
        return;
      }
      send({
        'platform': defaultTargetPlatform == TargetPlatform.iOS
            ? 'ios'
            : 'android',
        'app_version': _cut(appVersion, 40),
        'error': message,
        'stack': trace.isEmpty ? null : trace,
        'fatal': fatal,
      }).catchError((_) {});
    } catch (_) {
      // Never let reporting fail the app.
    }
  }

  void install() {
    final previous = FlutterError.onError;
    FlutterError.onError = (details) {
      previous?.call(details);
      report(details.exception, details.stack);
    };
    PlatformDispatcher.instance.onError = (error, stack) {
      report(error, stack, fatal: true);
      return false; // Keep the default handling (logging).
    };
  }

  static String _cut(String value, int max) =>
      value.length > max ? value.substring(0, max) : value;
}
