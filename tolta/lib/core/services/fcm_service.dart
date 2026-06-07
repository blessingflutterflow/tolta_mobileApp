import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import '../../core/router/app_router.dart';

// ─── Background handler (must be top-level, NOT a class method) ───────────────
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  // Firebase is already initialized in the background isolate.
  // We can't navigate or show UI here — just log.
  debugPrint('[FCM] Background message: ${message.notification?.title}');
}

// ─── FcmService ───────────────────────────────────────────────────────────────

class FcmService {
  FcmService._();

  static final _messaging   = FirebaseMessaging.instance;
  static final _localNotifs = FlutterLocalNotificationsPlugin();
  static bool _handlersRegistered = false;

  // ── Android notification channel ─────────────────────────────────────────
  static const _channelId   = 'tolta_orders';
  static const _channelName = 'Order Updates';
  static const _channelDesc = 'Notifications for order status updates';

  // ── setup() ──────────────────────────────────────────────────────────────
  // Call ONCE at app startup, before auth. Initialises the local-notification
  // plugin and creates the Android channel used for foreground notifications.
  static Future<void> setup() async {
    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
    const iosInit = DarwinInitializationSettings(
      requestAlertPermission: false, // firebase_messaging handles this
      requestBadgePermission: false,
      requestSoundPermission: false,
    );

    await _localNotifs.initialize(
      const InitializationSettings(android: androidInit, iOS: iosInit),
      onDidReceiveNotificationResponse: _onLocalTap,
    );

    // Create Android notification channel (no-op on < API 26)
    await _localNotifs
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(const AndroidNotificationChannel(
          _channelId,
          _channelName,
          description: _channelDesc,
          importance: Importance.high,
          playSound: true,
        ));
  }

  // ── init() ───────────────────────────────────────────────────────────────
  // Call after a user signs in. Saves the FCM token, registers handlers,
  // and prompts for notification permission (which user can grant later).
  static Future<void> init() async {
    // Save the FCM token FIRST — it's valid regardless of permission state.
    try {
      final token = await _messaging.getToken();
      if (token != null) await _saveToken(token);
      _messaging.onTokenRefresh.listen(_saveToken);
    } catch (e) {
      debugPrint('[FCM] getToken failed: $e');
    }

    // Register message handlers before requesting permission
    if (!_handlersRegistered) {
      _handlersRegistered = true;
      FirebaseMessaging.onMessage.listen(_onForegroundMessage);
      FirebaseMessaging.onMessageOpenedApp.listen(_handleTap);
    }

    // Android 13+ POST_NOTIFICATIONS permission
    await _localNotifs
        .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
        ?.requestNotificationsPermission();

    // iOS / general FCM permission flow
    await _messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );

    // Tapped from terminated — app was closed, user taps notification
    final initial = await _messaging.getInitialMessage();
    if (initial != null) _handleTap(initial);
  }

  // ── Token saving ─────────────────────────────────────────────────────────
  // Always writes to users/ (needed for consumer status updates).
  // If the user is a vendor, also writes to vendors/ so Cloud Functions
  // calling sendFCMToVendor(vendorId) can find the token.
  static Future<void> _saveToken(String token) async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;

    final firestore = FirebaseFirestore.instance;

    // Always save to users/
    await firestore
        .collection('users')
        .doc(uid)
        .set({'fcmToken': token}, SetOptions(merge: true));

    // If vendor, also save to vendors/
    try {
      final userDoc = await firestore.collection('users').doc(uid).get();
      final role = userDoc.data()?['role'] as String? ?? 'consumer';
      if (role == 'vendor') {
        await firestore
            .collection('vendors')
            .doc(uid)
            .set({'fcmToken': token}, SetOptions(merge: true));
      }
    } catch (e) {
      debugPrint('[FCM] Could not determine role for token save: $e');
    }
  }

  // ── Foreground message handler ────────────────────────────────────────────
  static Future<void> _onForegroundMessage(RemoteMessage message) async {
    final n = message.notification;
    if (n == null) return;

    await _localNotifs.show(
      message.hashCode,
      n.title,
      n.body,
      NotificationDetails(
        android: AndroidNotificationDetails(
          _channelId,
          _channelName,
          channelDescription: _channelDesc,
          importance: Importance.high,
          priority: Priority.high,
          icon: '@mipmap/ic_launcher',
        ),
        iOS: const DarwinNotificationDetails(
          presentAlert: true,
          presentBadge: true,
          presentSound: true,
        ),
      ),
      // Payload carries orderId so _onLocalTap can navigate
      payload: message.data['orderId'] as String?,
    );
  }

  // ── Local notification tap (foreground notification was tapped) ───────────
  static void _onLocalTap(NotificationResponse response) {
    final orderId = response.payload;
    if (orderId != null && orderId.isNotEmpty) {
      _goToOrder(orderId);
    }
  }

  // ── FCM notification tap (from background / terminated) ──────────────────
  static void _handleTap(RemoteMessage message) {
    final type    = message.data['type']    as String?;
    final orderId = message.data['orderId'] as String?;

    switch (type) {
      case 'new_order':
      case 'driver_accepted':
        // Vendor tapped — go to orders list
        appRouter.go('/vendor/orders');
        break;
      case 'vendor_approved':
        appRouter.go('/vendor/dashboard');
        break;
      case 'order_update':
      case 'order_confirmed':
      default:
        if (orderId != null && orderId.isNotEmpty) {
          _goToOrder(orderId);
        }
        break;
    }
  }

  static void _goToOrder(String orderId) {
    appRouter.push('/order/$orderId', extra: orderId);
  }
}
