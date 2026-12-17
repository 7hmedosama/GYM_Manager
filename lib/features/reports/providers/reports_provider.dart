import 'package:flutter/foundation.dart';
import '../../auth/providers/auth_provider.dart';
import '../../../services/reports_service.dart';
import '../../../services/payments_service.dart';
import '../../../services/expenses_service.dart';
import '../../../core/utils/date_utils.dart';
import '../../payments/models/payment_model.dart';
import '../../expenses/models/expense_model.dart';

enum ReportFilterPeriod { today, thisMonth, thisYear, custom }

class ReportsProvider extends ChangeNotifier {
  final ReportsService _reportsService = ReportsService();
  final PaymentsService _paymentsService = PaymentsService();
  final ExpensesService _expensesService = ExpensesService();

  ReportFilterPeriod _period = ReportFilterPeriod.thisMonth;
  DateTime _startDate = AppDateUtils.startOfMonth(DateTime.now());
  DateTime _endDate = AppDateUtils.endOfMonth(DateTime.now());

  double _revenue = 0.0;
  double _expenses = 0.0;
  double _netCashFlow = 0.0;
  double _unpaidBalance = 0.0;
  List<Map<String, dynamic>> _monthlyRevenue = [];
  List<PaymentModel> _periodPayments = [];
  List<ExpenseModel> _periodExpenses = [];

  bool _isLoading = false;
  String? _error;
  String _gymId = '';

  ReportFilterPeriod get period => _period;
  DateTime get startDate => _startDate;
  DateTime get endDate => _endDate;
  double get revenue => _revenue;
  double get expenses => _expenses;
  double get netCashFlow => _netCashFlow;
  double get unpaidBalance => _unpaidBalance;
  List<Map<String, dynamic>> get monthlyRevenue => _monthlyRevenue;
  List<PaymentModel> get periodPayments => _periodPayments;
  List<ExpenseModel> get periodExpenses => _periodExpenses;
  bool get isLoading => _isLoading;
  String? get error => _error;

  void updateAuth(AuthProvider auth) {
    final changed = auth.gymId != _gymId;
    _gymId = auth.gymId;
    if (changed && _gymId.isNotEmpty && auth.isOwner) {
      loadReport();
    }
  }

  void setPeriod(
    ReportFilterPeriod period, {
    DateTime? customStart,
    DateTime? customEnd,
  }) {
    _period = period;
    final now = DateTime.now();

    switch (period) {
      case ReportFilterPeriod.today:
        _startDate = AppDateUtils.startOfDay(now);
        _endDate = AppDateUtils.endOfDay(now);
        break;
      case ReportFilterPeriod.thisMonth:
        _startDate = AppDateUtils.startOfMonth(now);
        _endDate = AppDateUtils.endOfMonth(now);
        break;
      case ReportFilterPeriod.thisYear:
        _startDate = AppDateUtils.startOfYear(now);
        _endDate = AppDateUtils.endOfYear(now);
        break;
      case ReportFilterPeriod.custom:
        if (customStart != null)
          _startDate = AppDateUtils.startOfDay(customStart);
        if (customEnd != null) _endDate = AppDateUtils.endOfDay(customEnd);
        break;
    }

    loadReport();
  }

  Future<void> loadReport() async {
    if (_gymId.isEmpty) return;
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final summary = await _reportsService.getFinancialSummary(
        gymId: _gymId,
        from: _startDate,
        to: _endDate,
      );

      _revenue = summary['revenue'] ?? 0.0;
      _expenses = summary['expenses'] ?? 0.0;
      _netCashFlow = summary['netCashFlow'] ?? 0.0;
      _unpaidBalance = summary['unpaidBalance'] ?? 0.0;

      final chartData = await _reportsService.getMonthlyRevenue(
        _gymId,
        months: 6,
      );
      _monthlyRevenue = chartData;

      // Load period transactions
      final paymentsSnap = await _paymentsService
          .getPaymentsStream(_gymId)
          .first;
      _periodPayments = paymentsSnap
          .where(
            (p) =>
                p.paymentDate.isAfter(
                  _startDate.subtract(const Duration(seconds: 1)),
                ) &&
                p.paymentDate.isBefore(
                  _endDate.add(const Duration(seconds: 1)),
                ),
          )
          .toList();

      final expensesSnap = await _expensesService
          .getExpensesStream(_gymId)
          .first;
      _periodExpenses = expensesSnap
          .where(
            (e) =>
                e.date.isAfter(
                  _startDate.subtract(const Duration(seconds: 1)),
                ) &&
                e.date.isBefore(_endDate.add(const Duration(seconds: 1))),
          )
          .toList();

      _isLoading = false;
    } catch (e) {
      _error = e.toString();
      _isLoading = false;
    }
    notifyListeners();
  }
}
