import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:rainwater_calculator/app.dart';
import 'package:rainwater_calculator/models/vault_document.dart';
import 'package:rainwater_calculator/screens/agreements_screen.dart';
import 'package:rainwater_calculator/screens/document_vault_screen.dart';
import 'package:rainwater_calculator/screens/rent_calculator_screen.dart';
import 'package:rainwater_calculator/services/vault_storage.dart';

void main() {
  final fixedNow = DateTime(2026, 12, 31, 11, 30);

  group('VaultDocument', () {
    test('matchesQuery checks title, fileName, notes, and category', () {
      final doc = VaultDocument(
        id: 'd1',
        title: 'Lease Agreement 2026',
        category: VaultCategory.agreement,
        fileName: 'flat_2b_lease.pdf',
        notes: 'Signed with landlord',
        addedAt: fixedNow,
      );

      expect(doc.matchesQuery('lease'), isTrue);
      expect(doc.matchesQuery('flat_2b'), isTrue);
      expect(doc.matchesQuery('landlord'), isTrue);
      expect(doc.matchesQuery('AGREEMENT'), isTrue);
      expect(doc.matchesQuery('electricity'), isFalse);
    });

    test('round-trips JSON list encoding and decoding', () {
      final items = [
        VaultDocument(
          id: 'p1',
          title: 'Balcony Inspection',
          category: VaultCategory.photo,
          fileName: 'balcony.png',
          filePath: '/storage/emulated/0/balcony.png',
          notes: 'Move-in condition',
          imageBase64: 'AQID',
          addedAt: fixedNow,
        ),
      ];

      final raw = VaultDocument.encodeList(items);
      final decoded = VaultDocument.decodeList(raw);

      expect(decoded, hasLength(1));
      expect(decoded.first.id, 'p1');
      expect(decoded.first.category, VaultCategory.photo);
      expect(decoded.first.fileName, 'balcony.png');
      expect(decoded.first.filePath, '/storage/emulated/0/balcony.png');
      expect(decoded.first.imageBase64, 'AQID');
    });

    test('VaultCategory.fromName falls back to agreement on unknown value', () {
      expect(VaultCategory.fromName('receipt'), VaultCategory.receipt);
      expect(VaultCategory.fromName('unknown'), VaultCategory.agreement);
      expect(VaultCategory.fromName(null), VaultCategory.agreement);
    });

    test('classifies document expiry status and renewal notifications', () {
      final expired = VaultDocument(
        id: 'exp1',
        title: 'Old Lease',
        category: VaultCategory.agreement,
        addedAt: fixedNow.subtract(const Duration(days: 365)),
        expiresAt: DateTime(2026, 12, 26),
        renewReminderDays: 30,
      );
      final renewingSoon = expired.copyWith(
        id: 'exp2',
        expiresAt: DateTime(2027, 1, 15),
      );
      final valid = expired.copyWith(
        id: 'exp3',
        expiresAt: DateTime(2027, 6, 1),
      );
      final noExpiry = VaultDocument(
        id: 'exp4',
        title: 'Receipt',
        category: VaultCategory.receipt,
        addedAt: fixedNow,
      );

      expect(expired.expiryStatus(from: fixedNow), DocumentExpiryStatus.expired);
      expect(expired.needsRenewalNotification(from: fixedNow), isTrue);
      expect(expired.expiryLabel(from: fixedNow), 'Expired 5 days ago');

      expect(
        renewingSoon.expiryStatus(from: fixedNow),
        DocumentExpiryStatus.expiringSoon,
      );
      expect(renewingSoon.needsRenewalNotification(from: fixedNow), isTrue);
      expect(renewingSoon.expiryLabel(from: fixedNow), 'Renew in 15 days');

      expect(valid.expiryStatus(from: fixedNow), DocumentExpiryStatus.active);
      expect(valid.needsRenewalNotification(from: fixedNow), isFalse);

      expect(
        noExpiry.expiryStatus(from: fixedNow),
        DocumentExpiryStatus.noExpiry,
      );
      expect(noExpiry.needsRenewalNotification(from: fixedNow), isFalse);
    });

    test('round-trips expiresAt and renewReminderDays in JSON', () {
      final docs = [
        VaultDocument(
          id: 'ex1',
          title: 'Insurance Policy',
          category: VaultCategory.agreement,
          addedAt: fixedNow,
          expiresAt: DateTime(2027, 1, 20),
          renewReminderDays: 14,
        ),
      ];

      final decoded = VaultDocument.decodeList(VaultDocument.encodeList(docs));
      expect(decoded, hasLength(1));
      expect(decoded.first.renewReminderDays, 14);
      expect(decoded.first.expiresAt, DateTime(2027, 1, 20));
    });
  });

  group('VaultStorage', () {
    test('saves and loads documents from SharedPreferences', () async {
      SharedPreferences.setMockInitialValues({});
      const storage = VaultStorage();

      await storage.saveDocuments([
        VaultDocument(
          id: 'r1',
          title: 'December Rent Receipt',
          category: VaultCategory.receipt,
          fileName: 'dec_receipt.pdf',
          addedAt: fixedNow,
        ),
      ]);

      final loaded = await storage.loadDocuments();
      expect(loaded, hasLength(1));
      expect(loaded.first.category, VaultCategory.receipt);
      expect(loaded.first.title, 'December Rent Receipt');
    });

    test('returns empty list when stored JSON is corrupt', () async {
      SharedPreferences.setMockInitialValues({
        VaultStorage.storageKey: '{bad-json',
      });
      const storage = VaultStorage();

      expect(await storage.loadDocuments(), isEmpty);
    });
  });

  group('DocumentVaultScreen', () {
    testWidgets('filters by category and search query', (tester) async {
      SharedPreferences.setMockInitialValues({
        VaultStorage.storageKey: VaultDocument.encodeList([
          VaultDocument(
            id: 'a1',
            title: 'Signed Lease',
            category: VaultCategory.agreement,
            fileName: 'lease.pdf',
            addedAt: fixedNow,
          ),
          VaultDocument(
            id: 'r1',
            title: 'January Receipt',
            category: VaultCategory.receipt,
            fileName: 'jan_receipt.pdf',
            addedAt: fixedNow.subtract(const Duration(days: 1)),
          ),
          VaultDocument(
            id: 'p1',
            title: 'Kitchen Photo',
            category: VaultCategory.photo,
            fileName: 'kitchen.jpg',
            addedAt: fixedNow.subtract(const Duration(days: 2)),
          ),
        ]),
      });

      await tester.pumpWidget(
        MaterialApp(
          home: DocumentVaultScreen(clock: () => fixedNow),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('vault_summary_card')), findsOneWidget);
      expect(find.text('Signed Lease'), findsOneWidget);
      expect(find.text('January Receipt'), findsOneWidget);
      expect(find.text('Kitchen Photo'), findsOneWidget);

      await tester.tap(find.byKey(const Key('vault_filter_receipt')));
      await tester.pumpAndSettle();
      expect(find.text('January Receipt'), findsOneWidget);
      expect(find.text('Signed Lease'), findsNothing);
      expect(find.text('Kitchen Photo'), findsNothing);

      await tester.tap(find.byKey(const Key('vault_filter_photo')));
      await tester.pumpAndSettle();
      expect(find.text('Kitchen Photo'), findsOneWidget);
      expect(find.text('January Receipt'), findsNothing);

      await tester.tap(find.byKey(const Key('vault_filter_all')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('vault_search_field')),
        'lease',
      );
      await tester.pumpAndSettle();
      expect(find.text('Signed Lease'), findsOneWidget);
      expect(find.text('Kitchen Photo'), findsNothing);
    });

    testWidgets('adds, inspects, and deletes a document with persistence', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({});

      await tester.pumpWidget(
        MaterialApp(
          home: DocumentVaultScreen(clock: () => fixedNow),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('No documents stored yet'), findsOneWidget);

      await tester.tap(find.byKey(const Key('add_vault_doc_fab')));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('vault_category_field')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Receipt').last);
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const Key('vault_title_field')),
        'Deposit Receipt',
      );
      await tester.enterText(
        find.byKey(const Key('vault_filename_field')),
        'deposit_receipt.pdf',
      );
      await tester.enterText(
        find.byKey(const Key('vault_notes_field')),
        'Paid via UPI',
      );
      await tester.tap(find.byKey(const Key('save_vault_doc_button')));
      await tester.pumpAndSettle();

      expect(find.text('Deposit Receipt'), findsOneWidget);
      expect(find.text('deposit_receipt.pdf'), findsOneWidget);

      const storage = VaultStorage();
      final saved = await storage.loadDocuments();
      expect(saved, hasLength(1));
      expect(saved.first.category, VaultCategory.receipt);
      final id = saved.first.id;

      // Open detail dialog
      await tester.tap(find.byKey(Key('vault_doc_card_$id')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('vault_detail_dialog')), findsOneWidget);
      expect(find.text('File: deposit_receipt.pdf'), findsOneWidget);
      await tester.tap(find.text('Close'));
      await tester.pumpAndSettle();

      // Delete document
      await tester.tap(find.byKey(Key('delete_vault_doc_$id')));
      await tester.pumpAndSettle();
      expect(find.text('No documents stored yet'), findsOneWidget);
      expect(await storage.loadDocuments(), isEmpty);
    });

    testWidgets('opens from dashboard, rent calculator, and agreements', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({});
      await tester.pumpWidget(const RainWaterApp());
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('dashboard_vault_tile')));
      await tester.pumpAndSettle();
      expect(find.text('Document Vault'), findsOneWidget);

      await tester.pageBack();
      await tester.pumpAndSettle();

      await tester.tap(find.text('Rent'));
      await tester.pumpAndSettle();
      await tester.drag(
        find.descendant(
          of: find.byType(RentCalculatorScreen),
          matching: find.byType(ListView),
        ),
        const Offset(0, -400),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('vault_entry_card')));
      await tester.pumpAndSettle();
      expect(find.text('Document Vault'), findsOneWidget);

      await tester.pageBack();
      await tester.pumpAndSettle();

      await tester.pumpWidget(const MaterialApp(home: AgreementsScreen()));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('agreements_open_vault_button')));
      await tester.pumpAndSettle();
      expect(find.text('Document Vault'), findsOneWidget);
    });

    testWidgets(
      'shows renewal notification banner, filters alerts, adds expiry, and renews document',
      (tester) async {
        SharedPreferences.setMockInitialValues({
          VaultStorage.storageKey: VaultDocument.encodeList([
            VaultDocument(
              id: 'doc_exp',
              title: 'Expiring Lease Copy',
              category: VaultCategory.agreement,
              fileName: 'lease_2026.pdf',
              addedAt: fixedNow.subtract(const Duration(days: 300)),
              expiresAt: DateTime(2027, 1, 10),
              renewReminderDays: 30,
            ),
            VaultDocument(
              id: 'doc_ok',
              title: 'Kitchen Photo',
              category: VaultCategory.photo,
              addedAt: fixedNow.subtract(const Duration(days: 1)),
            ),
          ]),
        });

        await tester.pumpWidget(
          MaterialApp(
            home: DocumentVaultScreen(clock: () => fixedNow),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('vault_renewal_notifications_banner')),
          findsOneWidget,
        );
        expect(find.text('1 document renewal notification'), findsOneWidget);
        expect(find.text('1 expiring soon'), findsOneWidget);

        // Tap Review button on notification banner -> filters to expiring doc
        await tester.tap(find.byKey(const Key('vault_banner_view_alerts')));
        await tester.pumpAndSettle();
        expect(find.text('Expiring Lease Copy'), findsOneWidget);
        expect(find.text('Kitchen Photo'), findsNothing);

        // Renew expiring document -> notification banner disappears
        await tester.drag(find.byType(ListView), const Offset(0, -150));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('vault_renew_doc_doc_exp')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('confirm_vault_renew_button')));
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('vault_filter_all')));
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('vault_renewal_notifications_banner')),
          findsNothing,
        );

        const storage = VaultStorage();
        final updated = await storage.loadDocuments();
        final renewedDoc = updated.firstWhere((d) => d.id == 'doc_exp');
        expect(renewedDoc.expiresAt, DateTime(2028, 1, 10));

        // Add new document with expiry tracking enabled
        await tester.tap(find.byKey(const Key('add_vault_doc_fab')));
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byKey(const Key('vault_title_field')),
          'Police Verification',
        );
        await tester.ensureVisible(
          find.byKey(const Key('vault_track_expiry_checkbox')),
        );
        await tester.tap(find.byKey(const Key('vault_track_expiry_checkbox')));
        await tester.pumpAndSettle();
        await tester.ensureVisible(
          find.byKey(const Key('save_vault_doc_button')),
        );
        await tester.tap(find.byKey(const Key('save_vault_doc_button')));
        await tester.pumpAndSettle();

        expect(find.text('Police Verification'), findsOneWidget);
        final savedAfterAdd = await storage.loadDocuments();
        final added =
            savedAfterAdd.firstWhere((d) => d.title == 'Police Verification');
        expect(added.expiresAt, DateTime(2027, 12, 31));
      },
    );
  });
}
