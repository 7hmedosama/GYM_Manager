class Validators {
  Validators._();
  static String? required(String? v, {String field = 'الحقل'}) =>
      (v == null || v.trim().isEmpty) ? '$field مطلوب' : null;
  static String? email(String? v) {
    if (v == null || v.trim().isEmpty) return 'البريد الإلكتروني مطلوب';
    if (!RegExp(
      r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$',
    ).hasMatch(v.trim()))
      return 'صيغة البريد الإلكتروني غير صحيحة';
    return null;
  }

  static String? password(String? v) {
    if (v == null || v.isEmpty) return 'كلمة المرور مطلوبة';
    if (v.length < 8) return 'كلمة المرور يجب أن تكون 8 أحرف على الأقل';
    return null;
  }

  static String? phone(String? v) {
    if (v == null || v.trim().isEmpty) return 'رقم الهاتف مطلوب';
    if (!RegExp(r'^01[0125][0-9]{8}$').hasMatch(v.trim().replaceAll(' ', '')))
      return 'رقم الهاتف غير صحيح (مثال: 01012345678)';
    return null;
  }

  static String? amount(String? v) {
    if (v == null || v.trim().isEmpty) return 'المبلغ مطلوب';
    final a = double.tryParse(v.trim());
    if (a == null) return 'أدخل مبلغًا صحيحًا';
    if (a <= 0) return 'المبلغ يجب أن يكون أكبر من صفر';
    return null;
  }

  static String? positiveAmount(String? v) => amount(v);

  static String? name(String? v) {
    if (v == null || v.trim().isEmpty) return 'الاسم مطلوب';
    if (v.trim().length < 2) return 'الاسم يجب أن يكون حرفين على الأقل';
    return null;
  }

  static String? days(String? v) {
    if (v == null || v.trim().isEmpty) return 'عدد الأيام مطلوب';
    final d = int.tryParse(v.trim());
    if (d == null || d <= 0) return 'أدخل عدد أيام صحيح';
    if (d > 3650) return 'عدد الأيام كبير جدًا';
    return null;
  }
}
