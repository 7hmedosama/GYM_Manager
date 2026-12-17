import 'package:cloud_firestore/cloud_firestore.dart';

enum SubscriptionStatus { active, expired, expiringSoon, upcoming, cancelled }

class SubscriptionModel {
  final String id;
  final String gymId;
  final String memberId;
  final String memberName;
  final DateTime startDate;
  final DateTime endDate;
  final int durationDays;
  final double price;
  final double paidAmount;
  final DateTime createdAt;
  final String createdBy;
  final String? notes;
  final SubscriptionStatus? _explicitStatus;

  SubscriptionModel({
    required this.id,
    required this.gymId,
    required this.memberId,
    this.memberName = '',
    required this.startDate,
    required this.endDate,
    required this.durationDays,
    required this.price,
    double? paidAmount,
    double? paid,
    double? remaining,
    SubscriptionStatus? status,
    required this.createdAt,
    required this.createdBy,
    this.notes,
  }) : paidAmount = paidAmount ?? paid ?? 0,
       _explicitStatus = status;

  double get paid => paidAmount;
  double get remainingBalance {
    final diff = price - paidAmount;
    return diff > 0 ? diff : 0.0;
  }

  double get remaining => remainingBalance;
  bool get isFullyPaid => remainingBalance <= 0;

  SubscriptionStatus get computedStatus {
    if (_explicitStatus == SubscriptionStatus.cancelled) {
      return SubscriptionStatus.cancelled;
    }
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final end = DateTime(endDate.year, endDate.month, endDate.day);
    final start = DateTime(startDate.year, startDate.month, startDate.day);

    if (start.isAfter(today)) return SubscriptionStatus.upcoming;
    if (end.isBefore(today)) return SubscriptionStatus.expired;
    return SubscriptionStatus.active;
  }

  SubscriptionStatus get status => _explicitStatus ?? computedStatus;

  bool get isExpiringSoon {
    if (computedStatus != SubscriptionStatus.active) return false;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final end = DateTime(endDate.year, endDate.month, endDate.day);
    final diff = end.difference(today).inDays;
    return diff >= 0 && diff <= 7;
  }

  int get daysRemaining {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final end = DateTime(endDate.year, endDate.month, endDate.day);
    final diff = end.difference(today).inDays;
    return diff > 0 ? diff : 0;
  }

  bool get isActive =>
      computedStatus == SubscriptionStatus.active ||
      _explicitStatus == SubscriptionStatus.active;

  static SubscriptionStatus _parseStatus(String? s) {
    switch (s) {
      case 'cancelled':
        return SubscriptionStatus.cancelled;
      case 'expired':
        return SubscriptionStatus.expired;
      case 'upcoming':
        return SubscriptionStatus.upcoming;
      case 'expiringSoon':
        return SubscriptionStatus.expiringSoon;
      case 'active':
        return SubscriptionStatus.active;
      default:
        return SubscriptionStatus.active;
    }
  }

  static String statusToArabic(SubscriptionStatus s) {
    switch (s) {
      case SubscriptionStatus.active:
        return 'نشط';
      case SubscriptionStatus.expired:
        return 'منتهي';
      case SubscriptionStatus.expiringSoon:
        return 'ينتهي قريباً';
      case SubscriptionStatus.upcoming:
        return 'قادم';
      case SubscriptionStatus.cancelled:
        return 'ملغى';
    }
  }

  factory SubscriptionModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return SubscriptionModel(
      id: doc.id,
      gymId: data['gymId'] as String? ?? '',
      memberId: data['memberId'] as String? ?? '',
      memberName: data['memberName'] as String? ?? '',
      startDate: (data['startDate'] as Timestamp?)?.toDate() ?? DateTime.now(),
      endDate: (data['endDate'] as Timestamp?)?.toDate() ?? DateTime.now(),
      durationDays: data['durationDays'] as int? ?? 30,
      price: (data['price'] as num?)?.toDouble() ?? 0,
      paidAmount:
          (data['paidAmount'] as num?)?.toDouble() ??
          (data['paid'] as num?)?.toDouble() ??
          0,
      status: data.containsKey('status')
          ? _parseStatus(data['status'] as String?)
          : null,
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      createdBy: data['createdBy'] as String? ?? '',
      notes: data['notes'] as String?,
    );
  }

  Map<String, dynamic> toFirestore() => {
    'gymId': gymId,
    'memberId': memberId,
    'memberName': memberName,
    'startDate': Timestamp.fromDate(startDate),
    'endDate': Timestamp.fromDate(endDate),
    'durationDays': durationDays,
    'price': price,
    'paidAmount': paidAmount,
    'paid': paidAmount,
    'remaining': remainingBalance,
    'remainingBalance': remainingBalance,
    'status': (_explicitStatus ?? computedStatus).name,
    'createdAt': Timestamp.fromDate(createdAt),
    'createdBy': createdBy,
    'notes': notes,
  };

  SubscriptionModel copyWith({
    String? memberName,
    DateTime? startDate,
    DateTime? endDate,
    int? durationDays,
    double? price,
    double? paidAmount,
    double? paid,
    SubscriptionStatus? status,
    String? notes,
  }) => SubscriptionModel(
    id: id,
    gymId: gymId,
    memberId: memberId,
    memberName: memberName ?? this.memberName,
    startDate: startDate ?? this.startDate,
    endDate: endDate ?? this.endDate,
    durationDays: durationDays ?? this.durationDays,
    price: price ?? this.price,
    paidAmount: paidAmount ?? paid ?? this.paidAmount,
    status: status ?? _explicitStatus,
    createdAt: createdAt,
    createdBy: createdBy,
    notes: notes ?? this.notes,
  );
}
