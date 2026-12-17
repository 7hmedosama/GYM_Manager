import 'package:flutter/foundation.dart';
import '../../auth/models/user_model.dart';
import '../../../services/staff_service.dart';
import '../../auth/providers/auth_provider.dart';
import 'dart:async';

class StaffProvider extends ChangeNotifier {
  final StaffService _service = StaffService();

  List<UserModel> _staffList = [];
  bool _isLoading = false;
  String? _error;
  StreamSubscription? _subscription;
  String _gymId = '';
  String _userId = '';

  List<UserModel> get staffList => _staffList;
  bool get isLoading => _isLoading;
  String? get error => _error;

  void updateAuth(AuthProvider auth) {
    final changed = auth.gymId != _gymId;
    _gymId = auth.gymId;
    _userId = auth.userId;
    if (changed && _gymId.isNotEmpty && auth.isOwner) {
      _subscribe();
    }
  }

  void _subscribe() {
    _subscription?.cancel();
    _isLoading = true;
    notifyListeners();
    _subscription = _service
        .getStaffStream(_gymId)
        .listen(
          (list) {
            _staffList = list;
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

  Future<void> createReceptionist({
    required String email,
    required String password,
    required String name,
  }) async {
    await _service.createReceptionist(
      email: email,
      password: password,
      name: name,
      gymId: _gymId,
      createdBy: _userId,
    );
  }

  Future<void> setStaffActiveStatus(String userId, bool isActive) async {
    await _service.setStaffActiveStatus(userId, isActive);
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}
