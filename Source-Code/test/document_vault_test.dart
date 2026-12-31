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
  });
}
