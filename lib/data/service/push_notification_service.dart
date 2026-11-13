import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart' show Color;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../firebase_options.dart';

/// Android notification channel used for all push notifications.
/// Must match the channel id in AndroidManifest.xml and the send-push function.
const String kPushChannelId = 'shiv_physio_high_importance';
const String _kPushChannelName = 'Clinic notifications';
const String _kPushChannelDescription =
    'Appointments, messages and bills from Shiv Physiotherapy Clinic';

/// Runs in a separate isolate when a message arrives while the app is in the
/// background or closed. Messages with a `notification` block are shown by
/// Android itself, so nothing else is needed here.
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  debugPrint('📬 FCM background message: ${message.messageId}');
}

/// Firebase Cloud Messaging push notifications (Android only for now).
///
/// - Foreground: shows a heads-up notification via flutter_local_notifications
/// - Background / closed: Android shows the FCM notification (high-priority
///   channel); tapping it opens the app and calls [onNotificationTap]
/// - Keeps the user's FCM token in `public.users.fcm_token`
class PushNotificationService {
  PushNotificationService._();

  static final PushNotificationService instance = PushNotificationService._();

  /// Push is only configured for Android at the moment.
  static bool get isSupported => !kIsWeb && Platform.isAndroid;

  bool _initialized = false;
  bool get isInitialized => _initialized;

  final FlutterLocalNotificationsPlugin _local =
      FlutterLocalNotificationsPlugin();

  void Function(RemoteMessage message)? _onForegroundMessage;
  void Function(Map<String, dynamic> data)? _onNotificationTap;

  String? _signedInUserId;
  StreamSubscription<String>? _tokenRefreshSub;

  /// Data of a notification tapped before a tap handler could act on it
  /// (e.g. the app was launched from a notification).
  Map<String, dynamic>? _pendingTap;

