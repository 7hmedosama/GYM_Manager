import '../services/auth_service.dart';
import '../features/auth/models/user_model.dart';

class StaffService {
  final AuthService _authService = AuthService();

  Stream<List<UserModel>> getStaffStream(String gymId) {
    return _authService.getStaffStream(gymId);
  }

  Future<void> createReceptionist({
    required String email,
    required String password,
    required String name,
    required String gymId,
    required String createdBy,
  }) async {
    await _authService.createReceptionistAccount(
      email: email,
      password: password,
      name: name,
      gymId: gymId,
      createdBy: createdBy,
    );
  }

  Future<void> setStaffActiveStatus(String userId, bool isActive) async {
    await _authService.updateUserActiveStatus(userId, isActive);
  }
}
