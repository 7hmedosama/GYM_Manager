import 'package:cloud_firestore/cloud_firestore.dart';
import '../features/auth/models/gym_model.dart';
import 'firebase_service.dart';

class GymsService {
  final FirebaseService _fb = FirebaseService();

  Future<GymModel?> getGym(String gymId) async {
    final doc = await _fb.gyms.doc(gymId).get();
    if (!doc.exists) return null;
    return GymModel.fromFirestore(doc);
  }

  Future<void> setGym(GymModel gym) async {
    await _fb.gyms.doc(gym.id).set(gym.toFirestore(), SetOptions(merge: true));
  }

  Future<void> updateGym(String gymId, Map<String, dynamic> data) async {
    await _fb.gyms.doc(gymId).update({
      ...data,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }
}

