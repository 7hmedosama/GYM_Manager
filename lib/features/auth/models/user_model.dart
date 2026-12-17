import 'package:cloud_firestore/cloud_firestore.dart';

enum UserRole { owner, receptionist }

class UserModel {
  final String id;
  final String email;
  final String name;
  final UserRole role;
  final String gymId;
  final bool isActive;
  final DateTime createdAt;

  const UserModel({
    required this.id,
    required this.email,
    required this.name,
    required this.role,
    required this.gymId,
    required this.isActive,
    required this.createdAt,
  });

  bool get isOwner => role == UserRole.owner;
  bool get isReceptionist => role == UserRole.receptionist;

  factory UserModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return UserModel(
      id: doc.id,
      email: data['email'] as String? ?? '',
      name: data['name'] as String? ?? '',
      role: (data['role'] as String?) == 'owner'
          ? UserRole.owner
          : UserRole.receptionist,
      gymId: data['gymId'] as String? ?? '',
      isActive: data['isActive'] as bool? ?? true,
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toFirestore() => {
    'email': email,
    'name': name,
    'role': role == UserRole.owner ? 'owner' : 'receptionist',
    'gymId': gymId,
    'isActive': isActive,
    'createdAt': Timestamp.fromDate(createdAt),
  };

  UserModel copyWith({String? name, UserRole? role, bool? isActive}) =>
      UserModel(
        id: id,
        email: email,
        name: name ?? this.name,
        role: role ?? this.role,
        gymId: gymId,
        isActive: isActive ?? this.isActive,
        createdAt: createdAt,
      );
}