  Future<void> initialize({
    void Function(RemoteMessage message)? onForegroundMessage,
    void Function(Map<String, dynamic> data)? onNotificationTap,
  }) async {
    if (!isSupported || _initialized) return;
    _onForegroundMessage = onForegroundMessage;
    _onNotificationTap = onNotificationTap;

    // Local notifications (used to show messages while the app is open)
    await _local.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('ic_stat_notification'),
      ),
      onDidReceiveNotificationResponse: (response) {
        _handleTap(_decodePayload(response.payload));
      },
    );

    final android = _local
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    await android?.createNotificationChannel(
      const AndroidNotificationChannel(
        kPushChannelId,
        _kPushChannelName,
        description: _kPushChannelDescription,
        importance: Importance.max,
        playSound: true,
        enableVibration: true,
      ),
    );

    // Android 13+ runtime permission
    await FirebaseMessaging.instance.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );
    await FirebaseMessaging.instance.setAutoInitEnabled(true);

    // App open
    FirebaseMessaging.onMessage.listen(_showForegroundNotification);

    // App in background → user tapped the notification
    FirebaseMessaging.onMessageOpenedApp.listen((message) {
      _handleTap(message.data);
    });

    // App was closed → launched by tapping a notification
    final initialMessage = await FirebaseMessaging.instance.getInitialMessage();
    if (initialMessage != null) {
      _handleTap(initialMessage.data);
    } else {
      final launch = await _local.getNotificationAppLaunchDetails();
      if (launch?.didNotificationLaunchApp == true) {
        _handleTap(_decodePayload(launch!.notificationResponse?.payload));
      }
    }

    _tokenRefreshSub = FirebaseMessaging.instance.onTokenRefresh.listen((
      token,
    ) {
      final userId = _signedInUserId;
      if (userId != null) {
        // ignore: discarded_futures
        _saveToken(userId, token);
      }
    });

    _initialized = true;
    debugPrint('✅ Push notifications (FCM) initialized');
  }

  Future<void> _showForegroundNotification(RemoteMessage message) async {
    debugPrint('📬 FCM foreground message: ${message.messageId}');
    final notification = message.notification;
    final title = notification?.title ?? message.data['title']?.toString();
    final body = notification?.body ?? message.data['body']?.toString();

    if (title != null || body != null) {
      await _local.show(
        id:
            message.messageId?.hashCode ??
            DateTime.now().millisecondsSinceEpoch.remainder(1 << 31),
        title: title,
        body: body,
        notificationDetails: NotificationDetails(
          android: AndroidNotificationDetails(
            kPushChannelId,
            _kPushChannelName,
            channelDescription: _kPushChannelDescription,
            importance: Importance.max,
            priority: Priority.high,
            icon: 'ic_stat_notification',
            color: const Color(0xFF1B4F72),
            styleInformation: BigTextStyleInformation(body ?? ''),
          ),
        ),
        payload: jsonEncode(message.data),
      );
    }

    try {
      _onForegroundMessage?.call(message);
    } catch (e) {
      debugPrint('Foreground message handler failed: $e');
    }
  }

  Map<String, dynamic> _decodePayload(String? payload) {
    if (payload == null || payload.isEmpty) return {};
    try {
      final decoded = jsonDecode(payload);
      return decoded is Map ? Map<String, dynamic>.from(decoded) : {};
    } catch (_) {
      return {};
    }
  }

  void _handleTap(Map<String, dynamic> data) {
    debugPrint('📬 Notification tapped: $data');
    final handler = _onNotificationTap;
    if (handler == null) {
      _pendingTap = data;
      return;
    }
    handler(data);
  }

  /// Returns (and clears) a tap that arrived before the app was ready.
  Map<String, dynamic>? takePendingTap() {
    final tap = _pendingTap;
    _pendingTap = null;
    return tap;
  }

  // ── Token management ────────────────────────────────────────────────────

  /// Save this device's FCM token for [userId].
  /// Call after sign-in AND on every app start with a signed-in user.
  Future<void> registerUser(String userId) async {
    if (!isSupported) return;
    _signedInUserId = userId;

    String? token;
    Object? lastError;
    for (var attempt = 1; attempt <= 3; attempt++) {
      try {
        token = await FirebaseMessaging.instance.getToken();
        if (token != null && token.isNotEmpty) break;
      } catch (e) {
        lastError = e;
      }
      await Future.delayed(Duration(seconds: 2 * attempt));
    }

    if (token == null || token.isEmpty) {
      _report('FCM getToken failed for $userId', lastError);
      return;
    }

    try {
      await _saveToken(userId, token);
    } catch (e, st) {
      _report('Saving FCM token failed for $userId', e, st);
    }
  }

  Future<void> _saveToken(String userId, String token) async {
    final supabase = Supabase.instance.client;
    final now = DateTime.now().toUtc().toIso8601String();
    // A device belongs to one account: remove this token from other users
    await supabase
        .from('users')
        .update({'fcm_token': null, 'fcm_token_updated_at': now})
        .eq('fcm_token', token)
        .neq('id', userId);
    await supabase
        .from('users')
        .update({'fcm_token': token, 'fcm_token_updated_at': now})
        .eq('id', userId);
    debugPrint('✅ FCM token saved for user $userId');
  }

  /// Stop sending pushes to this device for [userId] (call before sign-out).
  ///
  /// Only the database link is removed. The device keeps its FCM token, so
  /// the next account that signs in on this phone can register it right away
  /// (deleting the token here made the following getToken() fail).
  Future<void> unregisterUser(String userId) async {
    if (!isSupported) return;
    _signedInUserId = null;
    try {
      await Supabase.instance.client
          .from('users')
          .update({
            'fcm_token': null,
            'fcm_token_updated_at': DateTime.now().toUtc().toIso8601String(),
          })
          .eq('id', userId);
    } catch (e, st) {
      _report('Clearing FCM token failed for $userId', e, st);
    }
  }

  void _report(String message, Object? error, [StackTrace? stackTrace]) {
    debugPrint('⚠️ $message: $error');
    try {
      // ignore: discarded_futures
      FirebaseCrashlytics.instance.recordError(
        error ?? Exception(message),
        stackTrace ?? StackTrace.current,
        reason: message,
        fatal: false,
      );
    } catch (_) {}
  }

  Future<void> dispose() async {
    await _tokenRefreshSub?.cancel();
  }
}
