import 'package:flutter/material.dart';
import '../constants/app_colors.dart';
import '../../features/auth/screens/login_screen.dart';
import '../../features/dashboard/screens/dashboard_screen.dart';
import '../../features/members/screens/members_list_screen.dart';
import '../../features/members/screens/add_edit_member_screen.dart';
import '../../features/members/screens/member_details_screen.dart';
import '../../features/subscriptions/screens/subscriptions_screen.dart';
import '../../features/subscriptions/screens/create_subscription_screen.dart';
import '../../features/payments/screens/payments_screen.dart';
import '../../features/payments/screens/add_payment_screen.dart';
import '../../features/expenses/screens/expenses_screen.dart';
import '../../features/expenses/screens/add_edit_expense_screen.dart';
import '../../features/reports/screens/financial_reports_screen.dart';
import '../../features/notifications/screens/notifications_screen.dart';
import '../../features/staff/screens/staff_management_screen.dart';
import '../../features/settings/screens/settings_screen.dart';
import 'route_names.dart';

class AppRouter {
  static Route<dynamic> onGenerateRoute(RouteSettings settings) {
    switch (settings.name) {
      case RouteNames.login:
        return _buildRoute(const LoginScreen(), settings);

      case RouteNames.dashboard:
        return _buildRoute(const DashboardScreen(), settings);

      case RouteNames.membersList:
        return _buildRoute(const MembersListScreen(), settings);

      case RouteNames.addMember:
        return _buildRoute(const AddEditMemberScreen(), settings);

      case RouteNames.editMember:
        String? memberId;
        if (settings.arguments is String) {
          memberId = settings.arguments as String;
        } else if (settings.arguments is Map) {
          memberId = (settings.arguments as Map)['memberId'] as String?;
        }
        return _buildRoute(AddEditMemberScreen(memberId: memberId), settings);

      case RouteNames.memberDetails:
        String memberId = '';
        if (settings.arguments is String) {
          memberId = settings.arguments as String;
        } else if (settings.arguments is Map) {
          memberId = ((settings.arguments as Map)['memberId'] ?? '') as String;
        }
        return _buildRoute(MemberDetailsScreen(memberId: memberId), settings);

      case RouteNames.subscriptions:
        return _buildRoute(const SubscriptionsScreen(), settings);

      case RouteNames.createSubscription:
        String? memberId;
        String? renewId;
        if (settings.arguments is Map) {
          final map = settings.arguments as Map;
          memberId = map['memberId'] as String?;
          renewId = map['renewFromSubscriptionId'] as String?;
        }
        return _buildRoute(
          CreateSubscriptionScreen(
            memberId: memberId,
            renewFromSubscriptionId: renewId,
          ),
          settings,
        );

      case RouteNames.payments:
        return _buildRoute(const PaymentsScreen(), settings);

      case RouteNames.addPayment:
        String? subId;
        String? memberId;
        if (settings.arguments is Map) {
          final map = settings.arguments as Map;
          subId = map['subscriptionId'] as String?;
          memberId = map['memberId'] as String?;
        }
        return _buildRoute(
          AddPaymentScreen(subscriptionId: subId, memberId: memberId),
          settings,
        );

      case RouteNames.expenses:
        return _buildRoute(const ExpensesScreen(), settings);

      case RouteNames.addEditExpense:
        String? expId;
        if (settings.arguments is String) {
          expId = settings.arguments as String;
        } else if (settings.arguments is Map) {
          expId = (settings.arguments as Map)['expenseId'] as String?;
        }
        return _buildRoute(AddEditExpenseScreen(expenseId: expId), settings);

      case RouteNames.financialReports:
        return _buildRoute(const FinancialReportsScreen(), settings);

      case RouteNames.notifications:
        return _buildRoute(const NotificationsScreen(), settings);

      case RouteNames.staffManagement:
        return _buildRoute(const StaffManagementScreen(), settings);

      case RouteNames.settings:
        return _buildRoute(const SettingsScreen(), settings);

      default:
        return _buildRoute(
          Scaffold(
            backgroundColor: AppColors.background,
            body: Center(
              child: Text(
                'الصفحة غير موجودة: ${settings.name}',
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontFamily: 'Cairo',
                ),
              ),
            ),
          ),
          settings,
        );
    }
  }

  static MaterialPageRoute _buildRoute(Widget page, RouteSettings settings) {
    return MaterialPageRoute(builder: (_) => page, settings: settings);
  }
}
