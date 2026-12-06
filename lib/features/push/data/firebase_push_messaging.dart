// shortcut: uses the FCM registration-token API (deprecated in
// firebase_messaging 17 for FID direct-send), because the backend sends with
// the token-based HTTP v1 `message.token`; move both sides together.
// ignore_for_file: deprecated_member_use
import 'dart:async';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import '../domain/push.dart';

/// Firebase options come from dart defines (public client identifiers, not
/// secrets), so no google-services.json / GoogleService-Info.plist is needed.
FirebaseOptions? firebaseOptionsFromEnvironment() {
  const apiKey = String.fromEnvironment('FIREBASE_API_KEY');
  const projectId = String.fromEnvironment('FIREBASE_PROJECT_ID');
  const senderId = String.fromEnvironment('FIREBASE_MESSAGING_SENDER_ID');
  final appId = defaultTargetPlatform == TargetPlatform.iOS
      ? const String.fromEnvironment('FIREBASE_IOS_APP_ID')
      : const String.fromEnvironment('FIREBASE_ANDROID_APP_ID');
  if (kIsWeb || [apiKey, projectId, senderId, appId].any((v) => v.isEmpty)) {
    return null;
  }
  return FirebaseOptions(
    apiKey: apiKey,
    appId: appId,
    messagingSenderId: senderId,
    projectId: projectId,
    iosBundleId: 'com.tibyan.app',
  );
}

final class FirebasePushMessaging implements PushMessaging {
  FirebasePushMessaging(this._options);
  final FirebaseOptions _options;
  Future<FirebaseMessaging>? _ready;

  Future<FirebaseMessaging> _messaging() => _ready ??= () async {
    await Firebase.initializeApp(options: _options);
    return FirebaseMessaging.instance;
  }();

  @override
  Future<String?> enable() async {
    final messaging = await _messaging();
    final settings = await messaging.requestPermission();
    if (settings.authorizationStatus == AuthorizationStatus.denied) {
      return null;
    }
    return messaging.getToken();
  }

  @override
  Future<void> disable() async {
    if (_ready == null) return;
    await (await _messaging()).deleteToken();
  }

  @override
  Stream<String> get tokenRefreshes => _afterInit((m) => m.onTokenRefresh);

  @override
  Stream<PushMessage> get foregroundMessages => _afterInit(
    (_) => FirebaseMessaging.onMessage.map(
      (m) =>
          PushMessage(title: m.notification?.title, body: m.notification?.body),
    ),
  );

  @override
  Stream<void> get openedMessages async* {
    final messaging = await _messaging();
    if (await messaging.getInitialMessage() != null) yield null;
    yield* FirebaseMessaging.onMessageOpenedApp;
  }

  Stream<T> _afterInit<T>(Stream<T> Function(FirebaseMessaging) pick) async* {
    yield* pick(await _messaging());
  }
}
