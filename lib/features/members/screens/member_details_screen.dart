import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_dimensions.dart';
import '../../../core/routing/route_names.dart';
import '../../../core/utils/date_utils.dart';
import '../../../core/utils/currency_utils.dart';
import '../../../core/widgets/loading_widget.dart';
import '../../../core/widgets/empty_state_widget.dart';
import '../../../core/widgets/confirmation_dialog.dart';
import '../models/member_model.dart';
import '../providers/members_provider.dart';
import '../../auth/providers/auth_provider.dart';
import '../../subscriptions/models/subscription_model.dart';
import '../../payments/models/payment_model.dart';
import '../../../services/subscriptions_service.dart';
import '../../../services/payments_service.dart';

class MemberDetailsScreen extends StatefulWidget {
  final String memberId;
  const MemberDetailsScreen({super.key, required this.memberId});

  @override
  State<MemberDetailsScreen> createState() => _MemberDetailsScreenState();
}

class _MemberDetailsScreenState extends State<MemberDetailsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final _subsService = SubscriptionsService();
  final _paymentsService = PaymentsService();
  MemberModel? _member;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _loadMember();
  }

  Future<void> _loadMember() async {
    final member = await context.read<MembersProvider>().getMember(
      widget.memberId,
    );
    if (mounted) {
      setState(() {
        _member = member;
        _isLoading = false;
      });
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        backgroundColor: AppColors.background,
        body: LoadingWidget(),
      );
    }

    if (_member == null) {
      return Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(title: const Text('تفاصيل العضو')),
        body: const Center(
          child: Text(
            'العضو غير موجود أو تم حذفه',
            style: TextStyle(
              fontFamily: 'Cairo',
              color: AppColors.textSecondary,
            ),
          ),
        ),
      );
    }

    final auth = context.read<AuthProvider>();

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: NestedScrollView(
          headerSliverBuilder: (context, innerBoxIsScrolled) => [
            SliverAppBar(
              expandedHeight: 180,
              pinned: true,
              backgroundColor: AppColors.cardBackground,
              actions: [
                IconButton(
                  icon: const Icon(Icons.edit_outlined),
                  onPressed: () => Navigator.pushNamed(
                    context,
                    RouteNames.editMember,
                    arguments: {'memberId': _member!.id},
                  ).then((_) => _loadMember()),
                ),
                PopupMenuButton<String>(
                  color: AppColors.cardBackground,
                  onSelected: (value) async {
                    if (value == 'toggle_active') {
                      final confirm = await showConfirmationDialog(
                        context,
                        title: _member!.isActive
                            ? 'تعطيل العضو'
                            : 'تفعيل العضو',
                        message: _member!.isActive
                            ? 'هل تريد تعطيل هذا العضو؟'
                            : 'هل تريد تفعيل هذا العضو؟',
                        isDangerous: _member!.isActive,
                      );
                      if (confirm && mounted) {
                        // ignore: use_build_context_synchronously
                        await context.read<MembersProvider>().setMemberActive(
                          _member!.id,
                          !_member!.isActive,
                          auth.userId,
                        );
                        await _loadMember();
                      }
                    }
                  },
                  itemBuilder: (_) => [
                    PopupMenuItem(
                      value: 'toggle_active',
                      child: Row(
                        children: [
                          Icon(
                            _member!.isActive
                                ? Icons.person_off_outlined
                                : Icons.person_outlined,
                            color: _member!.isActive
                                ? AppColors.error
                                : AppColors.success,
                            size: 20,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            _member!.isActive ? 'تعطيل العضو' : 'تفعيل العضو',
                            style: TextStyle(
                              fontFamily: 'Cairo',
                              color: _member!.isActive
                                  ? AppColors.error
                                  : AppColors.success,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
              flexibleSpace: FlexibleSpaceBar(background: _buildHeader()),
              bottom: TabBar(
                controller: _tabController,
                indicatorColor: AppColors.accent,
                labelColor: AppColors.accent,
                unselectedLabelColor: AppColors.textSecondary,
                labelStyle: const TextStyle(
                  fontFamily: 'Cairo',
                  fontWeight: FontWeight.w600,
                ),
                tabs: const [
                  Tab(text: 'الملف الشخصي'),
                  Tab(text: 'الاشتراكات'),
                  Tab(text: 'المدفوعات'),
                ],
              ),
            ),
          ],
          body: TabBarView(
            controller: _tabController,
            children: [
              _ProfileTab(member: _member!),
              _SubscriptionsTab(member: _member!, subsService: _subsService),
              _PaymentsTab(member: _member!, paymentsService: _paymentsService),
            ],
          ),
        ),
        floatingActionButton: FloatingActionButton.extended(
          backgroundColor: AppColors.accent,
          onPressed: () => Navigator.pushNamed(
            context,
            RouteNames.createSubscription,
            arguments: {'memberId': _member!.id},
          ).then((_) => _loadMember()),
          icon: const Icon(Icons.add_rounded, color: Colors.white),
          label: const Text(
            'اشتراك جديد',
            style: TextStyle(
              fontFamily: 'Cairo',
              color: Colors.white,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    final avatarColor = _member!.gender == MemberGender.female
        ? AppColors.info
        : AppColors.accent;

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 70, 16, 50),
      child: Row(
        children: [
          Container(
            width: 60,
            height: 60,
            decoration: BoxDecoration(
              color: avatarColor.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(AppDimensions.radiusXL),
              border: Border.all(
                color: avatarColor.withValues(alpha: 0.3),
              ),
            ),
            child: Center(
              child: Text(
                _member!.name.isNotEmpty ? _member!.name[0] : '?',
                style: TextStyle(
                  fontFamily: 'Cairo',
                  fontSize: 26,
                  fontWeight: FontWeight.w700,
                  color: avatarColor,
                ),
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _member!.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontFamily: 'Cairo',
                    fontSize: AppDimensions.fontXL,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                if (_member!.phone.isNotEmpty)
                  Text(
                    _member!.phone,
                    style: const TextStyle(
                      fontFamily: 'Cairo',
                      fontSize: AppDimensions.fontM,
                      color: AppColors.textSecondary,
                    ),
                  ),
                const SizedBox(height: 2),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color:
                            (_member!.isActive
                                    ? AppColors.success
                                    : AppColors.error)
                                .withValues(alpha: 0.15),
                        borderRadius:
                            BorderRadius.circular(AppDimensions.radiusS),
                      ),
                      child: Text(
                        _member!.isActive ? 'عضو نشط' : 'عضو غير نشط',
                        style: TextStyle(
                          fontFamily: 'Cairo',
                          fontSize: AppDimensions.fontXS,
                          color: _member!.isActive
                              ? AppColors.success
                              : AppColors.error,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    if (_member!.gender != MemberGender.notSpecified) ...[
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: (_member!.gender == MemberGender.female
                                  ? AppColors.info
                                  : AppColors.accent)
                              .withValues(alpha: 0.15),
                          borderRadius:
                              BorderRadius.circular(AppDimensions.radiusS),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              _member!.gender == MemberGender.female
                                  ? Icons.female_rounded
                                  : Icons.male_rounded,
                              size: 13,
                              color: _member!.gender == MemberGender.female
                                  ? AppColors.info
                                  : AppColors.accent,
                            ),
                            const SizedBox(width: 3),
                            Text(
                              MemberModel.genderToArabic(_member!.gender),
                              style: TextStyle(
                                fontFamily: 'Cairo',
                                fontSize: AppDimensions.fontXS,
                                color: _member!.gender == MemberGender.female
                                    ? AppColors.info
                                    : AppColors.accent,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ProfileTab extends StatelessWidget {
  final MemberModel member;
  const _ProfileTab({required this.member});

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(AppDimensions.paddingXXL),
      children: [
        _InfoRow(
          label: 'الاسم الكامل',
          value: member.name,
          icon: Icons.person_outline_rounded,
        ),
        if (member.phone.isNotEmpty)
          _InfoRow(
            label: 'رقم الهاتف',
            value: member.phone,
            icon: Icons.phone_outlined,
          ),
        _InfoRow(
          label: 'الجنس',
          value: MemberModel.genderToArabic(member.gender),
          icon: member.gender == MemberGender.female
              ? Icons.female_rounded
              : (member.gender == MemberGender.male
                  ? Icons.male_rounded
                  : Icons.wc_rounded),
        ),
        _InfoRow(
          label: 'تاريخ التسجيل',
          value: AppDateUtils.formatDate(member.createdAt),
          icon: Icons.calendar_today_outlined,
        ),
        if (member.notes != null && member.notes!.isNotEmpty)
          _InfoRow(
            label: 'ملاحظات',
            value: member.notes!,
            icon: Icons.notes_rounded,
          ),
        _InfoRow(
          label: 'حالة الحساب',
          value: member.isActive ? 'مفعل' : 'معطل',
          icon: Icons.circle,
          valueColor: member.isActive ? AppColors.success : AppColors.error,
        ),
      ],
    );
  }
}

class _InfoRow extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color? valueColor;

  const _InfoRow({
    required this.label,
    required this.value,
    required this.icon,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: AppDimensions.paddingM),
      padding: const EdgeInsets.all(AppDimensions.paddingL),
      decoration: BoxDecoration(
        color: AppColors.cardBackground,
        borderRadius: BorderRadius.circular(AppDimensions.radiusL),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Icon(icon, color: AppColors.accent, size: AppDimensions.iconM),
          const SizedBox(width: AppDimensions.paddingM),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    fontFamily: 'Cairo',
                    fontSize: AppDimensions.fontXS,
                    color: AppColors.textHint,
                  ),
                ),
                Text(
                  value,
                  style: TextStyle(
                    fontFamily: 'Cairo',
                    fontSize: AppDimensions.fontM,
                    color: valueColor ?? AppColors.textPrimary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SubscriptionsTab extends StatelessWidget {
  final MemberModel member;
  final SubscriptionsService subsService;
  const _SubscriptionsTab({required this.member, required this.subsService});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<SubscriptionModel>>(
      stream: subsService.getMemberSubscriptionsStream(member.id),
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return const LoadingWidget();
        }
        if (snap.hasError) {
          return _DetailsErrorWidget(
            title: 'حدث خطأ أثناء تحميل الاشتراكات',
            error: snap.error.toString(),
          );
        }
        final subs = snap.data ?? [];
        if (subs.isEmpty) {
          return const EmptyStateWidget(
            title: 'لا توجد اشتراكات سابقة لهذا العضو',
            icon: Icons.card_membership_outlined,
          );
        }
        return ListView.builder(
          padding: const EdgeInsets.all(AppDimensions.paddingL),
          itemCount: subs.length,
          itemBuilder: (context, i) =>
              _SubscriptionCard(subscription: subs[i], memberId: member.id),
        );
      },
    );
  }
}

class _SubscriptionCard extends StatelessWidget {
  final SubscriptionModel subscription;
  final String memberId;
  const _SubscriptionCard({required this.subscription, required this.memberId});

  @override
  Widget build(BuildContext context) {
    final status = subscription.computedStatus;
    Color statusColor;
    String statusText;
    switch (status) {
      case SubscriptionStatus.active:
        statusColor = subscription.isExpiringSoon
            ? AppColors.warning
            : AppColors.success;
        statusText = subscription.isExpiringSoon ? 'ينتهي قريباً' : 'نشط';
        break;
      case SubscriptionStatus.expiringSoon:
        statusColor = AppColors.warning;
        statusText = 'ينتهي قريباً';
        break;
      case SubscriptionStatus.expired:
        statusColor = AppColors.error;
        statusText = 'منتهي';
        break;
      case SubscriptionStatus.upcoming:
        statusColor = AppColors.info;
        statusText = 'قادم';
        break;
      case SubscriptionStatus.cancelled:
        statusColor = AppColors.textHint;
        statusText = 'ملغى';
        break;
    }

    return Container(
      margin: const EdgeInsets.only(bottom: AppDimensions.paddingM),
      padding: const EdgeInsets.all(AppDimensions.paddingL),
      decoration: BoxDecoration(
        color: AppColors.cardBackground,
        borderRadius: BorderRadius.circular(AppDimensions.radiusL),
        border: Border.all(color: statusColor.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(AppDimensions.radiusS),
                ),
                child: Text(
                  statusText,
                  style: TextStyle(
                    fontFamily: 'Cairo',
                    fontSize: AppDimensions.fontXS,
                    color: statusColor,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Row(
                children: [
                  Text(
                    '${subscription.durationDays} يوم',
                    style: const TextStyle(
                      fontFamily: 'Cairo',
                      fontSize: AppDimensions.fontS,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton(
                    icon: const Icon(
                      Icons.refresh_rounded,
                      color: AppColors.accent,
                      size: 20,
                    ),
                    tooltip: 'تجديد الاشتراك',
                    onPressed: () => Navigator.pushNamed(
                      context,
                      RouteNames.createSubscription,
                      arguments: {
                        'memberId': memberId,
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
              Expanded(
                child: _DateInfo(label: 'بداية', date: subscription.startDate),
              ),
              const Icon(
                Icons.arrow_forward_rounded,
                color: AppColors.textHint,
                size: 16,
              ),
              Expanded(
                child: _DateInfo(
                  label: 'نهاية',
                  date: subscription.endDate,
                  alignment: CrossAxisAlignment.end,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          const Divider(color: AppColors.border),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _AmountInfo(label: 'السعر', amount: subscription.price),
              _AmountInfo(
                label: 'المدفوع',
                amount: subscription.paidAmount,
                color: AppColors.success,
              ),
              _AmountInfo(
                label: 'المتبقي',
                amount: subscription.remainingBalance,
                color: subscription.remainingBalance > 0
                    ? AppColors.error
                    : AppColors.success,
              ),
            ],
          ),
          if (subscription.remainingBalance > 0) ...[
            const SizedBox(height: 10),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.success.withValues(alpha: 0.2),
                foregroundColor: AppColors.success,
                elevation: 0,
                minimumSize: const Size(double.infinity, 38),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppDimensions.radiusM),
                  side: const BorderSide(color: AppColors.success),
                ),
              ),
              onPressed: () => Navigator.pushNamed(
                context,
                RouteNames.addPayment,
                arguments: {
                  'subscriptionId': subscription.id,
                  'memberId': memberId,
                },
              ),
              icon: const Icon(Icons.payment_rounded, size: 16),
              label: const Text(
                'دفع المبلغ المتبقي',
                style: TextStyle(fontFamily: 'Cairo', fontSize: 13),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _DateInfo extends StatelessWidget {
  final String label;
  final DateTime date;
  final CrossAxisAlignment alignment;
  const _DateInfo({
    required this.label,
    required this.date,
    this.alignment = CrossAxisAlignment.start,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: alignment,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontFamily: 'Cairo',
            fontSize: AppDimensions.fontXS,
            color: AppColors.textHint,
          ),
        ),
        Text(
          AppDateUtils.formatDate(date),
          style: const TextStyle(
            fontFamily: 'Cairo',
            fontSize: AppDimensions.fontS,
            color: AppColors.textPrimary,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}

class _AmountInfo extends StatelessWidget {
  final String label;
  final double amount;
  final Color? color;
  const _AmountInfo({required this.label, required this.amount, this.color});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          label,
          style: const TextStyle(
            fontFamily: 'Cairo',
            fontSize: AppDimensions.fontXS,
            color: AppColors.textHint,
          ),
        ),
        Text(
          CurrencyUtils.format(amount),
          style: TextStyle(
            fontFamily: 'Cairo',
            fontSize: AppDimensions.fontS,
            color: color ?? AppColors.textPrimary,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

class _PaymentsTab extends StatelessWidget {
  final MemberModel member;
  final PaymentsService paymentsService;
  const _PaymentsTab({required this.member, required this.paymentsService});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<PaymentModel>>(
      stream: paymentsService.getMemberPaymentsStream(member.id),
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return const LoadingWidget();
        }
        if (snap.hasError) {
          return _DetailsErrorWidget(
            title: 'حدث خطأ أثناء تحميل المدفوعات',
            error: snap.error.toString(),
          );
        }
        final payments = snap.data ?? [];
        if (payments.isEmpty) {
          return const EmptyStateWidget(
            title: 'لا توجد مدفوعات مسجلة لهذا العضو',
            icon: Icons.payments_outlined,
          );
        }
        return ListView.builder(
          padding: const EdgeInsets.all(AppDimensions.paddingL),
          itemCount: payments.length,
          itemBuilder: (context, i) => _PaymentItem(payment: payments[i]),
        );
      },
    );
  }
}

class _PaymentItem extends StatelessWidget {
  final PaymentModel payment;
  const _PaymentItem({required this.payment});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: AppDimensions.paddingM),
      padding: const EdgeInsets.all(AppDimensions.paddingL),
      decoration: BoxDecoration(
        color: AppColors.cardBackground,
        borderRadius: BorderRadius.circular(AppDimensions.radiusL),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppColors.success.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(AppDimensions.radiusM),
            ),
            child: const Icon(
              Icons.payments_outlined,
              color: AppColors.success,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  PaymentModel.methodToArabic(payment.method),
                  style: const TextStyle(
                    fontFamily: 'Cairo',
                    fontSize: AppDimensions.fontM,
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                Text(
                  AppDateUtils.formatDate(payment.paymentDate),
                  style: const TextStyle(
                    fontFamily: 'Cairo',
                    fontSize: AppDimensions.fontS,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          Text(
            CurrencyUtils.format(payment.amount),
            style: const TextStyle(
              fontFamily: 'Cairo',
              fontSize: AppDimensions.fontL,
              color: AppColors.success,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _DetailsErrorWidget extends StatelessWidget {
  final String title;
  final String error;

  const _DetailsErrorWidget({
    required this.title,
    required this.error,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppDimensions.paddingXXL),
        child: Container(
          padding: const EdgeInsets.all(AppDimensions.paddingXL),
          decoration: BoxDecoration(
            color: AppColors.error.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(AppDimensions.radiusL),
            border: Border.all(color: AppColors.error.withValues(alpha: 0.3)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.error_outline_rounded,
                color: AppColors.error,
                size: 36,
              ),
              const SizedBox(height: 12),
              Text(
                title,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontFamily: 'Cairo',
                  fontSize: AppDimensions.fontL,
                  fontWeight: FontWeight.w700,
                  color: AppColors.error,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                error,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontFamily: 'Cairo',
                  fontSize: AppDimensions.fontS,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
