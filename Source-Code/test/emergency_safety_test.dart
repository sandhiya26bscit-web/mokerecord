import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:rainwater_calculator/app.dart';
import 'package:rainwater_calculator/models/emergency_contact.dart';
import 'package:rainwater_calculator/screens/emergency_safety_screen.dart';
import 'package:rainwater_calculator/screens/rent_calculator_screen.dart';
import 'package:rainwater_calculator/services/emergency_safety_storage.dart';

void main() {
  group('EmergencyContact & SafetyGuideline', () {
    test('matchesQuery checks name, phone, role, and notes', () {
      const contact = EmergencyContact(
        id: 'c1',
        name: 'Ramesh',
        role: ContactRole.maintenance,
        phone: '9876543210',
        notes: '24x7 plumber',
        isPinned: true,
      );

      expect(contact.matchesQuery('ramesh'), isTrue);
      expect(contact.matchesQuery('98765'), isTrue);
      expect(contact.matchesQuery('maintenance'), isTrue);
      expect(contact.matchesQuery('plumber'), isTrue);
      expect(contact.matchesQuery('electrician'), isFalse);
    });

    test('round-trips contacts JSON and provides helplines & guidelines', () {
      const contacts = [
        EmergencyContact(
          id: 'c2',
          name: 'Gate Security',
          role: ContactRole.security,
          phone: '9123456789',
          notes: 'Main gate intercom',
          isPinned: true,
        ),
      ];

      final raw = EmergencyContact.encodeList(contacts);
      final decoded = EmergencyContact.decodeList(raw);

      expect(decoded, hasLength(1));
      expect(decoded.first.role, ContactRole.security);
      expect(decoded.first.isPinned, isTrue);
      expect(EmergencyContact.quickHelplines, isNotEmpty);
      expect(SafetyGuideline.standardGuidelines, isNotEmpty);
    });
  });

  group('EmergencySafetyStorage', () {
    test('saves and loads contacts and checked safety tip IDs', () async {
      SharedPreferences.setMockInitialValues({});
      const storage = EmergencySafetyStorage();

      await storage.saveContacts([
        const EmergencyContact(
          id: 's1',
          name: 'Landlord',
          role: ContactRole.landlord,
          phone: '9000000001',
        ),
      ]);
      await storage.saveCheckedTipIds({'safe_gas_1', 'safe_elec_1'});

      final loadedContacts = await storage.loadContacts();
      final loadedTips = await storage.loadCheckedTipIds();
      expect(loadedContacts, hasLength(1));
      expect(loadedContacts.first.name, 'Landlord');
      expect(loadedTips, {'safe_gas_1', 'safe_elec_1'});
    });

    test('returns empty contacts when stored JSON is corrupt', () async {
      SharedPreferences.setMockInitialValues({
        EmergencySafetyStorage.contactsStorageKey: '{corrupt',
      });
      const storage = EmergencySafetyStorage();

      expect(await storage.loadContacts(), isEmpty);
    });
  });

  group('EmergencySafetyScreen', () {
    testWidgets(
      'displays helplines, filters contacts, and checks safety guidelines',
      (tester) async {
        SharedPreferences.setMockInitialValues({
          EmergencySafetyStorage.contactsStorageKey:
              EmergencyContact.encodeList([
            const EmergencyContact(
              id: 'l1',
              name: 'Mr. Rao',
              role: ContactRole.landlord,
              phone: '9988776655',
              isPinned: true,
            ),
            const EmergencyContact(
              id: 'm1',
              name: 'Suresh Electrician',
              role: ContactRole.maintenance,
              phone: '8877665544',
            ),
          ]),
        });

        await tester.pumpWidget(
          const MaterialApp(home: EmergencySafetyScreen()),
        );
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('quick_helplines_card')), findsOneWidget);
        expect(find.text('National Emergency: 112'), findsOneWidget);
        expect(find.text('Mr. Rao'), findsOneWidget);

        // Filter by Maintenance
        await tester.drag(find.byType(ListView), const Offset(0, -150));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('contact_filter_maintenance')));
        await tester.pumpAndSettle();
        expect(find.text('Suresh Electrician'), findsOneWidget);
        expect(find.text('Mr. Rao'), findsNothing);

        // Switch to Safety Guide tab
        await tester.drag(find.byType(ListView), const Offset(0, 200));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Safety Guide (0/6)'));
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('safety_progress_card')), findsOneWidget);
        expect(find.text('0 of 6 safety checks completed'), findsOneWidget);

        // Check first safety guideline and verify persistence
        await tester.tap(find.byKey(const Key('safety_check_safe_gas_1')));
        await tester.pumpAndSettle();
        expect(find.text('1 of 6 safety checks completed'), findsOneWidget);

        const storage = EmergencySafetyStorage();
        expect(await storage.loadCheckedTipIds(), {'safe_gas_1'});

        // Filter by Electrical topic
        await tester.tap(find.byKey(const Key('safety_topic_electrical')));
        await tester.pumpAndSettle();
        expect(find.text('Label main MCB / breaker panel'), findsOneWidget);
        expect(find.text('Check gas regulator & ventilation'), findsNothing);
      },
    );

    testWidgets(
      'adds, pins, edits, copies, and deletes a contact with persistence',
      (tester) async {
        SharedPreferences.setMockInitialValues({});

        await tester.pumpWidget(
          const MaterialApp(home: EmergencySafetyScreen()),
        );
        await tester.pumpAndSettle();

        // Add contact
        await tester.tap(find.byKey(const Key('add_emergency_contact_fab')));
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byKey(const Key('contact_name_field')),
          'Building Watchman',
        );
        await tester.tap(find.byKey(const Key('contact_role_field')));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Building Security').last);
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byKey(const Key('contact_phone_field')),
          '9111222333',
        );
        await tester.enterText(
          find.byKey(const Key('contact_notes_field')),
          'Night shift desk',
        );
        await tester.tap(find.byKey(const Key('save_contact_button')));
        await tester.pumpAndSettle();

        await tester.drag(find.byType(ListView), const Offset(0, -350));
        await tester.pumpAndSettle();
        expect(find.text('Building Watchman'), findsOneWidget);

        const storage = EmergencySafetyStorage();
        var saved = await storage.loadContacts();
        expect(saved, hasLength(1));
        final id = saved.first.id;

        // Pin contact
        await tester.tap(find.byKey(Key('pin_contact_$id')));
        await tester.pumpAndSettle();
        saved = await storage.loadContacts();
        expect(saved.first.isPinned, isTrue);

        // Edit contact phone
        await tester.tap(find.byKey(Key('edit_contact_$id')));
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byKey(const Key('contact_phone_field')),
          '9444555666',
        );
        await tester.tap(find.byKey(const Key('save_contact_button')));
        await tester.pumpAndSettle();
        expect(find.textContaining('9444555666'), findsOneWidget);

        // Copy contact phone -> shows SnackBar
        await tester.tap(find.byKey(Key('copy_contact_$id')));
        await tester.pumpAndSettle();
        expect(
          find.text('Copied Building Watchman: 9444555666'),
          findsOneWidget,
        );

        // Delete contact
        await tester.tap(find.byKey(Key('delete_contact_$id')));
        await tester.pumpAndSettle();
        expect(await storage.loadContacts(), isEmpty);
      },
    );

    testWidgets('opens from dashboard, rent calculator, and guide tab', (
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
        const Offset(0, -1100),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('dashboard_safety_tile')));
      await tester.pumpAndSettle();
      expect(find.text('Emergency & Safety'), findsOneWidget);

      await tester.pageBack();
      await tester.pumpAndSettle();

      await tester.tap(find.text('Rent'));
      await tester.pumpAndSettle();
      await tester.drag(
        find.descendant(
          of: find.byType(RentCalculatorScreen),
          matching: find.byType(ListView),
        ),
        const Offset(0, -1300),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('safety_entry_card')));
      await tester.pumpAndSettle();
      expect(find.text('Emergency & Safety'), findsOneWidget);

      await tester.pageBack();
      await tester.pumpAndSettle();

      await tester.tap(find.text('Guide'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('guide_safety_tile')));
      await tester.pumpAndSettle();
      expect(find.text('Emergency & Safety'), findsOneWidget);
    });
  });
}
