import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:fl_chart/fl_chart.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_dimensions.dart';
import '../../../core/utils/date_utils.dart';
import '../../../core/utils/currency_utils.dart';
import '../../../core/widgets/loading_widget.dart';
import '../../../core/widgets/empty_state_widget.dart';
import '../providers/reports_provider.dart';
import '../../auth/providers/auth_provider.dart';
import '../../members/providers/members_provider.dart';

class FinancialReportsScreen extends StatefulWidget {
  const FinancialReportsScreen({super.key});

  @override
  State<FinancialReportsScreen> createState() => _FinancialReportsScreenState();
}

class _FinancialReportsScreenState extends State<FinancialReportsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<ReportsProvider>().loadReport();
    });
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    if (!auth.isOwner) {
      return Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(
          backgroundColor: AppColors.background,
          appBar: AppBar(title: const Text('التقارير المالية')),
          body: const Center(
            child: Text(
              'عفواً، لا يملك موظف الاستقبال صلاحية الاطلاع على التقارير المالية',
              textAlign: TextAlign.center,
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
          title: const Text('التقارير المالية والأرباح'),
          actions: [
            IconButton(
              icon: const Icon(Icons.refresh_rounded),
              onPressed: () => context.read<ReportsProvider>().loadReport(),
            ),
          ],
        ),
        body: Consumer<ReportsProvider>(
          builder: (context, provider, _) {
            return ListView(
              padding: const EdgeInsets.all(AppDimensions.paddingL),
              children: [
                _buildPeriodFilter(provider),
                const SizedBox(height: AppDimensions.paddingL),
                if (provider.isLoading)
                  const ShimmerList(count: 4, itemHeight: 90)
                else if (provider.error != null)
                  ErrorStateWidget(
                    message: provider.error!,
                    onRetry: () => provider.loadReport(),
                  )
                else ...[
                  _buildSummaryCards(provider),
                  const SizedBox(height: AppDimensions.paddingXL),
                  if (provider.monthlyRevenue.isNotEmpty)
                    _buildChartSection(provider),
                  const SizedBox(height: AppDimensions.paddingXL),
                  _buildTransactionsList(provider),
                ],
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildPeriodFilter(ReportsProvider provider) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          _buildFilterChip('اليوم', ReportFilterPeriod.today, provider),
          const SizedBox(width: 8),
          _buildFilterChip('هذا الشهر', ReportFilterPeriod.thisMonth, provider),
          const SizedBox(width: 8),
          _buildFilterChip('هذا العام', ReportFilterPeriod.thisYear, provider),
          const SizedBox(width: 8),
          _buildCustomRangeChip(provider),
        ],
      ),
    );
  }

  Widget _buildFilterChip(
    String label,
    ReportFilterPeriod period,
    ReportsProvider provider,
  ) {
    final isSelected = provider.period == period;
    return ChoiceChip(
      label: Text(
        label,
        style: TextStyle(
          fontFamily: 'Cairo',
          color: isSelected ? Colors.white : AppColors.textSecondary,
          fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
        ),
      ),
      selected: isSelected,
      selectedColor: AppColors.accent,
      backgroundColor: AppColors.cardBackground,
      onSelected: (_) => provider.setPeriod(period),
    );
  }

  Widget _buildCustomRangeChip(ReportsProvider provider) {
    final isSelected = provider.period == ReportFilterPeriod.custom;
    return ActionChip(
      avatar: const Icon(
        Icons.date_range_rounded,
        size: 16,
        color: AppColors.accent,
      ),
      label: Text(
        isSelected
            ? '${AppDateUtils.formatDate(provider.startDate)} - ${AppDateUtils.formatDate(provider.endDate)}'
            : 'نطاق مخصص',
        style: TextStyle(
          fontFamily: 'Cairo',
          color: isSelected ? AppColors.accent : AppColors.textSecondary,
          fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
        ),
      ),
      backgroundColor: isSelected
          ? AppColors.accent.withValues(alpha: 0.15)
          : AppColors.cardBackground,
      side: BorderSide(color: isSelected ? AppColors.accent : AppColors.border),
      onPressed: () async {
        final picked = await showDateRangePicker(
          context: context,
          firstDate: DateTime(2020),
          lastDate: DateTime(2030),
          initialDateRange: DateTimeRange(
            start: provider.startDate,
            end: provider.endDate,
          ),
          builder: (context, child) => Theme(
            data: ThemeData.dark().copyWith(
              colorScheme: const ColorScheme.dark(primary: AppColors.accent),
            ),
            child: child!,
          ),
        );
        if (picked != null) {
          provider.setPeriod(
            ReportFilterPeriod.custom,
            customStart: picked.start,
            customEnd: picked.end,
          );
        }
      },
    );
  }

  Widget _buildSummaryCards(ReportsProvider provider) {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _MetricCard(
                title: 'الإيرادات المحصلة فعلياً',
                value: CurrencyUtils.format(provider.revenue),
                subtitle: 'المبالغ النقدية المقبوضة',
                icon: Icons.arrow_downward_rounded,
                color: AppColors.success,
              ),
            ),
            const SizedBox(width: AppDimensions.paddingM),
            Expanded(
              child: _MetricCard(
                title: 'المصروفات التشغيلية',
                value: CurrencyUtils.format(provider.expenses),
                subtitle: 'فواتير وصيانة ورواتب',
                icon: Icons.arrow_upward_rounded,
                color: AppColors.error,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppDimensions.paddingM),
        Row(
          children: [
            Expanded(
              child: _MetricCard(
                title: 'صافي التدفق النقدي',
                value: CurrencyUtils.format(provider.netCashFlow),
                subtitle: 'الإيرادات المحصلة - المصروفات',
                icon: Icons.account_balance_wallet_rounded,
                color: provider.netCashFlow >= 0
                    ? AppColors.success
                    : AppColors.error,
              ),
            ),
            const SizedBox(width: AppDimensions.paddingM),
            Expanded(
              child: _MetricCard(
                title: 'أرصدة متبقية غير محصلة',
                value: CurrencyUtils.format(provider.unpaidBalance),
                subtitle: 'ديون واشتراكات مجزأة',
                icon: Icons.pending_actions_rounded,
                color: AppColors.warning,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildChartSection(ReportsProvider provider) {
    final maxY = provider.monthlyRevenue.fold(0.0, (double prev, elem) {
      final amt = (elem['amount'] as num).toDouble();
      return amt > prev ? amt : prev;
    });
    final effectiveMaxY = maxY == 0 ? 100.0 : maxY * 1.25;

    return Container(
      padding: const EdgeInsets.all(AppDimensions.paddingL),
      decoration: BoxDecoration(
        color: AppColors.cardBackground,
        borderRadius: BorderRadius.circular(AppDimensions.radiusL),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'مقارنة الإيرادات الشهرية',
            style: TextStyle(
              fontFamily: 'Cairo',
              fontSize: AppDimensions.fontL,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 200,
            child: BarChart(
              BarChartData(
                maxY: effectiveMaxY,
                barTouchData: BarTouchData(
                  touchTooltipData: BarTouchTooltipData(
                    getTooltipItem: (group, groupIndex, rod, rodIndex) {
                      final month =
                          provider.monthlyRevenue[group.x.toInt()]['month']
                              as DateTime;
                      return BarTooltipItem(
                        '${month.month}/${month.year}\n${CurrencyUtils.format(rod.toY)}',
                        const TextStyle(
                          fontFamily: 'Cairo',
                          color: Colors.white,
                          fontSize: 12,
                        ),
                      );
                    },
                  ),
                ),
                titlesData: FlTitlesData(
                  show: true,
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      getTitlesWidget: (value, meta) {
                        final idx = value.toInt();
                        if (idx < 0 || idx >= provider.monthlyRevenue.length)
                          return const SizedBox();
                        final month =
                            provider.monthlyRevenue[idx]['month'] as DateTime;
                        return Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Text(
                            '${month.month}م',
                            style: const TextStyle(
                              fontFamily: 'Cairo',
                              fontSize: 10,
                              color: AppColors.textHint,
                            ),
                          ),
                        );
                      },
                      reservedSize: 26,
                    ),
                  ),
                  leftTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  topTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                  rightTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: false),
                  ),
                ),
                borderData: FlBorderData(show: false),
                gridData: const FlGridData(show: false),
                barGroups: provider.monthlyRevenue.asMap().entries.map((entry) {
                  final amount = (entry.value['amount'] as num).toDouble();
                  return BarChartGroupData(
                    x: entry.key,
                    barRods: [
                      BarChartRodData(
                        toY: amount,
                        color: AppColors.accent,
                        width: 22,
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(6),
                        ),
                      ),
                    ],
                  );
                }).toList(),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTransactionsList(ReportsProvider provider) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'سجل المعاملات في الفترة المحددة',
          style: TextStyle(
            fontFamily: 'Cairo',
            fontSize: AppDimensions.fontL,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 10),
        if (provider.periodPayments.isEmpty && provider.periodExpenses.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 24),
            child: Center(
              child: Text(
                'لا توجد معاملات مسجلة في هذه الفترة',
                style: TextStyle(
                  fontFamily: 'Cairo',
                  color: AppColors.textHint,
                ),
              ),
            ),
          )
        else ...[
          ...provider.periodPayments.map((p) {
            String memberName = p.memberName.trim();
            if (memberName.isEmpty && p.memberId.isNotEmpty) {
              memberName =
                  context.watch<MembersProvider>().getMemberName(p.memberId);
            }

            return Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.all(AppDimensions.paddingM),
              decoration: BoxDecoration(
                color: AppColors.cardBackground,
                borderRadius: BorderRadius.circular(AppDimensions.radiusM),
                border: Border.all(color: AppColors.border),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.arrow_downward_rounded,
                    color: AppColors.success,
                    size: 20,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'دفعة اشتراك (${p.method.name})',
                          style: const TextStyle(
                            fontFamily: 'Cairo',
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
                                size: 13,
                                color: AppColors.accent,
                              ),
                              const SizedBox(width: 4),
                              Expanded(
                                child: Text(
                                  memberName,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontFamily: 'Cairo',
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.accent,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                        const SizedBox(height: 2),
                        Text(
                          AppDateUtils.formatDate(p.paymentDate),
                          style: const TextStyle(
                            fontFamily: 'Cairo',
                            fontSize: 11,
                            color: AppColors.textHint,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    '+${CurrencyUtils.format(p.amount)}',
                    style: const TextStyle(
                      fontFamily: 'Cairo',
                      fontWeight: FontWeight.w700,
                      color: AppColors.success,
                    ),
                  ),
                ],
              ),
            );
          }),
          ...provider.periodExpenses.map(
            (e) => Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.all(AppDimensions.paddingM),
              decoration: BoxDecoration(
                color: AppColors.cardBackground,
                borderRadius: BorderRadius.circular(AppDimensions.radiusM),
                border: Border.all(color: AppColors.border),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.arrow_upward_rounded,
                    color: AppColors.error,
                    size: 20,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          e.title,
                          style: const TextStyle(
                            fontFamily: 'Cairo',
                            color: AppColors.textPrimary,
                          ),
                        ),
                        Text(
                          AppDateUtils.formatDate(e.date),
                          style: const TextStyle(
                            fontFamily: 'Cairo',
                            fontSize: 11,
                            color: AppColors.textHint,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    '-${CurrencyUtils.format(e.amount)}',
                    style: const TextStyle(
                      fontFamily: 'Cairo',
                      fontWeight: FontWeight.w700,
                      color: AppColors.error,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _MetricCard extends StatelessWidget {
  final String title;
  final String value;
  final String subtitle;
  final IconData icon;
  final Color color;

  const _MetricCard({
    required this.title,
    required this.value,
    required this.subtitle,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppDimensions.paddingL),
      decoration: BoxDecoration(
        color: AppColors.cardBackground,
        borderRadius: BorderRadius.circular(AppDimensions.radiusL),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(AppDimensions.radiusM),
                ),
                child: Icon(icon, color: color, size: 20),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            value,
            style: TextStyle(
              fontFamily: 'Cairo',
              fontSize: AppDimensions.fontXL,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            title,
            style: const TextStyle(
              fontFamily: 'Cairo',
              fontSize: AppDimensions.fontXS,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            subtitle,
            style: const TextStyle(
              fontFamily: 'Cairo',
              fontSize: 10,
              color: AppColors.textHint,
            ),
          ),
        ],
      ),
    );
  }
}
