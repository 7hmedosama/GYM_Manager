import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_dimensions.dart';
import '../../../core/routing/route_names.dart';
import '../../../core/widgets/confirmation_dialog.dart';
import '../../auth/providers/auth_provider.dart';
import '../../../services/notifications_service.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final user = auth.currentUser;

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(title: const Text('الإعدادات والصلاحيات')),
        body: ListView(
          padding: const EdgeInsets.all(AppDimensions.paddingL),
          children: [
            _buildUserProfileCard(user, auth),
            const SizedBox(height: AppDimensions.paddingXL),
            _buildPermissionsCard(auth.isOwner),
            const SizedBox(height: AppDimensions.paddingXL),
            if (auth.isOwner) ...[
              _buildOwnerSettingsCard(context),
              const SizedBox(height: AppDimensions.paddingXL),
            ],
            _buildNotificationCard(context),
            const SizedBox(height: AppDimensions.paddingXL),
            _buildAppInfoCard(),
            const SizedBox(height: AppDimensions.paddingXXL),
            _buildLogoutButton(context, auth),
            const SizedBox(height: AppDimensions.paddingXXXL),
          ],
        ),
      ),
    );
  }

  Widget _buildUserProfileCard(user, AuthProvider auth) {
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
            width: 60,
            height: 60,
            decoration: BoxDecoration(
              color: AppColors.accent.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(AppDimensions.radiusXL),
              border: Border.all(
                color: AppColors.accent.withValues(alpha: 0.3),
              ),
            ),
            child: const Icon(
              Icons.person_rounded,
              color: AppColors.accent,
              size: 32,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  user?.name ?? 'المستخدم',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontFamily: 'Cairo',
                    fontSize: AppDimensions.fontL,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                Text(
                  user?.email ?? '',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontFamily: 'Cairo',
                    fontSize: AppDimensions.fontS,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 4),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: (auth.isOwner ? AppColors.accent : AppColors.info)
                        .withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(AppDimensions.radiusS),
                  ),
                  child: Text(
                    auth.isOwner
                        ? 'المالك (صلاحيات كاملة)'
                        : 'الاستقبال (صلاحيات محددة)',
                    style: TextStyle(
                      fontFamily: 'Cairo',
                      fontSize: AppDimensions.fontXS,
                      color: auth.isOwner ? AppColors.accent : AppColors.info,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPermissionsCard(bool isOwner) {
    // Exactly mirrors the permissions table from the user's uploaded spec image
    final permissions = [
      {'title': 'عرض Dashboard', 'owner': true, 'reception': true},
      {'title': 'إضافة عضو', 'owner': true, 'reception': true},
      {'title': 'تعديل بيانات عضو', 'owner': true, 'reception': true},
      {'title': 'إضافة اشتراك وتجديد', 'owner': true, 'reception': true},
      {'title': 'تسجيل المدفوعات', 'owner': true, 'reception': true},
      {'title': 'عرض الأرباح والتقارير', 'owner': true, 'reception': false},
      {'title': 'إضافة المصروفات', 'owner': true, 'reception': false},
      {'title': 'إدارة الموظفين', 'owner': true, 'reception': false},
    ];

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
            children: [
              const Icon(
                Icons.shield_outlined,
                color: AppColors.accent,
                size: 20,
              ),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'جدول الصلاحيات (Roles & Permissions)',
                  style: TextStyle(
                    fontFamily: 'Cairo',
                    fontSize: AppDimensions.fontM,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          LayoutBuilder(
            builder: (context, constraints) {
              return SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                child: ConstrainedBox(
                  constraints: BoxConstraints(minWidth: constraints.maxWidth),
                  child: Table(
                    defaultVerticalAlignment: TableCellVerticalAlignment.middle,
                    columnWidths: const {
                      0: FlexColumnWidth(3.4),
                      1: FixedColumnWidth(66),
                      2: FixedColumnWidth(76),
                    },
            children: [
              TableRow(
                decoration: const BoxDecoration(
                  border: Border(
                    bottom: BorderSide(color: AppColors.border, width: 1),
                  ),
                ),
                children: [
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 8),
                    child: Text(
                      'الوظيفة',
                      style: TextStyle(
                        fontFamily: 'Cairo',
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textHint,
                      ),
                    ),
                  ),
                  Center(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          'المالك',
                          style: TextStyle(
                            fontFamily: 'Cairo',
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: isOwner
                                ? AppColors.accent
                                : AppColors.textHint,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const Center(
                    child: Padding(
                      padding: EdgeInsets.symmetric(vertical: 8),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          'الاستقبال',
                          style: TextStyle(
                            fontFamily: 'Cairo',
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textHint,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              ...permissions.map(
                (p) => TableRow(
                  decoration: const BoxDecoration(
                    border: Border(
                      bottom: BorderSide(color: AppColors.border, width: 0.5),
                    ),
                  ),
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Text(
                        p['title'] as String,
                        style: const TextStyle(
                          fontFamily: 'Cairo',
                          fontSize: 12,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                    Center(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: Icon(
                          (p['owner'] as bool)
                              ? Icons.check_circle_rounded
                              : Icons.cancel_rounded,
                          color: (p['owner'] as bool)
                              ? AppColors.success
                              : AppColors.error,
                          size: 16,
                        ),
                      ),
                    ),
                    Center(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: Icon(
                          (p['reception'] as bool)
                              ? Icons.check_circle_rounded
                              : Icons.cancel_rounded,
                          color: (p['reception'] as bool)
                              ? AppColors.success
                              : AppColors.error,
                          size: 16,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    },
  ),
  const SizedBox(height: 8),
          const Text(
            'ملاحظة: موظف الاستقبال يقدر يشوف حالة اشتراك العضو، لكن مش هيقدر يشوف إجمالي أرباح الجيم أو التقارير المالية.',
            style: TextStyle(
              fontFamily: 'Cairo',
              fontSize: 11,
              color: AppColors.textHint,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOwnerSettingsCard(BuildContext context) {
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
            'أدوات المالك',
            style: TextStyle(
              fontFamily: 'Cairo',
              fontSize: AppDimensions.fontM,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 10),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.badge_outlined, color: AppColors.accent),
            title: const Text(
              'إدارة الموظفين (طاقم الاستقبال)',
              style: TextStyle(
                fontFamily: 'Cairo',
                fontSize: AppDimensions.fontM,
              ),
            ),
            subtitle: const Text(
              'إنشاء حسابات الاستقبال، وتفعيلها أو تعطيلها',
              style: TextStyle(
                fontFamily: 'Cairo',
                fontSize: 11,
                color: AppColors.textHint,
              ),
            ),
            trailing: const Icon(
              Icons.arrow_forward_ios_rounded,
              size: 14,
              color: AppColors.textHint,
            ),
            onTap: () =>
                Navigator.pushNamed(context, RouteNames.staffManagement),
          ),
          const Divider(color: AppColors.border),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(
              Icons.receipt_long_rounded,
              color: AppColors.error,
            ),
            title: const Text(
              'المصروفات التشغيلية',
              style: TextStyle(
                fontFamily: 'Cairo',
                fontSize: AppDimensions.fontM,
              ),
            ),
            subtitle: const Text(
              'تسجيل ومتابعة مصاريف الكهرباء والإيجار والصيانة',
              style: TextStyle(
                fontFamily: 'Cairo',
                fontSize: 11,
                color: AppColors.textHint,
              ),
            ),
            trailing: const Icon(
              Icons.arrow_forward_ios_rounded,
              size: 14,
              color: AppColors.textHint,
            ),
            onTap: () => Navigator.pushNamed(context, RouteNames.expenses),
          ),
          const Divider(color: AppColors.border),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(
              Icons.bar_chart_rounded,
              color: AppColors.success,
            ),
            title: const Text(
              'التقارير المالية المفصلة',
              style: TextStyle(
                fontFamily: 'Cairo',
                fontSize: AppDimensions.fontM,
              ),
            ),
            subtitle: const Text(
              'صافي التدفق النقدي والأرباح والرسوم البيانية',
              style: TextStyle(
                fontFamily: 'Cairo',
                fontSize: 11,
                color: AppColors.textHint,
              ),
            ),
            trailing: const Icon(
              Icons.arrow_forward_ios_rounded,
              size: 14,
              color: AppColors.textHint,
            ),
            onTap: () =>
                Navigator.pushNamed(context, RouteNames.financialReports),
          ),
        ],
      ),
    );
  }

  Widget _buildNotificationCard(BuildContext context) {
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
            'إشعارات النظام',
            style: TextStyle(
              fontFamily: 'Cairo',
              fontSize: AppDimensions.fontM,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(
              Icons.notifications_active_outlined,
              color: AppColors.warning,
            ),
            title: const Text(
              'فحص صلاحية الإشعارات والربط',
              style: TextStyle(
                fontFamily: 'Cairo',
                fontSize: AppDimensions.fontM,
              ),
            ),
            subtitle: const Text(
              'طلب إذن الإشعارات وإعادة التسجيل بـ FCM',
              style: TextStyle(
                fontFamily: 'Cairo',
                fontSize: 11,
                color: AppColors.textHint,
              ),
            ),
            trailing: const Icon(
              Icons.refresh_rounded,
              size: 20,
              color: AppColors.accent,
            ),
            onTap: () async {
              final notif = NotificationsService();
              await notif.requestPermission();
              final token = await notif.getFCMToken();
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      token != null
                          ? 'تم تفعيل الإشعارات بنجاح'
                          : 'لم يتم الحصول على رمز FCM، تحقق من إعداد Firebase',
                      style: const TextStyle(fontFamily: 'Cairo'),
                    ),
                    backgroundColor: token != null
                        ? AppColors.success
                        : AppColors.warning,
                  ),
                );
              }
            },
          ),
        ],
      ),
    );
  }

  Widget _buildAppInfoCard() {
    return Container(
      padding: const EdgeInsets.all(AppDimensions.paddingL),
      decoration: BoxDecoration(
        color: AppColors.cardBackground,
        borderRadius: BorderRadius.circular(AppDimensions.radiusL),
        border: Border.all(color: AppColors.border),
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'حول التطبيق',
            style: TextStyle(
              fontFamily: 'Cairo',
              fontSize: AppDimensions.fontM,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  'الإصدار',
                  style: TextStyle(
                    fontFamily: 'Cairo',
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '1.0.0 (إنتاجي)',
                style: TextStyle(
                  fontFamily: 'Cairo',
                  color: AppColors.accent,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  'العملة المعتمدة',
                  style: TextStyle(
                    fontFamily: 'Cairo',
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                'الجنيه المصري (EGP)',
                style: TextStyle(
                  fontFamily: 'Cairo',
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
          SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  'المنطقة الزمنية',
                  style: TextStyle(
                    fontFamily: 'Cairo',
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                'Africa/Cairo',
                style: TextStyle(
                  fontFamily: 'Cairo',
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildLogoutButton(BuildContext context, AuthProvider auth) {
    return ElevatedButton.icon(
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColors.error.withValues(alpha: 0.15),
        foregroundColor: AppColors.error,
        side: const BorderSide(color: AppColors.error),
        elevation: 0,
        minimumSize: const Size(double.infinity, AppDimensions.buttonHeight),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppDimensions.radiusM),
        ),
      ),
      onPressed: () async {
        final confirm = await showConfirmationDialog(
          context,
          title: 'تسجيل الخروج',
          message: 'هل أنت متأكد من رغبتك في تسجيل الخروج من التطبيق؟',
          isDangerous: true,
        );
        if (confirm && context.mounted) {
          await auth.signOut();
          Navigator.pushNamedAndRemoveUntil(
            context,
            RouteNames.login,
            (_) => false,
          );
        }
      },
      icon: const Icon(Icons.logout_rounded, size: 20),
      label: const Text(
        'تسجيل الخروج من الحساب',
        style: TextStyle(fontFamily: 'Cairo', fontWeight: FontWeight.w700),
      ),
    );
  }
}
