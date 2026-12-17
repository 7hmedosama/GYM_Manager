import 'package:cloud_firestore/cloud_firestore.dart';
import '../features/expenses/models/expense_model.dart';
import 'firebase_service.dart';

class ExpensesService {
  final FirebaseService _fb = FirebaseService();

  Stream<List<ExpenseModel>> getExpensesStream(String gymId) {
    return _fb.expenses
        .where('gymId', isEqualTo: gymId)
        .orderBy('date', descending: true)
        .snapshots()
        .map(
          (snap) =>
              snap.docs.map((d) => ExpenseModel.fromFirestore(d)).toList(),
        );
  }

  Future<String> addExpense(ExpenseModel expense) async {
    final doc = await _fb.expenses.add(expense.toFirestore());
    return doc.id;
  }

  Future<void> updateExpense(String expenseId, ExpenseModel expense) async {
    await _fb.expenses.doc(expenseId).update({
      ...expense.toFirestore(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> deleteExpense(String expenseId) async {
    await _fb.expenses.doc(expenseId).delete();
  }

  Future<double> getTotalExpenses(
    String gymId,
    DateTime from,
    DateTime to,
  ) async {
    final snap = await _fb.expenses
        .where('gymId', isEqualTo: gymId)
        .where('date', isGreaterThanOrEqualTo: Timestamp.fromDate(from))
        .where('date', isLessThanOrEqualTo: Timestamp.fromDate(to))
        .get();

    return snap.docs.fold<double>(0.0, (double total, doc) {
      final data = doc.data() as Map<String, dynamic>;
      final amount = (data['amount'] ?? 0.0) as num;
      return total + amount.toDouble();
    });
  }
}
