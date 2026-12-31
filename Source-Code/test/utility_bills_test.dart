import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:rainwater_calculator/app.dart';
import 'package:rainwater_calculator/models/utility_bill.dart';
import 'package:rainwater_calculator/screens/rent_calculator_screen.dart';
import 'package:rainwater_calculator/screens/utility_bills_screen.dart';
import 'package:rainwater_calculator/services/utility_storage.dart';

void main() {
  final today = DateTime(2026, 12, 31);

  group('UtilityBill & UtilityPaymentRecord', () {
    test('computes overdue status, unpaid/paid totals, and type totals', () {
      final bills = [
        UtilityBill(
          id: 'u1',
          title: 'Power Bill',
          type: UtilityType.electricity,
          amount: 1450,
          dueDate: DateTime(2026, 12, 25),
          createdAt: today,
        ),
        UtilityBill(
          id: 'u2',
          title: 'Water Bill',
          type: UtilityType.water,
          amount: 450,
          dueDate: DateTime(2027, 1, 5),
          createdAt: today,
        ),
        UtilityBill(
          id: 'u3',
          title: 'November Power',
          type: UtilityType.electricity,
          amount: 1200,
          dueDate: DateTime(2026, 11, 25),
          isPaid: true,
          paidAt: DateTime(2026, 11, 24),
          paymentMethod: 'UPI',
          createdAt: today,
        ),
      ];

      expect(bills[0].isOverdue(from: today), isTrue);
      expect(bills[1].isOverdue(from: today), isFalse);
      expect(bills[2].isOverdue(from: today), isFalse);

      expect(UtilityBill.totalUnpaid(bills), 1900);
      expect(UtilityBill.totalPaid(bills), 1200);
      expect(UtilityBill.totalsByType(bills), {
        UtilityType.electricity: 2650,
        UtilityType.water: 450,
      });
    });

    test('round-trips bills and payment history JSON', () {
      final bills = [
        UtilityBill(
          id: 'b1',
          title: 'Gas Cylinder',
          type: UtilityType.gas,
          provider: 'Indane',
          billingPeriod: 'Dec 2026',
          amount: 950,
          dueDate: DateTime(2026, 12, 28),
          meterReading: '14.2 kg',
          isPaid: true,
          paidAt: today,
          paymentMethod: 'Card',
          paymentReference: 'TXN123',
          createdAt: today,
        ),
      ];
      final history = [
        UtilityPaymentRecord(
          id: 'h1',
          billId: 'b1',
          billTitle: 'Gas Cylinder',
          type: UtilityType.gas,
          amount: 950,
          paidAt: today,
          method: 'Card',
          reference: 'TXN123',
        ),
      ];

      final decodedBills =
          UtilityBill.decodeList(UtilityBill.encodeList(bills));
      final decodedHistory = UtilityPaymentRecord.decodeList(
        UtilityPaymentRecord.encodeList(history),
      );

      expect(decodedBills, hasLength(1));
      expect(decodedBills.first.provider, 'Indane');
      expect(decodedBills.first.paymentReference, 'TXN123');
      expect(decodedHistory, hasLength(1));
      expect(decodedHistory.first.method, 'Card');
      expect(decodedHistory.first.reference, 'TXN123');
    });
  });

  group('UtilityStorage', () {
    test('saves and loads bills and history from SharedPreferences', () async {
      SharedPreferences.setMockInitialValues({});
      const storage = UtilityStorage();

      await storage.saveBills([
        UtilityBill(
          id: 'ub1',
          title: 'Water Tanker',
          type: UtilityType.water,
          amount: 700,
          dueDate: today,
          createdAt: today,
        ),
      ]);
      await storage.saveHistory([
        UtilityPaymentRecord(
          id: 'uh1',
          billId: 'ub1',
          billTitle: 'Water Tanker',
          type: UtilityType.water,
          amount: 700,
          paidAt: today,
        ),
      ]);

      final loadedBills = await storage.loadBills();
      final loadedHistory = await storage.loadHistory();
      expect(loadedBills, hasLength(1));
      expect(loadedHistory, hasLength(1));
    });

    test('returns empty lists when stored JSON is corrupt', () async {
      SharedPreferences.setMockInitialValues({
        UtilityStorage.billsStorageKey: '{corrupt',
        UtilityStorage.historyStorageKey: '{corrupt',
      });
      const storage = UtilityStorage();

      expect(await storage.loadBills(), isEmpty);
      expect(await storage.loadHistory(), isEmpty);
    });
  });

  group('UtilityBillsScreen', () {
    testWidgets('filters bills and switches to payment history tab', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({
        UtilityStorage.billsStorageKey: UtilityBill.encodeList([
          UtilityBill(
            id: 'ov1',
            title: 'Overdue Power',
            type: UtilityType.electricity,
            amount: 1600,
            dueDate: DateTime(2026, 12, 20),
            createdAt: today,
          ),
          UtilityBill(
            id: 'pd1',
            title: 'Paid Water',
            type: UtilityType.water,
            amount: 500,
            dueDate: DateTime(2026, 12, 10),
            isPaid: true,
            paidAt: DateTime(2026, 12, 9),
            paymentMethod: 'UPI',
            createdAt: today,
          ),
        ]),
        UtilityStorage.historyStorageKey: UtilityPaymentRecord.encodeList([
          UtilityPaymentRecord(
            id: 'h1',
            billId: 'pd1',
            billTitle: 'Paid Water',
            type: UtilityType.water,
            amount: 500,
            paidAt: DateTime(2026, 12, 9),
            method: 'UPI',
            reference: 'UPI-901',
          ),
        ]),
      });

      await tester.pumpWidget(
        MaterialApp(
          home: UtilityBillsScreen(clock: () => today),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('utility_summary_card')), findsOneWidget);
      expect(find.text('Overdue Power'), findsOneWidget);
      expect(find.text('Paid Water'), findsOneWidget);

      await tester.tap(find.byKey(const Key('utility_filter_overdue')));
      await tester.pumpAndSettle();
      expect(find.text('Overdue Power'), findsOneWidget);
      expect(find.text('Paid Water'), findsNothing);

      await tester.tap(find.byKey(const Key('utility_filter_paid')));
      await tester.pumpAndSettle();
      expect(find.text('Paid Water'), findsOneWidget);
      expect(find.text('Overdue Power'), findsNothing);

      // Switch to History tab
      await tester.tap(find.text('History (1)'));
      await tester.pumpAndSettle();
      expect(find.text('Paid Water'), findsOneWidget);
      expect(find.textContaining('UPI-901'), findsOneWidget);
    });

    testWidgets(
      'adds bill, records payment into history, and deletes with persistence',
      (tester) async {
        SharedPreferences.setMockInitialValues({});

        await tester.pumpWidget(
          MaterialApp(
            home: UtilityBillsScreen(clock: () => today),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('No utility bills tracked yet'), findsOneWidget);

        // Add utility bill
        await tester.tap(find.byKey(const Key('add_utility_bill_fab')));
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byKey(const Key('utility_title_field')),
          'BESCOM Electricity',
        );
        await tester.enterText(
          find.byKey(const Key('utility_amount_field')),
          '1850',
        );
        await tester.enterText(
          find.byKey(const Key('utility_provider_field')),
          'BESCOM',
        );
        await tester.enterText(
          find.byKey(const Key('utility_period_field')),
          'Dec 2026',
        );
        await tester.enterText(
          find.byKey(const Key('utility_meter_field')),
          '210 kWh',
        );
        await tester.tap(find.byKey(const Key('save_utility_bill_button')));
        await tester.pumpAndSettle();

        expect(find.text('BESCOM Electricity'), findsOneWidget);
        expect(find.text('Meter / Usage: 210 kWh'), findsOneWidget);

        const storage = UtilityStorage();
        var bills = await storage.loadBills();
        expect(bills, hasLength(1));
        final billId = bills.first.id;

        // Record payment -> updates bill & logs history entry
        await tester.tap(find.byKey(Key('pay_utility_bill_$billId')));
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byKey(const Key('utility_payment_ref_field')),
          'REF7788',
        );
        await tester.tap(
          find.byKey(const Key('confirm_utility_payment_button')),
        );
        await tester.pumpAndSettle();

        expect(find.text('Paid via UPI (REF7788)'), findsOneWidget);
        bills = await storage.loadBills();
        var history = await storage.loadHistory();
        expect(bills.first.isPaid, isTrue);
        expect(history, hasLength(1));
        final historyId = history.first.id;

        // View in History tab & delete history entry
        await tester.tap(find.text('History (1)'));
        await tester.pumpAndSettle();
        expect(find.text('BESCOM Electricity'), findsOneWidget);
        await tester.tap(find.byKey(Key('delete_utility_history_$historyId')));
        await tester.pumpAndSettle();
        expect(find.text('No utility payments recorded yet'), findsOneWidget);
        expect(await storage.loadHistory(), isEmpty);

        // Switch back to Bills tab and delete bill
        await tester.tap(find.text('Bills (1)'));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(Key('delete_utility_bill_$billId')));
        await tester.pumpAndSettle();
        expect(find.text('No utility bills tracked yet'), findsOneWidget);
        expect(await storage.loadBills(), isEmpty);
      },
    );

    testWidgets('opens from dashboard and rent calculator', (tester) async {
      SharedPreferences.setMockInitialValues({});
      await tester.pumpWidget(const RainWaterApp());
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.byKey(const Key('dashboard_utilities_tile')),
        300,
        scrollable: find
            .descendant(
              of: find.byType(RainWaterApp),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('dashboard_utilities_tile')));
      await tester.pumpAndSettle();
      expect(find.text('Utility Bills & History'), findsOneWidget);

      await tester.pageBack();
      await tester.pumpAndSettle();

      await tester.tap(find.text('Rent'));
      await tester.pumpAndSettle();
      await tester.drag(
        find.descendant(
          of: find.byType(RentCalculatorScreen),
          matching: find.byType(ListView),
        ),
        const Offset(0, -1100),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('utilities_entry_card')));
      await tester.pumpAndSettle();
      expect(find.text('Utility Bills & History'), findsOneWidget);
    });
  });
}
