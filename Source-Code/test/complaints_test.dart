import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:rainwater_calculator/app.dart';
import 'package:rainwater_calculator/models/complaint_ticket.dart';
import 'package:rainwater_calculator/screens/complaints_screen.dart';
import 'package:rainwater_calculator/screens/rent_calculator_screen.dart';
import 'package:rainwater_calculator/services/complaint_storage.dart';

void main() {
  final fixedNow = DateTime(2026, 12, 31, 11, 55);

  group('ComplaintTicket', () {
    test('tracks open state and nextStatus transitions', () {
      final submitted = ComplaintTicket(
        id: 'c1',
        title: 'Water leak',
        description: 'Under sink pipe dripping',
        createdAt: fixedNow,
        updatedAt: fixedNow,
      );
      expect(submitted.isOpen, isTrue);
      expect(submitted.nextStatus, ComplaintStatus.inProgress);

      final inProgress = submitted.copyWith(status: ComplaintStatus.inProgress);
      expect(inProgress.isOpen, isTrue);
      expect(inProgress.nextStatus, ComplaintStatus.resolved);

      final resolved = inProgress.copyWith(status: ComplaintStatus.resolved);
      expect(resolved.isOpen, isFalse);
      expect(resolved.nextStatus, isNull);
    });

    test('round-trips JSON list encoding and decoding', () {
      final items = [
        ComplaintTicket(
          id: 'c2',
          title: 'Main gate light out',
          description: 'Bulb flickers at night',
          category: ComplaintCategory.electrical,
          priority: ComplaintPriority.high,
          status: ComplaintStatus.inProgress,
          resolutionNote: 'Electrician scheduled',
          createdAt: fixedNow,
          updatedAt: fixedNow,
        ),
      ];

      final raw = ComplaintTicket.encodeList(items);
      final decoded = ComplaintTicket.decodeList(raw);

      expect(decoded, hasLength(1));
      expect(decoded.first.category, ComplaintCategory.electrical);
      expect(decoded.first.priority, ComplaintPriority.high);
      expect(decoded.first.status, ComplaintStatus.inProgress);
      expect(decoded.first.resolutionNote, 'Electrician scheduled');
    });
  });

  group('ComplaintStorage', () {
    test('saves and loads complaints from SharedPreferences', () async {
      SharedPreferences.setMockInitialValues({});
      const storage = ComplaintStorage();

      await storage.saveComplaints([
        ComplaintTicket(
          id: 's1',
          title: 'AC noise',
          description: 'Rattling sound in bedroom AC',
          category: ComplaintCategory.appliance,
          createdAt: fixedNow,
          updatedAt: fixedNow,
        ),
      ]);

      final loaded = await storage.loadComplaints();
      expect(loaded, hasLength(1));
      expect(loaded.first.title, 'AC noise');
    });

    test('returns empty list when stored JSON is corrupt', () async {
      SharedPreferences.setMockInitialValues({
        ComplaintStorage.storageKey: '{corrupt',
      });
      const storage = ComplaintStorage();

      expect(await storage.loadComplaints(), isEmpty);
    });
  });

  group('ComplaintsScreen', () {
    testWidgets('shows status summary and filters by status', (tester) async {
      SharedPreferences.setMockInitialValues({
        ComplaintStorage.storageKey: ComplaintTicket.encodeList([
          ComplaintTicket(
            id: 'sub1',
            title: 'Tap dripping',
            description: 'Kitchen tap',
            status: ComplaintStatus.submitted,
            createdAt: fixedNow,
            updatedAt: fixedNow,
          ),
          ComplaintTicket(
            id: 'prog1',
            title: 'Hallway bulb',
            description: 'Needs replacement',
            status: ComplaintStatus.inProgress,
            createdAt: fixedNow.subtract(const Duration(hours: 2)),
            updatedAt: fixedNow.subtract(const Duration(hours: 1)),
          ),
          ComplaintTicket(
            id: 'res1',
            title: 'Door lock jammed',
            description: 'Oiled and fixed',
            status: ComplaintStatus.resolved,
            createdAt: fixedNow.subtract(const Duration(days: 1)),
            updatedAt: fixedNow.subtract(const Duration(hours: 3)),
          ),
        ]),
      });

      await tester.pumpWidget(
        MaterialApp(
          home: ComplaintsScreen(clock: () => fixedNow),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('complaints_summary_card')), findsOneWidget);
      expect(find.text('Tap dripping'), findsOneWidget);
      expect(find.text('Hallway bulb'), findsOneWidget);

      await tester.tap(find.byKey(const Key('complaint_filter_inProgress')));
      await tester.pumpAndSettle();
      expect(find.text('Hallway bulb'), findsOneWidget);
      expect(find.text('Tap dripping'), findsNothing);

      await tester.tap(find.byKey(const Key('complaint_filter_resolved')));
      await tester.pumpAndSettle();
      expect(find.text('Door lock jammed'), findsOneWidget);
      expect(find.text('Hallway bulb'), findsNothing);
    });

    testWidgets(
      'submits complaint, updates status with note, and deletes with persistence',
      (tester) async {
        SharedPreferences.setMockInitialValues({});

        await tester.pumpWidget(
          MaterialApp(
            home: ComplaintsScreen(clock: () => fixedNow),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('No complaints submitted yet'), findsOneWidget);

        // Submit complaint
        await tester.tap(find.byKey(const Key('add_complaint_fab')));
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byKey(const Key('complaint_title_field')),
          'Breaker tripping',
        );
        await tester.tap(find.byKey(const Key('complaint_category_field')));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Electrical').last);
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('complaint_priority_field')));
        await tester.pumpAndSettle();
        await tester.tap(find.text('High').last);
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byKey(const Key('complaint_description_field')),
          'Main MCB trips when geyser runs',
        );
        await tester.tap(find.byKey(const Key('save_complaint_button')));
        await tester.pumpAndSettle();

        expect(find.text('Breaker tripping'), findsOneWidget);

        const storage = ComplaintStorage();
        var saved = await storage.loadComplaints();
        expect(saved, hasLength(1));
        expect(saved.first.status, ComplaintStatus.submitted);
        final id = saved.first.id;

        // Update status -> defaults to nextStatus (In Progress)
        await tester.tap(find.byKey(Key('update_complaint_status_$id')));
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byKey(const Key('complaint_resolution_note_field')),
          'Technician assigned for 4 PM',
        );
        await tester.tap(find.byKey(const Key('confirm_status_update_button')));
        await tester.pumpAndSettle();

        expect(
          find.text('Update note: Technician assigned for 4 PM'),
          findsOneWidget,
        );
        saved = await storage.loadComplaints();
        expect(saved.first.status, ComplaintStatus.inProgress);

        // Update status again -> defaults to Resolved
        await tester.tap(find.byKey(Key('update_complaint_status_$id')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('confirm_status_update_button')));
        await tester.pumpAndSettle();

        saved = await storage.loadComplaints();
        expect(saved.first.status, ComplaintStatus.resolved);

        // Delete complaint
        await tester.tap(find.byKey(Key('delete_complaint_$id')));
        await tester.pumpAndSettle();
        expect(find.text('No complaints submitted yet'), findsOneWidget);
        expect(await storage.loadComplaints(), isEmpty);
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
        const Offset(0, -600),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('dashboard_complaints_tile')));
      await tester.pumpAndSettle();
      expect(find.text('Complaints & Tracking'), findsOneWidget);

      await tester.pageBack();
      await tester.pumpAndSettle();

      await tester.tap(find.text('Rent'));
      await tester.pumpAndSettle();
      await tester.drag(
        find.descendant(
          of: find.byType(RentCalculatorScreen),
          matching: find.byType(ListView),
        ),
        const Offset(0, -700),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('complaints_entry_card')));
      await tester.pumpAndSettle();
      expect(find.text('Complaints & Tracking'), findsOneWidget);
    });
  });
}
