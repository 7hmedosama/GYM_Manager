import 'package:flutter/foundation.dart';
import '../models/notification_model.dart';
import '../../../services/notifications_service.dart';
import '../../auth/providers/auth_provider.dart';
import 'dart:async';

class NotificationsProvider extends ChangeNotifier {
  final NotificationsService _service = NotificationsService();

  List<NotificationModel> _notifications = [];
  bool _isLoading = false;
  String? _error;
  StreamSubscription? _subscription;
  String _gymId = '';

  List<NotificationModel> get notifications => _notifications;
  int get unreadCount => _notifications.where((n) => !n.isRead).length;
  bool get isLoading => _isLoading;
  String? get error => _error;

  void updateAuth(AuthProvider auth) {
    final changed = auth.gymId != _gymId;
    _gymId = auth.gymId;
    if (changed && _gymId.isNotEmpty) {
      _initFCM();
      _subscribe();
    }
  }

  void _initFCM() async {
    // 1. Request notification permission from OS
    await _service.requestPermission();

    // 2. Subscribe to FCM topic so device receives push even when app is closed
    await _service.subscribeToGymTopic(_gymId);

    // 3. Listen for token rotation and re-subscribe automatically
    _service.listenToTokenRefresh(_gymId);

    // 4. Handle foreground messages (refresh unread count badge)
    _service.configureMessageHandlers(
      onMessage: (_) => notifyListeners(),
      onMessageOpenedApp: (_) => notifyListeners(),
    );
  }

  void _subscribe() {
    _subscription?.cancel();
    _isLoading = true;
    notifyListeners();
    _subscription = _service
        .getNotificationsStream(_gymId)
        .listen(
          (list) {
            _notifications = list;
            _isLoading = false;
            _error = null;
            notifyListeners();
          },
          onError: (e) {
            _error = e.toString();
            _isLoading = false;
            notifyListeners();
          },
        );
  }

  Future<void> markAsRead(String id) async {
    await _service.markAsRead(id);
  }

  Future<void> markAllAsRead() async {
    await _service.markAllAsRead(_gymId);
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}
