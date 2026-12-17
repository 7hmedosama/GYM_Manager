import 'package:cloud_firestore/cloud_firestore.dart';

enum ExpenseCategory {
  rent,
  salaries,
  utilities,
  equipment,
  maintenance,
  marketing,
  cleaning,
  other,
}

class ExpenseModel {
  final String id;
  final String gymId;
  final String title;
  final double amount;
  final String category;
  final DateTime date;
  final String createdBy;
  final String? notes;
  final DateTime createdAt;
  final DateTime? updatedAt;
  final String? updatedBy;

  static const List<String> categories = [
    'إيجار',
    'رواتب',
    'خدمات',
    'معدات',
    'صيانة',
    'تسويق',
    'نظافة',
    'أخرى',
  ];

  const ExpenseModel({
    required this.id,
    required this.gymId,
    required this.title,
    required this.amount,
    required this.category,
    required this.date,
    required this.createdBy,
    this.notes,
    DateTime? createdAt,
    this.updatedAt,
    this.updatedBy,
  }) : createdAt = createdAt ?? date;

  static ExpenseCategory _parseCategory(String? c) {
    switch (c) {
      case 'rent':
      case 'إيجار':
        return ExpenseCategory.rent;
      case 'salaries':
      case 'رواتب':
        return ExpenseCategory.salaries;
      case 'utilities':
      case 'خدمات':
        return ExpenseCategory.utilities;
      case 'equipment':
      case 'معدات':
        return ExpenseCategory.equipment;
      case 'maintenance':
      case 'صيانة':
        return ExpenseCategory.maintenance;
      case 'marketing':
      case 'تسويق':
        return ExpenseCategory.marketing;
      case 'cleaning':
      case 'نظافة':
        return ExpenseCategory.cleaning;
      default:
        return ExpenseCategory.other;
    }
  }

  static String categoryToString(ExpenseCategory c) {
    switch (c) {
      case ExpenseCategory.rent:
        return 'rent';
      case ExpenseCategory.salaries:
        return 'salaries';
      case ExpenseCategory.utilities:
        return 'utilities';
      case ExpenseCategory.equipment:
        return 'equipment';
      case ExpenseCategory.maintenance:
        return 'maintenance';
      case ExpenseCategory.marketing:
        return 'marketing';
      case ExpenseCategory.cleaning:
        return 'cleaning';
      default:
        return 'other';
    }
  }

  static String categoryLabel(dynamic c) {
    if (c is String) return c;
    if (c is ExpenseCategory) {
      switch (c) {
        case ExpenseCategory.rent:
          return 'إيجار';
        case ExpenseCategory.salaries:
          return 'رواتب';
        case ExpenseCategory.utilities:
          return 'خدمات';
        case ExpenseCategory.equipment:
          return 'معدات';
        case ExpenseCategory.maintenance:
          return 'صيانة';
        case ExpenseCategory.marketing:
          return 'تسويق';
        case ExpenseCategory.cleaning:
          return 'نظافة';
        default:
          return 'أخرى';
      }
    }
    return 'أخرى';
  }

  factory ExpenseModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    final dt = (data['date'] as Timestamp?)?.toDate() ?? DateTime.now();
    return ExpenseModel(
      id: doc.id,
      gymId: data['gymId'] as String? ?? '',
      title: data['title'] as String? ?? '',
      amount: (data['amount'] as num?)?.toDouble() ?? 0,
      category: data['category'] as String? ?? 'أخرى',
      date: dt,
      createdBy: data['createdBy'] as String? ?? '',
      notes: data['notes'] as String?,
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? dt,
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate(),
      updatedBy: data['updatedBy'] as String?,
    );
  }

  Map<String, dynamic> toFirestore() => {
    'gymId': gymId,
    'title': title,
    'amount': amount,
    'category': category,
    'date': Timestamp.fromDate(date),
    'createdBy': createdBy,
    'notes': notes,
    'createdAt': Timestamp.fromDate(createdAt),
    if (updatedAt != null) 'updatedAt': Timestamp.fromDate(updatedAt!),
    if (updatedBy != null) 'updatedBy': updatedBy,
  };

  ExpenseModel copyWith({
    String? title,
    double? amount,
    String? category,
    DateTime? date,
    String? notes,
    DateTime? updatedAt,
    String? updatedBy,
  }) => ExpenseModel(
    id: id,
    gymId: gymId,
    title: title ?? this.title,
    amount: amount ?? this.amount,
    category: category ?? this.category,
    date: date ?? this.date,
    createdBy: createdBy,
    notes: notes ?? this.notes,
    createdAt: createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    updatedBy: updatedBy ?? this.updatedBy,
  );
}
