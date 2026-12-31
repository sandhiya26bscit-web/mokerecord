import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:rainwater_calculator/app.dart';
import 'package:rainwater_calculator/models/inspection_report.dart';
import 'package:rainwater_calculator/screens/inspection_reports_screen.dart';
import 'package:rainwater_calculator/screens/rent_calculator_screen.dart';
import 'package:rainwater_calculator/services/inspection_storage.dart';

void main() {
  final fixedNow = DateTime(2026, 12, 31, 11, 40);

  group('InspectionReport', () {
    test('computes damageCount, photoCount, and highestSeverity', () {
      final report = InspectionReport(
        id: 'rep1',
        propertyName: 'Flat 4C',
        type: InspectionType.moveOut,
        inspectedAt: fixedNow,
        items: const [
          InspectionItem(
            id: 'i1',
            room: 'Living Room',
            severity: DamageSeverity.none,
            photos: [InspectionPhoto(id: 'p1', label: 'Wide angle')],
          ),
          InspectionItem(
            id: 'i2',
            room: 'Kitchen',
            severity: DamageSeverity.moderate,
            damageNotes: 'Cabinet hinge loose',
            photos: [
              InspectionPhoto(id: 'p2', label: 'Cabinet hinge'),
              InspectionPhoto(id: 'p3', label: 'Sink trap'),
            ],
          ),
        ],
      );

      expect(report.damageCount, 1);
      expect(report.photoCount, 3);
      expect(report.highestSeverity, DamageSeverity.moderate);
    });

    test('round-trips JSON list encoding and decoding', () {
      final reports = [
        InspectionReport(
          id: 'rep2',
          propertyName: 'Villa 9',
          type: InspectionType.routine,
          inspectedAt: fixedNow,
          generalNotes: 'Annual check',
          items: const [
            InspectionItem(
              id: 'i1',
              room: 'Bathroom',
              severity: DamageSeverity.minor,
              damageNotes: 'Tile grout crack',
              photos: [
                InspectionPhoto(
                  id: 'p1',
                  label: 'Wall tile',
                  fileName: 'tile.jpg',
                  imageBase64: 'AQID',
                ),
              ],
            ),
          ],
        ),
      ];

      final raw = InspectionReport.encodeList(reports);
      final decoded = InspectionReport.decodeList(raw);

      expect(decoded, hasLength(1));
      expect(decoded.first.type, InspectionType.routine);
      expect(decoded.first.items, hasLength(1));
      expect(decoded.first.items.first.severity, DamageSeverity.minor);
      expect(decoded.first.items.first.photos.first.fileName, 'tile.jpg');
      expect(decoded.first.items.first.photos.first.imageBase64, 'AQID');
    });
  });

  group('InspectionStorage', () {
    test('saves and loads reports from SharedPreferences', () async {
      SharedPreferences.setMockInitialValues({});
      const storage = InspectionStorage();

      await storage.saveReports([
        InspectionReport(
          id: 's1',
          propertyName: 'Suite 12',
          type: InspectionType.moveIn,
          inspectedAt: fixedNow,
        ),
      ]);

      final loaded = await storage.loadReports();
      expect(loaded, hasLength(1));
      expect(loaded.first.propertyName, 'Suite 12');
    });

    test('returns empty list when stored JSON is corrupt', () async {
      SharedPreferences.setMockInitialValues({
        InspectionStorage.storageKey: '{corrupt',
      });
      const storage = InspectionStorage();

      expect(await storage.loadReports(), isEmpty);
    });
  });

  group('InspectionReportsScreen', () {
    testWidgets('filters reports by damage and inspection type', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({
        InspectionStorage.storageKey: InspectionReport.encodeList([
          InspectionReport(
            id: 'r1',
            propertyName: 'Clean Flat',
            type: InspectionType.moveIn,
            inspectedAt: fixedNow,
          ),
          InspectionReport(
            id: 'r2',
            propertyName: 'Damaged Flat',
            type: InspectionType.moveOut,
            inspectedAt: fixedNow.subtract(const Duration(days: 1)),
            items: const [
              InspectionItem(
                id: 'i1',
                room: 'Bedroom',
                severity: DamageSeverity.major,
                damageNotes: 'Broken window latch',
              ),
            ],
          ),
        ]),
      });

      await tester.pumpWidget(
        MaterialApp(
          home: InspectionReportsScreen(clock: () => fixedNow),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('inspection_summary_card')), findsOneWidget);
      expect(find.text('Clean Flat'), findsOneWidget);
      expect(find.text('Damaged Flat'), findsOneWidget);

      await tester.tap(find.byKey(const Key('inspection_filter_damaged')));
      await tester.pumpAndSettle();
      expect(find.text('Damaged Flat'), findsOneWidget);
      expect(find.text('Clean Flat'), findsNothing);

      await tester.tap(find.byKey(const Key('inspection_filter_moveIn')));
      await tester.pumpAndSettle();
      expect(find.text('Clean Flat'), findsOneWidget);
      expect(find.text('Damaged Flat'), findsNothing);

      await tester.tap(find.byKey(const Key('inspection_filter_all')));
      await tester.pumpAndSettle();
      expect(find.text('Clean Flat'), findsOneWidget);
      expect(find.text('Damaged Flat'), findsOneWidget);
    });

    testWidgets(
      'creates report, logs room damage note and photos, and persists',
      (tester) async {
        SharedPreferences.setMockInitialValues({});

        await tester.pumpWidget(
          MaterialApp(
            home: InspectionReportsScreen(clock: () => fixedNow),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('No inspection reports yet'), findsOneWidget);

        // Create report
        await tester.tap(find.byKey(const Key('add_inspection_fab')));
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byKey(const Key('inspection_property_field')),
          'Maple Residency 201',
        );
        await tester.tap(find.byKey(const Key('inspection_type_field')));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Move-Out').last);
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byKey(const Key('inspection_notes_field')),
          'Handover check',
        );
        await tester.tap(find.byKey(const Key('save_inspection_button')));
        await tester.pumpAndSettle();

        expect(find.text('Maple Residency 201'), findsOneWidget);

        const storage = InspectionStorage();
        var saved = await storage.loadReports();
        expect(saved, hasLength(1));
        final reportId = saved.first.id;

        // Open detail screen and add room damage note + photo
        await tester.tap(find.byKey(Key('inspection_report_card_$reportId')));
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('add_room_inspection_button')));
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byKey(const Key('room_name_field')),
          'Kitchen',
        );
        await tester.tap(find.byKey(const Key('room_severity_field')));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Moderate').last);
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byKey(const Key('room_damage_notes_field')),
          'Scratched countertop',
        );
        await tester.enterText(
          find.byKey(const Key('room_photo_label_field')),
          'Countertop',
        );
        await tester.enterText(
          find.byKey(const Key('room_photo_filename_field')),
          'countertop.jpg',
        );
        await tester.tap(find.byKey(const Key('save_room_item_button')));
        await tester.pumpAndSettle();

        expect(find.text('Kitchen'), findsOneWidget);
        expect(find.text('Scratched countertop'), findsOneWidget);
        expect(find.text('Countertop (countertop.jpg)'), findsOneWidget);

        saved = await storage.loadReports();
        expect(saved.first.damageCount, 1);
        expect(saved.first.photoCount, 1);
        final itemId = saved.first.items.first.id;

        // Add extra photo
        await tester.tap(find.byKey(Key('add_photo_to_item_$itemId')));
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byKey(const Key('extra_photo_label_field')),
          'Sink pipe',
        );
        await tester.tap(find.byKey(const Key('save_extra_photo_button')));
        await tester.pumpAndSettle();

        expect(find.text('Sink pipe'), findsOneWidget);
        saved = await storage.loadReports();
        expect(saved.first.photoCount, 2);

        // Return to list and delete report
        await tester.pageBack();
        await tester.pumpAndSettle();
        expect(find.text('1 rooms · 1 damage notes · 2 photos'), findsOneWidget);

        await tester.tap(find.byKey(Key('delete_inspection_$reportId')));
        await tester.pumpAndSettle();
        expect(find.text('No inspection reports yet'), findsOneWidget);
        expect(await storage.loadReports(), isEmpty);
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
        const Offset(0, -300),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('dashboard_inspections_tile')));
      await tester.pumpAndSettle();
      expect(find.text('House Inspections'), findsOneWidget);

      await tester.pageBack();
      await tester.pumpAndSettle();

      await tester.tap(find.text('Rent'));
      await tester.pumpAndSettle();
      await tester.drag(
        find.descendant(
          of: find.byType(RentCalculatorScreen),
          matching: find.byType(ListView),
        ),
        const Offset(0, -450),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('inspections_entry_card')));
      await tester.pumpAndSettle();
      expect(find.text('House Inspections'), findsOneWidget);
    });
  });
}
