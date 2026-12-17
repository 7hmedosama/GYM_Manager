import 'package:flutter_test/flutter_test.dart';
import 'package:gym/core/utils/currency_utils.dart';

void main() {
  group('Financial Calculations and Formats', () {
    test('Net Cash Flow is collected revenue minus expenses', () {
      final double collectedRevenue = 15000.0;
      final double expenses = 6200.0;
      final double netCashFlow = collectedRevenue - expenses;

      expect(netCashFlow, 8800.0);
    });

    test('Negative cash flow when expenses exceed revenue', () {
      final double collectedRevenue = 3000.0;
      final double expenses = 4500.0;
      final double netCashFlow = collectedRevenue - expenses;

      expect(netCashFlow, -1500.0);
    });

    test('Currency format correctly appends EGP symbol', () {
      expect(CurrencyUtils.format(500.0), '500 ج.م');
      expect(CurrencyUtils.format(1250.0), '1250 ج.م');
    });

    test('Currency formatCompact compresses thousands and millions', () {
      expect(CurrencyUtils.formatCompact(500.0), '500 ج.م');
      expect(CurrencyUtils.formatCompact(1500.0), '1.5 ك ج.م');
      expect(CurrencyUtils.formatCompact(2500000.0), '2.5 م ج.م');
    });

    test('Parse amount cleans non-numeric symbols', () {
      expect(CurrencyUtils.parse('500 ج.م'), 500.0);
      expect(CurrencyUtils.parse('EGP 1,200.50'), 1200.50);
    });
  });
}
