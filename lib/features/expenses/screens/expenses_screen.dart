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
import '../models/expense_model.dart';
import '../providers/expenses_provider.dart';
import '../../auth/providers/auth_provider.dart';

class ExpensesScreen extends StatelessWidget {
  const ExpensesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    if (!auth.isOwner) {
      return Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(
          backgroundColor: AppColors.background,
          appBar: AppBar(title: const Text('المصروفات')),
          body: const Center(
            child: Text(
              'هذه الصفحة مخصصة للمالك فقط',
              style: TextStyle(
                fontFamily: 'Cairo',
                color: AppColors.textSecondary,
              ),
            ),
          ),
        ),
      );
    }

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          title: const Text('سجل المصروفات'),
          actions: [
            IconButton(
              icon: const Icon(
                Icons.add_circle_outline_rounded,
                color: AppColors.accent,
              ),
              onPressed: () =>
                  Navigator.pushNamed(context, RouteNames.addEditExpense),
            ),
          ],
        ),
        body: Consumer<ExpensesProvider>(
          builder: (context, provider, _) {
            if (provider.isLoading && provider.expenses.isEmpty) {
              return const Padding(
                padding: EdgeInsets.all(AppDimensions.paddingL),
                child: ShimmerList(),
              );
            }
            if (provider.error != null && provider.expenses.isEmpty) {
              return ErrorStateWidget(message: provider.error!);
            }
            if (provider.expenses.isEmpty) {
              return EmptyStateWidget(
                title: 'لا توجد مصروفات مسجلة',
                subtitle: 'اضغط على + لإضافة مصروف تشغيلي جديد',
                icon: Icons.money_off_csred_rounded,
                actionLabel: 'إضافة مصروف',
                onAction: () =>
                    Navigator.pushNamed(context, RouteNames.addEditExpense),
              );
            }
            return ListView.builder(
              padding: const EdgeInsets.all(AppDimensions.paddingL),
              itemCount: provider.expenses.length,
              itemBuilder: (context, index) {
                final expense = provider.expenses[index];
                return _ExpenseCard(expense: expense);
              },
            );
          },
        ),
        floatingActionButton: FloatingActionButton(
          backgroundColor: AppColors.accent,
          onPressed: () =>
              Navigator.pushNamed(context, RouteNames.addEditExpense),
          child: const Icon(Icons.add_rounded, color: Colors.white),
        ),
      ),
    );
  }
}

class _ExpenseCard extends StatelessWidget {
  final ExpenseModel expense;
  const _ExpenseCard({required this.expense});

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
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.error.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(AppDimensions.radiusM),
            ),
            child: const Icon(
              Icons.receipt_long_rounded,
              color: AppColors.error,
              size: 24,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  expense.title,
                  style: const TextStyle(
                    fontFamily: 'Cairo',
                    fontSize: AppDimensions.fontM,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceVariant,
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        expense.category,
                        style: const TextStyle(
                          fontFamily: 'Cairo',
                          fontSize: 11,
                          color: AppColors.accent,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      AppDateUtils.formatDate(expense.date),
                      style: const TextStyle(
                        fontFamily: 'Cairo',
                        fontSize: AppDimensions.fontXS,
                        color: AppColors.textHint,
                      ),
                    ),
                  ],
                ),
                if (expense.notes != null && expense.notes!.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    expense.notes!,
                    style: const TextStyle(
                      fontFamily: 'Cairo',
                      fontSize: AppDimensions.fontXS,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                CurrencyUtils.format(expense.amount),
                style: const TextStyle(
                  fontFamily: 'Cairo',
                  fontSize: AppDimensions.fontL,
                  fontWeight: FontWeight.w700,
                  color: AppColors.error,
                ),
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    icon: const Icon(
                      Icons.edit_outlined,
                      size: 18,
                      color: AppColors.textHint,
                    ),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                    onPressed: () => Navigator.pushNamed(
                      context,
                      RouteNames.addEditExpense,
                      arguments: {'expenseId': expense.id},
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton(
                    icon: const Icon(
                      Icons.delete_outline_rounded,
                      size: 18,
                      color: AppColors.error,
                    ),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                    onPressed: () async {
                      final confirm = await showConfirmationDialog(
                        context,
                        title: 'حذف المصروف',
                        message: 'هل أنت متأكد من رغبتك في حذف هذا المصروف؟',
                        isDangerous: true,
                      );
                      if (confirm && context.mounted) {
                        await context.read<ExpensesProvider>().deleteExpense(
                          expense.id,
                        );
                      }
                    },
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}
