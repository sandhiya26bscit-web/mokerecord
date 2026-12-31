import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:rainwater_calculator/app.dart';
import 'package:rainwater_calculator/models/repair_record.dart';
import 'package:rainwater_calculator/screens/rent_calculator_screen.dart';
import 'package:rainwater_calculator/screens/repairs_screen.dart';
import 'package:rainwater_calculator/services/repair_storage.dart';

void main() {
  final fixedNow = DateTime(2026, 12, 31, 12, 0);

  group('RepairRecord', () {
    test('computes pending and completed counts and cost totals', () {
      final records = [
        RepairRecord(
          id: 'r1',
          title: 'Fix tap',
          status: RepairStatus.pending,
          cost: 500,
          recordedAt: fixedNow,
        ),
        RepairRecord(
          id: 'r2',
          title: 'Replace switchboard',
          category: RepairCategory.electrical,
          status: RepairStatus.completed,
          cost: 1200,
          recordedAt: fixedNow.subtract(const Duration(days: 2)),
          completedAt: fixedNow.subtract(const Duration(days: 1)),
        ),
        RepairRecord(
          id: 'r3',
          title: 'Repaint balcony grill',
          category: RepairCategory.painting,
          status: RepairStatus.completed,
          cost: 800,
          recordedAt: fixedNow.subtract(const Duration(days: 3)),
          completedAt: fixedNow.subtract(const Duration(days: 2)),
        ),
      ];

      expect(RepairRecord.pendingCount(records), 1);
      expect(RepairRecord.completedCount(records), 2);
      expect(RepairRecord.totalPendingEstimate(records), 500);
      expect(RepairRecord.totalCompletedCost(records), 2000);
    });

    test('round-trips JSON list encoding and decoding', () {
      final items = [
        RepairRecord(
          id: 'r10',
          title: 'Cupboard hinge',
          category: RepairCategory.carpentry,
          status: RepairStatus.completed,
          cost: 450,
          vendorOrNotes: 'Carpenter Ramesh',
          recordedAt: fixedNow,
          completedAt: fixedNow,
        ),
      ];

      final raw = RepairRecord.encodeList(items);
      final decoded = RepairRecord.decodeList(raw);

      expect(decoded, hasLength(1));
      expect(decoded.first.category, RepairCategory.carpentry);
      expect(decoded.first.status, RepairStatus.completed);
      expect(decoded.first.cost, 450);
      expect(decoded.first.vendorOrNotes, 'Carpenter Ramesh');
      expect(decoded.first.completedAt, isNotNull);
    });
  });

  group('RepairStorage', () {
    test('saves and loads repairs from SharedPreferences', () async {
      SharedPreferences.setMockInitialValues({});
      const storage = RepairStorage();

      await storage.saveRepairs([
        RepairRecord(
          id: 's1',
          title: 'Door closer',
          category: RepairCategory.carpentry,
          cost: 750,
          recordedAt: fixedNow,
        ),
      ]);

      final loaded = await storage.loadRepairs();
      expect(loaded, hasLength(1));
      expect(loaded.first.title, 'Door closer');
    });

    test('returns empty list when stored JSON is corrupt', () async {
      SharedPreferences.setMockInitialValues({
        RepairStorage.storageKey: '{corrupt',
      });
      const storage = RepairStorage();

      expect(await storage.loadRepairs(), isEmpty);
    });
  });

  group('RepairsScreen', () {
    testWidgets('shows summary and filters pending vs completed', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({
        RepairStorage.storageKey: RepairRecord.encodeList([
          RepairRecord(
            id: 'p1',
            title: 'Window latch',
            status: RepairStatus.pending,
            cost: 350,
            recordedAt: fixedNow,
          ),
          RepairRecord(
            id: 'c1',
            title: 'Geyser element',
            category: RepairCategory.appliance,
            status: RepairStatus.completed,
            cost: 1500,
            recordedAt: fixedNow.subtract(const Duration(days: 1)),
            completedAt: fixedNow,
          ),
        ]),
      });

      await tester.pumpWidget(
        MaterialApp(
          home: RepairsScreen(clock: () => fixedNow),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('repairs_summary_card')), findsOneWidget);
      expect(find.text('Window latch'), findsOneWidget);
      expect(find.text('Geyser element'), findsOneWidget);

      await tester.tap(find.byKey(const Key('repair_filter_pending')));
      await tester.pumpAndSettle();
      expect(find.text('Window latch'), findsOneWidget);
      expect(find.text('Geyser element'), findsNothing);

      await tester.tap(find.byKey(const Key('repair_filter_completed')));
      await tester.pumpAndSettle();
      expect(find.text('Geyser element'), findsOneWidget);
      expect(find.text('Window latch'), findsNothing);
    });

    testWidgets(
      'adds pending repair, completes with cost, reopens, and deletes',
      (tester) async {
        SharedPreferences.setMockInitialValues({});

        await tester.pumpWidget(
          MaterialApp(
            home: RepairsScreen(clock: () => fixedNow),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('No repairs logged yet'), findsOneWidget);

        // Add pending repair
        await tester.tap(find.byKey(const Key('add_repair_fab')));
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byKey(const Key('repair_title_field')),
          'Bathroom pipe seal',
        );
        await tester.enterText(
          find.byKey(const Key('repair_cost_field')),
          '400',
        );
        await tester.enterText(
          find.byKey(const Key('repair_notes_field')),
          'Plumber estimate',
        );
        await tester.tap(find.byKey(const Key('save_repair_button')));
        await tester.pumpAndSettle();

        expect(find.text('Bathroom pipe seal'), findsOneWidget);
        expect(find.text('Est. cost: ₹400.00'), findsOneWidget);

        const storage = RepairStorage();
        var saved = await storage.loadRepairs();
        expect(saved, hasLength(1));
        final id = saved.first.id;

        // Complete with updated final cost
        await tester.tap(find.byKey(Key('toggle_repair_status_$id')));
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byKey(const Key('complete_repair_cost_field')),
          '550',
        );
        await tester.tap(find.byKey(const Key('confirm_complete_repair_button')));
        await tester.pumpAndSettle();

        expect(find.text('Paid: ₹550.00'), findsOneWidget);
        saved = await storage.loadRepairs();
        expect(saved.first.status, RepairStatus.completed);
        expect(saved.first.cost, 550);

        // Reopen repair
        await tester.tap(find.byKey(Key('toggle_repair_status_$id')));
        await tester.pumpAndSettle();
        saved = await storage.loadRepairs();
        expect(saved.first.status, RepairStatus.pending);

        // Delete repair
        await tester.tap(find.byKey(Key('delete_repair_$id')));
        await tester.pumpAndSettle();
        expect(find.text('No repairs logged yet'), findsOneWidget);
        expect(await storage.loadRepairs(), isEmpty);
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
        const Offset(0, -700),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('dashboard_repairs_tile')));
      await tester.pumpAndSettle();
      expect(find.text('Repairs & Tasks'), findsOneWidget);

      await tester.pageBack();
      await tester.pumpAndSettle();

      await tester.tap(find.text('Rent'));
      await tester.pumpAndSettle();
      await tester.drag(
        find.descendant(
          of: find.byType(RentCalculatorScreen),
          matching: find.byType(ListView),
        ),
        const Offset(0, -800),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('repairs_entry_card')));
      await tester.pumpAndSettle();
      expect(find.text('Repairs & Tasks'), findsOneWidget);
    });
  });
}
