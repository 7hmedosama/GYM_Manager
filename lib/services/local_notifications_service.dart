import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:intl/intl.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

class LocalNotificationsService {
  static final LocalNotificationsService _instance =
      LocalNotificationsService._internal();
  factory LocalNotificationsService() => _instance;
  LocalNotificationsService._internal();

  final FlutterLocalNotificationsPlugin _notificationsPlugin =
      FlutterLocalNotificationsPlugin();

  static const String _channelId = 'gym_subscription_expiry';
  static const String _channelName = 'تنبيهات انتهاء الاشتراكات';
  static const String _channelDescription =
      'إشعارات تنبيهية قبل انتهاء اشتراك الأعضاء بيوم واحد';

  bool _isInitialized = false;

  /// تهيئة الخدمة وتجهيز المناطق الزمنية وقناة الإشعارات
  Future<void> initialize() async {
    if (_isInitialized) return;

    // 1. تهيئة التوقيت وقاعدة بيانات المناطق الزمنية
    try {
      tz.initializeTimeZones();
      // محاولة تعيين توقيت القاهرة كافتراضي
      try {
        tz.setLocalLocation(tz.getLocation('Africa/Cairo'));
      } catch (_) {
        // في حال عدم توفر الموقع، استخدام التوقيت المحلي للجهاز
      }
    } catch (e) {
      debugPrint('Error initializing timezones: $e');
    }

    // 2. إعدادات الأندرويد
    const AndroidInitializationSettings androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');

    const InitializationSettings initSettings = InitializationSettings(
      android: androidSettings,
    );

    await _notificationsPlugin.initialize(
      initSettings,
      onDidReceiveNotificationResponse: (NotificationResponse response) {
        debugPrint('Local notification clicked: ${response.payload}');
      },
    );

    // 3. إنشاء قناة الإشعارات بنظام الأندرويد
    const AndroidNotificationChannel channel = AndroidNotificationChannel(
      _channelId,
      _channelName,
      description: _channelDescription,
      importance: Importance.max,
      playSound: true,
      enableVibration: true,
    );

    final androidImplementation = _notificationsPlugin
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();

    if (androidImplementation != null) {
      await androidImplementation.createNotificationChannel(channel);
      // طلب الصلاحيات على Android 13+
      await androidImplementation.requestNotificationsPermission();
      await androidImplementation.requestExactAlarmsPermission();
    }

    _isInitialized = true;
  }

  /// تحويل معرف الاشتراك إلى معرف رقمي صالح لـ Android Notification ID
  int _getNotificationId(String subscriptionId) {
    return subscriptionId.hashCode.abs() % 2147483647;
  }

  /// جدولة إشعار قبل انتهاء الاشتراك بيوم واحد في الساعة 09:00 صباحاً
  Future<void> scheduleSubscriptionExpiry({
    required String subscriptionId,
    required String memberName,
    required DateTime endDate,
  }) async {
    await initialize();

    final int notifId = _getNotificationId(subscriptionId);

    // تاريخ الإشعار: قبل تاريخ الانتهاء بيوم واحد
    final DateTime targetDay = endDate.subtract(const Duration(days: 1));
    // الساعة 09:00 صباحاً
    final DateTime scheduledDateTime = DateTime(
      targetDay.year,
      targetDay.month,
      targetDay.day,
      9,
      0,
    );

    // إذا كان الموعد قد مضى بالفعل، لا نجدوله
    if (scheduledDateTime.isBefore(DateTime.now())) {
      debugPrint(
        'Subscription expiry notification time already passed for $subscriptionId',
      );
      return;
    }

    final formattedEndDate = DateFormat('yyyy-MM-dd').format(endDate);
    final String title = 'تنبيه: انتهاء اشتراك';
    final String body =
        'تنبيه: اشتراك العضو $memberName سينتهي غداً بتاريخ $formattedEndDate.';

    // تحويل التاريخ إلى TZDateTime
    final tz.Location cairoLocation = tz.getLocation('Africa/Cairo');
    final tz.TZDateTime tzScheduledDate = tz.TZDateTime(
      cairoLocation,
      scheduledDateTime.year,
      scheduledDateTime.month,
      scheduledDateTime.day,
      scheduledDateTime.hour,
      scheduledDateTime.minute,
    );

    const AndroidNotificationDetails androidDetails =
        AndroidNotificationDetails(
      _channelId,
      _channelName,
      channelDescription: _channelDescription,
      importance: Importance.max,
      priority: Priority.high,
      playSound: true,
      enableVibration: true,
      icon: '@mipmap/ic_launcher',
    );

    const NotificationDetails notificationDetails = NotificationDetails(
      android: androidDetails,
    );

    try {
      await _notificationsPlugin.zonedSchedule(
        notifId,
        title,
        body,
        tzScheduledDate,
        notificationDetails,
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
        payload: subscriptionId,
      );

      debugPrint(
        'Scheduled local notification ($notifId) for $memberName on $scheduledDateTime',
      );
    } catch (e) {
      debugPrint('Failed to schedule local notification: $e');
    }
  }

  /// إلغاء إشعار اشتراك معين (عند التجديد أو الإلغاء)
  Future<void> cancelSubscriptionNotification(String subscriptionId) async {
    final int notifId = _getNotificationId(subscriptionId);
    try {
      await _notificationsPlugin.cancel(notifId);
      debugPrint('Cancelled local notification ($notifId) for $subscriptionId');
    } catch (e) {
      debugPrint('Failed to cancel local notification: $e');
    }
  }

  /// مزامنة وجدولة الإشعارات لجميع الاشتراكات النشطة (تفيد عند فتح التطبيق لضمان جدولة كل الاشتراكات السارية)
  Future<void> syncSubscriptions(
    List<Map<String, dynamic>> activeSubs,
  ) async {
    for (final item in activeSubs) {
      final String subId = item['id'] as String;
      final String name = item['memberName'] as String? ?? 'العضو';
      final DateTime endDate = item['endDate'] as DateTime;

      await scheduleSubscriptionExpiry(
        subscriptionId: subId,
        memberName: name,
        endDate: endDate,
      );
    }
  }

  /// إلغاء جميع الإشعارات المجدولة
  Future<void> cancelAll() async {
    try {
      await _notificationsPlugin.cancelAll();
    } catch (e) {
      debugPrint('Failed to cancel all notifications: $e');
    }
  }
}
