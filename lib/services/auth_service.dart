import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import '../features/auth/models/user_model.dart';
import 'firebase_service.dart';

class AuthService {
  final FirebaseService _fb = FirebaseService();

  Stream<User?> get authStateChanges {
    if (Firebase.apps.isEmpty) return const Stream.empty();
    return _fb.auth.authStateChanges();
  }

  User? get currentUser {
    if (Firebase.apps.isEmpty) return null;
    return _fb.auth.currentUser;
  }

  Future<UserCredential> signInWithEmailPassword(
    String email,
    String password,
  ) async {
    return await _fb.auth.signInWithEmailAndPassword(
      email: email,
      password: password,
    );
  }

  Future<void> signOut() async {
    await _fb.auth.signOut();
  }

  Future<UserModel?> getUserModel(String uid) async {
    try {
      final doc = await _fb.users.doc(uid).get();
      if (doc.exists) {
        return UserModel.fromFirestore(doc);
      }
    } catch (_) {
      return await getUserModelFromCache(uid);
    }
    return null;
  }

  Future<UserModel?> getUserModelFromCache(String uid) async {
    try {
      final doc = await _fb.users.doc(uid).get(
            const GetOptions(source: Source.cache),
          );
      if (doc.exists) {
        return UserModel.fromFirestore(doc);
      }
    } catch (_) {}
    return null;
  }

  Future<UserModel?> getCurrentUserModel() async {
    final user = currentUser;
    if (user == null) return null;
    return getUserModel(user.uid);
  }

  Future<void> createReceptionistAccount({
    required String email,
    required String password,
    required String name,
    required String gymId,
    required String createdBy,
  }) async {
    // Create secondary app instance to create user without logging out the owner
    FirebaseApp secondaryApp;
    try {
      secondaryApp = Firebase.app('SecondaryApp');
    } catch (_) {
      secondaryApp = await Firebase.initializeApp(
        name: 'SecondaryApp',
        options: Firebase.app().options,
      );
    }

    final secondaryAuth = FirebaseAuth.instanceFor(app: secondaryApp);
    final userCredential = await secondaryAuth.createUserWithEmailAndPassword(
      email: email,
      password: password,
    );

    final newUid = userCredential.user!.uid;

    // Create user document in Firestore
    await _fb.users.doc(newUid).set({
      'gymId': gymId,
      'name': name,
      'email': email,
      'role': 'receptionist',
      'isActive': true,
      'createdAt': FieldValue.serverTimestamp(),
      'createdBy': createdBy,
    });

    await secondaryAuth.signOut();
  }

  Future<void> updateUserActiveStatus(String userId, bool isActive) async {
    await _fb.users.doc(userId).update({
      'isActive': isActive,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Stream<List<UserModel>> getStaffStream(String gymId) {
    return _fb.users
        .where('gymId', isEqualTo: gymId)
        .where('role', isEqualTo: 'receptionist')
        .snapshots()
        .map(
          (snap) =>
              snap.docs.map((doc) => UserModel.fromFirestore(doc)).toList(),
        );
  }
}
