import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:rainwater_calculator/app.dart';
import 'package:rainwater_calculator/models/shared_expense.dart';
import 'package:rainwater_calculator/screens/rent_calculator_screen.dart';
import 'package:rainwater_calculator/screens/shared_expenses_screen.dart';
import 'package:rainwater_calculator/services/expense_storage.dart';

void main() {
  final fixedNow = DateTime(2026, 12, 31, 11, 45);

  group('SharedExpense', () {
    test('computes equal and custom share breakdowns and settlements', () {
      final electricity = SharedExpense(
        id: 'e1',
        title: 'Electricity',
        category: ExpenseCategory.utilities,
        amount: 1500,
        paidBy: 'Alice',
        participants: const ['Alice', 'Bob', 'Carol'],
        createdAt: fixedNow,
      );

      final internet = SharedExpense(
        id: 'e2',
        title: 'Fiber Internet',
        category: ExpenseCategory.internet,
        amount: 1000,
        paidBy: 'Bob',
        participants: const ['Alice', 'Bob'],
        splitMode: SplitMode.custom,
        customShares: const {'Alice': 400, 'Bob': 600},
        createdAt: fixedNow,
      );

      final alreadySettled = SharedExpense(
        id: 'e3',
        title: 'Cleaning',
        category: ExpenseCategory.cleaning,
        amount: 900,
        paidBy: 'Carol',
        participants: const ['Alice', 'Bob', 'Carol'],
        settled: true,
        createdAt: fixedNow,
      );

      expect(electricity.shareBreakdown(), {
        'Alice': 500.0,
        'Bob': 500.0,
        'Carol': 500.0,
      });
      expect(internet.shareBreakdown(), {
        'Alice': 400.0,
        'Bob': 600.0,
      });

      final balances = SharedExpense.netBalances([
        electricity,
        internet,
        alreadySettled,
      ]);
      // Alice: +1500 - 500 - 400 = +600
      // Bob: -500 + 1000 - 600 = -100
      // Carol: -500
      expect(balances['Alice'], 600);
      expect(balances['Bob'], -100);
      expect(balances['Carol'], -500);

      final transfers = SharedExpense.calculateSettlements([
        electricity,
        internet,
        alreadySettled,
      ]);
      expect(transfers, hasLength(2));
      expect(transfers[0].from, 'Bob');
      expect(transfers[0].to, 'Alice');
      expect(transfers[0].amount, 100);
      expect(transfers[1].from, 'Carol');
      expect(transfers[1].to, 'Alice');
      expect(transfers[1].amount, 500);
    });

    test('round-trips JSON list encoding and decoding', () {
      final items = [
        SharedExpense(
          id: 'e10',
          title: 'Water Tanker',
          category: ExpenseCategory.maintenance,
          amount: 1200,
          paidBy: 'Alice',
          participants: const ['Alice', 'Bob'],
          splitMode: SplitMode.custom,
          customShares: const {'Alice': 500, 'Bob': 700},
          settled: false,
          createdAt: fixedNow,
        ),
      ];

      final raw = SharedExpense.encodeList(items);
      final decoded = SharedExpense.decodeList(raw);

      expect(decoded, hasLength(1));
      expect(decoded.first.splitMode, SplitMode.custom);
      expect(decoded.first.customShares, {'Alice': 500.0, 'Bob': 700.0});
      expect(decoded.first.category, ExpenseCategory.maintenance);
    });
  });

  group('ExpenseStorage', () {
    test('saves and loads expenses from SharedPreferences', () async {
      SharedPreferences.setMockInitialValues({});
      const storage = ExpenseStorage();

      await storage.saveExpenses([
        SharedExpense(
          id: 's1',
          title: 'Groceries',
          category: ExpenseCategory.groceries,
          amount: 600,
          paidBy: 'Bob',
          participants: const ['Alice', 'Bob'],
          createdAt: fixedNow,
        ),
      ]);

      final loaded = await storage.loadExpenses();
      expect(loaded, hasLength(1));
      expect(loaded.first.title, 'Groceries');
    });

    test('returns empty list when stored JSON is corrupt', () async {
      SharedPreferences.setMockInitialValues({
        ExpenseStorage.storageKey: '{corrupt',
      });
      const storage = ExpenseStorage();

      expect(await storage.loadExpenses(), isEmpty);
    });
  });

  group('SharedExpensesScreen', () {
    testWidgets('shows settlements and filters unsettled/settled', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({
        ExpenseStorage.storageKey: SharedExpense.encodeList([
          SharedExpense(
            id: 'u1',
            title: 'Wi-Fi',
            category: ExpenseCategory.internet,
            amount: 1000,
            paidBy: 'Alice',
            participants: const ['Alice', 'Bob'],
            createdAt: fixedNow,
          ),
          SharedExpense(
            id: 's1',
            title: 'Old Gas Bill',
            category: ExpenseCategory.utilities,
            amount: 800,
            paidBy: 'Bob',
            participants: const ['Alice', 'Bob'],
            settled: true,
            createdAt: fixedNow.subtract(const Duration(days: 1)),
          ),
        ]),
      });

      await tester.pumpWidget(
        MaterialApp(
          home: SharedExpensesScreen(clock: () => fixedNow),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('expense_summary_card')), findsOneWidget);
      expect(find.byKey(const Key('settlements_card')), findsOneWidget);
      expect(find.text('Bob → Alice'), findsOneWidget);
      expect(find.text('₹500.00'), findsOneWidget);

      await tester.tap(find.byKey(const Key('expense_filter_settled')));
      await tester.pumpAndSettle();
      expect(find.text('Old Gas Bill'), findsOneWidget);
      expect(find.text('Wi-Fi'), findsNothing);

      await tester.tap(find.byKey(const Key('expense_filter_unsettled')));
      await tester.pumpAndSettle();
      expect(find.text('Wi-Fi'), findsOneWidget);
      expect(find.text('Old Gas Bill'), findsNothing);
    });

    testWidgets(
      'adds custom-split expense, settles, and deletes with persistence',
      (tester) async {
        SharedPreferences.setMockInitialValues({});

        await tester.pumpWidget(
          MaterialApp(
            home: SharedExpensesScreen(clock: () => fixedNow),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('No shared expenses yet'), findsOneWidget);

        await tester.tap(find.byKey(const Key('add_expense_fab')));
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byKey(const Key('expense_title_field')),
          'Power Bill',
        );
        await tester.enterText(
          find.byKey(const Key('expense_amount_field')),
          '1000',
        );
        await tester.enterText(
          find.byKey(const Key('expense_paid_by_field')),
          'Alice',
        );
        await tester.enterText(
          find.byKey(const Key('expense_participants_field')),
          'Alice, Bob',
        );
        await tester.tap(find.byKey(const Key('expense_split_mode_field')));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Custom Shares').last);
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byKey(const Key('expense_custom_shares_field')),
          '300, 700',
        );
        await tester.tap(find.byKey(const Key('save_expense_button')));
        await tester.pumpAndSettle();

        expect(find.text('Power Bill'), findsOneWidget);
        expect(find.text('Bob → Alice'), findsOneWidget);
        expect(find.text('₹700.00'), findsOneWidget);

        const storage = ExpenseStorage();
        var saved = await storage.loadExpenses();
        expect(saved, hasLength(1));
        final id = saved.first.id;

        // Mark settled -> settlements card disappears
        await tester.tap(find.byKey(Key('toggle_settle_expense_$id')));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('settlements_card')), findsNothing);
        saved = await storage.loadExpenses();
        expect(saved.first.settled, isTrue);

        // Delete expense
        await tester.tap(find.byKey(Key('delete_expense_$id')));
        await tester.pumpAndSettle();
        expect(find.text('No shared expenses yet'), findsOneWidget);
        expect(await storage.loadExpenses(), isEmpty);
      },
    );

    testWidgets('opens from dashboard and rent calculator', (tester) async {
      SharedPreferences.setMockInitialValues({});
      await tester.pumpWidget(const RainWaterApp());
      await tester.pumpAndSettle();

      await tester.drag(
        find.descendant(
          of: find.byType(RainWaterApp),
          matching: find.byType(ListView),
        ).first,
        const Offset(0, -400),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('dashboard_expenses_tile')));
      await tester.pumpAndSettle();
      expect(find.text('Shared Expenses'), findsOneWidget);

      await tester.pageBack();
      await tester.pumpAndSettle();

      await tester.tap(find.text('Rent'));
      await tester.pumpAndSettle();
      await tester.drag(
        find.descendant(
          of: find.byType(RentCalculatorScreen),
          matching: find.byType(ListView),
        ),
        const Offset(0, -500),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('expenses_entry_card')));
      await tester.pumpAndSettle();
      expect(find.text('Shared Expenses'), findsOneWidget);
    });
  });
}
