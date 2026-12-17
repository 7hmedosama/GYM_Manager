import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_dimensions.dart';
import '../../../core/utils/date_utils.dart';
import '../../../core/utils/validators.dart';
import '../../../core/utils/extensions.dart';
import '../../../core/widgets/custom_button.dart';
import '../../../core/widgets/custom_text_field.dart';
import '../models/subscription_model.dart';
import '../providers/subscriptions_provider.dart';
import '../../auth/providers/auth_provider.dart';
import '../../payments/providers/payments_provider.dart';
import '../../payments/models/payment_model.dart';
import '../../members/providers/members_provider.dart';
import '../../../services/local_notifications_service.dart';

class CreateSubscriptionScreen extends StatefulWidget {
  final String? memberId;
  final String? renewFromSubscriptionId;

  const CreateSubscriptionScreen({
    super.key,
    this.memberId,
    this.renewFromSubscriptionId,
  });

  @override
  State<CreateSubscriptionScreen> createState() =>
      _CreateSubscriptionScreenState();
}

class _CreateSubscriptionScreenState extends State<CreateSubscriptionScreen> {
  final _formKey = GlobalKey<FormState>();
  final _priceController = TextEditingController();
  final _paidAmountController = TextEditingController();
  final _customDaysController = TextEditingController();
  final _notesController = TextEditingController();

  DateTime _startDate = DateTime.now();
  int _selectedDuration = 30;
  bool _useCustomDuration = false;
  PaymentMethod _paymentMethod = PaymentMethod.cash;
  bool _isLoading = false;
  SubscriptionModel? _existingSubscription;
  bool _initialized = false;

  final List<Map<String, dynamic>> _durations = [
    {'label': 'شهر (30 يوم)', 'days': 30},
    {'label': 'شهرين (60 يوم)', 'days': 60},
    {'label': '3 أشهر (90 يوم)', 'days': 90},
    {'label': '6 أشهر (180 يوم)', 'days': 180},
    {'label': 'سنة (365 يوم)', 'days': 365},
    {'label': 'مدة مخصصة', 'days': -1},
  ];

  int get effectiveDays => _useCustomDuration
      ? (int.tryParse(_customDaysController.text) ?? 30)
      : _selectedDuration;

  DateTime get endDate =>
      AppDateUtils.calculateEndDate(_startDate, effectiveDays);

  @override
  void initState() {
    super.initState();
    if (widget.renewFromSubscriptionId != null) {
      _loadExistingSubscription();
    } else {
      _initialized = true;
    }
  }

  Future<void> _loadExistingSubscription() async {
    final sub = await context
        .read<SubscriptionsProvider>()
        .getLatestSubscription(widget.memberId ?? '');
    if (mounted) {
      setState(() {
        _existingSubscription = sub;
        _startDate = context
            .read<SubscriptionsProvider>()
            .calculateRenewalStartDate(sub);
        if (sub != null) {
          _priceController.text = sub.price.toStringAsFixed(0);
          _selectedDuration = sub.durationDays;
        }
        _initialized = true;
      });
    }
  }

