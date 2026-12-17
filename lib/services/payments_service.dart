import 'package:cloud_firestore/cloud_firestore.dart';
import '../features/payments/models/payment_model.dart';
import 'firebase_service.dart';

class PaymentsService {
  final FirebaseService _fb = FirebaseService();

  Stream<List<PaymentModel>> getPaymentsStream(String gymId) {
    return _fb.payments
        .where('gymId', isEqualTo: gymId)
        .orderBy('paymentDate', descending: true)
        .snapshots()
        .map(
          (snap) =>
              snap.docs.map((d) => PaymentModel.fromFirestore(d)).toList(),
        );
  }

  Stream<List<PaymentModel>> getMemberPaymentsStream(String memberId) {
    // Sort in-memory to avoid requiring a composite index on (memberId + paymentDate)
    return _fb.payments
        .where('memberId', isEqualTo: memberId)
        .snapshots()
        .map((snap) {
      final payments = snap.docs
          .map((d) => PaymentModel.fromFirestore(d))
          .toList()
        ..sort((a, b) => b.paymentDate.compareTo(a.paymentDate));
      return payments;
    });
  }

  Future<String> addPayment(PaymentModel payment) async {
    return await _fb.firestore.runTransaction<String>((transaction) async {
      // 1. ALL READS FIRST (Firestore requires all reads to be executed before all writes)
      DocumentSnapshot? subSnap;
      DocumentReference? subRef;
      if (payment.subscriptionId.isNotEmpty) {
        subRef = _fb.subscriptions.doc(payment.subscriptionId);
        subSnap = await transaction.get(subRef);
      }

      // 2. ALL WRITES AFTER READS
      final paymentRef = _fb.payments.doc();
      transaction.set(paymentRef, payment.toFirestore());

      // Update subscription paid amount atomically
      if (subRef != null && subSnap != null && subSnap.exists) {
        final data = subSnap.data() as Map<String, dynamic>? ?? {};
        final currentPaid =
            ((data['paidAmount'] ?? data['paid'] ?? 0.0) as num).toDouble();
        final price = ((data['price'] ?? 0.0) as num).toDouble();
        final newPaid = currentPaid >= price
            ? price
            : (currentPaid + payment.amount).clamp(0.0, price);
        final remaining = (price - newPaid) > 0 ? (price - newPaid) : 0.0;
        transaction.update(subRef, {
          'paidAmount': newPaid,
          'paid': newPaid,
          'remaining': remaining,
          'remainingBalance': remaining,
          'updatedAt': FieldValue.serverTimestamp(),
          'updatedBy': payment.createdBy,
        });
      }

      return paymentRef.id;
    });
  }

  Future<double> getTotalCollectedRevenue(
    String gymId,
    DateTime from,
    DateTime to,
  ) async {
    final snap = await _fb.payments
        .where('gymId', isEqualTo: gymId)
        .where('paymentDate', isGreaterThanOrEqualTo: Timestamp.fromDate(from))
        .where('paymentDate', isLessThanOrEqualTo: Timestamp.fromDate(to))
        .get();

    return snap.docs.fold<double>(0.0, (double total, doc) {
      final data = doc.data() as Map<String, dynamic>;
      final amount = (data['amount'] ?? 0.0) as num;
      return total + amount.toDouble();
    });
  }

  Future<List<Map<String, dynamic>>> getMonthlyRevenue(
    String gymId,
    int months,
  ) async {
    final now = DateTime.now();
    final results = <Map<String, dynamic>>[];

    for (var i = months - 1; i >= 0; i--) {
      final month = DateTime(now.year, now.month - i, 1);
      final nextMonth = DateTime(now.year, now.month - i + 1, 1);
      final total = await getTotalCollectedRevenue(
        gymId,
        month,
        nextMonth.subtract(const Duration(seconds: 1)),
      );
      results.add({'month': month, 'amount': total});
    }

    return results;
  }

  Future<double> getUnpaidBalance(String gymId) async {
    await syncPendingRegistrationPayments(gymId);

    final snap = await _fb.subscriptions.where('gymId', isEqualTo: gymId).get();

    return snap.docs.fold<double>(0.0, (double total, doc) {
      final data = doc.data() as Map<String, dynamic>;
      final status = data['status'] as String? ?? '';
      if (status == 'cancelled') return total;
      final price = ((data['price'] ?? 0.0) as num).toDouble();
      final paid =
          ((data['paidAmount'] ?? data['paid'] ?? 0.0) as num).toDouble();
      final diff = price - paid;
      return total + (diff > 0 ? diff : 0.0);
    });
  }

