import 'package:flutter_test/flutter_test.dart';
import 'package:gym/core/utils/date_utils.dart';
import 'package:gym/features/subscriptions/models/subscription_model.dart';

void main() {
  group('Subscription Date and Renewal Calculations', () {
    test('calculateEndDate correctly adds durationDays - 1', () {
      final start = DateTime(2026, 1, 1);
      final end = AppDateUtils.calculateEndDate(start, 30);
      // Jan 1 + 29 days = Jan 30
      expect(end.year, 2026);
      expect(end.month, 1);
      expect(end.day, 30);
    });

    test('1-day duration starts and ends on same day', () {
      final start = DateTime(2026, 5, 10);
      final end = AppDateUtils.calculateEndDate(start, 1);
      expect(end, DateTime(2026, 5, 10));
    });

    test('Subscription remaining balance and isFullyPaid', () {
      final sub = SubscriptionModel(
        id: 'sub_1',
        gymId: 'gym_1',
        memberId: 'mem_1',
        startDate: DateTime(2026, 1, 1),
        endDate: DateTime(2026, 1, 31),
        durationDays: 31,
        price: 500.0,
        paidAmount: 200.0,
        status: SubscriptionStatus.active,
        createdAt: DateTime(2026, 1, 1),
        createdBy: 'user_1',
      );

      expect(sub.remainingBalance, 300.0);
      expect(sub.isFullyPaid, false);

      final paidSub = sub.copyWith(paidAmount: 500.0);
      expect(paidSub.remainingBalance, 0.0);
      expect(paidSub.isFullyPaid, true);
    });

    test(
      'Renewal start date logic: active subscription starts day after end date',
      () {
        final today = DateTime.now();
        final activeSub = SubscriptionModel(
          id: 'sub_active',
          gymId: 'gym_1',
          memberId: 'mem_1',
          startDate: today.subtract(const Duration(days: 10)),
          endDate: today.add(const Duration(days: 10)),
          durationDays: 20,
          price: 400.0,
          paidAmount: 400.0,
          status: SubscriptionStatus.active,
          createdAt: today.subtract(const Duration(days: 10)),
          createdBy: 'user_1',
        );

        final expectedStart = DateTime(
          activeSub.endDate.year,
          activeSub.endDate.month,
          activeSub.endDate.day,
        ).add(const Duration(days: 1));

        // Business rule: if active, next subscription starts day after current ends
        final currentEnd = DateTime(
          activeSub.endDate.year,
          activeSub.endDate.month,
          activeSub.endDate.day,
        );
        final isStillActive = !currentEnd.isBefore(
          DateTime(today.year, today.month, today.day),
        );
        final renewalStart = isStillActive
            ? currentEnd.add(const Duration(days: 1))
            : DateTime(today.year, today.month, today.day);

        expect(renewalStart, expectedStart);
      },
    );

    test('Renewal start date logic: expired subscription starts today', () {
      final today = DateTime.now();
      final todayDate = DateTime(today.year, today.month, today.day);
      final expiredSub = SubscriptionModel(
        id: 'sub_expired',
        gymId: 'gym_1',
        memberId: 'mem_1',
        startDate: today.subtract(const Duration(days: 40)),
        endDate: today.subtract(const Duration(days: 10)),
        durationDays: 30,
        price: 350.0,
        paidAmount: 350.0,
        status: SubscriptionStatus.expired,
        createdAt: today.subtract(const Duration(days: 40)),
        createdBy: 'user_1',
      );

      final currentEnd = DateTime(
        expiredSub.endDate.year,
        expiredSub.endDate.month,
        expiredSub.endDate.day,
      );
      final isStillActive = !currentEnd.isBefore(todayDate);
      final renewalStart = isStillActive
          ? currentEnd.add(const Duration(days: 1))
          : todayDate;

      expect(renewalStart, todayDate);
    });
  });
}
