class CurrencyUtils {
  CurrencyUtils._();
  static const String symbol = 'ج.م';
  static String format(double amount) => '${amount.toStringAsFixed(0)} $symbol';
  static String formatCompact(double amount) {
    if (amount >= 1000000)
      return '${(amount / 1000000).toStringAsFixed(1)} م $symbol';
    if (amount >= 1000)
      return '${(amount / 1000).toStringAsFixed(1)} ك $symbol';
    return format(amount);
  }

  static double parse(String text) =>
      double.tryParse(text.replaceAll(RegExp(r'[^\d.]'), '')) ?? 0.0;
}
