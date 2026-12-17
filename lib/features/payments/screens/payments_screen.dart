import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_dimensions.dart';
import '../../../core/utils/date_utils.dart';
import '../../../core/utils/currency_utils.dart';
import '../../../core/widgets/loading_widget.dart';
import '../../../core/widgets/empty_state_widget.dart';
import '../models/payment_model.dart';
import '../providers/payments_provider.dart';
import '../../members/providers/members_provider.dart';

class PaymentsScreen extends StatelessWidget {
  const PaymentsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(title: const Text('سجل المدفوعات المحصلة')),
        body: Consumer<PaymentsProvider>(
          builder: (context, provider, _) {
            if (provider.isLoading && provider.payments.isEmpty) {
              return const Padding(
                padding: EdgeInsets.all(AppDimensions.paddingL),
                child: ShimmerList(),
              );
            }
            if (provider.error != null && provider.payments.isEmpty) {
              return ErrorStateWidget(message: provider.error!);
            }
            if (provider.payments.isEmpty) {
              return const EmptyStateWidget(
                title: 'لا توجد مدفوعات مسجلة حتى الآن',
                subtitle:
                    'يتم تسجيل المدفوعات عند إنشاء أو تجديد الاشتراكات أو سداد المتبقي',
                icon: Icons.payments_outlined,
              );
            }
            return ListView.builder(
              padding: const EdgeInsets.all(AppDimensions.paddingL),
              itemCount: provider.payments.length,
              itemBuilder: (context, index) {
                final payment = provider.payments[index];
                return _PaymentCard(payment: payment);
              },
            );
          },
        ),
      ),
    );
  }
}

class _PaymentCard extends StatelessWidget {
  final PaymentModel payment;
  const _PaymentCard({required this.payment});

  @override
  Widget build(BuildContext context) {
    final membersProvider = context.watch<MembersProvider>();
    String memberName = payment.memberName.trim();
    if (memberName.isEmpty && payment.memberId.isNotEmpty) {
      memberName = membersProvider.getMemberName(payment.memberId);
    }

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
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.success.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(AppDimensions.radiusM),
            ),
            child: const Icon(
              Icons.payments_outlined,
              color: AppColors.success,
              size: 24,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'طريقة الدفع: ${PaymentModel.methodToArabic(payment.method)}',
                  style: const TextStyle(
                    fontFamily: 'Cairo',
                    fontSize: AppDimensions.fontM,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
                if (memberName.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      const Icon(
                        Icons.person_outline_rounded,
                        size: 14,
                        color: AppColors.accent,
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          memberName,
                          style: const TextStyle(
                            fontFamily: 'Cairo',
                            fontSize: AppDimensions.fontS,
                            fontWeight: FontWeight.w600,
                            color: AppColors.accent,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: 2),
                Text(
                  'التاريخ: ${AppDateUtils.formatDate(payment.paymentDate)}',
                  style: const TextStyle(
                    fontFamily: 'Cairo',
                    fontSize: AppDimensions.fontS,
                    color: AppColors.textSecondary,
                  ),
                ),
                if (payment.notes != null && payment.notes!.isNotEmpty)
                  Text(
                    payment.notes!,
                    style: const TextStyle(
                      fontFamily: 'Cairo',
                      fontSize: AppDimensions.fontXS,
                      color: AppColors.textHint,
                    ),
                  ),
              ],
            ),
          ),
          Text(
            CurrencyUtils.format(payment.amount),
            style: const TextStyle(
              fontFamily: 'Cairo',
              fontSize: AppDimensions.fontXL,
              fontWeight: FontWeight.w700,
              color: AppColors.success,
            ),
          ),
        ],
      ),
    );
  }
}
