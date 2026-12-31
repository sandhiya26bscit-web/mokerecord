import 'package:flutter_test/flutter_test.dart';
import 'package:rainwater_calculator/utils/formatters.dart';

void main() {
  group('Shared formatting helpers', () {
    test('formatCurrency formats numbers and supports privacy masking', () {
      expect(formatCurrency(15000), '₹15000.00');
      expect(formatCurrency(249.5, decimals: 0), '₹250');
      expect(formatCurrency(15000, mask: true), '₹••••');
    });

    test('formatIsoDate and formatDateTimeShort pad components cleanly', () {
      final dt = DateTime(2026, 2, 5, 9, 4);
      expect(formatIsoDate(dt), '2026-02-05');
      expect(formatDateTimeShort(dt), '2026-02-05 09:04');
    });
  });
}
