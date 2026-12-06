/// The visible part of a push that arrived while the app was open.
final class PushMessage {
  const PushMessage({this.title, this.body});
  final String? title;
  final String? body;
}

/// Device side of push: permission, the FCM token and incoming messages.
abstract interface class PushMessaging {
  /// Asks for permission when needed; null when denied or unavailable.
  Future<String?> enable();

  /// Invalidates this install's token so nothing reaches a signed-out phone.
  Future<void> disable();

  Stream<String> get tokenRefreshes;

  /// A push arrived while the app was open.
  Stream<PushMessage> get foregroundMessages;

  /// The user tapped a push (including the one that launched the app).
  Stream<void> get openedMessages;
}

/// Server side: tells the backend where to deliver this account's pushes.
abstract interface class PushRepository {
  Future<void> register({
    required String token,
    required String platform,
    required String locale,
  });
}

/// Used when Firebase isn't configured for this build (and in tests).
final class DisabledPushMessaging implements PushMessaging {
  const DisabledPushMessaging();
  @override
  Future<String?> enable() async => null;
  @override
  Future<void> disable() async {}
  @override
  Stream<String> get tokenRefreshes => const Stream.empty();
  @override
  Stream<PushMessage> get foregroundMessages => const Stream.empty();
  @override
  Stream<void> get openedMessages => const Stream.empty();
}
