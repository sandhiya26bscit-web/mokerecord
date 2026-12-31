import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:rainwater_calculator/app.dart';
import 'package:rainwater_calculator/models/property_option.dart';
import 'package:rainwater_calculator/screens/property_comparison_screen.dart';
import 'package:rainwater_calculator/screens/rent_calculator_screen.dart';
import 'package:rainwater_calculator/services/property_comparison_storage.dart';

void main() {
  final today = DateTime(2026, 12, 31);

  group('PropertyOption', () {
    test('computes totals, costPerSqFt, and comparison winners', () {
      final budget = PropertyOption(
        id: 'p1',
        name: 'Budget Flat',
        monthlyRent: 12000,
        maintenanceFee: 1000,
        deposit: 24000,
        areaSqFt: 650,
        facilities: const {PropertyFacility.wifi, PropertyFacility.parking},
        updatedAt: today,
      );
      final amenityRich = PropertyOption(
        id: 'p2',
        name: 'Amenity Flat',
        monthlyRent: 15000,
        maintenanceFee: 1000,
        deposit: 30000,
        areaSqFt: 900,
        facilities: const {
          PropertyFacility.wifi,
          PropertyFacility.parking,
          PropertyFacility.ac,
          PropertyFacility.gym,
          PropertyFacility.lift,
          PropertyFacility.powerBackup,
        },
        updatedAt: today,
      );

      expect(budget.monthlyTotal, 13000);
      expect(budget.moveInCost, 37000);
      expect(budget.costPerSqFt, closeTo(20.0, 0.01));

      expect(
        PropertyOption.cheapestMonthly([budget, amenityRich])?.id,
        'p1',
      );
      expect(
        PropertyOption.mostFacilities([budget, amenityRich])?.id,
        'p2',
      );
      expect(
        PropertyOption.bestValue([budget, amenityRich])?.id,
        'p2',
      );
    });

    test('round-trips JSON list encoding and decoding', () {
      final items = [
        PropertyOption(
          id: 'p10',
          name: 'Maple 2BHK',
          location: 'Indiranagar',
          monthlyRent: 20000,
          deposit: 60000,
          maintenanceFee: 2000,
          areaSqFt: 1100,
          facilities: const {
            PropertyFacility.parking,
            PropertyFacility.furnished,
            PropertyFacility.petFriendly,
          },
          notes: 'Corner unit',
          updatedAt: today,
        ),
      ];

      final raw = PropertyOption.encodeList(items);
      final decoded = PropertyOption.decodeList(raw);

      expect(decoded, hasLength(1));
      expect(decoded.first.location, 'Indiranagar');
      expect(decoded.first.monthlyTotal, 22000);
      expect(decoded.first.facilities, {
        PropertyFacility.parking,
        PropertyFacility.furnished,
        PropertyFacility.petFriendly,
      });
    });
  });

  group('PropertyComparisonStorage', () {
    test('saves and loads properties from SharedPreferences', () async {
      SharedPreferences.setMockInitialValues({});
      const storage = PropertyComparisonStorage();

      await storage.saveProperties([
        PropertyOption(
          id: 's1',
          name: 'Studio A',
          monthlyRent: 11000,
          facilities: const {PropertyFacility.wifi},
          updatedAt: today,
        ),
      ]);

      final loaded = await storage.loadProperties();
      expect(loaded, hasLength(1));
      expect(loaded.first.name, 'Studio A');
    });

    test('returns empty list when stored JSON is corrupt', () async {
      SharedPreferences.setMockInitialValues({
        PropertyComparisonStorage.storageKey: '{corrupt',
      });
      const storage = PropertyComparisonStorage();

      expect(await storage.loadProperties(), isEmpty);
    });
  });

  group('PropertyComparisonScreen', () {
    testWidgets(
      'displays highlights, side-by-side matrix, sorting, and facility filters',
      (tester) async {
        SharedPreferences.setMockInitialValues({
          PropertyComparisonStorage.storageKey: PropertyOption.encodeList([
            PropertyOption(
              id: 'a',
              name: 'Green View',
              location: 'North Block',
              monthlyRent: 13000,
              maintenanceFee: 1000,
              deposit: 26000,
              facilities: const {
                PropertyFacility.wifi,
                PropertyFacility.parking,
              },
              updatedAt: today,
            ),
            PropertyOption(
              id: 'b',
              name: 'Skyline Suites',
              location: 'Tech Park',
              monthlyRent: 17000,
              maintenanceFee: 1000,
              deposit: 34000,
              facilities: const {
                PropertyFacility.wifi,
                PropertyFacility.parking,
                PropertyFacility.ac,
                PropertyFacility.gym,
                PropertyFacility.furnished,
              },
              updatedAt: today,
            ),
          ]),
        });

        await tester.pumpWidget(
          MaterialApp(
            home: PropertyComparisonScreen(clock: () => today),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('comparison_highlights_card')),
          findsOneWidget,
        );
        expect(find.byKey(const Key('comparison_matrix_card')), findsOneWidget);
        expect(find.text('Side-by-Side Comparison'), findsOneWidget);

        // Filter by AC -> only Skyline Suites remains
        await tester.tap(find.byKey(const Key('compare_facility_ac')));
        await tester.pumpAndSettle();
        expect(find.text('Skyline Suites'), findsOneWidget);
        expect(find.text('Green View'), findsNothing);

        // Clear filter and sort by Most Facilities
        await tester.tap(find.byKey(const Key('compare_facility_all')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('compare_sort_facilities')));
        await tester.pumpAndSettle();
        expect(find.text('Green View'), findsWidgets);
        expect(find.text('Skyline Suites'), findsWidgets);
      },
    );

    testWidgets(
      'adds, edits, and deletes properties with persistence',
      (tester) async {
        SharedPreferences.setMockInitialValues({});

        await tester.pumpWidget(
          MaterialApp(
            home: PropertyComparisonScreen(clock: () => today),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('No properties added yet'), findsOneWidget);

        // Add property
        await tester.tap(find.byKey(const Key('add_property_fab')));
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byKey(const Key('property_name_field')),
          'Sunrise 1BHK',
        );
        await tester.enterText(
          find.byKey(const Key('property_location_field')),
          'Lake Road',
        );
        await tester.enterText(
          find.byKey(const Key('property_rent_field')),
          '14000',
        );
        await tester.enterText(
          find.byKey(const Key('property_maintenance_field')),
          '1000',
        );
        await tester.enterText(
          find.byKey(const Key('property_deposit_field')),
          '28000',
        );
        await tester.ensureVisible(
          find.byKey(const Key('property_facility_pick_parking')),
        );
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(const Key('property_facility_pick_parking')),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('save_property_button')));
        await tester.pumpAndSettle();

        expect(find.text('Sunrise 1BHK'), findsOneWidget);
        expect(find.text('₹15000 / mo'), findsOneWidget);

        const storage = PropertyComparisonStorage();
        var saved = await storage.loadProperties();
        expect(saved, hasLength(1));
        expect(saved.first.facilities, {PropertyFacility.parking});
        final id = saved.first.id;

        // Edit property rent
        await tester.drag(find.byType(ListView), const Offset(0, -200));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(Key('edit_property_$id')));
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byKey(const Key('property_rent_field')),
          '15000',
        );
        await tester.tap(find.byKey(const Key('save_property_button')));
        await tester.pumpAndSettle();

        expect(find.text('₹16000 / mo'), findsOneWidget);
        saved = await storage.loadProperties();
        expect(saved.first.monthlyTotal, 16000);

        // Delete property
        await tester.drag(find.byType(ListView), const Offset(0, -200));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(Key('delete_property_$id')));
        await tester.pumpAndSettle();
        expect(find.text('No properties added yet'), findsOneWidget);
        expect(await storage.loadProperties(), isEmpty);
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
        const Offset(0, -1000),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('dashboard_compare_tile')));
      await tester.pumpAndSettle();
      expect(find.text('Property Comparison'), findsOneWidget);

      await tester.pageBack();
      await tester.pumpAndSettle();

      await tester.tap(find.text('Rent'));
      await tester.pumpAndSettle();
      await tester.drag(
        find.descendant(
          of: find.byType(RentCalculatorScreen),
          matching: find.byType(ListView),
        ),
        const Offset(0, -1200),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('compare_entry_card')));
      await tester.pumpAndSettle();
      expect(find.text('Property Comparison'), findsOneWidget);
    });
  });
}
