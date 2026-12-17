import 'package:cloud_firestore/cloud_firestore.dart';
import '../features/subscriptions/models/subscription_model.dart';
import 'firebase_service.dart';
import 'local_notifications_service.dart';

class SubscriptionsService {
  final FirebaseService _fb = FirebaseService();

  Stream<List<SubscriptionModel>> getSubscriptionsStream(String gymId) {
    return _fb.subscriptions
        .where('gymId', isEqualTo: gymId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map(
          (snap) =>
              snap.docs.map((d) => SubscriptionModel.fromFirestore(d)).toList(),
        );
  }

  Stream<List<SubscriptionModel>> getMemberSubscriptionsStream(
    String memberId,
  ) {
    // Sort in-memory to avoid requiring a composite index on (memberId + startDate)
    return _fb.subscriptions
        .where('memberId', isEqualTo: memberId)
        .snapshots()
        .map((snap) {
      final subs = snap.docs
          .map((d) => SubscriptionModel.fromFirestore(d))
          .toList()
        ..sort((a, b) => b.startDate.compareTo(a.startDate));
      return subs;
    });
  }

  Future<SubscriptionModel?> getActiveSubscription(String memberId) async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    // Fetch all member subscriptions and filter in-memory
    // to avoid requiring a composite index on (memberId + status + endDate).
    final snap = await _fb.subscriptions
        .where('memberId', isEqualTo: memberId)
        .get();
    if (snap.docs.isEmpty) return null;
    final active = snap.docs
        .map((d) => SubscriptionModel.fromFirestore(d))
        .where((s) =>
            s.status == SubscriptionStatus.active &&
            !s.endDate.isBefore(today))
        .toList()
      ..sort((a, b) => a.endDate.compareTo(b.endDate));
    if (active.isEmpty) return null;
    return active.first;
  }

  Future<SubscriptionModel?> getLatestSubscription(String memberId) async {
    // Fetch all subscriptions for this member and sort in-memory
    // to avoid requiring a composite index on (memberId + startDate).
    final snap = await _fb.subscriptions
        .where('memberId', isEqualTo: memberId)
        .get();
    if (snap.docs.isEmpty) return null;
    final subs = snap.docs
        .map((d) => SubscriptionModel.fromFirestore(d))
        .toList()
      ..sort((a, b) => b.startDate.compareTo(a.startDate));
    return subs.first;
  }

  Future<String> createSubscription(SubscriptionModel subscription) async {
    // Prevent duplicate renewals caused by repeated taps or retries
    final existing = await _fb.subscriptions
        .where('memberId', isEqualTo: subscription.memberId)
        .where(
          'startDate',
          isEqualTo: Timestamp.fromDate(subscription.startDate),
        )
        .where('gymId', isEqualTo: subscription.gymId)
        .limit(1)
        .get();

    if (existing.docs.isNotEmpty) {
      return existing.docs.first.id;
    }

    final batch = _fb.firestore.batch();
    final subRef = _fb.subscriptions.doc();
    batch.set(subRef, subscription.toFirestore());
    await batch.commit();
    return subRef.id;
  }

  Future<void> updateSubscriptionPaidAmount(
    String subscriptionId,
    double additionalAmount,
    String updatedBy,
  ) async {
    await _fb.firestore.runTransaction((transaction) async {
      final subRef = _fb.subscriptions.doc(subscriptionId);
      final snap = await transaction.get(subRef);
      if (!snap.exists) throw Exception('Subscription not found');
      final current = SubscriptionModel.fromFirestore(snap);
      final newPaid = current.paidAmount + additionalAmount;
      transaction.update(subRef, {
        'paidAmount': newPaid,
        'updatedAt': FieldValue.serverTimestamp(),
        'updatedBy': updatedBy,
      });
    });
  }

  Future<void> cancelSubscription(
    String subscriptionId,
    String updatedBy,
  ) async {
    await _fb.subscriptions.doc(subscriptionId).update({
      'status': 'cancelled',
      'updatedAt': FieldValue.serverTimestamp(),
      'updatedBy': updatedBy,
    });
    try {
      await LocalNotificationsService().cancelSubscriptionNotification(
        subscriptionId,
      );
    } catch (_) {}
  }

  Future<int> getActiveSubscriptionsCount(String gymId) async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final snap = await _fb.subscriptions
        .where('gymId', isEqualTo: gymId)
        .where('endDate', isGreaterThanOrEqualTo: Timestamp.fromDate(today))
        .where('status', isEqualTo: 'active')
        .count()
        .get();
    return snap.count ?? 0;
  }

  Future<int> getExpiringSoonCount(String gymId) async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final in7Days = today.add(const Duration(days: 7));
    final snap = await _fb.subscriptions
        .where('gymId', isEqualTo: gymId)
        .where('status', isEqualTo: 'active')
        .where('endDate', isGreaterThanOrEqualTo: Timestamp.fromDate(today))
        .where('endDate', isLessThanOrEqualTo: Timestamp.fromDate(in7Days))
        .count()
        .get();
    return snap.count ?? 0;
  }

  Future<int> getExpiredSubscriptionsCount(String gymId) async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final snap = await _fb.subscriptions
        .where('gymId', isEqualTo: gymId)
        .where('endDate', isLessThan: Timestamp.fromDate(today))
        .where('status', isEqualTo: 'active')
        .count()
        .get();
    return snap.count ?? 0;
  }

  /// Calculate renewal start date according to business rules:
  /// - If current subscription is still active, new starts the day after its end date.
  /// - If expired or no prior subscription, starts today.
  DateTime calculateRenewalStartDate(SubscriptionModel? currentSubscription) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    if (currentSubscription == null) return today;

    final currentEnd = DateTime(
      currentSubscription.endDate.year,
      currentSubscription.endDate.month,
      currentSubscription.endDate.day,
    );

    if (!currentEnd.isBefore(today)) {
      return currentEnd.add(const Duration(days: 1));
    }

    return today;
  }
}
