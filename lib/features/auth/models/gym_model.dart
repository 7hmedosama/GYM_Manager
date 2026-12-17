import 'package:cloud_firestore/cloud_firestore.dart';

class GymModel {
  final String id;
  final String name;
  final String ownerId;
  final String? phone;
  final String? address;
  final bool isActive;
  final DateTime createdAt;

  GymModel({
    required this.id,
    required this.name,
    required this.ownerId,
    this.phone,
    this.address,
    this.isActive = true,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  factory GymModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return GymModel(
      id: doc.id,
      name: data['name'] as String? ?? '',
      ownerId: data['ownerId'] as String? ?? '',
      phone: data['phone'] as String?,
      address: data['address'] as String?,
      isActive: data['isActive'] as bool? ?? true,
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toFirestore() => {
    'name': name,
    'ownerId': ownerId,
    if (phone != null) 'phone': phone,
    if (address != null) 'address': address,
    'isActive': isActive,
    'createdAt': Timestamp.fromDate(createdAt),
  };

  GymModel copyWith({
    String? name,
    String? phone,
    String? address,
    bool? isActive,
  }) => GymModel(
    id: id,
    name: name ?? this.name,
    ownerId: ownerId,
    phone: phone ?? this.phone,
    address: address ?? this.address,
    isActive: isActive ?? this.isActive,
    createdAt: createdAt,
  );
}
