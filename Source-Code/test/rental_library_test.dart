import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:rainwater_calculator/app.dart';
import 'package:rainwater_calculator/models/rental_library_entry.dart';
import 'package:rainwater_calculator/screens/rent_calculator_screen.dart';
import 'package:rainwater_calculator/screens/rental_library_screen.dart';
import 'package:rainwater_calculator/services/rental_library_storage.dart';

void main() {
  group('RentalLibraryEntry', () {
    test('matchesQuery searches title, summary, content, topic, and tags', () {
      const entry = RentalLibraryEntry(
        id: 'e1',
        title: 'Security Deposit Guide',
        kind: LibraryEntryKind.guide,
        topic: LibraryTopic.depositsAndRent,
        summary: 'How deposit refunds work',
        content: 'Check normal wear and tear before handover.',
        tags: ['refund', 'hra'],
      );

      expect(entry.matchesQuery('deposit'), isTrue);
      expect(entry.matchesQuery('wear and tear'), isTrue);
      expect(entry.matchesQuery('hra'), isTrue);
      expect(entry.matchesQuery('GUIDE'), isTrue);
      expect(entry.matchesQuery('plumbing'), isFalse);
    });

    test('round-trips JSON list encoding and decoding', () {
      const entries = [
        RentalLibraryEntry(
          id: 'custom_1',
          title: 'Society Parking Rules',
          kind: LibraryEntryKind.faq,
          topic: LibraryTopic.tenantRights,
          summary: 'Visitor parking hours',
          content: 'Register guest vehicles at the gate.',
          tags: ['parking', 'society'],
          isCustom: true,
        ),
      ];

      final raw = RentalLibraryEntry.encodeList(entries);
      final decoded = RentalLibraryEntry.decodeList(raw);

      expect(decoded, hasLength(1));
      expect(decoded.first.title, 'Society Parking Rules');
      expect(decoded.first.kind, LibraryEntryKind.faq);
      expect(decoded.first.topic, LibraryTopic.tenantRights);
      expect(decoded.first.tags, ['parking', 'society']);
      expect(decoded.first.isCustom, isTrue);
    });
  });

  group('RentalLibraryStorage', () {
    test('saves and loads bookmarks and custom entries', () async {
      SharedPreferences.setMockInitialValues({});
      const storage = RentalLibraryStorage();

      await storage.saveBookmarks({'faq_deposit_refund', 'guide_move_in'});
      await storage.saveCustomEntries([
        const RentalLibraryEntry(
          id: 'c1',
          title: 'Custom Rule',
          kind: LibraryEntryKind.guide,
          topic: LibraryTopic.moveInOut,
          summary: 'Lift booking',
          content: 'Reserve service lift 48 hours ahead.',
          isCustom: true,
        ),
      ]);

      expect(
        await storage.loadBookmarks(),
        {'faq_deposit_refund', 'guide_move_in'},
      );
      final custom = await storage.loadCustomEntries();
      expect(custom, hasLength(1));
      expect(custom.first.title, 'Custom Rule');
    });

    test('returns empty list when custom entries JSON is corrupt', () async {
      SharedPreferences.setMockInitialValues({
        RentalLibraryStorage.customEntriesStorageKey: '{corrupt',
      });
      const storage = RentalLibraryStorage();

      expect(await storage.loadCustomEntries(), isEmpty);
    });
  });

  group('RentalLibraryScreen', () {
    testWidgets(
      'searches entries, filters by FAQ/Guide/topic, and opens details',
      (tester) async {
        SharedPreferences.setMockInitialValues({});

        await tester.pumpWidget(
          const MaterialApp(home: RentalLibraryScreen()),
        );
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('library_summary_card')), findsOneWidget);
        expect(
          find.text('When must a security deposit be refunded?'),
          findsOneWidget,
        );

        // Search by keyword
        await tester.enterText(
          find.byKey(const Key('library_search_field')),
          'lock-in',
        );
        await tester.pumpAndSettle();
        expect(
          find.text('What is a lock-in period vs. notice period?'),
          findsOneWidget,
        );
        expect(
          find.text('When must a security deposit be refunded?'),
          findsNothing,
        );

        // Clear search
        await tester.tap(find.byKey(const Key('library_clear_search')));
        await tester.pumpAndSettle();

        // Filter by Guides only
        await tester.tap(find.byKey(const Key('library_filter_guide')));
        await tester.pumpAndSettle();
        expect(
          find.text('Move-In Inspection & Photo Documentation Guide'),
          findsOneWidget,
        );
        expect(
          find.text('When must a security deposit be refunded?'),
          findsNothing,
        );

        // Filter by Inspections topic and open detail dialog
        await tester.tap(find.byKey(const Key('library_topic_inspections')));
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(const Key('library_entry_card_guide_move_in')),
        );
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('library_detail_dialog')), findsOneWidget);
        expect(
          find.textContaining('opening electricity, water, and gas meter'),
          findsOneWidget,
        );
        await tester.tap(find.text('Close'));
        await tester.pumpAndSettle();
      },
    );

    testWidgets(
      'bookmarks built-in entry and adds/deletes custom entry with persistence',
      (tester) async {
        SharedPreferences.setMockInitialValues({});

        await tester.pumpWidget(
          const MaterialApp(home: RentalLibraryScreen()),
        );
        await tester.pumpAndSettle();

        // Bookmark first FAQ
        await tester.tap(
          find.byKey(const Key('bookmark_library_entry_faq_deposit_refund')),
        );
        await tester.pumpAndSettle();

        const storage = RentalLibraryStorage();
        expect(await storage.loadBookmarks(), {'faq_deposit_refund'});

        // Filter Saved
        await tester.tap(find.byKey(const Key('library_filter_bookmarked')));
        await tester.pumpAndSettle();
        expect(
          find.text('When must a security deposit be refunded?'),
          findsOneWidget,
        );
        expect(
          find.text('What is a lock-in period vs. notice period?'),
          findsNothing,
        );

        // Switch back to All and add custom FAQ
        await tester.tap(find.byKey(const Key('library_filter_all')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('add_library_entry_fab')));
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byKey(const Key('library_entry_title_field')),
          'How to book service lift?',
        );
        await tester.enterText(
          find.byKey(const Key('library_entry_summary_field')),
          'Association booking rules',
        );
        await tester.enterText(
          find.byKey(const Key('library_entry_content_field')),
          'Submit move-in form to estate office 2 days prior.',
        );
        await tester.enterText(
          find.byKey(const Key('library_entry_tags_field')),
          'lift, shifting',
        );
        await tester.ensureVisible(
          find.byKey(const Key('save_library_entry_button')),
        );
        await tester.tap(find.byKey(const Key('save_library_entry_button')));
        await tester.pumpAndSettle();

        expect(find.text('How to book service lift?'), findsOneWidget);
        final custom = await storage.loadCustomEntries();
        expect(custom, hasLength(1));
        final customId = custom.first.id;

        // Delete custom entry
        await tester.ensureVisible(
          find.byKey(Key('delete_library_entry_$customId')),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(Key('delete_library_entry_$customId')));
        await tester.pumpAndSettle();
        expect(find.text('How to book service lift?'), findsNothing);
        expect(await storage.loadCustomEntries(), isEmpty);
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
        const Offset(0, -1200),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('dashboard_library_tile')));
      await tester.pumpAndSettle();
      expect(find.text('Rental Library'), findsOneWidget);

      await tester.pageBack();
      await tester.pumpAndSettle();

      await tester.tap(find.text('Rent'));
      await tester.pumpAndSettle();
      await tester.drag(
        find.descendant(
          of: find.byType(RentCalculatorScreen),
          matching: find.byType(ListView),
        ),
        const Offset(0, -1400),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('library_entry_card')));
      await tester.pumpAndSettle();
      expect(find.text('Rental Library'), findsOneWidget);

      await tester.pageBack();
      await tester.pumpAndSettle();

      await tester.tap(find.text('Guide'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('guide_library_tile')));
      await tester.pumpAndSettle();
      expect(find.text('Rental Library'), findsOneWidget);
    });
  });
}
