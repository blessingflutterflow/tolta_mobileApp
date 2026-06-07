import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import '../router/app_router.dart';

// ─── Background handler (must be top-level, NOT a class method) ───────────────
// Fires when app is in background or terminated AND the message is data-only
// (no notification payload). For notification+data messages, FCM auto-displays.
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  debugPrint('[FCM Driver] Background message: ${message.notification?.title}');
  // If there is no notification payload the system won't auto-display anything —
  // show a local notification so the driver always gets an alert.
  if (message.notification == null) {
    final plugin = FlutterLocalNotificationsPlugin();
    await plugin.show(
      message.hashCode,
      message.data['title'] as String? ?? 'New Delivery',
      message.data['body']  as String? ?? 'You have a new delivery request',
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'tolta_driver_deliveries',
          'Delivery Alerts',
          importance: Importance.max,
          priority: Priority.max,
          icon: '@mipmap/ic_launcher',
        ),
      ),
      payload: message.data['orderId'] as String?,
    );
  }
}

// ─── FcmService (Driver) ──────────────────────────────────────────────────────

class FcmService {
  FcmService._();

  static final _messaging   = FirebaseMessaging.instance;
  static final _localNotifs = FlutterLocalNotificationsPlugin();
  static bool _handlersRegistered = false;

  static const _channelId   = 'tolta_driver_deliveries';
  static const _channelName = 'Delivery Alerts';
  static const _channelDesc = 'Notifications for new deliveries and earnings';

  // Call-style channel — rings insistently, overrides DND, shows over lock screen
  static const _callChannelId   = 'tolta_driver_incoming';
  static const _callChannelName = 'Incoming Delivery';
  static const _callChannelDesc = 'Full-screen alert when a new delivery is assigned';
  static final _callVibration   = Int64List.fromList([0, 500, 300, 500, 300, 500]);

  // ── setup() ──────────────────────────────────────────────────────────────
  // Call once at app startup (before auth).
  static Future<void> setup() async {
    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
    const iosInit = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
    );

    await _localNotifs.initialize(
      const InitializationSettings(android: androidInit, iOS: iosInit),
      onDidReceiveNotificationResponse: _onLocalTap,
    );

    final androidPlugin = _localNotifs
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();

    // Standard channel for general delivery/earnings notifications
    await androidPlugin?.createNotificationChannel(const AndroidNotificationChannel(
      _channelId,
      _channelName,
      description: _channelDesc,
      importance: Importance.max,
      playSound: true,
    ));

    // Call-style channel: overrides DND, alarm audio stream, max vibration
    await androidPlugin?.createNotificationChannel(AndroidNotificationChannel(
      _callChannelId,
      _callChannelName,
      description: _callChannelDesc,
      importance: Importance.max,
      playSound: true,
      enableVibration: true,
      vibrationPattern: _callVibration,
      audioAttributesUsage: AudioAttributesUsage.alarm,
    ));
  }

  // ── init() ───────────────────────────────────────────────────────────────
  // Call after a driver signs in.
  static Future<void> init() async {
    // Save the FCM token FIRST — it's valid regardless of permission state.
    // If the user later grants permission, the server can already reach them.
    try {
      final token = await _messaging.getToken();
      if (token != null) await _saveToken(token);
      _messaging.onTokenRefresh.listen(_saveToken);
    } catch (e) {
      debugPrint('[FCM Driver] getToken failed: $e');
    }

    // Register message handlers before requesting permission so an early arriving
    // notification is not dropped.
    if (!_handlersRegistered) {
      _handlersRegistered = true;
      FirebaseMessaging.onMessage.listen(_onForegroundMessage);
      FirebaseMessaging.onMessageOpenedApp.listen(_handleTap);
    }

    // Request Android 13+ POST_NOTIFICATIONS permission (system dialog).
    await _localNotifs
        .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
        ?.requestNotificationsPermission();

    // iOS / general FCM permission flow.
    await _messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );

    final initial = await _messaging.getInitialMessage();
    if (initial != null) _handleTap(initial);
  }

  // ── Token saving ─────────────────────────────────────────────────────────
  // Saves FCM token to drivers/{uid} so Cloud Functions can reach this driver.
  static Future<void> _saveToken(String token) async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    await FirebaseFirestore.instance
        .collection('drivers')
        .doc(uid)
        .set({'fcmToken': token}, SetOptions(merge: true));
    debugPrint('[FCM Driver] Token saved for $uid');
  }

  // ── Foreground message ────────────────────────────────────────────────────
  static Future<void> _onForegroundMessage(RemoteMessage message) async {
    final title = message.notification?.title ?? message.data['title'] as String?;
    final body  = message.notification?.body  ?? message.data['body']  as String?;
    if (title == null && body == null) return;

    final isIncoming = message.data['type'] == 'new_delivery';

    try {
      await _localNotifs.show(
        message.hashCode,
        title,
        body,
        NotificationDetails(
          android: isIncoming
              ? AndroidNotificationDetails(
                  _callChannelId,
                  _callChannelName,
                  channelDescription: _callChannelDesc,
                  importance: Importance.max,
                  priority: Priority.max,
                  icon: '@mipmap/ic_launcher',
                  fullScreenIntent: true,
                  ongoing: true,
                  autoCancel: false,
                  timeoutAfter: 30000,
                  category: AndroidNotificationCategory.call,
                  audioAttributesUsage: AudioAttributesUsage.alarm,
                  enableVibration: true,
                  vibrationPattern: _callVibration,
                  // FLAG_INSISTENT (4): repeats the ringtone until dismissed
                  additionalFlags: Int32List.fromList([4]),
                  visibility: NotificationVisibility.public,
                )
              : const AndroidNotificationDetails(
                  _channelId,
                  _channelName,
                  channelDescription: _channelDesc,
                  importance: Importance.max,
                  priority: Priority.high,
                  icon: '@mipmap/ic_launcher',
                ),
          iOS: const DarwinNotificationDetails(
            presentAlert: true,
            presentBadge: true,
            presentSound: true,
          ),
        ),
        payload: message.data['orderId'] as String?,
      );
    } catch (e) {
      debugPrint('[FCM Driver] fullScreenIntent failed ($e), retrying without it');
      // Fallback: show without fullScreenIntent (Android 14 may deny USE_FULL_SCREEN_INTENT)
      try {
        await _localNotifs.show(
          message.hashCode,
          title,
          body,
          const NotificationDetails(
            android: AndroidNotificationDetails(
              _channelId,
              _channelName,
              channelDescription: _channelDesc,
              importance: Importance.max,
              priority: Priority.max,
              icon: '@mipmap/ic_launcher',
            ),
            iOS: DarwinNotificationDetails(
              presentAlert: true,
              presentBadge: true,
              presentSound: true,
            ),
          ),
          payload: message.data['orderId'] as String?,
        );
      } catch (e2) {
        debugPrint('[FCM Driver] Notification fallback also failed: $e2');
      }
    }
  }

  // ── Local tap ─────────────────────────────────────────────────────────────
  static void _onLocalTap(NotificationResponse response) {
    // Any tap goes to home (where deliveries are shown)
    appRouter.go('/home');
  }

  // ── FCM tap (from background / terminated) ────────────────────────────────
  static void _handleTap(RemoteMessage message) {
    // All notifications take the driver to the home/deliveries screen
    appRouter.go('/home');
  }
}
