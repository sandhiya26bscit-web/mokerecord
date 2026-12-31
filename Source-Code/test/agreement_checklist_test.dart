import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:rainwater_calculator/app.dart';
import 'package:rainwater_calculator/models/agreement_checklist.dart';
import 'package:rainwater_calculator/screens/agreement_checklist_screen.dart';
import 'package:rainwater_calculator/screens/agreements_screen.dart';
import 'package:rainwater_calculator/screens/rent_calculator_screen.dart';
import 'package:rainwater_calculator/services/checklist_storage.dart';

void main() {
  final fixedNow = DateTime(2026, 12, 31, 12, 30);

  group('AgreementChecklist', () {
    test('tracks verification progress and signing state', () {
      final checklist = AgreementChecklist(
        id: 'c1',
        agreementName: 'Oakwood Lease',
        items: const [
          ChecklistItem(id: 'i1', title: 'Check rent', isVerified: true),
          ChecklistItem(id: 'i2', title: 'Check deposit', isVerified: false),
        ],
        updatedAt: fixedNow,
      );

      expect(checklist.totalCount, 2);
      expect(checklist.verifiedCount, 1);
      expect(checklist.progress, 0.5);
      expect(checklist.allItemsVerified, isFalse);
      expect(checklist.isVerifiedAndSigned, isFalse);

      final ready = checklist.copyWith(
        items: const [
          ChecklistItem(id: 'i1', title: 'Check rent', isVerified: true),
          ChecklistItem(id: 'i2', title: 'Check deposit', isVerified: true),
        ],
        signerName: 'Sandhiya',
        signatureStrokes: const [
          [SignaturePoint(10, 10), SignaturePoint(40, 20)],
        ],
        signedAt: fixedNow,
      );

      expect(ready.allItemsVerified, isTrue);
      expect(ready.hasDrawnSignature, isTrue);
      expect(ready.isSigned, isTrue);
      expect(ready.isVerifiedAndSigned, isTrue);
    });

    test('round-trips JSON list encoding and decoding', () {
      final items = [
        AgreementChecklist(
          id: 'c2',
          agreementName: 'Flat 3B',
          items: [
            ChecklistItem(
              id: 'i1',
              title: 'Verify ID',
              notes: 'Aadhaar checked',
              isVerified: true,
              verifiedBy: 'Alice',
              verifiedAt: fixedNow,
            ),
          ],
          signerName: 'Alice',
          signerRole: SignerRole.landlord,
          signatureStrokes: const [
            [SignaturePoint(12.5, 18.0), SignaturePoint(50.0, 22.5)],
          ],
          signedAt: fixedNow,
          updatedAt: fixedNow,
        ),
      ];

      final raw = AgreementChecklist.encodeList(items);
      final decoded = AgreementChecklist.decodeList(raw);

      expect(decoded, hasLength(1));
      expect(decoded.first.agreementName, 'Flat 3B');
      expect(decoded.first.signerRole, SignerRole.landlord);
      expect(decoded.first.items.first.isVerified, isTrue);
      expect(decoded.first.items.first.verifiedBy, 'Alice');
      expect(decoded.first.signatureStrokes.first, hasLength(2));
      expect(decoded.first.isVerifiedAndSigned, isTrue);
    });
  });

  group('ChecklistStorage', () {
    test('saves and loads checklists from SharedPreferences', () async {
      SharedPreferences.setMockInitialValues({});
      const storage = ChecklistStorage();

      await storage.saveChecklists([
        AgreementChecklist(
          id: 's1',
          agreementName: 'Green Park Lease',
          items: AgreementChecklist.defaultItems(),
          updatedAt: fixedNow,
        ),
      ]);

      final loaded = await storage.loadChecklists();
      expect(loaded, hasLength(1));
      expect(loaded.first.agreementName, 'Green Park Lease');
      expect(loaded.first.items, hasLength(5));
    });

    test('returns empty list when stored JSON is corrupt', () async {
      SharedPreferences.setMockInitialValues({
        ChecklistStorage.storageKey: '{corrupt',
      });
      const storage = ChecklistStorage();

      expect(await storage.loadChecklists(), isEmpty);
    });
  });

  group('AgreementChecklistScreen', () {
    testWidgets('shows summary and filters Pending vs Signed', (tester) async {
      SharedPreferences.setMockInitialValues({
        ChecklistStorage.storageKey: AgreementChecklist.encodeList([
          AgreementChecklist(
            id: 'p1',
            agreementName: 'Pending Lease',
            items: const [
              ChecklistItem(id: '1', title: 'Check clause', isVerified: false),
            ],
            updatedAt: fixedNow,
          ),
          AgreementChecklist(
            id: 's1',
            agreementName: 'Signed Lease',
            items: const [
              ChecklistItem(id: '1', title: 'Check clause', isVerified: true),
            ],
            signerName: 'Bob',
            signatureStrokes: const [
              [SignaturePoint(5, 5), SignaturePoint(25, 15)],
            ],
            signedAt: fixedNow,
            updatedAt: fixedNow.subtract(const Duration(days: 1)),
          ),
        ]),
      });

      await tester.pumpWidget(
        MaterialApp(
          home: AgreementChecklistScreen(clock: () => fixedNow),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('checklist_summary_card')), findsOneWidget);
      expect(find.text('Pending Lease'), findsOneWidget);
      expect(find.text('Signed Lease'), findsOneWidget);

      await tester.tap(find.byKey(const Key('checklist_filter_pending')));
      await tester.pumpAndSettle();
      expect(find.text('Pending Lease'), findsOneWidget);
      expect(find.text('Signed Lease'), findsNothing);

      await tester.tap(find.byKey(const Key('checklist_filter_signed')));
      await tester.pumpAndSettle();
      expect(find.text('Signed Lease'), findsOneWidget);
      expect(find.text('Pending Lease'), findsNothing);
    });

    testWidgets(
      'creates checklist, verifies items, requires validation, signs, unlocks, and deletes',
      (tester) async {
        SharedPreferences.setMockInitialValues({});

        await tester.pumpWidget(
          MaterialApp(
            home: AgreementChecklistScreen(clock: () => fixedNow),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('No agreement checklists yet'), findsOneWidget);

        // Create checklist without defaults so we can add custom item cleanly
        await tester.tap(find.byKey(const Key('add_checklist_fab')));
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byKey(const Key('checklist_name_field')),
          'Maple Villa Lease',
        );
        await tester.tap(
          find.byKey(const Key('checklist_include_defaults_checkbox')),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('save_checklist_button')));
        await tester.pumpAndSettle();

        expect(find.text('Maple Villa Lease'), findsOneWidget);

        const storage = ChecklistStorage();
        var saved = await storage.loadChecklists();
        expect(saved, hasLength(1));
        final checklistId = saved.first.id;

        // Open detail screen
        await tester.tap(find.byKey(Key('checklist_card_$checklistId')));
        await tester.pumpAndSettle();

        // Add verification item
        await tester.tap(find.byKey(const Key('add_checklist_item_fab')));
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byKey(const Key('checklist_item_title_field')),
          'Confirm deposit refund terms',
        );
        await tester.tap(find.byKey(const Key('save_checklist_item_button')));
        await tester.pumpAndSettle();

        expect(find.text('Confirm deposit refund terms'), findsOneWidget);
        expect(find.text('0 of 1 items verified'), findsOneWidget);

        saved = await storage.loadChecklists();
        final itemId = saved.first.items.first.id;

        // Scroll to signature section and attempt to sign before verifying item
        await tester.drag(find.byType(ListView), const Offset(0, -350));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('sign_checklist_button')));
        await tester.pumpAndSettle();
        expect(
          find.text('Verify all checklist items before signing the agreement.'),
          findsOneWidget,
        );

        // Scroll back up, verify item, then enter signer and draw signature
        await tester.drag(find.byType(ListView), const Offset(0, 350));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(Key('checklist_checkbox_$itemId')));
        await tester.pumpAndSettle();
        expect(find.text('1 of 1 items verified'), findsOneWidget);

        await tester.drag(find.byType(ListView), const Offset(0, -400));
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byKey(const Key('checklist_signer_field')),
          'Sandhiya',
        );

        // Attempt sign without drawn signature
        await tester.tap(find.byKey(const Key('sign_checklist_button')));
        await tester.pumpAndSettle();
        expect(
          find.text('Draw a signature in the box above.'),
          findsOneWidget,
        );

        // Draw signature stroke on pad and sign
        await tester.drag(
          find.byKey(const Key('signature_pad_area')),
          const Offset(80, 25),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('sign_checklist_button')));
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('signed_confirmation_banner')),
          findsOneWidget,
        );
        expect(
          find.text('Signed by Sandhiya (Tenant) on 2026-12-31'),
          findsOneWidget,
        );

        saved = await storage.loadChecklists();
        expect(saved.first.isVerifiedAndSigned, isTrue);
        expect(saved.first.signatureStrokes, isNotEmpty);

        // Unlock signature
        await tester.tap(find.byKey(const Key('unlock_signature_button')));
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('signed_confirmation_banner')),
          findsNothing,
        );

        // Re-sign so list shows Signed badge, then return and delete
        await tester.tap(find.byKey(const Key('sign_checklist_button')));
        await tester.pumpAndSettle();
        await tester.pageBack();
        await tester.pumpAndSettle();

        expect(find.text('Signed by Sandhiya (Tenant)'), findsOneWidget);
        await tester.tap(find.byKey(Key('delete_checklist_$checklistId')));
        await tester.pumpAndSettle();
        expect(find.text('No agreement checklists yet'), findsOneWidget);
        expect(await storage.loadChecklists(), isEmpty);
      },
    );

    testWidgets('opens from dashboard, rent calculator, and agreements', (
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
        const Offset(0, -800),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('dashboard_checklist_tile')));
      await tester.pumpAndSettle();
      expect(find.text('Agreement Checklists'), findsOneWidget);

      await tester.pageBack();
      await tester.pumpAndSettle();

      await tester.tap(find.text('Rent'));
      await tester.pumpAndSettle();
      await tester.drag(
        find.descendant(
          of: find.byType(RentCalculatorScreen),
          matching: find.byType(ListView),
        ),
        const Offset(0, -900),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('checklist_entry_card')));
      await tester.pumpAndSettle();
      expect(find.text('Agreement Checklists'), findsOneWidget);

      await tester.pumpWidget(const MaterialApp(home: AgreementsScreen()));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('agreements_open_checklist_button')));
      await tester.pumpAndSettle();
      expect(find.text('Agreement Checklists'), findsOneWidget);
    });
  });
}
