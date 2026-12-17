import 'package:cloud_firestore/cloud_firestore.dart';

enum MemberGender { male, female, notSpecified }

typedef Gender = MemberGender;

class MemberModel {
  final String id;
  final String gymId;
  final String name;
  final String phone;
  final MemberGender gender;
  final String? notes;
  final bool isActive;
  final DateTime createdAt;
  final DateTime? lastSubscriptionEnd;
  final String? activeSubscriptionId;
  final double totalPaid;
  final double totalDebt;
  final String? createdBy;
  final DateTime? updatedAt;
  final String? updatedBy;

  DateTime get joinDate => createdAt;

  MemberModel({
    required this.id,
    required this.gymId,
    required this.name,
    required this.phone,
    required this.gender,
    this.notes,
    this.isActive = true,
    DateTime? createdAt,
    DateTime? joinDate,
    this.lastSubscriptionEnd,
    this.activeSubscriptionId,
    this.totalPaid = 0,
    this.totalDebt = 0,
    this.createdBy,
    this.updatedAt,
    this.updatedBy,
  }) : createdAt = createdAt ?? joinDate ?? DateTime.now();

  bool get hasActiveSubscription => activeSubscriptionId != null;

  static MemberGender _parseGender(String? g) {
    if (g == 'female') return MemberGender.female;
    if (g == 'male') return MemberGender.male;
    return MemberGender.notSpecified;
  }

  static String genderToArabic(MemberGender gender) {
    switch (gender) {
      case MemberGender.male:
        return 'ذكر';
      case MemberGender.female:
        return 'أنثى';
      case MemberGender.notSpecified:
        return 'غير محدد';
    }
  }

  factory MemberModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    final created =
        (data['createdAt'] as Timestamp?)?.toDate() ??
        (data['joinDate'] as Timestamp?)?.toDate() ??
        DateTime.now();

    return MemberModel(
      id: doc.id,
      gymId: data['gymId'] as String? ?? '',
      name: data['name'] as String? ?? '',
      phone: data['phone'] as String? ?? '',
      gender: _parseGender(data['gender'] as String?),
      notes: data['notes'] as String?,
      isActive: data['isActive'] as bool? ?? true,
      createdAt: created,
      lastSubscriptionEnd: (data['lastSubscriptionEnd'] as Timestamp?)
          ?.toDate(),
      activeSubscriptionId: data['activeSubscriptionId'] as String?,
      totalPaid: (data['totalPaid'] as num?)?.toDouble() ?? 0,
      totalDebt: (data['totalDebt'] as num?)?.toDouble() ?? 0,
      createdBy: data['createdBy'] as String?,
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate(),
      updatedBy: data['updatedBy'] as String?,
    );
  }

  Map<String, dynamic> toFirestore() => {
    'gymId': gymId,
    'name': name,
    'phone': phone,
    'gender': gender == MemberGender.female
        ? 'female'
        : (gender == MemberGender.male ? 'male' : 'notSpecified'),
    'notes': notes,
    'isActive': isActive,
    'createdAt': Timestamp.fromDate(createdAt),
    'joinDate': Timestamp.fromDate(createdAt),
    'lastSubscriptionEnd': lastSubscriptionEnd != null
        ? Timestamp.fromDate(lastSubscriptionEnd!)
        : null,
    'activeSubscriptionId': activeSubscriptionId,
    'totalPaid': totalPaid,
    'totalDebt': totalDebt,
    if (createdBy != null) 'createdBy': createdBy,
    if (updatedAt != null) 'updatedAt': Timestamp.fromDate(updatedAt!),
    if (updatedBy != null) 'updatedBy': updatedBy,
  };

  MemberModel copyWith({
    String? name,
    String? phone,
    MemberGender? gender,
    String? notes,
    bool? isActive,
    DateTime? createdAt,
    DateTime? lastSubscriptionEnd,
    String? activeSubscriptionId,
    double? totalPaid,
    double? totalDebt,
    String? createdBy,
    DateTime? updatedAt,
    String? updatedBy,
  }) => MemberModel(
    id: id,
    gymId: gymId,
    name: name ?? this.name,
    phone: phone ?? this.phone,
    gender: gender ?? this.gender,
    notes: notes ?? this.notes,
    isActive: isActive ?? this.isActive,
    createdAt: createdAt ?? this.createdAt,
    lastSubscriptionEnd: lastSubscriptionEnd ?? this.lastSubscriptionEnd,
    activeSubscriptionId: activeSubscriptionId ?? this.activeSubscriptionId,
    totalPaid: totalPaid ?? this.totalPaid,
    totalDebt: totalDebt ?? this.totalDebt,
    createdBy: createdBy ?? this.createdBy,
    updatedAt: updatedAt ?? this.updatedAt,
    updatedBy: updatedBy ?? this.updatedBy,
  );
}
