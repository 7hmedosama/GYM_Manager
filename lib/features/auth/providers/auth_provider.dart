import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/user_model.dart';
import '../../../services/auth_service.dart';

enum AuthStatus { initial, loading, authenticated, unauthenticated, error }

class AuthProvider extends ChangeNotifier {
  final AuthService _authService = AuthService();
  StreamSubscription<User?>? _authSubscription;

  AuthStatus _status = AuthStatus.initial;
  UserModel? _currentUser;
  String? _errorMessage;

  AuthStatus get status => _status;
  UserModel? get currentUser => _currentUser;
  String? get errorMessage => _errorMessage;
  bool get isAuthenticated =>
      _status == AuthStatus.authenticated && _currentUser != null;
  bool get isOwner => _currentUser?.isOwner ?? false;
  bool get isReceptionist => _currentUser?.isReceptionist ?? false;
  String get gymId => _currentUser?.gymId ?? '';
  String get userId => _currentUser?.id ?? '';

  AuthProvider() {
    _init();
  }

  void _init() {
    // Check if there is already a cached session immediately
    final current = _authService.currentUser;
    if (current != null) {
      _status = AuthStatus.loading;
      _restoreUser(current.uid);
    }

    _authSubscription?.cancel();
    _authSubscription = _authService.authStateChanges.listen((User? user) {
      if (user != null) {
        if (_currentUser?.id != user.uid || _status != AuthStatus.authenticated) {
          _restoreUser(user.uid);
        }
      } else {
        _currentUser = null;
        _status = AuthStatus.unauthenticated;
        notifyListeners();
      }
    });
  }

  Future<void> _restoreUser(String uid) async {
    _status = AuthStatus.loading;
    notifyListeners();

    try {
      final userModel = await _authService.getUserModel(uid);
      if (userModel != null) {
        if (userModel.isActive) {
          _currentUser = userModel;
          _status = AuthStatus.authenticated;
          _errorMessage = null;
        } else {
          // Account revoked or deactivated
          await _authService.signOut();
          _currentUser = null;
          _status = AuthStatus.unauthenticated;
          _errorMessage = 'تم تعطيل هذا الحساب من قِبل الإدارة';
        }
      } else {
        // Fallback to local cache in case of temporary offline state
        final cached = await _authService.getUserModelFromCache(uid);
        if (cached != null && cached.isActive) {
          _currentUser = cached;
          _status = AuthStatus.authenticated;
          _errorMessage = null;
        } else {
          await _authService.signOut();
          _currentUser = null;
          _status = AuthStatus.unauthenticated;
          _errorMessage = 'بيانات الحساب غير موجودة';
        }
      }
    } catch (e) {
      debugPrint('Error restoring user session: $e');
      final cached = await _authService.getUserModelFromCache(uid);
      if (cached != null && cached.isActive) {
        _currentUser = cached;
        _status = AuthStatus.authenticated;
        _errorMessage = null;
      } else {
        _currentUser = null;
        _status = AuthStatus.unauthenticated;
        _errorMessage = 'تعذر استعادة جلسة الدخول. يرجى تسجيل الدخول مجدداً.';
      }
    }
    notifyListeners();
  }

  Future<bool> signIn(String email, String password) async {
    _status = AuthStatus.loading;
    _errorMessage = null;
    notifyListeners();
    try {
      final credential = await _authService.signInWithEmailPassword(
        email,
        password,
      );
      final userModel = await _authService.getUserModel(credential.user!.uid);
      if (userModel == null || !userModel.isActive) {
        await _authService.signOut();
        _status = AuthStatus.error;
        _errorMessage = 'الحساب غير مفعّل أو غير مسجل في أي صالة';
        notifyListeners();
        return false;
      }
      _currentUser = userModel;
      _status = AuthStatus.authenticated;
      _errorMessage = null;
      notifyListeners();
      return true;
    } on FirebaseAuthException catch (e) {
      _status = AuthStatus.error;
      _errorMessage = _mapFirebaseError(e.code);
      notifyListeners();
      return false;
    } catch (e) {
      _status = AuthStatus.error;
      _errorMessage = 'حدث خطأ غير متوقع: ${e.toString()}';
      notifyListeners();
      return false;
    }
  }

  Future<void> signOut() async {
    _status = AuthStatus.loading;
    notifyListeners();
    await _authService.signOut();
    _currentUser = null;
    _status = AuthStatus.unauthenticated;
    _errorMessage = null;
    notifyListeners();
  }

  String _mapFirebaseError(String code) {
    switch (code) {
      case 'user-not-found':
        return 'المستخدم غير موجود';
      case 'wrong-password':
        return 'كلمة المرور غير صحيحة';
      case 'invalid-email':
        return 'البريد الإلكتروني غير صحيح';
      case 'user-disabled':
        return 'تم تعطيل هذا الحساب';
      case 'too-many-requests':
        return 'محاولات كثيرة خاطئة، يرجى المحاولة لاحقاً';
      case 'invalid-credential':
        return 'بيانات الدخول غير صحيحة';
      default:
        return 'فشل تسجيل الدخول، يرجى التحقق من صحة البيانات';
    }
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _authSubscription?.cancel();
    super.dispose();
  }
}
