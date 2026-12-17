import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:fl_chart/fl_chart.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_dimensions.dart';
import '../../../core/routing/route_names.dart';
import '../../../core/utils/currency_utils.dart';
import '../../../core/utils/date_utils.dart';
import '../../../core/widgets/loading_widget.dart';
import '../../../core/widgets/stat_card.dart';
import '../providers/dashboard_provider.dart';
import '../../auth/providers/auth_provider.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  int _selectedNavIndex = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<DashboardProvider>().loadStats();
    });
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          title: Column(
            children: [
              const Text(
                'مدير الصالة',
                style: TextStyle(
                  fontFamily: 'Cairo',
                  fontSize: AppDimensions.fontXL,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                '${auth.currentUser?.name ?? ''} (${auth.isOwner ? 'المالك' : 'الاستقبال'})',
                style: const TextStyle(
                  fontFamily: 'Cairo',
                  fontSize: AppDimensions.fontXS,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
          actions: [
            IconButton(
              icon: const Icon(Icons.notifications_outlined),
              onPressed: () =>
                  Navigator.pushNamed(context, RouteNames.notifications),
            ),
            IconButton(
              icon: const Icon(Icons.logout_rounded, color: AppColors.error),
              onPressed: () => _confirmLogout(context),
            ),
          ],
        ),
        body: RefreshIndicator(
          color: AppColors.accent,
          onRefresh: () => context.read<DashboardProvider>().loadStats(),
          child: Consumer<DashboardProvider>(
            builder: (context, provider, _) {
              if (provider.isLoading && provider.stats == null) {
                return const Padding(
                  padding: EdgeInsets.all(AppDimensions.paddingL),
                  child: ShimmerList(count: 4, itemHeight: 90),
                );
              }

              if (provider.error != null && provider.stats == null) {
                return Center(
                  child: SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(AppDimensions.paddingXXL),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(
                          Icons.error_outline_rounded,
                          color: AppColors.error,
                          size: 48,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          provider.error!,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontFamily: 'Cairo',
                            color: AppColors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 16),
                        ElevatedButton(
                          onPressed: () => provider.loadStats(),
                          child: const Text(
                            'إعادة المحاولة',
                            style: TextStyle(fontFamily: 'Cairo'),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }

              final stats = provider.stats;
              if (stats == null) return const SizedBox();

              return ListView(
                padding: const EdgeInsets.all(AppDimensions.paddingL),
                children: [
                  _buildGreeting(auth),
                  const SizedBox(height: AppDimensions.paddingXL),
                  _buildMemberStats(stats, context),
                  if (auth.isOwner) ...[
                    const SizedBox(height: AppDimensions.paddingXL),
                    _buildFinancialStats(stats, context),
                    const SizedBox(height: AppDimensions.paddingXL),
                    if (stats.monthlyRevenue != null &&
                        stats.monthlyRevenue!.isNotEmpty)
                      _buildRevenueChart(stats.monthlyRevenue!),
                  ],
                  const SizedBox(height: AppDimensions.paddingXXL),
                  _buildQuickActions(auth, context),
                  const SizedBox(height: AppDimensions.paddingXXXL),
                ],
              );
            },
          ),
        ),
        bottomNavigationBar: _buildBottomNav(auth),
      ),
    );
  }

  double _getCardAspectRatio(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    if (width < 350) return 0.88;
    if (width < 420) return 0.92;
    if (width < 600) return 0.98;
    return 1.25;
  }

  Widget _buildGreeting(AuthProvider auth) {
    final hour = DateTime.now().hour;
    String greeting;
    if (hour < 12) {
      greeting = 'صباح الخير';
    } else if (hour < 17) {
      greeting = 'مساء الخير';
    } else {
      greeting = 'مساء النور';
    }
    return Container(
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
              color: AppColors.accent.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(AppDimensions.radiusM),
            ),
            child: const Icon(
              Icons.fitness_center_rounded,
              color: AppColors.accent,
              size: 28,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$greeting، ${auth.currentUser?.name ?? "مستخدم"}',
                  style: const TextStyle(
                    fontFamily: 'Cairo',
                    fontSize: AppDimensions.fontL,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                Text(
                  AppDateUtils.formatDateLong(DateTime.now()),
                  style: const TextStyle(
                    fontFamily: 'Cairo',
                    fontSize: AppDimensions.fontXS,
                    color: AppColors.textHint,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMemberStats(DashboardStats stats, BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'إحصائيات الأعضاء والاشتراكات',
          style: TextStyle(
            fontFamily: 'Cairo',
            fontSize: AppDimensions.fontL,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: AppDimensions.paddingM),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisSpacing: AppDimensions.paddingM,
          mainAxisSpacing: AppDimensions.paddingM,
          childAspectRatio: _getCardAspectRatio(context),
          children: [
            StatCard(
              title: 'إجمالي الأعضاء',
              value: '${stats.totalMembers}',
              icon: Icons.people_rounded,
              iconColor: AppColors.accent,
              onTap: () => Navigator.pushNamed(context, RouteNames.membersList),
            ),
            StatCard(
              title: 'الأعضاء النشطون',
              value: '${stats.activeMembers}',
              icon: Icons.person_rounded,
              iconColor: AppColors.success,
              onTap: () => Navigator.pushNamed(context, RouteNames.membersList),
            ),
            StatCard(
              title: 'ينتهي قريباً (7 أيام)',
              value: '${stats.expiringSoon}',
              icon: Icons.warning_amber_rounded,
              iconColor: AppColors.warning,
              onTap: () =>
                  Navigator.pushNamed(context, RouteNames.subscriptions),
            ),
            StatCard(
              title: 'اشتراكات منتهية',
              value: '${stats.expiredCount}',
              icon: Icons.cancel_outlined,
              iconColor: AppColors.error,
              onTap: () =>
                  Navigator.pushNamed(context, RouteNames.subscriptions),
            ),
          ],
        ),
        const SizedBox(height: AppDimensions.paddingM),
        StatCard(
          title: 'أعضاء مسجلون هذا الشهر',
          value: '${stats.newThisMonth}',
          icon: Icons.person_add_outlined,
          iconColor: AppColors.info,
        ),
      ],
    );
  }

  Widget _buildFinancialStats(DashboardStats stats, BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Expanded(
              child: Text(
                'التقارير المالية (الشهر الحالي)',
                style: TextStyle(
                  fontFamily: 'Cairo',
                  fontSize: AppDimensions.fontL,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
            TextButton(
              onPressed: () =>
                  Navigator.pushNamed(context, RouteNames.financialReports),
              child: const Text(
                'عرض الكل',
                style: TextStyle(fontFamily: 'Cairo', color: AppColors.accent),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppDimensions.paddingM),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisSpacing: AppDimensions.paddingM,
          mainAxisSpacing: AppDimensions.paddingM,
          childAspectRatio: _getCardAspectRatio(context),
          children: [
            StatCard(
              title: 'الإيرادات المحصلة',
              value: CurrencyUtils.formatCompact(stats.collectedRevenue ?? 0),
              icon: Icons.trending_up_rounded,
              iconColor: AppColors.success,
              onTap: () => Navigator.pushNamed(context, RouteNames.payments),
            ),
            StatCard(
              title: 'إجمالي المصروفات',
              value: CurrencyUtils.formatCompact(stats.totalExpenses ?? 0),
              icon: Icons.trending_down_rounded,
              iconColor: AppColors.error,
              onTap: () => Navigator.pushNamed(context, RouteNames.expenses),
            ),
            StatCard(
              title: 'صافي التدفق النقدي',
              value: CurrencyUtils.formatCompact(stats.netCashFlow ?? 0),
              icon: Icons.account_balance_wallet_rounded,
              iconColor: (stats.netCashFlow ?? 0) >= 0
                  ? AppColors.success
                  : AppColors.error,
            ),
            StatCard(
              title: 'أرصدة غير مدفوعة',
              value: CurrencyUtils.formatCompact(stats.unpaidBalance ?? 0),
              icon: Icons.money_off_rounded,
              iconColor: AppColors.warning,
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildRevenueChart(List<Map<String, dynamic>> monthlyRevenue) {
    final maxY = monthlyRevenue.fold(0.0, (double prev, elem) {
      final amt = (elem['amount'] as num).toDouble();
      return amt > prev ? amt : prev;
    });
    final effectiveMaxY = maxY == 0 ? 100.0 : maxY * 1.2;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'الإيرادات الشهرية (آخر 6 أشهر)',
          style: TextStyle(
            fontFamily: 'Cairo',
            fontSize: AppDimensions.fontL,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: AppDimensions.paddingM),
        Container(
          height: 220,
          padding: const EdgeInsets.all(AppDimensions.paddingL),
          decoration: BoxDecoration(
            color: AppColors.cardBackground,
            borderRadius: BorderRadius.circular(AppDimensions.radiusL),
            border: Border.all(color: AppColors.border),
          ),
          child: BarChart(
            BarChartData(
              maxY: effectiveMaxY,
              barTouchData: BarTouchData(
                touchTooltipData: BarTouchTooltipData(
                  getTooltipItem: (group, groupIndex, rod, rodIndex) {
                    final month =
                        monthlyRevenue[group.x.toInt()]['month'] as DateTime;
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
                      if (idx < 0 || idx >= monthlyRevenue.length)
                        return const SizedBox();
                      final month = monthlyRevenue[idx]['month'] as DateTime;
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
              barGroups: monthlyRevenue.asMap().entries.map((entry) {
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
    );
  }

  Widget _buildQuickActions(AuthProvider auth, BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'إجراءات سريعة',
          style: TextStyle(
            fontFamily: 'Cairo',
            fontSize: AppDimensions.fontL,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: AppDimensions.paddingM),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            _ActionChip(
              icon: Icons.person_add_alt_1_rounded,
              label: 'إضافة عضو',
              color: AppColors.accent,
              onTap: () => Navigator.pushNamed(context, RouteNames.addMember),
            ),
            _ActionChip(
              icon: Icons.card_membership_rounded,
              label: 'عرض الاشتراكات',
              color: AppColors.info,
              onTap: () =>
                  Navigator.pushNamed(context, RouteNames.subscriptions),
            ),
            if (auth.isOwner) ...[
              _ActionChip(
                icon: Icons.money_off_csred_rounded,
                label: 'إضافة مصروف',
                color: AppColors.error,
                onTap: () =>
                    Navigator.pushNamed(context, RouteNames.addEditExpense),
              ),
              _ActionChip(
                icon: Icons.badge_outlined,
                label: 'إدارة الموظفين',
                color: AppColors.success,
                onTap: () =>
                    Navigator.pushNamed(context, RouteNames.staffManagement),
              ),
            ],
          ],
        ),
      ],
    );
  }

  Widget _buildBottomNav(AuthProvider auth) {
    final List<_NavItem> items = [
      const _NavItem(
        icon: Icons.dashboard_rounded,
        label: 'الرئيسية',
        route: null,
      ),
      const _NavItem(
        icon: Icons.people_rounded,
        label: 'الأعضاء',
        route: RouteNames.membersList,
      ),
      const _NavItem(
        icon: Icons.card_membership_rounded,
        label: 'الاشتراكات',
        route: RouteNames.subscriptions,
      ),
      if (auth.isOwner)
        const _NavItem(
          icon: Icons.bar_chart_rounded,
          label: 'التقارير',
          route: RouteNames.financialReports,
        ),
      const _NavItem(
        icon: Icons.settings_rounded,
        label: 'الإعدادات',
        route: RouteNames.settings,
      ),
    ];

    return Container(
      decoration: const BoxDecoration(
        color: AppColors.cardBackground,
        border: Border(top: BorderSide(color: AppColors.border, width: 1)),
      ),
      child: BottomNavigationBar(
        currentIndex: _selectedNavIndex.clamp(0, items.length - 1),
        onTap: (index) {
          setState(() => _selectedNavIndex = index);
          final route = items[index].route;
          if (route != null) {
            Navigator.pushNamed(context, route);
          }
        },
        items: items
            .map(
              (item) => BottomNavigationBarItem(
                icon: Icon(item.icon),
                label: item.label,
              ),
            )
            .toList(),
      ),
    );
  }

  Future<void> _confirmLogout(BuildContext context) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => Directionality(
        textDirection: TextDirection.rtl,
        child: AlertDialog(
          backgroundColor: AppColors.cardBackground,
          title: const Text(
            'تسجيل الخروج',
            style: TextStyle(fontFamily: 'Cairo', color: AppColors.textPrimary),
          ),
          content: const Text(
            'هل أنت متأكد من تسجيل الخروج؟',
            style: TextStyle(
              fontFamily: 'Cairo',
              color: AppColors.textSecondary,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text(
                'إلغاء',
                style: TextStyle(
                  fontFamily: 'Cairo',
                  color: AppColors.textSecondary,
                ),
              ),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
              onPressed: () => Navigator.pop(context, true),
              child: const Text(
                'تسجيل خروج',
                style: TextStyle(fontFamily: 'Cairo', color: Colors.white),
              ),
            ),
          ],
        ),
      ),
    );
    if (confirm == true && context.mounted) {
      await context.read<AuthProvider>().signOut();
      Navigator.pushNamedAndRemoveUntil(
        context,
        RouteNames.login,
        (_) => false,
      );
    }
  }
}

class _NavItem {
  final IconData icon;
  final String label;
  final String? route;
  const _NavItem({required this.icon, required this.label, this.route});
}

class _ActionChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _ActionChip({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppDimensions.radiusM),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(AppDimensions.radiusM),
          border: Border.all(color: color.withValues(alpha: 0.3)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: color, size: 18),
            const SizedBox(width: 8),
            Text(
              label,
              style: TextStyle(
                fontFamily: 'Cairo',
                fontSize: AppDimensions.fontS,
                fontWeight: FontWeight.w600,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
