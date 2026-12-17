import 'package:flutter/foundation.dart';
import '../models/subscription_model.dart';
import '../../../services/subscriptions_service.dart';
import '../../../services/local_notifications_service.dart';
import '../../auth/providers/auth_provider.dart';
import 'dart:async';

class SubscriptionsProvider extends ChangeNotifier {
  final SubscriptionsService _service = SubscriptionsService();

  List<SubscriptionModel> _subscriptions = [];
  bool _isLoading = false;
  String? _error;
  StreamSubscription? _subscription;
  String _gymId = '';
  String _userId = '';

  List<SubscriptionModel> get subscriptions => _subscriptions;
  List<SubscriptionModel> get activeSubscriptions => _subscriptions
      .where((s) => s.computedStatus == SubscriptionStatus.active)
      .toList();
  List<SubscriptionModel> get expiringSoon =>
      _subscriptions.where((s) => s.isExpiringSoon).toList();
  List<SubscriptionModel> get expired => _subscriptions
      .where((s) => s.computedStatus == SubscriptionStatus.expired)
      .toList();
  bool get isLoading => _isLoading;
  String? get error => _error;

  void updateAuth(AuthProvider auth) {
    final changed = auth.gymId != _gymId;
    _gymId = auth.gymId;
    _userId = auth.userId;
    if (changed && _gymId.isNotEmpty) {
      _subscribe();
    }
  }

  void _subscribe() {
    _subscription?.cancel();
    _isLoading = true;
    notifyListeners();
    _subscription = _service
        .getSubscriptionsStream(_gymId)
        .listen(
          (subs) {
            _subscriptions = subs;
            _isLoading = false;
            _error = null;
            notifyListeners();

            // مزامنة الإشعارات المحلية لجميع الاشتراكات النشطة لضمان الجدولة
            final active = subs
                .where((s) => s.computedStatus == SubscriptionStatus.active)
                .toList();
            LocalNotificationsService().syncSubscriptions(
              active
                  .map((s) => {
                        'id': s.id,
                        'memberName': s.memberName,
                        'endDate': s.endDate,
                      })
                  .toList(),
            );
          },
          onError: (e) {
            _error = e.toString();
            _isLoading = false;
            notifyListeners();
          },
        );
  }

  Future<String> createSubscription(SubscriptionModel subscription) async {
    return await _service.createSubscription(subscription);
  }

  Future<SubscriptionModel?> getActiveSubscription(String memberId) async {
    return await _service.getActiveSubscription(memberId);
  }

  Future<SubscriptionModel?> getLatestSubscription(String memberId) async {
    return await _service.getLatestSubscription(memberId);
  }

  DateTime calculateRenewalStartDate(SubscriptionModel? current) {
    return _service.calculateRenewalStartDate(current);
  }

  Future<void> cancelSubscription(String subscriptionId) async {
    await _service.cancelSubscription(subscriptionId, _userId);
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}
