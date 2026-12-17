import 'package:flutter/foundation.dart';
import '../models/payment_model.dart';
import '../../../services/payments_service.dart';
import '../../auth/providers/auth_provider.dart';
import 'dart:async';

class PaymentsProvider extends ChangeNotifier {
  final PaymentsService _service = PaymentsService();

  List<PaymentModel> _payments = [];
  bool _isLoading = false;
  String? _error;
  StreamSubscription? _subscription;
  String _gymId = '';
  String _userId = '';

  List<PaymentModel> get payments => _payments;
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
        .getPaymentsStream(_gymId)
        .listen(
          (payments) {
            _payments = payments;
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

  Future<String> addPayment(PaymentModel payment) async {
    return await _service.addPayment(payment);
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}
