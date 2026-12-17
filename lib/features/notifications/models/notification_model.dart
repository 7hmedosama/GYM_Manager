import 'package:cloud_firestore/cloud_firestore.dart';

enum NotificationType {
  expiryWarning,
  expired,
  subscriptionExpiring,
  subscriptionExpired,
  paymentDue,
  general,
}

class NotificationModel {
  final String id;
  final String gymId;
  final String memberId;
  final String? memberName;
  final String? subscriptionId;
  final String title;
  final String body;
  final NotificationType type;
  final String? relatedId;
  final bool isRead;
  final bool sent;
  final DateTime scheduledDate;
  final DateTime createdAt;

  NotificationModel({
    required this.id,
    required this.gymId,
    this.memberId = '',
    this.memberName,
    this.subscriptionId,
    required this.title,
    required this.body,
    required this.type,
    this.relatedId,
    this.isRead = false,
    this.sent = false,
    DateTime? scheduledDate,
    DateTime? createdAt,
  }) : scheduledDate = scheduledDate ?? createdAt ?? DateTime.now(),
       createdAt = createdAt ?? scheduledDate ?? DateTime.now();

  static NotificationType _parseType(String? t) {
    switch (t) {
      case 'expiryWarning':
        return NotificationType.expiryWarning;
      case 'expired':
        return NotificationType.expired;
      case 'subscriptionExpiring':
        return NotificationType.subscriptionExpiring;
      case 'subscriptionExpired':
        return NotificationType.subscriptionExpired;
      case 'paymentDue':
        return NotificationType.paymentDue;
      default:
        return NotificationType.general;
    }
  }

  factory NotificationModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    final created =
        (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now();
    return NotificationModel(
      id: doc.id,
      gymId: data['gymId'] as String? ?? '',
      memberId:
          data['memberId'] as String? ?? data['relatedId'] as String? ?? '',
      memberName: data['memberName'] as String?,
      subscriptionId: data['subscriptionId'] as String?,
      title: data['title'] as String? ?? '',
      body: data['body'] as String? ?? '',
      type: _parseType(data['type'] as String?),
      relatedId: data['relatedId'] as String?,
      isRead: data['isRead'] as bool? ?? false,
      sent: data['sent'] as bool? ?? false,
      scheduledDate: (data['scheduledDate'] as Timestamp?)?.toDate() ?? created,
      createdAt: created,
    );
  }

  Map<String, dynamic> toFirestore() => {
    'gymId': gymId,
    'memberId': memberId,
    if (memberName != null) 'memberName': memberName,
    if (subscriptionId != null) 'subscriptionId': subscriptionId,
    'title': title,
    'body': body,
    'type': type.name,
    'relatedId': relatedId,
    'isRead': isRead,
    'sent': sent,
    'scheduledDate': Timestamp.fromDate(scheduledDate),
    'createdAt': Timestamp.fromDate(createdAt),
  };

  NotificationModel copyWith({bool? isRead, bool? sent}) => NotificationModel(
    id: id,
    gymId: gymId,
    memberId: memberId,
    memberName: memberName,
    subscriptionId: subscriptionId,
    title: title,
    body: body,
    type: type,
    relatedId: relatedId,
    isRead: isRead ?? this.isRead,
    sent: sent ?? this.sent,
    scheduledDate: scheduledDate,
    createdAt: createdAt,
  );
}
