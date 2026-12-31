import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:rainwater_calculator/app.dart';
import 'package:rainwater_calculator/models/rental_budget.dart';
import 'package:rainwater_calculator/screens/rent_calculator_screen.dart';
import 'package:rainwater_calculator/screens/rental_budget_screen.dart';
import 'package:rainwater_calculator/services/budget_storage.dart';

void main() {
  final fixedNow = DateTime(2026, 12, 31, 11, 50);

  group('RentalBudget', () {
    test('computes monthly, 6-month, annual estimates and income metrics', () {
      final budget = RentalBudget(
        id: 'b1',
        name: '2BHK Plan',
        monthlyIncome: 50000,
        rent: 18000,
        utilities: 2000,
        internet: 1000,
        maintenance: 1500,
        groceriesAndHousehold: 2500,
        otherMonthly: 0,
        updatedAt: fixedNow,
      );

      expect(budget.housingFixedTotal, 19500);
      expect(budget.billsTotal, 3000);
      expect(budget.monthlyTotal, 25000);
      expect(budget.sixMonthEstimate, 150000);
      expect(budget.annualEstimate, 300000);
      expect(budget.remainingIncome, 25000);
      expect(budget.housingRatioPercent, 50.0);
      expect(budget.isHighHousingLoad, isTrue);
      expect(budget.isOverBudget, isFalse);
    });

    test('round-trips JSON list encoding and decoding', () {
      final budgets = [
        RentalBudget(
          id: 'b2',
          name: 'Studio',
          monthlyIncome: 40000,
          rent: 12000,
          utilities: 1500,
          internet: 800,
          maintenance: 500,
          updatedAt: fixedNow,
        ),
      ];

      final raw = RentalBudget.encodeList(budgets);
      final decoded = RentalBudget.decodeList(raw);

      expect(decoded, hasLength(1));
      expect(decoded.first.name, 'Studio');
      expect(decoded.first.monthlyTotal, 14800);
      expect(decoded.first.annualEstimate, 177600);
    });
  });

  group('BudgetStorage', () {
    test('saves and loads budgets from SharedPreferences', () async {
      SharedPreferences.setMockInitialValues({});
      const storage = BudgetStorage();

      await storage.saveBudgets([
        RentalBudget(
          id: 's1',
          name: '1BHK',
          rent: 11000,
          utilities: 1000,
          updatedAt: fixedNow,
        ),
      ]);

      final loaded = await storage.loadBudgets();
      expect(loaded, hasLength(1));
      expect(loaded.first.monthlyTotal, 12000);
    });

    test('returns empty list when stored JSON is corrupt', () async {
      SharedPreferences.setMockInitialValues({
        BudgetStorage.storageKey: '{corrupt',
      });
      const storage = BudgetStorage();

      expect(await storage.loadBudgets(), isEmpty);
    });
  });

  group('RentalBudgetScreen', () {
    testWidgets('shows estimates and filters On Track vs High Load', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({
        BudgetStorage.storageKey: RentalBudget.encodeList([
          RentalBudget(
            id: 'ok',
            name: 'Affordable Flat',
            monthlyIncome: 60000,
            rent: 15000,
            utilities: 2000,
            updatedAt: fixedNow,
          ),
          RentalBudget(
            id: 'high',
            name: 'Luxury Flat',
            monthlyIncome: 50000,
            rent: 28000,
            utilities: 3000,
            updatedAt: fixedNow.subtract(const Duration(days: 1)),
          ),
        ]),
      });

      await tester.pumpWidget(
        MaterialApp(
          home: RentalBudgetScreen(clock: () => fixedNow),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('budget_summary_card')), findsOneWidget);
      expect(find.text('Affordable Flat'), findsOneWidget);
      expect(find.text('Luxury Flat'), findsOneWidget);

      await tester.tap(find.byKey(const Key('budget_filter_flagged')));
      await tester.pumpAndSettle();
      expect(find.text('Luxury Flat'), findsOneWidget);
      expect(find.text('Affordable Flat'), findsNothing);

      await tester.tap(find.byKey(const Key('budget_filter_healthy')));
      await tester.pumpAndSettle();
      expect(find.text('Affordable Flat'), findsOneWidget);
      expect(find.text('Luxury Flat'), findsNothing);
    });

    testWidgets('creates, edits, and deletes a budget with persistence', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({});

      await tester.pumpWidget(
        MaterialApp(
          home: RentalBudgetScreen(clock: () => fixedNow),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('No rental budgets yet'), findsOneWidget);

      // Create budget
      await tester.tap(find.byKey(const Key('add_budget_fab')));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const Key('budget_name_field')),
        'Downtown 2BHK',
      );
      await tester.enterText(
        find.byKey(const Key('budget_income_field')),
        '60000',
      );
      await tester.enterText(
        find.byKey(const Key('budget_rent_field')),
        '16000',
      );
      await tester.enterText(
        find.byKey(const Key('budget_utilities_field')),
        '2000',
      );
      await tester.enterText(
        find.byKey(const Key('budget_internet_field')),
        '1000',
      );
      await tester.enterText(
        find.byKey(const Key('budget_maintenance_field')),
        '1000',
      );
      await tester.tap(find.byKey(const Key('save_budget_button')));
      await tester.pumpAndSettle();

      expect(find.text('Downtown 2BHK'), findsOneWidget);
      expect(find.text('Monthly estimate: ₹20000.00'), findsOneWidget);
      expect(find.text('Annual estimate: ₹240000.00'), findsOneWidget);

      const storage = BudgetStorage();
      var saved = await storage.loadBudgets();
      expect(saved, hasLength(1));
      final id = saved.first.id;

      // Edit budget rent
      await tester.drag(find.byType(ListView), const Offset(0, -200));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(Key('edit_budget_$id')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('budget_rent_field')),
        '18000',
      );
      await tester.tap(find.byKey(const Key('save_budget_button')));
      await tester.pumpAndSettle();

      expect(find.text('Monthly estimate: ₹22000.00'), findsOneWidget);
      saved = await storage.loadBudgets();
      expect(saved.first.monthlyTotal, 22000);

      // Delete budget
      await tester.drag(find.byType(ListView), const Offset(0, -200));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(Key('delete_budget_$id')));
      await tester.pumpAndSettle();
      expect(find.text('No rental budgets yet'), findsOneWidget);
      expect(await storage.loadBudgets(), isEmpty);
    });

    testWidgets('opens from dashboard and rent calculator', (tester) async {
      SharedPreferences.setMockInitialValues({});
      await tester.pumpWidget(const RainWaterApp());
      await tester.pumpAndSettle();

      await tester.drag(
        find.descendant(
          of: find.byType(RainWaterApp),
          matching: find.byType(ListView),
        ).first,
        const Offset(0, -500),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('dashboard_budget_tile')));
      await tester.pumpAndSettle();
      expect(find.text('Rental Budget Planner'), findsOneWidget);

      await tester.pageBack();
      await tester.pumpAndSettle();

      await tester.tap(find.text('Rent'));
      await tester.pumpAndSettle();
      await tester.drag(
        find.descendant(
          of: find.byType(RentCalculatorScreen),
          matching: find.byType(ListView),
        ),
        const Offset(0, -600),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('budget_entry_card')));
      await tester.pumpAndSettle();
      expect(find.text('Rental Budget Planner'), findsOneWidget);
    });
  });
}
