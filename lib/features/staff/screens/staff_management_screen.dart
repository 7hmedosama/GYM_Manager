import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_dimensions.dart';
import '../../../core/utils/validators.dart';
import '../../../core/utils/extensions.dart';
import '../../../core/widgets/custom_button.dart';
import '../../../core/widgets/custom_text_field.dart';
import '../../../core/widgets/loading_widget.dart';
import '../../../core/widgets/empty_state_widget.dart';
import '../../../core/widgets/confirmation_dialog.dart';
import '../providers/staff_provider.dart';
import '../widgets/staff_card.dart';
import '../../auth/providers/auth_provider.dart';

class StaffManagementScreen extends StatelessWidget {
  const StaffManagementScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    if (!auth.isOwner) {
      return Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(
          backgroundColor: AppColors.background,
          appBar: AppBar(title: const Text('إدارة الموظفين')),
          body: const Center(
            child: Text(
              'هذه الصفحة مخصصة لمالك الصالة فقط',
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
          title: const Text('إدارة طاقم العمل (الاستقبال)'),
          actions: [
            IconButton(
              icon: const Icon(
                Icons.person_add_alt_1_rounded,
                color: AppColors.accent,
              ),
              tooltip: 'إضافة موظف استقبال',
              onPressed: () => _showAddStaffDialog(context),
            ),
          ],
        ),
        body: Consumer<StaffProvider>(
          builder: (context, provider, _) {
            if (provider.isLoading && provider.staffList.isEmpty) {
              return const Padding(
                padding: EdgeInsets.all(AppDimensions.paddingL),
                child: ShimmerList(),
              );
            }
            if (provider.error != null && provider.staffList.isEmpty) {
              return ErrorStateWidget(message: provider.error!);
            }
            if (provider.staffList.isEmpty) {
              return EmptyStateWidget(
                title: 'لا يوجد موظفو استقبال مسجلون',
                subtitle:
                    'يمكنك إنشاء حسابات لموظفي الاستقبال للبدء في إدارة المشتركين والمدفوعات',
                icon: Icons.badge_outlined,
                actionLabel: 'إنشاء حساب موظف',
                onAction: () => _showAddStaffDialog(context),
              );
            }
            return ListView.builder(
              padding: const EdgeInsets.all(AppDimensions.paddingL),
              itemCount: provider.staffList.length,
              itemBuilder: (context, index) {
                final staff = provider.staffList[index];
                return StaffCard(
                  staff: staff,
                  onToggleActive: (newVal) async {
                    final confirm = await showConfirmationDialog(
                      context,
                      title: newVal ? 'تفعيل الحساب' : 'تعطيل الحساب',
                      message: newVal
                          ? 'هل تريد السماح للموظف بالدخول مرة أخرى؟'
                          : 'هل تريد منع الموظف من تسجيل الدخول؟',
                      isDangerous: !newVal,
                    );
                    if (confirm && context.mounted) {
                      await provider.setStaffActiveStatus(staff.id, newVal);
                    }
                  },
                );
              },
            );
          },
        ),
        floatingActionButton: FloatingActionButton(
          backgroundColor: AppColors.accent,
          onPressed: () => _showAddStaffDialog(context),
          child: const Icon(Icons.add_rounded, color: Colors.white),
        ),
      ),
    );
  }

  void _showAddStaffDialog(BuildContext context) {
    final formKey = GlobalKey<FormState>();
    final nameCtrl = TextEditingController();
    final emailCtrl = TextEditingController();
    final passCtrl = TextEditingController();
    bool isLoading = false;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setState) => Directionality(
          textDirection: TextDirection.rtl,
          child: AlertDialog(
            backgroundColor: AppColors.cardBackground,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppDimensions.radiusXL),
            ),
            title: const Text(
              'إنشاء حساب موظف استقبال',
              style: TextStyle(
                fontFamily: 'Cairo',
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            content: SingleChildScrollView(
              child: Form(
                key: formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CustomTextField(
                      controller: nameCtrl,
                      label: 'اسم الموظف *',
                      hint: 'الاسم ثلاثي',
                      prefixIcon: Icons.person_outline_rounded,
                      validator: Validators.name,
                    ),
                    const SizedBox(height: 14),
                    CustomTextField(
                      controller: emailCtrl,
                      label: 'البريد الإلكتروني *',
                      hint: 'staff@gym.com',
                      prefixIcon: Icons.email_outlined,
                      keyboardType: TextInputType.emailAddress,
                      validator: Validators.email,
                    ),
                    const SizedBox(height: 14),
                    CustomTextField(
                      controller: passCtrl,
                      label: 'كلمة المرور *',
                      hint: '8 أحرف على الأقل',
                      prefixIcon: Icons.lock_outline_rounded,
                      obscureText: true,
                      validator: Validators.password,
                    ),
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: isLoading ? null : () => Navigator.pop(ctx),
                child: const Text(
                  'إلغاء',
                  style: TextStyle(
                    fontFamily: 'Cairo',
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
              CustomButton(
                label: 'إنشاء الحساب',
                isLoading: isLoading,
                width: 140,
                onPressed: () async {
                  if (!formKey.currentState!.validate()) return;
                  setState(() => isLoading = true);
                  try {
                    await ctx.read<StaffProvider>().createReceptionist(
                      email: emailCtrl.text.trim(),
                      password: passCtrl.text,
                      name: nameCtrl.text.trim(),
                    );
                    if (ctx.mounted) {
                      Navigator.pop(ctx);
                      ctx.showSnackBar(
                        'تم إنشاء حساب الموظف بنجاح',
                        isSuccess: true,
                      );
                    }
                  } catch (e) {
                    setState(() => isLoading = false);
                    if (ctx.mounted) {
                      ctx.showSnackBar(
                        'فشل إنشاء الحساب: ${e.toString()}',
                        isError: true,
                      );
                    }
                  }
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
