import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:rainwater_calculator/app.dart';
import 'package:rainwater_calculator/models/rent_calculation.dart';
import 'package:rainwater_calculator/screens/rent_calculator_screen.dart';

void main() {
  group('RentCalculation', () {
    test('calculates subtotal and total with advance and fees', () {
      const calc = RentCalculation(
        monthlyRent: 15000,
        months: 2,
        advance: 30000,
        fees: 2500,
      );

      expect(calc.rentSubtotal, 30000);
      expect(calc.total, 62500);
    });

    test('tryParse treats empty advance and fees as zero', () {
      final calc = RentCalculation.tryParse(
        monthlyRentText: '12000',
        monthsText: '1',
        advanceText: '',
        feesText: '',
      );

      expect(calc, isNotNull);
      expect(calc!.advance, 0);
      expect(calc.fees, 0);
      expect(calc.total, 12000);
    });

    test('tryParse rejects negative amounts and invalid months', () {
      expect(
        RentCalculation.tryParse(
          monthlyRentText: '-100',
          monthsText: '1',
          advanceText: '0',
          feesText: '0',
        ),
        isNull,
      );
      expect(
        RentCalculation.tryParse(
          monthlyRentText: '1000',
          monthsText: '0',
          advanceText: '0',
          feesText: '0',
        ),
        isNull,
      );
      expect(
        RentCalculation.tryParse(
          monthlyRentText: '1000',
          monthsText: '1',
          advanceText: '-5',
          feesText: '0',
        ),
        isNull,
      );
      expect(
        RentCalculation.tryParse(
          monthlyRentText: '1000',
          monthsText: '1',
          advanceText: '0',
          feesText: 'abc',
        ),
        isNull,
      );
    });
  });

  group('RentCalculatorScreen', () {
    testWidgets('calculates and displays advance, fees, and total', (
      tester,
    ) async {
      await tester.pumpWidget(
        const MaterialApp(home: RentCalculatorScreen()),
      );

      await tester.enterText(find.byKey(const Key('rent_amount_field')), '15000');
      await tester.enterText(find.byKey(const Key('rent_months_field')), '2');
      await tester.enterText(find.byKey(const Key('rent_advance_field')), '30000');
      await tester.enterText(find.byKey(const Key('rent_fees_field')), '2500');

      await tester.tap(find.byKey(const Key('rent_calculate_button')));
      await tester.pump();

      expect(find.byKey(const Key('rent_result_card')), findsOneWidget);
      expect(find.text('Rent (2 mo)'), findsOneWidget);
      expect(find.text('Advance'), findsNWidgets(2)); // field label + summary row
      expect(find.text('Fees'), findsNWidgets(2)); // field label + summary row
      expect(find.text('₹62500.00'), findsOneWidget);
      expect(find.byKey(const Key('rent_copy_summary_button')), findsOneWidget);

      await tester.tap(find.byKey(const Key('rent_reset_button')));
      await tester.pump();
      expect(find.byKey(const Key('rent_result_card')), findsNothing);
    });

    testWidgets('shows validation errors for invalid input', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(home: RentCalculatorScreen()),
      );

      await tester.enterText(find.byKey(const Key('rent_months_field')), '0');
      await tester.tap(find.byKey(const Key('rent_calculate_button')));
      await tester.pump();

      expect(find.text('Enter monthly rent'), findsOneWidget);
      expect(find.text('Enter at least 1 month'), findsOneWidget);
      expect(find.byKey(const Key('rent_result_card')), findsNothing);
    });

    testWidgets('is accessible from app bottom navigation', (tester) async {
      await tester.pumpWidget(const RainWaterApp());
      expect(find.text('Rent'), findsOneWidget);

      await tester.tap(find.text('Rent'));
      await tester.pumpAndSettle();

      expect(find.text('Rent Calculator'), findsOneWidget);
    });
  });
}
