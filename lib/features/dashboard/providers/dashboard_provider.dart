import 'package:flutter/foundation.dart';
import '../../auth/providers/auth_provider.dart';
import '../../../services/members_service.dart';
import '../../../services/subscriptions_service.dart';
import '../../../services/payments_service.dart';
import '../../../services/expenses_service.dart';
import '../../../core/utils/date_utils.dart';

class DashboardStats {
  final int totalMembers;
  final int activeMembers;
  final int expiringSoon;
  final int expiredCount;
  final int newThisMonth;
  final double? collectedRevenue;
  final double? totalExpenses;
  final double? netCashFlow;
  final double? unpaidBalance;
  final List<Map<String, dynamic>>? monthlyRevenue;

  const DashboardStats({
    required this.totalMembers,
    required this.activeMembers,
    required this.expiringSoon,
    required this.expiredCount,
    required this.newThisMonth,
    this.collectedRevenue,
    this.totalExpenses,
    this.netCashFlow,
    this.unpaidBalance,
    this.monthlyRevenue,
  });
}

class DashboardProvider extends ChangeNotifier {
  final MembersService _membersService = MembersService();
  final SubscriptionsService _subsService = SubscriptionsService();
  final PaymentsService _paymentsService = PaymentsService();
  final ExpensesService _expensesService = ExpensesService();

  DashboardStats? _stats;
  bool _isLoading = false;
  String? _error;
  String _gymId = '';
  bool _isOwner = false;

  DashboardStats? get stats => _stats;
  bool get isLoading => _isLoading;
  String? get error => _error;
  bool get isOwner => _isOwner;

  void updateAuth(AuthProvider auth) {
    final changed = auth.gymId != _gymId || auth.isOwner != _isOwner;
    _gymId = auth.gymId;
    _isOwner = auth.isOwner;
    if (changed && _gymId.isNotEmpty) {
      loadStats();
    }
  }

  Future<void> loadStats() async {
    if (_gymId.isEmpty) return;
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final now = DateTime.now();
      final startOfMonth = AppDateUtils.startOfMonth(now);
      final endOfMonth = AppDateUtils.endOfMonth(now);

      final memberResults = await Future.wait([
        _membersService.getMembersCount(_gymId),
        _membersService.getActiveMembersCount(_gymId),
        _subsService.getExpiringSoonCount(_gymId),
        _subsService.getExpiredSubscriptionsCount(_gymId),
        _membersService.getNewMembersThisMonth(_gymId),
      ]);

      double? revenue;
      double? expenses;
      double? netCashFlow;
      double? unpaidBalance;
      List<Map<String, dynamic>>? monthlyRevenue;

      if (_isOwner) {
        await _paymentsService.syncPendingRegistrationPayments(_gymId);
        final financialResults = await Future.wait([
          _paymentsService.getTotalCollectedRevenue(
            _gymId,
            startOfMonth,
            endOfMonth,
          ),
          _expensesService.getTotalExpenses(_gymId, startOfMonth, endOfMonth),
          _paymentsService.getUnpaidBalance(_gymId),
          _paymentsService.getMonthlyRevenue(_gymId, 6),
        ]);
        revenue = financialResults[0] as double;
        expenses = financialResults[1] as double;
        unpaidBalance = financialResults[2] as double;
        netCashFlow = revenue - expenses;
        monthlyRevenue = financialResults[3] as List<Map<String, dynamic>>;
      }

      _stats = DashboardStats(
        totalMembers: memberResults[0],
        activeMembers: memberResults[1],
        expiringSoon: memberResults[2],
        expiredCount: memberResults[3],
        newThisMonth: memberResults[4],
        collectedRevenue: revenue,
        totalExpenses: expenses,
        netCashFlow: netCashFlow,
        unpaidBalance: unpaidBalance,
        monthlyRevenue: monthlyRevenue,
      );
      _isLoading = false;
    } catch (e) {
      _error = e.toString();
      _isLoading = false;
    }
    notifyListeners();
  }
}
