import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:rainwater_calculator/app.dart';
import 'package:rainwater_calculator/models/rental_agreement.dart';
import 'package:rainwater_calculator/screens/agreements_screen.dart';
import 'package:rainwater_calculator/services/agreement_storage.dart';

void main() {
  final today = DateTime(2026, 12, 31);

  group('RentalAgreement', () {
    test('classifies expired, expiringSoon, and active accurately', () {
      final expired = RentalAgreement(
        id: '1',
        propertyName: 'Unit A',
        monthlyRent: 10000,
        startDate: DateTime(2025, 12, 1),
        expiryDate: DateTime(2026, 12, 26),
        alertDaysBefore: 30,
      );
      final dueToday = expired.copyWith(
        id: '2',
        expiryDate: DateTime(2026, 12, 31),
      );
      final expiringSoon = expired.copyWith(
        id: '3',
        expiryDate: DateTime(2027, 1, 15),
      );
      final active = expired.copyWith(
        id: '4',
        expiryDate: DateTime(2027, 6, 1),
      );

      expect(expired.daysRemaining(from: today), -5);
      expect(expired.status(from: today), AgreementStatus.expired);
      expect(expired.needsRenewalAlert(from: today), isTrue);
      expect(expired.alertLabel(from: today), 'Expired 5 days ago');

      expect(dueToday.daysRemaining(from: today), 0);
      expect(dueToday.status(from: today), AgreementStatus.expiringSoon);
      expect(dueToday.alertLabel(from: today), 'Expires today');

      expect(expiringSoon.daysRemaining(from: today), 15);
      expect(expiringSoon.status(from: today), AgreementStatus.expiringSoon);
      expect(expiringSoon.alertLabel(from: today), 'Expires in 15 days');

      expect(active.status(from: today), AgreementStatus.active);
      expect(active.needsRenewalAlert(from: today), isFalse);
      expect(active.alertLabel(from: today), 'Active · 152 days left');
    });

    test('round-trips JSON list encoding and decoding', () {
      final items = [
        RentalAgreement(
          id: 'a1',
          propertyName: 'Flat 2B',
          contactName: 'Owner',
          monthlyRent: 15500,
          startDate: DateTime(2026, 1, 1),
          expiryDate: DateTime(2026, 12, 31),
          alertDaysBefore: 45,
        ),
      ];

      final raw = RentalAgreement.encodeList(items);
      final decoded = RentalAgreement.decodeList(raw);

      expect(decoded, hasLength(1));
      expect(decoded.first.id, 'a1');
      expect(decoded.first.propertyName, 'Flat 2B');
      expect(decoded.first.contactName, 'Owner');
      expect(decoded.first.monthlyRent, 15500);
      expect(decoded.first.alertDaysBefore, 45);
      expect(formatIsoDate(decoded.first.expiryDate), '2026-12-31');
    });
  });

  group('AgreementStorage', () {
    test('saves and loads agreements from SharedPreferences', () async {
      SharedPreferences.setMockInitialValues({});
      const storage = AgreementStorage();

      final initial = [
        RentalAgreement(
          id: 's1',
          propertyName: 'Shop 4',
          monthlyRent: 22000,
          startDate: DateTime(2026, 1, 1),
          expiryDate: DateTime(2027, 1, 10),
        ),
      ];

      await storage.saveAgreements(initial);
      final loaded = await storage.loadAgreements();

      expect(loaded, hasLength(1));
      expect(loaded.first.propertyName, 'Shop 4');
    });

    test('returns empty list when stored JSON is corrupt', () async {
      SharedPreferences.setMockInitialValues({
        AgreementStorage.storageKey: '{not-valid-json',
      });
      const storage = AgreementStorage();

      expect(await storage.loadAgreements(), isEmpty);
    });
  });

  group('AgreementsScreen', () {
    testWidgets('shows renewal alerts banner and supports filters', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({
        AgreementStorage.storageKey: RentalAgreement.encodeList([
          RentalAgreement(
            id: 'expired-1',
            propertyName: 'Old Flat',
            monthlyRent: 9000,
            startDate: DateTime(2025, 12, 1),
            expiryDate: DateTime(2026, 12, 20),
          ),
          RentalAgreement(
            id: 'soon-1',
            propertyName: 'Near Expiry Flat',
            monthlyRent: 14000,
            startDate: DateTime(2026, 1, 10),
            expiryDate: DateTime(2027, 1, 10),
          ),
          RentalAgreement(
            id: 'active-1',
            propertyName: 'Long Lease Flat',
            monthlyRent: 18000,
            startDate: DateTime(2026, 8, 1),
            expiryDate: DateTime(2027, 8, 1),
          ),
        ]),
      });

      await tester.pumpWidget(
        MaterialApp(
          home: AgreementsScreen(clock: () => today),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('renewal_alerts_banner')), findsOneWidget);
      expect(find.text('2 renewal alerts'), findsOneWidget);
      expect(find.text('1 expired · 1 expiring soon'), findsOneWidget);

      await tester.tap(find.byKey(const Key('filter_alerts_chip')));
      await tester.pumpAndSettle();
      expect(find.text('Old Flat'), findsOneWidget);
      expect(find.text('Near Expiry Flat'), findsOneWidget);
      expect(find.text('Long Lease Flat'), findsNothing);

      await tester.tap(find.byKey(const Key('filter_active_chip')));
      await tester.pumpAndSettle();
      expect(find.text('Long Lease Flat'), findsOneWidget);
      expect(find.text('Old Flat'), findsNothing);
    });

    testWidgets('adds, renews, and deletes agreements with persistence', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({});

      await tester.pumpWidget(
        MaterialApp(
          home: AgreementsScreen(clock: () => today),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('No agreements tracked yet'), findsOneWidget);

      // Add agreement (default expiry is 1 year from today -> Active)
      await tester.tap(find.byKey(const Key('add_agreement_fab')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('agreement_property_field')),
        'Green Residency 3A',
      );
      await tester.enterText(
        find.byKey(const Key('agreement_rent_field')),
        '16000',
      );
      await tester.tap(find.byKey(const Key('save_agreement_button')));
      await tester.pumpAndSettle();

      expect(find.text('Green Residency 3A'), findsOneWidget);

      const storage = AgreementStorage();
      var saved = await storage.loadAgreements();
      expect(saved, hasLength(1));
      final id = saved.first.id;

      // Renew agreement (extends expiry by 1 year and updates rent)
      await tester.tap(find.byKey(Key('renew_agreement_$id')));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('renew_rent_field')), '17500');
      await tester.tap(find.byKey(const Key('confirm_renew_button')));
      await tester.pumpAndSettle();

      expect(find.text('Rent: ₹17500.00 / month'), findsOneWidget);
      saved = await storage.loadAgreements();
      expect(formatIsoDate(saved.first.expiryDate), '2028-12-31');

      // Delete agreement
      await tester.tap(find.byKey(Key('delete_agreement_$id')));
      await tester.pumpAndSettle();
      expect(find.text('No agreements tracked yet'), findsOneWidget);
      expect(await storage.loadAgreements(), isEmpty);
    });

    testWidgets('opens from dashboard and rent calculator', (tester) async {
      SharedPreferences.setMockInitialValues({});
      await tester.pumpWidget(const RainWaterApp());
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('dashboard_agreements_tile')));
      await tester.pumpAndSettle();
      expect(find.text('Agreements & Alerts'), findsOneWidget);

      await tester.pageBack();
      await tester.pumpAndSettle();

      await tester.tap(find.text('Rent'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('open_agreements_button')));
      await tester.pumpAndSettle();
      expect(find.text('Agreements & Alerts'), findsOneWidget);
    });
  });
}
