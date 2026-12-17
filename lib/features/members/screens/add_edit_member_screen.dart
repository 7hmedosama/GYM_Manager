import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_dimensions.dart';
import '../../../core/utils/validators.dart';
import '../../../core/utils/extensions.dart';
import '../../../core/utils/date_utils.dart';
import '../../../core/widgets/custom_button.dart';
import '../../../core/widgets/custom_text_field.dart';
import '../models/member_model.dart';
import '../providers/members_provider.dart';
import '../../auth/providers/auth_provider.dart';
import '../../../services/local_notifications_service.dart';

class AddEditMemberScreen extends StatefulWidget {
  final String? memberId;
  const AddEditMemberScreen({super.key, this.memberId});

  @override
  State<AddEditMemberScreen> createState() => _AddEditMemberScreenState();
}

class _AddEditMemberScreenState extends State<AddEditMemberScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _priceController = TextEditingController();
  final _notesController = TextEditingController();
  DateTime _startDate = DateTime.now();
  MemberGender _gender = MemberGender.notSpecified;
  bool _genderError = false;
  bool _isLoading = false;
  MemberModel? _existingMember;
  bool _isInitialized = false;

  bool get isEditing => widget.memberId != null;

  DateTime get _calculatedEndDate =>
      AppDateUtils.calculateOneCalendarMonthLater(_startDate);

  @override
  void initState() {
    super.initState();
    if (isEditing) {
      _loadMember();
    } else {
      _isInitialized = true;
    }
  }

  Future<void> _loadMember() async {
    setState(() => _isLoading = true);
    final member = await context.read<MembersProvider>().getMember(
      widget.memberId!,
    );
    if (member != null && mounted) {
      setState(() {
        _existingMember = member;
        _nameController.text = member.name;
        _notesController.text = member.notes ?? '';
        _gender = member.gender;
        _isLoading = false;
        _isInitialized = true;
      });
    } else if (mounted) {
      setState(() => _isLoading = false);
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _priceController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_isLoading) return;
    if (!_formKey.currentState!.validate()) return;

    if (_gender == MemberGender.notSpecified) {
      setState(() => _genderError = true);
      context.showSnackBar('يرجى تحديد الجنس للمتابعة', isError: true);
      return;
    }

    setState(() => _isLoading = true);

    try {
      final auth = context.read<AuthProvider>();
      final membersProvider = context.read<MembersProvider>();
      final now = DateTime.now();

      if (isEditing && _existingMember != null) {
        final updated = _existingMember!.copyWith(
          name: _nameController.text.trim(),
          phone: _existingMember!.phone,
          gender: _gender,
          notes: _notesController.text.trim(),
          updatedAt: now,
          updatedBy: auth.userId,
        );
        await membersProvider.updateMember(widget.memberId!, updated);
        if (mounted) {
          context.showSnackBar('تم تحديث بيانات العضو بنجاح', isSuccess: true);
          Navigator.pop(context);
        }
      } else {
        final name = _nameController.text.trim();
        final price = double.parse(_priceController.text.trim());
        final endDate = _calculatedEndDate;
        final durationDays = endDate.difference(_startDate).inDays;

        // Use a single Firestore batch for all registration writes —
        // avoids the "reads before writes" transaction error that occurred
        // when addPayment's runTransaction ran after separate member/sub writes.
        final fb = FirebaseFirestore.instance;
        final memberRef = fb.collection('members').doc();
        final subRef = fb.collection('subscriptions').doc();
        final paymentRef = fb.collection('payments').doc();

        final memberId = memberRef.id;
        final subId = subRef.id;

        final batch = fb.batch();

        // 1. Member document with required gender
        batch.set(memberRef, {
          'gymId': auth.gymId,
          'name': name,
          'phone': '',
          'gender': _gender == MemberGender.female ? 'female' : 'male',
          'isActive': true,
          'lastSubscriptionEnd': Timestamp.fromDate(endDate),
          'activeSubscriptionId': subId,
          'totalPaid': price,
          'totalDebt': 0.0,
          'createdAt': Timestamp.fromDate(now),
          'createdBy': auth.userId,
        });

        // 2. Subscription document (fully paid)
        batch.set(subRef, {
          'gymId': auth.gymId,
          'memberId': memberId,
          'memberName': name,
          'startDate': Timestamp.fromDate(_startDate),
          'endDate': Timestamp.fromDate(endDate),
          'durationDays': durationDays > 0 ? durationDays : 30,
          'price': price,
          'paidAmount': price,
          'paid': price,
          'remaining': 0.0,
          'remainingBalance': 0.0,
          'status': 'active',
          'createdAt': Timestamp.fromDate(now),
          'createdBy': auth.userId,
        });

        // 3. Payment document (full amount, no transaction needed)
        batch.set(paymentRef, {
          'gymId': auth.gymId,
          'memberId': memberId,
          'memberName': name,
          'subscriptionId': subId,
          'amount': price,
          'paymentDate': Timestamp.fromDate(now),
          'method': 'cash',
          'createdAt': Timestamp.fromDate(now),
          'createdBy': auth.userId,
        });

        await batch.commit();

        // جدولة إشعار محلي قبل انتهاء الاشتراك بيوم واحد
        try {
          await LocalNotificationsService().scheduleSubscriptionExpiry(
            subscriptionId: subId,
            memberName: name,
            endDate: endDate,
          );
        } catch (e) {
          debugPrint('Failed to schedule local notification: $e');
        }

        if (mounted) {
          context.showSnackBar('تم تسجيل العضو والاشتراك بنجاح', isSuccess: true);
          Navigator.pop(context);
        }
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
        appBar: AppBar(
          title: Text(isEditing ? 'تعديل بيانات العضو' : 'إضافة عضو جديد'),
        ),
        body: _isLoading && isEditing && !_isInitialized
            ? const Center(
                child: CircularProgressIndicator(color: AppColors.accent),
              )
            : SingleChildScrollView(
                padding: const EdgeInsets.all(AppDimensions.paddingXXL),
                child: Form(
                  key: _formKey,
                  child: isEditing ? _buildEditForm() : _buildAddForm(),
                ),
              ),
      ),
    );
  }

  /// Simple registration form for adding new members with required Gender
  Widget _buildAddForm() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // 1. Member Name (required)
        CustomTextField(
          controller: _nameController,
          label: 'اسم العضو *',
          hint: 'أدخل اسم العضو بالكامل',
          prefixIcon: Icons.person_outline_rounded,
          validator: Validators.name,
          textCapitalization: TextCapitalization.words,
        ),
        const SizedBox(height: AppDimensions.paddingXL),

        // 2. Gender (required: Male / Female)
        _buildGenderSelector(isRequired: true),
        const SizedBox(height: AppDimensions.paddingXL),

        // 3. Monthly Subscription Price (required)
        CustomTextField(
          controller: _priceController,
          label: 'سعر الاشتراك الشهري (ج.م) *',
          hint: 'مثال: 500',
          prefixIcon: Icons.payments_outlined,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          validator: (val) {
            if (val == null || val.trim().isEmpty) {
              return 'يرجى إدخال سعر الاشتراك الشهري';
            }
            final parsed = double.tryParse(val.trim());
            if (parsed == null || parsed <= 0) {
              return 'يرجى إدخال مبلغ صحيح أكبر من الصفر';
            }
            return null;
          },
        ),
        const SizedBox(height: AppDimensions.paddingXL),

        // 4. Subscription Start Date (default: today, editable)
        _buildStartDatePicker(),
        const SizedBox(height: AppDimensions.paddingXL),

        // Automatically calculated End Date card
        _buildCalculatedEndDateCard(),
        const SizedBox(height: AppDimensions.paddingXXXL),

        // Submit Button
        CustomButton(
          label: 'تسجيل العضو والاشتراك',
          onPressed: _isLoading ? null : _save,
          isLoading: _isLoading,
          icon: Icons.check_circle_outline_rounded,
        ),
      ],
    );
  }

  Widget _buildStartDatePicker() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'تاريخ بداية الاشتراك *',
          style: TextStyle(
            fontFamily: 'Cairo',
            fontSize: AppDimensions.fontM,
            fontWeight: FontWeight.w500,
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: 8),
        InkWell(
          onTap: () async {
            final picked = await showDatePicker(
              context: context,
              initialDate: _startDate,
              firstDate: DateTime(2020),
              lastDate: DateTime(2035),
              builder: (context, child) {
                return Theme(
                  data: Theme.of(context).copyWith(
                    colorScheme: const ColorScheme.dark(
                      primary: AppColors.accent,
                      surface: AppColors.cardBackground,
                    ),
                  ),
                  child: child!,
                );
              },
            );
            if (picked != null) {
              setState(() => _startDate = picked);
            }
          },
          borderRadius: BorderRadius.circular(AppDimensions.radiusM),
          child: Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppDimensions.paddingL,
              vertical: AppDimensions.paddingL,
            ),
            decoration: BoxDecoration(
              color: AppColors.cardBackground,
              borderRadius: BorderRadius.circular(AppDimensions.radiusM),
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.calendar_today_outlined,
                  color: AppColors.accent,
                  size: 20,
                ),
                const SizedBox(width: AppDimensions.paddingM),
                Expanded(
                  child: Text(
                    AppDateUtils.formatDate(_startDate),
                    style: const TextStyle(
                      fontFamily: 'Cairo',
                      fontSize: AppDimensions.fontM,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
                const Text(
                  'تغيير',
                  style: TextStyle(
                    fontFamily: 'Cairo',
                    fontSize: AppDimensions.fontXS,
                    color: AppColors.accent,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCalculatedEndDateCard() {
    final endDate = _calculatedEndDate;
    return Container(
      padding: const EdgeInsets.all(AppDimensions.paddingL),
      decoration: BoxDecoration(
        color: AppColors.accent.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(AppDimensions.radiusL),
        border: Border.all(
          color: AppColors.accent.withValues(alpha: 0.3),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Row(
                children: [
                  Icon(
                    Icons.event_available_rounded,
                    color: AppColors.accent,
                    size: 20,
                  ),
                  SizedBox(width: 8),
                  Text(
                    'تاريخ نهاية الاشتراك',
                    style: TextStyle(
                      fontFamily: 'Cairo',
                      fontSize: AppDimensions.fontM,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 3,
                ),
                decoration: BoxDecoration(
                  color: AppColors.success.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(AppDimensions.radiusS),
                ),
                child: const Text(
                  'نشط (شهر كامل)',
                  style: TextStyle(
                    fontFamily: 'Cairo',
                    fontSize: AppDimensions.fontXS,
                    color: AppColors.success,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Text(
                AppDateUtils.formatDate(endDate),
                style: const TextStyle(
                  fontFamily: 'Cairo',
                  fontSize: AppDimensions.fontL,
                  fontWeight: FontWeight.w700,
                  color: AppColors.accent,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  '(${AppDateUtils.formatDateLong(endDate)})',
                  style: const TextStyle(
                    fontFamily: 'Cairo',
                    fontSize: AppDimensions.fontXS,
                    color: AppColors.textSecondary,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          const Text(
            'يتم احتساب تاريخ النهاية تلقائياً لمدة شهر ميلادي كامل من تاريخ البدء.',
            style: TextStyle(
              fontFamily: 'Cairo',
              fontSize: AppDimensions.fontXS,
              color: AppColors.textHint,
            ),
          ),
        ],
      ),
    );
  }

  /// Form for editing existing members
  Widget _buildEditForm() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // 1. Member Name (required)
        CustomTextField(
          controller: _nameController,
          label: 'الاسم الكامل *',
          hint: 'أدخل اسم العضو',
          prefixIcon: Icons.person_outline_rounded,
          validator: Validators.name,
          textCapitalization: TextCapitalization.words,
        ),
        const SizedBox(height: AppDimensions.paddingXL),

        // 2. Gender (required: Male / Female)
        _buildGenderSelector(isRequired: true),
        const SizedBox(height: AppDimensions.paddingXL),

        // 3. Read-only Registration Date (تاريخ التسجيل)
        _buildRegistrationDateCard(),
        const SizedBox(height: AppDimensions.paddingXL),

        // 4. Notes (optional)
        CustomTextField(
          controller: _notesController,
          label: 'ملاحظات (اختياري)',
          hint: 'أي ملاحظات إضافية...',
          prefixIcon: Icons.notes_rounded,
          maxLines: 3,
        ),
        const SizedBox(height: AppDimensions.paddingXXXL),

        // 5. Submit Button
        CustomButton(
          label: 'حفظ التعديلات',
          onPressed: _isLoading ? null : _save,
          isLoading: _isLoading,
          icon: Icons.save_outlined,
        ),
      ],
    );
  }

  /// Read-only Registration Date display card for edit mode
  Widget _buildRegistrationDateCard() {
    final regDate = _existingMember?.createdAt ?? DateTime.now();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'تاريخ التسجيل',
          style: TextStyle(
            fontFamily: 'Cairo',
            fontSize: AppDimensions.fontM,
            fontWeight: FontWeight.w500,
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppDimensions.paddingL,
            vertical: AppDimensions.paddingL,
          ),
          decoration: BoxDecoration(
            color: AppColors.cardBackground.withValues(alpha: 0.6),
            borderRadius: BorderRadius.circular(AppDimensions.radiusM),
            border: Border.all(color: AppColors.border.withValues(alpha: 0.6)),
          ),
          child: Row(
            children: [
              const Icon(
                Icons.calendar_today_outlined,
                color: AppColors.accent,
                size: 20,
              ),
              const SizedBox(width: AppDimensions.paddingM),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      AppDateUtils.formatDate(regDate),
                      style: const TextStyle(
                        fontFamily: 'Cairo',
                        fontSize: AppDimensions.fontM,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    Text(
                      AppDateUtils.formatDateLong(regDate),
                      style: const TextStyle(
                        fontFamily: 'Cairo',
                        fontSize: AppDimensions.fontXS,
                        color: AppColors.textHint,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 3,
                ),
                decoration: BoxDecoration(
                  color: AppColors.textHint.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(AppDimensions.radiusS),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.lock_outline_rounded,
                      size: 13,
                      color: AppColors.textHint,
                    ),
                    SizedBox(width: 4),
                    Text(
                      'للقراءة فقط',
                      style: TextStyle(
                        fontFamily: 'Cairo',
                        fontSize: AppDimensions.fontXS,
                        color: AppColors.textHint,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  /// Clean, 2-option Gender Selector (Male / Female)
  Widget _buildGenderSelector({required bool isRequired}) {
    final showError = _genderError && _gender == MemberGender.notSpecified;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              isRequired ? 'الجنس *' : 'الجنس',
              style: TextStyle(
                fontFamily: 'Cairo',
                fontSize: AppDimensions.fontM,
                fontWeight: FontWeight.w500,
                color: showError ? AppColors.error : AppColors.textSecondary,
              ),
            ),
            if (showError) ...[
              const SizedBox(width: 8),
              const Text(
                '(يرجى التحديد)',
                style: TextStyle(
                  fontFamily: 'Cairo',
                  fontSize: AppDimensions.fontXS,
                  color: AppColors.error,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            _GenderOption(
              label: 'ذكر',
              icon: Icons.male_rounded,
              gender: MemberGender.male,
              selected: _gender,
              hasError: showError,
              onSelect: (g) {
                setState(() {
                  _gender = g;
                  _genderError = false;
                });
              },
            ),
            const SizedBox(width: AppDimensions.paddingM),
            _GenderOption(
              label: 'أنثى',
              icon: Icons.female_rounded,
              gender: MemberGender.female,
              selected: _gender,
              hasError: showError,
              onSelect: (g) {
                setState(() {
                  _gender = g;
                  _genderError = false;
                });
              },
            ),
          ],
        ),
      ],
    );
  }
}

class _GenderOption extends StatelessWidget {
  final String label;
  final IconData icon;
  final MemberGender gender;
  final MemberGender selected;
  final bool hasError;
  final ValueChanged<MemberGender> onSelect;

  const _GenderOption({
    required this.label,
    required this.icon,
    required this.gender,
    required this.selected,
    this.hasError = false,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    final isSelected = gender == selected;
    final activeColor =
        gender == MemberGender.female ? AppColors.info : AppColors.accent;

    return Expanded(
      child: GestureDetector(
        onTap: () => onSelect(gender),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(
            vertical: AppDimensions.paddingM,
            horizontal: AppDimensions.paddingM,
          ),
          decoration: BoxDecoration(
            color: isSelected
                ? activeColor.withValues(alpha: 0.15)
                : AppColors.cardBackground,
            borderRadius: BorderRadius.circular(AppDimensions.radiusM),
            border: Border.all(
              color: isSelected
                  ? activeColor
                  : (hasError
                      ? AppColors.error.withValues(alpha: 0.7)
                      : AppColors.border),
              width: isSelected ? 1.5 : 1.0,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                color: isSelected ? activeColor : AppColors.textHint,
                size: 22,
              ),
              const SizedBox(width: 8),
              Text(
                label,
                style: TextStyle(
                  fontFamily: 'Cairo',
                  fontSize: AppDimensions.fontM,
                  color: isSelected ? activeColor : AppColors.textPrimary,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
