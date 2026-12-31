import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rainwater_calculator/app.dart';
import 'package:rainwater_calculator/models/reading_history_entry.dart';
import 'package:rainwater_calculator/models/rental_library_entry.dart';
import 'package:rainwater_calculator/screens/guide_screen.dart';
import 'package:rainwater_calculator/screens/reading_history_screen.dart';
import 'package:rainwater_calculator/screens/rental_library_screen.dart';
import 'package:rainwater_calculator/services/reading_history_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('ReadingHistoryEntry & ReadingHistoryStorage', () {
    test('round-trips JSON and sorts most recent first', () {
      final earlier = DateTime(2026, 12, 30, 10, 0);
      final later = DateTime(2026, 12, 31, 14, 15);
      final raw = ReadingHistoryEntry.encodeList([
        ReadingHistoryEntry(
          entryId: 'faq_1',
          title: 'Deposit Refund',
          kind: LibraryEntryKind.faq,
          topic: LibraryTopic.depositsAndRent,
          viewedAt: earlier,
          viewCount: 1,
        ),
        ReadingHistoryEntry(
          entryId: 'guide_1',
          title: 'Move-In Checklist',
          kind: LibraryEntryKind.guide,
          topic: LibraryTopic.inspections,
          viewedAt: later,
          viewCount: 3,
        ),
      ]);

      final decoded = ReadingHistoryEntry.decodeList(raw);
      expect(decoded, hasLength(2));
      expect(decoded.first.entryId, 'guide_1');
      expect(decoded.first.viewCount, 3);
      expect(decoded.last.entryId, 'faq_1');
    });

    test('recordView deduplicates, increments count, extracts recent topics, and removes/clears', () async {
      SharedPreferences.setMockInitialValues({});
      const storage = ReadingHistoryStorage();

      const firstEntry = RentalLibraryEntry(
        id: 'faq_deposit_refund',
        title: 'When must a security deposit be refunded?',
        kind: LibraryEntryKind.faq,
        topic: LibraryTopic.depositsAndRent,
        summary: 'Summary',
        content: 'Content',
      );
      const secondEntry = RentalLibraryEntry(
        id: 'guide_move_in',
        title: 'Move-In Inspection & Photo Documentation Guide',
        kind: LibraryEntryKind.guide,
        topic: LibraryTopic.inspections,
        summary: 'Summary',
        content: 'Content',
      );

      await storage.recordView(firstEntry, now: DateTime(2026, 12, 30, 9, 0));
      await storage.recordView(secondEntry, now: DateTime(2026, 12, 30, 10, 0));
      final repeated = await storage.recordView(
        firstEntry,
        now: DateTime(2026, 12, 30, 11, 0),
      );

      expect(repeated, hasLength(2));
      expect(repeated.first.entryId, 'faq_deposit_refund');
      expect(repeated.first.viewCount, 2);
      expect(
        ReadingHistoryStorage.extractRecentTopics(repeated),
        [LibraryTopic.depositsAndRent, LibraryTopic.inspections],
      );

      final afterRemove = await storage.removeEntry('faq_deposit_refund');
      expect(afterRemove, hasLength(1));
      expect(afterRemove.first.entryId, 'guide_move_in');

      await storage.clearHistory();
      expect(await storage.loadHistory(), isEmpty);
    });

    test('recovers gracefully from corrupt storage payload', () async {
      SharedPreferences.setMockInitialValues({
        ReadingHistoryStorage.storageKey: 'not-json',
      });
      const storage = ReadingHistoryStorage();

      expect(await storage.loadHistory(), isEmpty);
    });
  });

  group('Recently Viewed Topics & Reading History UI', () {
    testWidgets('records reads from RentalLibraryScreen and shows recently viewed section',
        (tester) async {
      SharedPreferences.setMockInitialValues({});

      await tester.pumpWidget(
        const MaterialApp(home: RentalLibraryScreen()),
      );
      await tester.pumpAndSettle();

      // Empty reading history initially -> strip hidden
      expect(
        find.byKey(const Key('library_recently_viewed_section')),
        findsNothing,
      );

      // Open the first built-in FAQ entry
      await tester.tap(
        find.byKey(const Key('library_entry_card_faq_deposit_refund')),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('library_detail_dialog')), findsOneWidget);
      await tester.tap(find.text('Close'));
      await tester.pumpAndSettle();

      // Recently viewed topics card appears
      expect(
        find.byKey(const Key('library_recently_viewed_section')),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('recent_topic_chip_depositsAndRent')),
        findsOneWidget,
      );

      // Open full Reading History screen via AppBar action
      await tester.tap(find.byKey(const Key('library_open_history_button')));
      await tester.pumpAndSettle();

      expect(
        find.byKey(const Key('reading_history_summary_card')),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('recently_viewed_topics_section')),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('reading_history_item_faq_deposit_refund')),
        findsOneWidget,
      );
      expect(find.textContaining('Read 1 time(s)'), findsOneWidget);
    });

    testWidgets('ReadingHistoryScreen filters, reopens, removes item, and clears all',
        (tester) async {
      final initialHistory = ReadingHistoryEntry.encodeList([
        ReadingHistoryEntry(
          entryId: 'faq_deposit_refund',
          title: 'When must a security deposit be refunded?',
          kind: LibraryEntryKind.faq,
          topic: LibraryTopic.depositsAndRent,
          viewedAt: DateTime(2026, 12, 31, 10, 0),
          viewCount: 1,
        ),
        ReadingHistoryEntry(
          entryId: 'guide_move_in',
          title: 'Move-In Inspection & Photo Documentation Guide',
          kind: LibraryEntryKind.guide,
          topic: LibraryTopic.inspections,
          viewedAt: DateTime(2026, 12, 31, 9, 0),
          viewCount: 1,
        ),
      ]);
      SharedPreferences.setMockInitialValues({
        ReadingHistoryStorage.storageKey: initialHistory,
      });

      await tester.pumpWidget(
        const MaterialApp(home: ReadingHistoryScreen()),
      );
      await tester.pumpAndSettle();

      // Filter by Guides only
      await tester.tap(find.byKey(const Key('history_kind_guide')));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const Key('reading_history_item_guide_move_in')),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('reading_history_item_faq_deposit_refund')),
        findsNothing,
      );

      // Reset kind filter and filter by Deposits & Rent recent topic
      await tester.tap(find.byKey(const Key('history_kind_all')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('history_topic_chip_depositsAndRent')));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const Key('reading_history_item_faq_deposit_refund')),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('reading_history_item_guide_move_in')),
        findsNothing,
      );

      // Clear topic filter and reopen item to increment count
      await tester.tap(find.byKey(const Key('history_topic_all')));
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const Key('reading_history_item_faq_deposit_refund')),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('library_detail_dialog')), findsOneWidget);
      await tester.tap(find.text('Close'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Read 2 time(s)'), findsOneWidget);

      // Remove single entry
      await tester.tap(
        find.byKey(const Key('delete_reading_history_guide_move_in')),
      );
      await tester.pumpAndSettle();
      expect(
        find.byKey(const Key('reading_history_item_guide_move_in')),
        findsNothing,
      );

      // Clear remaining history
      await tester.tap(find.byKey(const Key('clear_reading_history_button')));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const Key('reading_history_empty_state')),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('open_library_from_history_button')),
        findsOneWidget,
      );
    });

    testWidgets('opens ReadingHistoryScreen from History tab and Guide tab',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      await tester.pumpWidget(const RainWaterApp());
      await tester.pumpAndSettle();

      // Open from History tab
      await tester.tap(find.text('History'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('history_reading_history_tile')));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const Key('reading_history_empty_state')),
        findsOneWidget,
      );

      await tester.pageBack();
      await tester.pumpAndSettle();

      // Open from Guide tab
      await tester.tap(find.text('Guide'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.byKey(const Key('guide_reading_history_tile')),
        200,
        scrollable: find.descendant(
          of: find.byType(GuideScreen),
          matching: find.byType(Scrollable),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('guide_reading_history_tile')));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const Key('reading_history_empty_state')),
        findsOneWidget,
      );
    });
  });
}