  /// Self-heals any subscription records from member registrations where payment
  /// recording previously failed or was interrupted, ensuring accurate revenue
  /// and clearing unwarranted unpaid balances without creating duplicate payments.
  Future<void> syncPendingRegistrationPayments(String gymId) async {
    try {
      final subsSnap =
          await _fb.subscriptions.where('gymId', isEqualTo: gymId).get();
      if (subsSnap.docs.isEmpty) return;

      final paymentsSnap =
          await _fb.payments.where('gymId', isEqualTo: gymId).get();

      // Collect all subscription IDs that already have payments recorded
      final existingSubPaymentIds = <String>{};
      final paidBySub = <String, double>{};
      for (final doc in paymentsSnap.docs) {
        final data = doc.data() as Map<String, dynamic>;
        final subId = data['subscriptionId'] as String? ?? '';
        final amount = ((data['amount'] ?? 0.0) as num).toDouble();
        if (subId.isNotEmpty) {
          existingSubPaymentIds.add(subId);
          paidBySub[subId] = (paidBySub[subId] ?? 0.0) + amount;
        }
      }

      for (final subDoc in subsSnap.docs) {
        final subData = subDoc.data() as Map<String, dynamic>;
        final subId = subDoc.id;
        final price = ((subData['price'] ?? 0.0) as num).toDouble();
        final paidAmount =
            ((subData['paidAmount'] ?? subData['paid'] ?? 0.0) as num).toDouble();
        final memberId = subData['memberId'] as String? ?? '';

        if (price > 0 && !existingSubPaymentIds.contains(subId) && memberId.isNotEmpty) {
          final memberDoc = await _fb.members.doc(memberId).get();
          if (memberDoc.exists) {
            final memberData = memberDoc.data() as Map<String, dynamic>;
            final memberTotalPaid =
                ((memberData['totalPaid'] ?? 0.0) as num).toDouble();
            final activeSubId =
                memberData['activeSubscriptionId'] as String? ?? '';

            // If the member was registered with totalPaid >= price or this is active subscription
            if (memberTotalPaid >= price || activeSubId == subId) {
              final now = DateTime.now();
              final subCreatedAt =
                  (subData['createdAt'] as Timestamp?)?.toDate() ?? now;
              final paymentRef = _fb.payments.doc();

              final batch = _fb.firestore.batch();
              batch.set(paymentRef, {
                'gymId': gymId,
                'memberId': memberId,
                'memberName': subData['memberName'] ?? memberData['name'] ?? '',
                'subscriptionId': subId,
                'amount': price,
                'paymentDate': Timestamp.fromDate(subCreatedAt),
                'method': 'cash',
                'createdAt': Timestamp.fromDate(now),
                'createdBy':
                    subData['createdBy'] ?? memberData['createdBy'] ?? '',
              });

              batch.update(subDoc.reference, {
                'paidAmount': price,
                'paid': price,
                'remaining': 0.0,
                'remainingBalance': 0.0,
                'updatedAt': FieldValue.serverTimestamp(),
              });

              batch.update(memberDoc.reference, {
                'totalPaid': price,
                'totalDebt': 0.0,
                'updatedAt': FieldValue.serverTimestamp(),
              });

              await batch.commit();
              existingSubPaymentIds.add(subId);
            }
          }
        } else if (existingSubPaymentIds.contains(subId)) {
          final paymentsTotal = paidBySub[subId] ?? 0.0;
          if (paidAmount < paymentsTotal || (paymentsTotal >= price && paidAmount < price)) {
            final effectivePaid = paymentsTotal >= price ? price : paymentsTotal;
            final remaining =
                (price - effectivePaid) > 0 ? (price - effectivePaid) : 0.0;
            await subDoc.reference.update({
              'paidAmount': effectivePaid,
              'paid': effectivePaid,
              'remaining': remaining,
              'remainingBalance': remaining,
              'updatedAt': FieldValue.serverTimestamp(),
            });
          }

          // Back-fill memberName in payment records that have empty memberName
          final memberNameInSub = subData['memberName'] as String? ?? '';
          if (memberNameInSub.isNotEmpty) {
            for (final payDoc in paymentsSnap.docs) {
              final payData = payDoc.data() as Map<String, dynamic>;
              final paySubId = payData['subscriptionId'] as String? ?? '';
              final payMemberName = payData['memberName'] as String? ?? '';
              if (paySubId == subId && payMemberName.isEmpty) {
                await payDoc.reference.update({'memberName': memberNameInSub});
              }
            }
          }
        }
      }
    } catch (_) {
      // Non-blocking sync error tolerance
    }
  }
}
