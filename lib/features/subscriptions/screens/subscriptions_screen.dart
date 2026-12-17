import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_dimensions.dart';
import '../../../core/routing/route_names.dart';
import '../../../core/utils/date_utils.dart';
import '../../../core/utils/currency_utils.dart';
import '../../../core/widgets/loading_widget.dart';
import '../../../core/widgets/empty_state_widget.dart';
import '../models/subscription_model.dart';
import '../providers/subscriptions_provider.dart';
import '../../members/providers/members_provider.dart';

class SubscriptionsScreen extends StatefulWidget {
  const SubscriptionsScreen({super.key});

  @override
  State<SubscriptionsScreen> createState() => _SubscriptionsScreenState();
}

class _SubscriptionsScreenState extends State<SubscriptionsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          title: const Text('الاشتراكات'),
          bottom: TabBar(
            controller: _tabController,
            indicatorColor: AppColors.accent,
            labelColor: AppColors.accent,
            unselectedLabelColor: AppColors.textSecondary,
            labelStyle: const TextStyle(
              fontFamily: 'Cairo',
              fontWeight: FontWeight.w600,
              fontSize: AppDimensions.fontS,
            ),
            tabs: const [
              Tab(text: 'النشطة'),
              Tab(text: 'ينتهي قريباً'),
              Tab(text: 'المنتهية'),
            ],
          ),
        ),
        body: Consumer<SubscriptionsProvider>(
          builder: (context, provider, _) {
            if (provider.isLoading && provider.subscriptions.isEmpty) {
              return const Padding(
                padding: EdgeInsets.all(AppDimensions.paddingL),
                child: ShimmerList(count: 5),
              );
            }
            if (provider.error != null && provider.subscriptions.isEmpty) {
              return ErrorStateWidget(message: provider.error!);
            }
            return TabBarView(
              controller: _tabController,
              children: [
                _SubsList(
                  subscriptions: provider.activeSubscriptions,
                  emptyTitle: 'لا توجد اشتراكات نشطة حالياً',
                ),
                _SubsList(
                  subscriptions: provider.expiringSoon,
                  emptyTitle: 'لا توجد اشتراكات ستنتهي خلال 7 أيام',
                ),
                _SubsList(
                  subscriptions: provider.expired,
                  emptyTitle: 'لا توجد اشتراكات منتهية',
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _SubsList extends StatelessWidget {
  final List<SubscriptionModel> subscriptions;
  final String emptyTitle;

  const _SubsList({required this.subscriptions, required this.emptyTitle});

  @override
  Widget build(BuildContext context) {
    if (subscriptions.isEmpty) {
      return EmptyStateWidget(
        title: emptyTitle,
        icon: Icons.card_membership_outlined,
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.all(AppDimensions.paddingL),
      itemCount: subscriptions.length,
      itemBuilder: (context, index) {
        final sub = subscriptions[index];
        return _SubscriptionListCard(subscription: sub);
      },
    );
  }
}

class _SubscriptionListCard extends StatelessWidget {
  final SubscriptionModel subscription;

  const _SubscriptionListCard({required this.subscription});

  @override
  Widget build(BuildContext context) {
    final status = subscription.computedStatus;
    Color statusColor;
    switch (status) {
      case SubscriptionStatus.active:
        statusColor = subscription.isExpiringSoon
            ? AppColors.warning
            : AppColors.success;
        break;
      case SubscriptionStatus.expired:
        statusColor = AppColors.error;
        break;
      case SubscriptionStatus.upcoming:
        statusColor = AppColors.info;
        break;
      default:
        statusColor = AppColors.textHint;
    }

    final membersProvider = context.watch<MembersProvider>();
    String displayName = subscription.memberName.trim();
    if (displayName.isEmpty) {
      final nameFromProvider =
          membersProvider.getMemberName(subscription.memberId);
      if (nameFromProvider.isNotEmpty) {
        displayName = nameFromProvider;
      }
    }
    if (displayName.isEmpty) {
      displayName =
          'عضو رقم: ${subscription.memberId.length > 8 ? subscription.memberId.substring(0, 8) : subscription.memberId}';
    }

    return Container(
      margin: const EdgeInsets.only(bottom: AppDimensions.paddingM),
      padding: const EdgeInsets.all(AppDimensions.paddingL),
      decoration: BoxDecoration(
        color: AppColors.cardBackground,
        borderRadius: BorderRadius.circular(AppDimensions.radiusL),
        border: Border(right: BorderSide(color: statusColor, width: 4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  displayName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontFamily: 'Cairo',
                    fontSize: AppDimensions.fontM,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: statusColor.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(
                        AppDimensions.radiusS,
                      ),
                    ),
                    child: Text(
                      SubscriptionModel.statusToArabic(status),
                      style: TextStyle(
                        fontFamily: 'Cairo',
                        fontSize: AppDimensions.fontXS,
                        color: statusColor,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  IconButton(
                    icon: const Icon(
                      Icons.refresh_rounded,
                      color: AppColors.accent,
                      size: 20,
                    ),
                    tooltip: 'تجديد الاشتراك',
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                    onPressed: () => Navigator.pushNamed(
                      context,
                      RouteNames.createSubscription,
                      arguments: {
                        'memberId': subscription.memberId,
                        'renewFromSubscriptionId': subscription.id,
                      },
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              const Icon(
                Icons.calendar_today_outlined,
                color: AppColors.textHint,
                size: 14,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  '${AppDateUtils.formatDate(subscription.startDate)} — ${AppDateUtils.formatDate(subscription.endDate)}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontFamily: 'Cairo',
                    fontSize: AppDimensions.fontS,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'المدة: ${subscription.durationDays} يوم',
                style: const TextStyle(
                  fontFamily: 'Cairo',
                  fontSize: AppDimensions.fontS,
                  color: AppColors.textHint,
                ),
              ),
              Row(
                children: [
                  Text(
                    CurrencyUtils.format(subscription.paidAmount),
                    style: const TextStyle(
                      fontFamily: 'Cairo',
                      fontSize: AppDimensions.fontS,
                      color: AppColors.success,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const Text(
                    ' / ',
                    style: TextStyle(color: AppColors.textHint),
                  ),
                  Text(
                    CurrencyUtils.format(subscription.price),
                    style: const TextStyle(
                      fontFamily: 'Cairo',
                      fontSize: AppDimensions.fontS,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ],
          ),
          if (status == SubscriptionStatus.active) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: LinearProgressIndicator(
                    value: subscription.durationDays > 0
                        ? (subscription.durationDays -
                                  subscription.daysRemaining) /
                              subscription.durationDays
                        : 0,
                    backgroundColor: AppColors.border,
                    valueColor: AlwaysStoppedAnimation<Color>(statusColor),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  '${subscription.daysRemaining} يوم متبقي',
                  style: TextStyle(
                    fontFamily: 'Cairo',
                    fontSize: AppDimensions.fontXS,
                    color: statusColor,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
