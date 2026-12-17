import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_dimensions.dart';
import '../../../core/routing/route_names.dart';
import '../../../core/utils/date_utils.dart';
import '../../../core/widgets/loading_widget.dart';
import '../../../core/widgets/empty_state_widget.dart';
import '../models/notification_model.dart';
import '../providers/notifications_provider.dart';

class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          title: const Text('الإشعارات والتنبيهات'),
          actions: [
            IconButton(
              icon: const Icon(Icons.done_all_rounded),
              tooltip: 'تحديد الكل كمقروء',
              onPressed: () =>
                  context.read<NotificationsProvider>().markAllAsRead(),
            ),
          ],
        ),
        body: Consumer<NotificationsProvider>(
          builder: (context, provider, _) {
            if (provider.isLoading && provider.notifications.isEmpty) {
              return const Padding(
                padding: EdgeInsets.all(AppDimensions.paddingL),
                child: ShimmerList(),
              );
            }
            if (provider.error != null && provider.notifications.isEmpty) {
              return ErrorStateWidget(message: provider.error!);
            }
            if (provider.notifications.isEmpty) {
              return const EmptyStateWidget(
                title: 'لا توجد إشعارات حالياً',
                subtitle:
                    'ستظهر هنا تنبيهات انتهاء الاشتراكات والمدفوعات المتأخرة',
                icon: Icons.notifications_none_rounded,
              );
            }
            return ListView.builder(
              padding: const EdgeInsets.all(AppDimensions.paddingL),
              itemCount: provider.notifications.length,
              itemBuilder: (context, index) {
                final notif = provider.notifications[index];
                return _NotificationItem(notification: notif);
              },
            );
          },
        ),
      ),
    );
  }
}

class _NotificationItem extends StatelessWidget {
  final NotificationModel notification;
  const _NotificationItem({required this.notification});

  @override
  Widget build(BuildContext context) {
    final isWarning = notification.type == NotificationType.expiryWarning;
    final color = isWarning ? AppColors.warning : AppColors.error;

    return GestureDetector(
      onTap: () {
        context.read<NotificationsProvider>().markAsRead(notification.id);
        if (notification.memberId.isNotEmpty) {
          Navigator.pushNamed(
            context,
            RouteNames.memberDetails,
            arguments: {'memberId': notification.memberId},
          );
        }
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: AppDimensions.paddingM),
        padding: const EdgeInsets.all(AppDimensions.paddingL),
        decoration: BoxDecoration(
          color: notification.isRead
              ? AppColors.cardBackground
              : AppColors.surfaceVariant,
          borderRadius: BorderRadius.circular(AppDimensions.radiusL),
          border: Border(
            right: BorderSide(
              color: notification.isRead ? AppColors.border : color,
              width: notification.isRead ? 1 : 4,
            ),
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(AppDimensions.radiusM),
              ),
              child: Icon(
                isWarning ? Icons.alarm_rounded : Icons.warning_rounded,
                color: color,
                size: 22,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    notification.title ??
                        (isWarning
                            ? 'اشتراك قارب على الانتهاء'
                            : 'اشتراك منتهي'),
                    style: TextStyle(
                      fontFamily: 'Cairo',
                      fontSize: AppDimensions.fontM,
                      fontWeight: notification.isRead
                          ? FontWeight.w500
                          : FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    notification.body ?? '',
                    style: const TextStyle(
                      fontFamily: 'Cairo',
                      fontSize: AppDimensions.fontS,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    AppDateUtils.getRelativeTime(notification.scheduledDate),
                    style: const TextStyle(
                      fontFamily: 'Cairo',
                      fontSize: 11,
                      color: AppColors.textHint,
                    ),
                  ),
                ],
              ),
            ),
            if (!notification.isRead)
              Container(
                width: 8,
                height: 8,
                decoration: const BoxDecoration(
                  color: AppColors.accent,
                  shape: BoxShape.circle,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
