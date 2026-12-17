import 'package:flutter/foundation.dart';
import '../models/expense_model.dart';
import '../../../services/expenses_service.dart';
import '../../auth/providers/auth_provider.dart';
import 'dart:async';

class ExpensesProvider extends ChangeNotifier {
  final ExpensesService _service = ExpensesService();

  List<ExpenseModel> _expenses = [];
  bool _isLoading = false;
  String? _error;
  StreamSubscription? _subscription;
  String _gymId = '';

  List<ExpenseModel> get expenses => _expenses;
  bool get isLoading => _isLoading;
  String? get error => _error;

  void updateAuth(AuthProvider auth) {
    final changed = auth.gymId != _gymId;
    _gymId = auth.gymId;
    if (changed && _gymId.isNotEmpty && auth.isOwner) {
      _subscribe();
    }
  }

  void _subscribe() {
    _subscription?.cancel();
    _isLoading = true;
    notifyListeners();
    _subscription = _service
        .getExpensesStream(_gymId)
        .listen(
          (expenses) {
            _expenses = expenses;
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

  Future<String> addExpense(ExpenseModel expense) async {
    return await _service.addExpense(expense);
  }

  Future<void> updateExpense(String id, ExpenseModel expense) async {
    await _service.updateExpense(id, expense);
  }

  Future<void> deleteExpense(String id) async {
    await _service.deleteExpense(id);
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}
