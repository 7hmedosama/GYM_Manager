import 'package:cloud_firestore/cloud_firestore.dart';

enum PaymentMethod { cash, card, bankTransfer, other }

class PaymentModel {
  final String id;
  final String gymId;
  final String memberId;
  final String memberName;
  final String subscriptionId;
  final double amount;
  final PaymentMethod method;
  final DateTime paymentDate;
  final String createdBy;
  final String? notes;
  final DateTime createdAt;

  DateTime get date => paymentDate;

  PaymentModel({
    required this.id,
    required this.gymId,
    required this.memberId,
    this.memberName = '',
    required this.subscriptionId,
    required this.amount,
    required this.method,
    DateTime? paymentDate,
    DateTime? date,
    DateTime? createdAt,
    required this.createdBy,
    this.notes,
  }) : paymentDate = paymentDate ?? date ?? createdAt ?? DateTime.now(),
       createdAt = createdAt ?? paymentDate ?? date ?? DateTime.now();

  factory PaymentModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    final pDate =
        (data['paymentDate'] as Timestamp?)?.toDate() ??
        (data['date'] as Timestamp?)?.toDate() ??
        (data['createdAt'] as Timestamp?)?.toDate() ??
        DateTime.now();

    return PaymentModel(
      id: doc.id,
      gymId: data['gymId'] as String? ?? '',
      memberId: data['memberId'] as String? ?? '',
      memberName: data['memberName'] as String? ?? '',
      subscriptionId: data['subscriptionId'] as String? ?? '',
      amount: (data['amount'] as num?)?.toDouble() ?? 0,
      method: _parseMethod(data['method'] as String?),
      paymentDate: pDate,
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? pDate,
      createdBy: data['createdBy'] as String? ?? '',
      notes: data['notes'] as String?,
    );
  }

  static PaymentMethod _parseMethod(String? m) {
    switch (m) {
      case 'card':
        return PaymentMethod.card;
      case 'bankTransfer':
        return PaymentMethod.bankTransfer;
      case 'other':
        return PaymentMethod.other;
      default:
        return PaymentMethod.cash;
    }
  }

  static String methodToString(PaymentMethod m) {
    switch (m) {
      case PaymentMethod.card:
        return 'card';
      case PaymentMethod.bankTransfer:
        return 'bankTransfer';
      case PaymentMethod.other:
        return 'other';
      default:
        return 'cash';
    }
  }

  static String methodToArabic(PaymentMethod m) {
    switch (m) {
      case PaymentMethod.card:
        return 'بطاقة';
      case PaymentMethod.bankTransfer:
        return 'تحويل بنكي';
      case PaymentMethod.other:
        return 'أخرى';
      default:
        return 'نقدي';
    }
  }

  static String methodLabel(PaymentMethod m) => methodToArabic(m);

  Map<String, dynamic> toFirestore() => {
    'gymId': gymId,
    'memberId': memberId,
    'memberName': memberName,
    'subscriptionId': subscriptionId,
    'amount': amount,
    'method': methodToString(method),
    'paymentDate': Timestamp.fromDate(paymentDate),
    'date': Timestamp.fromDate(paymentDate),
    'createdAt': Timestamp.fromDate(createdAt),
    'createdBy': createdBy,
    'notes': notes,
  };

  PaymentModel copyWith({
    String? memberName,
    double? amount,
    PaymentMethod? method,
    DateTime? paymentDate,
    String? notes,
  }) => PaymentModel(
    id: id,
    gymId: gymId,
    memberId: memberId,
    memberName: memberName ?? this.memberName,
    subscriptionId: subscriptionId,
    amount: amount ?? this.amount,
    method: method ?? this.method,
    paymentDate: paymentDate ?? this.paymentDate,
    createdBy: createdBy,
    notes: notes ?? this.notes,
    createdAt: createdAt,
  );
}
