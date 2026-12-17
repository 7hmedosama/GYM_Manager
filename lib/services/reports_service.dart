import '../services/payments_service.dart';
import '../services/expenses_service.dart';

class ReportsService {
  final PaymentsService _paymentsService = PaymentsService();
  final ExpensesService _expensesService = ExpensesService();

  Future<Map<String, double>> getFinancialSummary({
    required String gymId,
    required DateTime from,
    required DateTime to,
  }) async {
    await _paymentsService.syncPendingRegistrationPayments(gymId);
    final revenue = await _paymentsService.getTotalCollectedRevenue(
      gymId,
      from,
      to,
    );
    final expenses = await _expensesService.getTotalExpenses(gymId, from, to);
    final unpaidBalance = await _paymentsService.getUnpaidBalance(gymId);

    return {
      'revenue': revenue,
      'expenses': expenses,
      'netCashFlow': revenue - expenses,
      'unpaidBalance': unpaidBalance,
    };
  }

  Future<List<Map<String, dynamic>>> getMonthlyRevenue(
    String gymId, {
    int months = 12,
  }) async {
    return await _paymentsService.getMonthlyRevenue(gymId, months);
  }
}