  @override
  void dispose() {
    _priceController.dispose();
    _paidAmountController.dispose();
    _customDaysController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (widget.memberId == null) {
      context.showSnackBar('خطأ: لم يتم تحديد العضو', isError: true);
      return;
    }

    setState(() => _isLoading = true);
    try {
      final auth = context.read<AuthProvider>();
      final subsProvider = context.read<SubscriptionsProvider>();
      final paymentsProvider = context.read<PaymentsProvider>();
      final membersProvider = context.read<MembersProvider>();
      final member = membersProvider.members
          .where((m) => m.id == widget.memberId)
          .firstOrNull;
      final memberName = member?.name ?? 'العضو';

      final now = DateTime.now();
      final price = double.parse(_priceController.text.trim());
      final paidAmount =
          double.tryParse(_paidAmountController.text.trim()) ?? 0.0;

      final subscription = SubscriptionModel(
        id: '',
        gymId: auth.gymId,
        memberId: widget.memberId!,
        startDate: _startDate,
        endDate: endDate,
        durationDays: effectiveDays,
        price: price,
        status: SubscriptionStatus.active,
        paidAmount: 0,
        createdAt: now,
        createdBy: auth.userId,
        notes: _notesController.text.trim(),
      );

      final subscriptionId = await subsProvider.createSubscription(
        subscription,
      );

      if (paidAmount > 0) {
        final payment = PaymentModel(
          id: '',
          gymId: auth.gymId,
          memberId: widget.memberId!,
          subscriptionId: subscriptionId,
          amount: paidAmount,
          paymentDate: now,
          method: _paymentMethod,
          createdBy: auth.userId,
        );
        await paymentsProvider.addPayment(payment);
      }

      // إلغاء إشعار الاشتراك القديم إذا كان هذا تجديداً
      try {
        if (_existingSubscription != null) {
          await LocalNotificationsService().cancelSubscriptionNotification(
            _existingSubscription!.id,
          );
        } else if (widget.renewFromSubscriptionId != null) {
          await LocalNotificationsService().cancelSubscriptionNotification(
            widget.renewFromSubscriptionId!,
          );
        }

        await LocalNotificationsService().scheduleSubscriptionExpiry(
          subscriptionId: subscriptionId,
          memberName: memberName,
          endDate: endDate,
        );
      } catch (e) {
        debugPrint('Local notification scheduling error: $e');
      }

      if (mounted) {
        context.showSnackBar('تم إنشاء الاشتراك بنجاح', isSuccess: true);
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
    final isRenewal = widget.renewFromSubscriptionId != null;
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          title: Text(isRenewal ? 'تجديد الاشتراك' : 'إنشاء اشتراك جديد'),
        ),
        body: !_initialized
            ? const Center(
                child: CircularProgressIndicator(color: AppColors.accent),
              )
            : SingleChildScrollView(
                padding: const EdgeInsets.all(AppDimensions.paddingXXL),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (isRenewal && _existingSubscription != null)
                        _buildRenewalInfo(),
                      _buildSection('تاريخ البدء', _buildStartDatePicker()),
                      const SizedBox(height: AppDimensions.paddingXL),
                      _buildSection('مدة الاشتراك', _buildDurationSelector()),
                      const SizedBox(height: AppDimensions.paddingM),
                      _buildEndDateDisplay(),
                      const SizedBox(height: AppDimensions.paddingXL),
                      _buildSection('السعر والمدفوعات', _buildPricingSection()),
                      const SizedBox(height: AppDimensions.paddingXL),
                      CustomTextField(
                        controller: _notesController,
                        label: 'ملاحظات (اختياري)',
                        hint: 'ملاحظات حول الاشتراك...',
                        prefixIcon: Icons.notes_rounded,
                        maxLines: 2,
                      ),
                      const SizedBox(height: AppDimensions.paddingXXXL),
                      CustomButton(
                        label: isRenewal ? 'تأكيد التجديد' : 'إنشاء الاشتراك',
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

  Widget _buildRenewalInfo() {
    return Container(
      margin: const EdgeInsets.only(bottom: AppDimensions.paddingXL),
      padding: const EdgeInsets.all(AppDimensions.paddingL),
      decoration: BoxDecoration(
        color: AppColors.info.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(AppDimensions.radiusL),
        border: Border.all(color: AppColors.info.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          const Icon(Icons.info_outline_rounded, color: AppColors.info),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'يبدأ الاشتراك الجديد من ${AppDateUtils.formatDate(_startDate)} طبقاً لقواعد العمل (اليوم التالي لانتهاء الاشتراك الحالي إذا كان نشطاً، أو اليوم إذا كان منتهياً)',
              style: const TextStyle(
                fontFamily: 'Cairo',
                fontSize: AppDimensions.fontS,
                color: AppColors.info,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSection(String title, Widget child) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontFamily: 'Cairo',
            fontSize: AppDimensions.fontM,
            fontWeight: FontWeight.w600,
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: 10),
        child,
      ],
    );
  }

  Widget _buildStartDatePicker() {
    return GestureDetector(
      onTap: () async {
        final date = await showDatePicker(
          context: context,
          initialDate: _startDate,
          firstDate: DateTime(2020),
          lastDate: DateTime(2035),
          builder: (context, child) => Theme(
            data: ThemeData.dark().copyWith(
              colorScheme: const ColorScheme.dark(primary: AppColors.accent),
            ),
            child: child!,
          ),
        );
        if (date != null) setState(() => _startDate = date);
      },
      child: Container(
        padding: const EdgeInsets.all(AppDimensions.paddingL),
        decoration: BoxDecoration(
          color: AppColors.cardBackground,
          borderRadius: BorderRadius.circular(AppDimensions.radiusM),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          children: [
            const Icon(Icons.calendar_today_outlined, color: AppColors.accent),
            const SizedBox(width: 12),
            Text(
              AppDateUtils.formatDate(_startDate),
              style: const TextStyle(
                fontFamily: 'Cairo',
                fontSize: AppDimensions.fontM,
                color: AppColors.textPrimary,
              ),
            ),
            const Spacer(),
            const Icon(
              Icons.arrow_drop_down_rounded,
              color: AppColors.textHint,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDurationSelector() {
    return Column(
      children: [
        ..._durations.map((d) {
          final isCustom = d['days'] == -1;
          final isSelected = isCustom
              ? _useCustomDuration
              : (!_useCustomDuration && _selectedDuration == d['days']);
          return GestureDetector(
            onTap: () {
              setState(() {
                if (isCustom) {
                  _useCustomDuration = true;
                } else {
                  _useCustomDuration = false;
                  _selectedDuration = d['days'];
                }
              });
            },
            child: Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.symmetric(
                horizontal: AppDimensions.paddingL,
                vertical: AppDimensions.paddingM,
              ),
              decoration: BoxDecoration(
                color: isSelected
                    ? AppColors.accent.withValues(alpha: 0.1)
                    : AppColors.cardBackground,
                borderRadius: BorderRadius.circular(AppDimensions.radiusM),
                border: Border.all(
                  color: isSelected ? AppColors.accent : AppColors.border,
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    isSelected
                        ? Icons.radio_button_checked_rounded
                        : Icons.radio_button_unchecked_rounded,
                    color: isSelected ? AppColors.accent : AppColors.textHint,
                    size: 20,
                  ),
                  const SizedBox(width: 10),
                  Text(
                    d['label'],
                    style: TextStyle(
                      fontFamily: 'Cairo',
                      fontSize: AppDimensions.fontM,
                      color: isSelected
                          ? AppColors.accent
                          : AppColors.textPrimary,
                      fontWeight: isSelected
                          ? FontWeight.w600
                          : FontWeight.w400,
                    ),
                  ),
                ],
              ),
            ),
          );
        }),
        if (_useCustomDuration)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: CustomTextField(
              controller: _customDaysController,
              label: 'أدخل عدد الأيام يدوياً',
              hint: 'مثال: 45',
              prefixIcon: Icons.today_rounded,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              validator: Validators.days,
              onChanged: (_) => setState(() {}),
            ),
          ),
      ],
    );
  }

  Widget _buildEndDateDisplay() {
    return Container(
      padding: const EdgeInsets.all(AppDimensions.paddingL),
      decoration: BoxDecoration(
        color: AppColors.success.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(AppDimensions.radiusM),
        border: Border.all(color: AppColors.success.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          const Icon(Icons.event_available_rounded, color: AppColors.success),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'تاريخ الانتهاء المحسوب تلقائياً',
                style: TextStyle(
                  fontFamily: 'Cairo',
                  fontSize: AppDimensions.fontXS,
                  color: AppColors.success,
                ),
              ),
              Text(
                AppDateUtils.formatDate(endDate),
                style: const TextStyle(
                  fontFamily: 'Cairo',
                  fontSize: AppDimensions.fontL,
                  fontWeight: FontWeight.w700,
                  color: AppColors.success,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPricingSection() {
    return Column(
      children: [
        CustomTextField(
          controller: _priceController,
          label: 'سعر الاشتراك المطلوب (EGP) *',
          hint: '500',
          prefixIcon: Icons.payments_outlined,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          inputFormatters: [
            FilteringTextInputFormatter.allow(RegExp(r'^\d+\.?\d{0,2}')),
          ],
          validator: Validators.amount,
          suffixIcon: const Padding(
            padding: EdgeInsets.all(12),
            child: Text(
              'ج.م',
              style: TextStyle(fontFamily: 'Cairo', color: AppColors.textHint),
            ),
          ),
        ),
        const SizedBox(height: AppDimensions.paddingL),
        CustomTextField(
          controller: _paidAmountController,
          label: 'المبلغ المدفوع حالياً (يدعم الدفع الجزئي)',
          hint: '0',
          prefixIcon: Icons.money_rounded,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          inputFormatters: [
            FilteringTextInputFormatter.allow(RegExp(r'^\d+\.?\d{0,2}')),
          ],
          suffixIcon: const Padding(
            padding: EdgeInsets.all(12),
            child: Text(
              'ج.م',
              style: TextStyle(fontFamily: 'Cairo', color: AppColors.textHint),
            ),
          ),
        ),
        const SizedBox(height: AppDimensions.paddingL),
        const Align(
          alignment: Alignment.centerRight,
          child: Text(
            'طريقة الدفع',
            style: TextStyle(
              fontFamily: 'Cairo',
              fontSize: AppDimensions.fontM,
              fontWeight: FontWeight.w500,
              color: AppColors.textSecondary,
            ),
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: PaymentMethod.values.map((method) {
            final isSelected = method == _paymentMethod;
            return Expanded(
              child: GestureDetector(
                onTap: () => setState(() => _paymentMethod = method),
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? AppColors.accent.withValues(alpha: 0.15)
                        : AppColors.cardBackground,
                    borderRadius: BorderRadius.circular(AppDimensions.radiusM),
                    border: Border.all(
                      color: isSelected ? AppColors.accent : AppColors.border,
                    ),
                  ),
                  child: Column(
                    children: [
                      Icon(
                        _getMethodIcon(method),
                        color: isSelected
                            ? AppColors.accent
                            : AppColors.textHint,
                        size: 20,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        PaymentModel.methodToArabic(method),
                        style: TextStyle(
                          fontFamily: 'Cairo',
                          fontSize: AppDimensions.fontXS,
                          color: isSelected
                              ? AppColors.accent
                              : AppColors.textHint,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  IconData _getMethodIcon(PaymentMethod method) {
    switch (method) {
      case PaymentMethod.cash:
        return Icons.money_rounded;
      case PaymentMethod.card:
        return Icons.credit_card_rounded;
      case PaymentMethod.bankTransfer:
        return Icons.account_balance_rounded;
      case PaymentMethod.other:
        return Icons.more_horiz_rounded;
    }
  }
}
