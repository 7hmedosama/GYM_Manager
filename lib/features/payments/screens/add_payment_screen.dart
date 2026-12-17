import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_dimensions.dart';
import '../../../core/utils/validators.dart';
import '../../../core/utils/extensions.dart';
import '../../../core/widgets/custom_button.dart';
import '../../../core/widgets/custom_text_field.dart';
import '../models/payment_model.dart';
import '../providers/payments_provider.dart';
import '../../auth/providers/auth_provider.dart';

class AddPaymentScreen extends StatefulWidget {
  final String? subscriptionId;
  final String? memberId;
  const AddPaymentScreen({super.key, this.subscriptionId, this.memberId});

  @override
  State<AddPaymentScreen> createState() => _AddPaymentScreenState();
}

class _AddPaymentScreenState extends State<AddPaymentScreen> {
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  final _notesController = TextEditingController();
  PaymentMethod _method = PaymentMethod.cash;
  final DateTime _paymentDate = DateTime.now();
  bool _isLoading = false;

  @override
  void dispose() {
    _amountController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (widget.subscriptionId == null || widget.memberId == null) {
      context.showSnackBar(
        'خطأ: لم يتم تحديد بيانات الاشتراك أو العضو',
        isError: true,
      );
      return;
    }
    setState(() => _isLoading = true);
    try {
      final auth = context.read<AuthProvider>();
      final payment = PaymentModel(
        id: '',
        gymId: auth.gymId,
        memberId: widget.memberId!,
        subscriptionId: widget.subscriptionId!,
        amount: double.parse(_amountController.text.trim()),
        paymentDate: _paymentDate,
        method: _method,
        createdBy: auth.userId,
        notes: _notesController.text.trim(),
        createdAt: DateTime.now(),
      );
      await context.read<PaymentsProvider>().addPayment(payment);
      if (mounted) {
        context.showSnackBar(
          'تم تسجيل الدفعة وتحديث رصيد الاشتراك بنجاح',
          isSuccess: true,
        );
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        context.showSnackBar('حدث خطأ: ${e.toString()}', isError: true);
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(title: const Text('تسجيل دفعة جديدة')),
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(AppDimensions.paddingXXL),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CustomTextField(
                  controller: _amountController,
                  label: 'المبلغ المدفوع (EGP) *',
                  hint: '0',
                  prefixIcon: Icons.payments_outlined,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(
                      RegExp(r'^\d+\.?\d{0,2}'),
                    ),
                  ],
                  validator: Validators.amount,
                  suffixIcon: const Padding(
                    padding: EdgeInsets.all(12),
                    child: Text(
                      'ج.م',
                      style: TextStyle(
                        fontFamily: 'Cairo',
                        color: AppColors.textHint,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: AppDimensions.paddingXL),
                const Text(
                  'طريقة الدفع',
                  style: TextStyle(
                    fontFamily: 'Cairo',
                    fontSize: AppDimensions.fontM,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  children: PaymentMethod.values.map((m) {
                    final isSelected = m == _method;
                    return FilterChip(
                      label: Text(
                        PaymentModel.methodToArabic(m),
                        style: TextStyle(
                          fontFamily: 'Cairo',
                          color: isSelected
                              ? Colors.white
                              : AppColors.textSecondary,
                        ),
                      ),
                      selected: isSelected,
                      onSelected: (_) => setState(() => _method = m),
                      selectedColor: AppColors.accent,
                      backgroundColor: AppColors.cardBackground,
                      checkmarkColor: Colors.white,
                    );
                  }).toList(),
                ),
                const SizedBox(height: AppDimensions.paddingXL),
                CustomTextField(
                  controller: _notesController,
                  label: 'ملاحظات (اختياري)',
                  hint: 'ملاحظات عن عملية الدفع...',
                  prefixIcon: Icons.notes_rounded,
                  maxLines: 2,
                ),
                const SizedBox(height: AppDimensions.paddingXXXL),
                CustomButton(
                  label: 'تسجيل الدفعة وتحديث الاشتراك',
                  onPressed: _isLoading ? null : _save,
                  isLoading: _isLoading,
                  icon: Icons.check_circle_outline_rounded,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
