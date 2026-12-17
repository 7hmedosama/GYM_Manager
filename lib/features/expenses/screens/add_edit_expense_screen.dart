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
import '../models/expense_model.dart';
import '../providers/expenses_provider.dart';
import '../../auth/providers/auth_provider.dart';

class AddEditExpenseScreen extends StatefulWidget {
  final String? expenseId;
  const AddEditExpenseScreen({super.key, this.expenseId});

  @override
  State<AddEditExpenseScreen> createState() => _AddEditExpenseScreenState();
}

class _AddEditExpenseScreenState extends State<AddEditExpenseScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _amountController = TextEditingController();
  final _notesController = TextEditingController();

  DateTime _date = DateTime.now();
  String _category = ExpenseModel.categories.first;
  bool _isLoading = false;
  ExpenseModel? _existingExpense;
  bool _initialized = false;

  bool get isEditing => widget.expenseId != null;

  @override
  void initState() {
    super.initState();
    if (isEditing) {
      _loadExpense();
    } else {
      _initialized = true;
    }
  }

  void _loadExpense() {
    final expenses = context.read<ExpensesProvider>().expenses;
    final match = expenses.where((e) => e.id == widget.expenseId);
    if (match.isNotEmpty) {
      final exp = match.first;
      _existingExpense = exp;
      _titleController.text = exp.title;
      _amountController.text = exp.amount.toStringAsFixed(0);
      _notesController.text = exp.notes ?? '';
      _date = exp.date;
      _category = exp.category;
    }
    _initialized = true;
    setState(() {});
  }

  @override
  void dispose() {
    _titleController.dispose();
    _amountController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isLoading = true);
    try {
      final auth = context.read<AuthProvider>();
      final provider = context.read<ExpensesProvider>();
      final amount = double.parse(_amountController.text.trim());
      final now = DateTime.now();

      if (isEditing && _existingExpense != null) {
        final updated = _existingExpense!.copyWith(
          title: _titleController.text.trim(),
          amount: amount,
          date: _date,
          category: _category,
          notes: _notesController.text.trim(),
          updatedAt: now,
          updatedBy: auth.userId,
        );
        await provider.updateExpense(widget.expenseId!, updated);
        if (mounted) {
          context.showSnackBar('تم تحديث المصروف بنجاح', isSuccess: true);
          Navigator.pop(context);
        }
      } else {
        final expense = ExpenseModel(
          id: '',
          gymId: auth.gymId,
          title: _titleController.text.trim(),
          amount: amount,
          date: _date,
          category: _category,
          createdBy: auth.userId,
          notes: _notesController.text.trim(),
          createdAt: now,
        );
        await provider.addExpense(expense);
        if (mounted) {
          context.showSnackBar('تم إضافة المصروف بنجاح', isSuccess: true);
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
          title: Text(isEditing ? 'تعديل المصروف' : 'إضافة مصروف جديد'),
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
                      CustomTextField(
                        controller: _titleController,
                        label: 'بيان المصروف *',
                        hint: 'مثال: فاتورة الكهرباء لشهر أكتوبر',
                        prefixIcon: Icons.title_rounded,
                        validator: (v) =>
                            Validators.required(v, field: 'بيان المصروف'),
                      ),
                      const SizedBox(height: AppDimensions.paddingXL),
                      CustomTextField(
                        controller: _amountController,
                        label: 'المبلغ (EGP) *',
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
                        validator: Validators.positiveAmount,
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
                        'تصنيف المصروف',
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
                        runSpacing: 8,
                        children: ExpenseModel.categories.map((cat) {
                          final isSelected = cat == _category;
                          return ChoiceChip(
                            label: Text(
                              cat,
                              style: TextStyle(
                                fontFamily: 'Cairo',
                                color: isSelected
                                    ? Colors.white
                                    : AppColors.textSecondary,
                              ),
                            ),
                            selected: isSelected,
                            selectedColor: AppColors.accent,
                            backgroundColor: AppColors.cardBackground,
                            onSelected: (_) => setState(() => _category = cat),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: AppDimensions.paddingXL),
                      const Text(
                        'تاريخ الصرف',
                        style: TextStyle(
                          fontFamily: 'Cairo',
                          fontSize: AppDimensions.fontM,
                          fontWeight: FontWeight.w500,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 10),
                      GestureDetector(
                        onTap: () async {
                          final d = await showDatePicker(
                            context: context,
                            initialDate: _date,
                            firstDate: DateTime(2020),
                            lastDate: DateTime(2030),
                            builder: (context, child) => Theme(
                              data: ThemeData.dark().copyWith(
                                colorScheme: const ColorScheme.dark(
                                  primary: AppColors.accent,
                                ),
                              ),
                              child: child!,
                            ),
                          );
                          if (d != null) setState(() => _date = d);
                        },
                        child: Container(
                          padding: const EdgeInsets.all(AppDimensions.paddingL),
                          decoration: BoxDecoration(
                            color: AppColors.cardBackground,
                            borderRadius: BorderRadius.circular(
                              AppDimensions.radiusM,
                            ),
                            border: Border.all(color: AppColors.border),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.calendar_today_outlined,
                                color: AppColors.accent,
                              ),
                              const SizedBox(width: 12),
                              Text(
                                AppDateUtils.formatDate(_date),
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
                      ),
                      const SizedBox(height: AppDimensions.paddingXL),
                      CustomTextField(
                        controller: _notesController,
                        label: 'ملاحظات (اختياري)',
                        hint: 'تفاصيل إضافية...',
                        prefixIcon: Icons.notes_rounded,
                        maxLines: 2,
                      ),
                      const SizedBox(height: AppDimensions.paddingXXXL),
                      CustomButton(
                        label: isEditing ? 'حفظ التعديل' : 'إضافة المصروف',
                        onPressed: _isLoading ? null : _save,
                        isLoading: _isLoading,
                        icon: isEditing
                            ? Icons.save_outlined
                            : Icons.add_rounded,
                      ),
                    ],
                  ),
                ),
              ),
      ),
    );
  }
}
