import 'package:cloud_firestore/cloud_firestore.dart';
import '../features/members/models/member_model.dart';
import 'firebase_service.dart';

class MembersService {
  final FirebaseService _fb = FirebaseService();

  Stream<List<MemberModel>> getMembersStream(String gymId) {
    return _fb.members
        .where('gymId', isEqualTo: gymId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map(
          (snap) => snap.docs.map((d) => MemberModel.fromFirestore(d)).toList(),
        );
  }

  Future<MemberModel?> getMember(String memberId) async {
    final doc = await _fb.members.doc(memberId).get();
    if (!doc.exists) return null;
    return MemberModel.fromFirestore(doc);
  }

  Future<String> addMember(MemberModel member) async {
    final doc = await _fb.members.add(member.toFirestore());
    return doc.id;
  }

  Future<void> updateMember(String memberId, MemberModel member) async {
    await _fb.members.doc(memberId).update({
      ...member.toFirestore(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> setMemberActiveStatus(
    String memberId,
    bool isActive,
    String updatedBy,
  ) async {
    await _fb.members.doc(memberId).update({
      'isActive': isActive,
      'updatedAt': FieldValue.serverTimestamp(),
      'updatedBy': updatedBy,
    });
  }

  Future<int> getMembersCount(String gymId) async {
    final snap = await _fb.members
        .where('gymId', isEqualTo: gymId)
        .count()
        .get();
    return snap.count ?? 0;
  }

  Future<int> getActiveMembersCount(String gymId) async {
    final snap = await _fb.members
        .where('gymId', isEqualTo: gymId)
        .where('isActive', isEqualTo: true)
        .count()
        .get();
    return snap.count ?? 0;
  }

  Future<int> getNewMembersThisMonth(String gymId) async {
    final now = DateTime.now();
    final startOfMonth = DateTime(now.year, now.month, 1);
    final snap = await _fb.members
        .where('gymId', isEqualTo: gymId)
        .where(
          'createdAt',
          isGreaterThanOrEqualTo: Timestamp.fromDate(startOfMonth),
        )
        .count()
        .get();
    return snap.count ?? 0;
  }
}
