import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../auth/presentation/session_controller.dart';
import '../../notifications/presentation/notifications_controller.dart';
import '../domain/push.dart';

final pushMessagingProvider = Provider<PushMessaging>(
  (ref) => const DisabledPushMessaging(),
);

final pushRepositoryProvider = Provider<PushRepository>(
  (ref) => throw StateError('PushRepository must be supplied by bootstrap.'),
);

/// Keeps this install's push registration in step with the session: register
/// for a learner who signs in (and again on token or language change), drop
/// the token on sign-out. Push failures never block the app.
final class PushSync {
  PushSync(this._ref, {required this.onOpened, required this.onForeground});
  final Ref _ref;
  final VoidCallback onOpened;

  /// The OS shows no banner while the app is open, so the app shows its own.
  final ValueChanged<PushMessage> onForeground;
  final _subscriptions = <StreamSubscription<Object?>>[];

  PushMessaging get _messaging => _ref.read(pushMessagingProvider);

  void start(String Function() locale) {
    _ref.listen(sessionControllerProvider.select((s) => s.value), (
      previous,
      user,
    ) {
      if (user != null && user.canLearn) {
        _register(locale(), () => _messaging.enable());
      } else if (previous != null && user == null) {
        unawaited(_messaging.disable().catchError((_) {}));
      }
    }, fireImmediately: true);
    _subscriptions
      ..add(
        _messaging.tokenRefreshes.listen(
          (token) => _register(locale(), () async => token),
        ),
      )
      ..add(
        _messaging.foregroundMessages.listen((message) {
          _ref.invalidate(notificationsProvider);
          onForeground(message);
        }),
      )
      ..add(
        _messaging.openedMessages.listen((_) {
          _ref.invalidate(notificationsProvider);
          onOpened();
        }),
      );
    _ref.onDispose(() {
      for (final subscription in _subscriptions) {
        subscription.cancel();
      }
    });
  }

  /// Re-sends the current token, e.g. after the app language changed.
  void refreshLocale(String locale) {
    final user = _ref.read(sessionControllerProvider).value;
    if (user != null && user.canLearn) {
      _register(locale, () => _messaging.enable());
    }
  }

  void _register(String locale, Future<String?> Function() token) {
    unawaited(() async {
      try {
        final value = await token();
        final user = _ref.read(sessionControllerProvider).value;
        if (value == null || user == null || !user.canLearn) return;
        await _ref
            .read(pushRepositoryProvider)
            .register(
              token: value,
              platform: defaultTargetPlatform == TargetPlatform.iOS
                  ? 'ios'
                  : 'android',
              locale: locale,
            );
      } catch (_) {
        // Best effort: the in-app feed still has every notification.
      }
    }());
  }
}
