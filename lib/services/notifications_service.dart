import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import '../features/notifications/models/notification_model.dart';
import 'firebase_service.dart';

class NotificationsService {
  final FirebaseService _fb = FirebaseService();
  final FirebaseMessaging _messaging = FirebaseMessaging.instance;

  // ─── Permission ────────────────────────────────────────────────────────────

  Future<void> requestPermission() async {
    await _messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );
  }

  // ─── FCM Token ─────────────────────────────────────────────────────────────

  Future<String?> getFCMToken() async {
    try {
      return await _messaging.getToken();
    } catch (_) {
      return null;
    }
  }

  // ─── Topic Subscription ────────────────────────────────────────────────────
  // The Cloud Function sends FCM to topic: `gym_${gymId}_staff`
  // The device MUST subscribe to that topic to receive the notification
  // even when the app is closed.

  Future<void> subscribeToGymTopic(String gymId) async {
    if (gymId.isEmpty) return;
    final topic = 'gym_${gymId}_staff';
    try {
      await _messaging.subscribeToTopic(topic);
    } catch (e) {
      // Non-fatal: device will still receive notifications via token fallback
    }
  }

  Future<void> unsubscribeFromGymTopic(String gymId) async {
    if (gymId.isEmpty) return;
    final topic = 'gym_${gymId}_staff';
    try {
      await _messaging.unsubscribeFromTopic(topic);
    } catch (_) {}
  }

  // ─── Token Refresh ─────────────────────────────────────────────────────────
  // Listen for token rotation and re-subscribe to the gym topic automatically.

  void listenToTokenRefresh(String gymId) {
    _messaging.onTokenRefresh.listen((_) {
      subscribeToGymTopic(gymId);
    });
  }

  // ─── Foreground & Tap Handlers ─────────────────────────────────────────────

  void configureMessageHandlers({
    Function(RemoteMessage)? onMessage,
    Function(RemoteMessage)? onMessageOpenedApp,
  }) {
    // App is in foreground
    FirebaseMessaging.onMessage.listen((message) {
      onMessage?.call(message);
    });

    // User tapped a notification while app was in background (not terminated)
    FirebaseMessaging.onMessageOpenedApp.listen((message) {
      onMessageOpenedApp?.call(message);
    });
  }

  // ─── Notifications Stream ──────────────────────────────────────────────────

  Stream<List<NotificationModel>> getNotificationsStream(String gymId) {
    // Sort in-memory to avoid requiring a composite index on
    // (gymId ASC + scheduledDate DESC) which may not be deployed yet.
    return _fb.notifications
        .where('gymId', isEqualTo: gymId)
        .snapshots()
        .map((snap) {
      final list = snap.docs
          .map((d) => NotificationModel.fromFirestore(d))
          .toList()
        ..sort((a, b) => b.scheduledDate.compareTo(a.scheduledDate));
      return list.take(50).toList();
    });
  }

  // ─── Read Status ───────────────────────────────────────────────────────────

  Future<void> markAsRead(String notificationId) async {
    await _fb.notifications.doc(notificationId).update({'isRead': true});
  }

  Future<void> markAllAsRead(String gymId) async {
    final snap = await _fb.notifications
        .where('gymId', isEqualTo: gymId)
        .where('isRead', isEqualTo: false)
        .get();

    final batch = _fb.firestore.batch();
    for (final doc in snap.docs) {
      batch.update(doc.reference, {'isRead': true});
    }
    await batch.commit();
  }

  // ─── Create Notification Document (client-side fallback) ───────────────────

  Future<void> createExpiryNotification({
    required String gymId,
    required String memberId,
    required String subscriptionId,
    required String memberName,
    required DateTime targetDate,
    required NotificationType type,
  }) async {
    // Deterministic notification ID to prevent duplicate notifications
    final idempotencyKey = '${subscriptionId}_${type.name}';
    final existing = await _fb.notifications.doc(idempotencyKey).get();
    if (existing.exists) return;

    final title = type == NotificationType.expiryWarning
        ? 'تنبيه: اشتراك ينتهي غداً'
        : 'تنبيه: اشتراك انتهى اليوم';
    final body = type == NotificationType.expiryWarning
        ? 'اشتراك العضو $memberName ينتهي غداً'
        : 'اشتراك العضو $memberName انتهى اليوم';

    await _fb.notifications.doc(idempotencyKey).set({
      'gymId': gymId,
      'memberId': memberId,
      'subscriptionId': subscriptionId,
      'type': type.name,
      'scheduledDate': Timestamp.fromDate(targetDate),
      'sent': false,
      'createdAt': FieldValue.serverTimestamp(),
      'memberName': memberName,
      'title': title,
      'body': body,
      'isRead': false,
    });
  }

  // ─── Unread Count ──────────────────────────────────────────────────────────

  Future<int> getUnreadCount(String gymId) async {
    final snap = await _fb.notifications
        .where('gymId', isEqualTo: gymId)
        .where('isRead', isEqualTo: false)
        .count()
        .get();
    return snap.count ?? 0;
  }
}
