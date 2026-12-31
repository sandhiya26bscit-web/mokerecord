import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:rainwater_calculator/app.dart';
import 'package:rainwater_calculator/models/inspection_report.dart';
import 'package:rainwater_calculator/models/payment_schedule.dart';
import 'package:rainwater_calculator/models/repair_record.dart';
import 'package:rainwater_calculator/models/timeline_event.dart';
import 'package:rainwater_calculator/models/utility_bill.dart';
import 'package:rainwater_calculator/screens/rent_calculator_screen.dart';
import 'package:rainwater_calculator/screens/rental_timeline_screen.dart';
import 'package:rainwater_calculator/services/inspection_storage.dart';
import 'package:rainwater_calculator/services/payment_storage.dart';
import 'package:rainwater_calculator/services/repair_storage.dart';
import 'package:rainwater_calculator/services/timeline_storage.dart';
import 'package:rainwater_calculator/services/utility_storage.dart';

void main() {
  final today = DateTime(2026, 12, 31);

  group('TimelineEvent', () {
    test('matchesQuery checks title, subtitle, status, and category', () {
      final event = TimelineEvent(
        id: 't1',
        title: 'December Rent Paid',
        subtitle: 'Rent · Bank Transfer',
        category: TimelineCategory.payment,
        occurredAt: today,
        amount: 16000,
        statusLabel: 'Paid',
        isPayment: true,
      );

      expect(event.matchesQuery('december'), isTrue);
      expect(event.matchesQuery('bank transfer'), isTrue);
      expect(event.matchesQuery('paid'), isTrue);
      expect(event.matchesQuery('payment'), isTrue);
      expect(event.matchesQuery('plumbing'), isFalse);
    });

    test('round-trips JSON list encoding and decoding', () {
      final items = [
        TimelineEvent(
          id: 'custom_1',
          title: 'Key Handover',
          subtitle: 'Received 2 sets of keys',
          category: TimelineCategory.milestone,
          occurredAt: today,
          statusLabel: 'Completed',
          isPayment: false,
          isCustom: true,
        ),
      ];

      final raw = TimelineEvent.encodeList(items);
      final decoded = TimelineEvent.decodeList(raw);

      expect(decoded, hasLength(1));
      expect(decoded.first.title, 'Key Handover');
      expect(decoded.first.category, TimelineCategory.milestone);
      expect(decoded.first.isCustom, isTrue);
    });
  });

  group('TimelineStorage', () {
    test('aggregates payments, utility history, inspections, repairs, and custom events sorted newest first', () async {
      SharedPreferences.setMockInitialValues({});
      const paymentStorage = PaymentStorage();
      const utilityStorage = UtilityStorage();
      const inspectionStorage = InspectionStorage();
      const repairStorage = RepairStorage();
      const timelineStorage = TimelineStorage();

      await paymentStorage.savePayments([
        PaymentEntry(
          id: 'p1',
          title: 'December Rent',
          amount: 15000,
          dueDate: DateTime(2026, 12, 5),
          isPaid: true,
          paidAt: DateTime(2026, 12, 4),
        ),
      ]);
      await utilityStorage.saveHistory([
        UtilityPaymentRecord(
          id: 'uh1',
          billId: 'b1',
          billTitle: 'Electricity Bill',
          type: UtilityType.electricity,
          amount: 1200,
          paidAt: DateTime(2026, 12, 20),
          method: 'UPI',
        ),
      ]);
      await inspectionStorage.saveReports([
        InspectionReport(
          id: 'i1',
          propertyName: 'Flat 2B',
          type: InspectionType.moveIn,
          inspectedAt: DateTime(2026, 12, 1),
        ),
      ]);
      await repairStorage.saveRepairs([
        RepairRecord(
          id: 'r1',
          title: 'Fix tap',
          status: RepairStatus.completed,
          cost: 450,
          recordedAt: DateTime(2026, 12, 10),
          completedAt: DateTime(2026, 12, 12),
        ),
      ]);
      await timelineStorage.saveCustomEvents([
        TimelineEvent(
          id: 'c1',
          title: 'Advance Paid',
          category: TimelineCategory.payment,
          occurredAt: DateTime(2026, 12, 30),
          amount: 30000,
          isPayment: true,
          isCustom: true,
        ),
      ]);

      final all = await timelineStorage.loadAllEvents(clock: today);
      expect(all, hasLength(5));
      expect(all.first.title, 'Advance Paid');
      expect(all.last.title, 'Flat 2B (Move-In)');
      expect(all.where((e) => e.isPayment), hasLength(4));
    });

    test('returns empty custom list when stored JSON is corrupt', () async {
      SharedPreferences.setMockInitialValues({
        TimelineStorage.customStorageKey: '{corrupt',
      });
      const storage = TimelineStorage();

      expect(await storage.loadCustomEvents(), isEmpty);
    });
  });

  group('RentalTimelineScreen', () {
    testWidgets(
      'displays aggregated timeline and filters Payments vs Activities and search',
      (tester) async {
        SharedPreferences.setMockInitialValues({
          PaymentStorage.storageKey: PaymentEntry.encodeList([
            PaymentEntry(
              id: 'p1',
              title: 'December Rent',
              amount: 15000,
              dueDate: DateTime(2026, 12, 5),
              isPaid: true,
              paidAt: DateTime(2026, 12, 5),
            ),
          ]),
          InspectionStorage.storageKey: InspectionReport.encodeList([
            InspectionReport(
              id: 'i1',
              propertyName: 'Oakwood 2BHK',
              type: InspectionType.moveIn,
              inspectedAt: DateTime(2026, 12, 1),
            ),
          ]),
        });

        await tester.pumpWidget(
          MaterialApp(
            home: RentalTimelineScreen(clock: () => today),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('timeline_summary_card')), findsOneWidget);
        expect(find.text('December Rent'), findsOneWidget);
        expect(find.text('Oakwood 2BHK (Move-In)'), findsOneWidget);

        // Filter Payments only
        await tester.tap(find.byKey(const Key('timeline_filter_payments')));
        await tester.pumpAndSettle();
        expect(find.text('December Rent'), findsOneWidget);
        expect(find.text('Oakwood 2BHK (Move-In)'), findsNothing);

        // Filter Activities only
        await tester.tap(find.byKey(const Key('timeline_filter_activities')));
        await tester.pumpAndSettle();
        expect(find.text('Oakwood 2BHK (Move-In)'), findsOneWidget);
        expect(find.text('December Rent'), findsNothing);

        // Reset to All and search
        await tester.tap(find.byKey(const Key('timeline_filter_all')));
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byKey(const Key('timeline_search_field')),
          'oakwood',
        );
        await tester.pumpAndSettle();
        expect(find.text('Oakwood 2BHK (Move-In)'), findsOneWidget);
        expect(find.text('December Rent'), findsNothing);
      },
    );

    testWidgets(
      'logs and deletes custom timeline event with persistence',
      (tester) async {
        SharedPreferences.setMockInitialValues({});

        await tester.pumpWidget(
          MaterialApp(
            home: RentalTimelineScreen(clock: () => today),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('No timeline activity yet'), findsOneWidget);

        // Log custom milestone
        await tester.tap(find.byKey(const Key('add_timeline_event_fab')));
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byKey(const Key('timeline_title_field')),
          'Security Deposit Handover',
        );
        await tester.enterText(
          find.byKey(const Key('timeline_amount_field')),
          '40000',
        );
        await tester.enterText(
          find.byKey(const Key('timeline_subtitle_field')),
          'Paid to landlord',
        );
        await tester.ensureVisible(
          find.byKey(const Key('timeline_is_payment_checkbox')),
        );
        await tester.tap(find.byKey(const Key('timeline_is_payment_checkbox')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('save_timeline_event_button')));
        await tester.pumpAndSettle();

        expect(find.text('Security Deposit Handover'), findsOneWidget);
        expect(find.text('₹40000'), findsOneWidget);

        const storage = TimelineStorage();
        final saved = await storage.loadCustomEvents();
        expect(saved, hasLength(1));
        expect(saved.first.isPayment, isTrue);
        final id = saved.first.id;

        await tester.ensureVisible(
          find.byKey(Key('delete_timeline_event_$id')),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(Key('delete_timeline_event_$id')));
        await tester.pumpAndSettle();

        expect(find.text('No timeline activity yet'), findsOneWidget);
        expect(await storage.loadCustomEvents(), isEmpty);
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
        const Offset(0, -1300),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('dashboard_timeline_tile')));
      await tester.pumpAndSettle();
      expect(find.text('Rental Timeline'), findsOneWidget);

      await tester.pageBack();
      await tester.pumpAndSettle();

      await tester.tap(find.text('Rent'));
      await tester.pumpAndSettle();
      await tester.drag(
        find.descendant(
          of: find.byType(RentCalculatorScreen),
          matching: find.byType(ListView),
        ),
        const Offset(0, -1500),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('timeline_entry_card')));
      await tester.pumpAndSettle();
      expect(find.text('Rental Timeline'), findsOneWidget);

      await tester.pageBack();
      await tester.pumpAndSettle();

      await tester.tap(find.text('History'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('history_timeline_tile')));
      await tester.pumpAndSettle();
      expect(find.text('Rental Timeline'), findsOneWidget);
    });
  });
}
