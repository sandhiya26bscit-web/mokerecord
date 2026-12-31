import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:rainwater_calculator/app.dart';
import 'package:rainwater_calculator/models/expense_analytics.dart';
import 'package:rainwater_calculator/models/payment_schedule.dart';
import 'package:rainwater_calculator/models/repair_record.dart';
import 'package:rainwater_calculator/models/shared_expense.dart';
import 'package:rainwater_calculator/models/utility_bill.dart';
import 'package:rainwater_calculator/screens/expense_analytics_screen.dart';
import 'package:rainwater_calculator/screens/rent_calculator_screen.dart';
import 'package:rainwater_calculator/services/analytics_service.dart';
import 'package:rainwater_calculator/services/expense_storage.dart';
import 'package:rainwater_calculator/services/payment_storage.dart';
import 'package:rainwater_calculator/services/repair_storage.dart';
import 'package:rainwater_calculator/services/utility_storage.dart';

void main() {
  final referenceDate = DateTime(2026, 12, 31);

  group('ExpenseAnalyticsReport', () {
    test('aggregates monthly spend across rent, utilities, shared bills, and repairs without double counting', () {
      final report = ExpenseAnalyticsReport.buildReport(
        referenceDate: referenceDate,
        monthCount: 3,
        payments: [
          PaymentEntry(
            id: 'p1',
            title: 'Dec Rent',
            category: PaymentCategory.rent,
            amount: 15000,
            dueDate: DateTime(2026, 12, 5),
            isPaid: true,
            paidAt: DateTime(2026, 12, 5),
          ),
          PaymentEntry(
            id: 'p2',
            title: 'Nov Rent',
            category: PaymentCategory.rent,
            amount: 15000,
            dueDate: DateTime(2026, 11, 5),
            isPaid: true,
            paidAt: DateTime(2026, 11, 5),
          ),
          PaymentEntry(
            id: 'p_unpaid',
            title: 'Jan Rent',
            category: PaymentCategory.rent,
            amount: 15000,
            dueDate: DateTime(2026, 12, 28),
            isPaid: false,
          ),
        ],
        utilityBills: [
          UtilityBill(
            id: 'ub_in_hist',
            title: 'Power',
            amount: 1200,
            dueDate: DateTime(2026, 12, 10),
            isPaid: true,
            paidAt: DateTime(2026, 12, 10),
            createdAt: DateTime(2026, 12, 1),
          ),
        ],
        utilityHistory: [
          UtilityPaymentRecord(
            id: 'uh1',
            billId: 'ub_in_hist',
            billTitle: 'Power',
            type: UtilityType.electricity,
            amount: 1200,
            paidAt: DateTime(2026, 12, 10),
          ),
        ],
        sharedExpenses: [
          SharedExpense(
            id: 'se1',
            title: 'Groceries',
            category: ExpenseCategory.groceries,
            amount: 800,
            paidBy: 'Alice',
            participants: const ['Alice', 'Bob'],
            createdAt: DateTime(2026, 12, 14),
          ),
        ],
        repairs: [
          RepairRecord(
            id: 'rep1',
            title: 'Fix tap',
            status: RepairStatus.completed,
            cost: 1000,
            recordedAt: DateTime(2026, 12, 18),
            completedAt: DateTime(2026, 12, 19),
          ),
          RepairRecord(
            id: 'rep_pending',
            title: 'Pending paint',
            status: RepairStatus.pending,
            cost: 3000,
            recordedAt: DateTime(2026, 12, 20),
          ),
        ],
      );

      expect(report.months, hasLength(3));
      expect(report.months[0].monthKey, '2026-10');
      expect(report.months[1].monthKey, '2026-11');
      expect(report.months[2].monthKey, '2026-12');

      expect(report.months[1].rentTotal, 15000);
      expect(report.months[2].rentTotal, 15000);
      expect(report.months[2].utilitiesTotal, 1200); // not double-counted
      expect(report.months[2].sharedTotal, 800);
      expect(report.months[2].repairsTotal, 1000);
      expect(report.months[2].total, 18000);

      expect(report.totalSpend, 33000);
      expect(report.averageMonthlySpend, 11000);
      expect(report.highestMonth?.monthKey, '2026-12');
      expect(report.categoryTotals[ExpenseAnalyticsCategory.rent], 30000);
    });
  });

  group('ExpenseAnalyticsService', () {
    test('loads and aggregates stored expenses across services', () async {
      SharedPreferences.setMockInitialValues({});
      await const PaymentStorage().savePayments([
        PaymentEntry(
          id: 'p1',
          title: 'Rent',
          amount: 16000,
          dueDate: DateTime(2026, 12, 5),
          isPaid: true,
          paidAt: DateTime(2026, 12, 5),
        ),
      ]);
      await const UtilityStorage().saveHistory([
        UtilityPaymentRecord(
          id: 'u1',
          billId: 'b1',
          billTitle: 'Water',
          type: UtilityType.water,
          amount: 500,
          paidAt: DateTime(2026, 12, 8),
        ),
      ]);
      await const ExpenseStorage().saveExpenses([
        SharedExpense(
          id: 'e1',
          title: 'Wi-Fi',
          category: ExpenseCategory.internet,
          amount: 900,
          paidBy: 'Alice',
          participants: const ['Alice', 'Bob'],
          createdAt: DateTime(2026, 12, 12),
        ),
      ]);
      await const RepairStorage().saveRepairs([
        RepairRecord(
          id: 'r1',
          title: 'Door hinge',
          status: RepairStatus.completed,
          cost: 600,
          recordedAt: DateTime(2026, 12, 15),
          completedAt: DateTime(2026, 12, 16),
        ),
      ]);

      const service = ExpenseAnalyticsService();
      final report = await service.loadReport(
        referenceDate: referenceDate,
        monthCount: 6,
      );

      expect(report.months, hasLength(6));
      expect(report.totalSpend, 18000);
      expect(report.highestMonth?.monthKey, '2026-12');
    });
  });

  group('ExpenseAnalyticsScreen', () {
    testWidgets('shows empty state when there are no expenses', (tester) async {
      SharedPreferences.setMockInitialValues({});

      await tester.pumpWidget(
        MaterialApp(
          home: ExpenseAnalyticsScreen(clock: () => referenceDate),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('analytics_summary_card')), findsOneWidget);
      expect(find.byKey(const Key('analytics_empty_card')), findsOneWidget);
      expect(find.text('No expense data for this period'), findsOneWidget);
    });

    testWidgets(
      'renders monthly bar chart, category donut chart, month selector, and range switcher',
      (tester) async {
        SharedPreferences.setMockInitialValues({
          PaymentStorage.storageKey: PaymentEntry.encodeList([
            PaymentEntry(
              id: 'p_nov',
              title: 'Nov Rent',
              amount: 14000,
              dueDate: DateTime(2026, 11, 5),
              isPaid: true,
              paidAt: DateTime(2026, 11, 5),
            ),
            PaymentEntry(
              id: 'p_dec',
              title: 'Dec Rent',
              amount: 16000,
              dueDate: DateTime(2026, 12, 5),
              isPaid: true,
              paidAt: DateTime(2026, 12, 5),
            ),
          ]),
          UtilityStorage.historyStorageKey: UtilityPaymentRecord.encodeList([
            UtilityPaymentRecord(
              id: 'u_dec',
              billId: 'b1',
              billTitle: 'Power',
              type: UtilityType.electricity,
              amount: 2000,
              paidAt: DateTime(2026, 12, 10),
            ),
          ]),
        });

        await tester.pumpWidget(
          MaterialApp(
            home: ExpenseAnalyticsScreen(clock: () => referenceDate),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('₹32000'), findsOneWidget);
        expect(
          find.byKey(const Key('analytics_monthly_chart_card')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('analytics_bar_chart_canvas')),
          findsOneWidget,
        );
        expect(find.text('Dec 2026 Breakdown'), findsOneWidget);

        // Select November chip -> updates breakdown card
        await tester.ensureVisible(
          find.byKey(const Key('analytics_month_chip_2026-11')),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('analytics_month_chip_2026-11')));
        await tester.pumpAndSettle();
        expect(find.text('Nov 2026 Breakdown'), findsOneWidget);

        // Scroll to category distribution donut chart
        await tester.drag(find.byType(ListView), const Offset(0, -350));
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('analytics_category_chart_card')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('analytics_donut_chart_canvas')),
          findsOneWidget,
        );

        // Switch range to 3 Months
        await tester.drag(find.byType(ListView), const Offset(0, 350));
        await tester.pumpAndSettle();
        await tester.tap(find.text('3 Months'));
        await tester.pumpAndSettle();
        expect(find.text('Oct (₹0)'), findsOneWidget);
      },
    );

    testWidgets('opens from dashboard, rent calculator, and history tab', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({});
      await tester.pumpWidget(const RainWaterApp());
      await tester.pumpAndSettle();

      await tester.drag(
        find.descendant(
          of: find.byType(RainWaterApp),
          matching: find.byType(ListView),
        ).first,
        const Offset(0, -1500),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('dashboard_analytics_tile')));
      await tester.pumpAndSettle();
      expect(find.text('Expense Analytics'), findsOneWidget);

      await tester.pageBack();
      await tester.pumpAndSettle();

      await tester.tap(find.text('Rent'));
      await tester.pumpAndSettle();
      await tester.drag(
        find.descendant(
          of: find.byType(RentCalculatorScreen),
          matching: find.byType(ListView),
        ),
        const Offset(0, -1700),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('analytics_entry_card')));
      await tester.pumpAndSettle();
      expect(find.text('Expense Analytics'), findsOneWidget);

      await tester.pageBack();
      await tester.pumpAndSettle();

      await tester.tap(find.text('History'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('history_analytics_tile')));
      await tester.pumpAndSettle();
      expect(find.text('Expense Analytics'), findsOneWidget);
    });
  });
}
