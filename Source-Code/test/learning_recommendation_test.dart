import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rainwater_calculator/app.dart';
import 'package:rainwater_calculator/models/learning_recommendation.dart';
import 'package:rainwater_calculator/models/reading_history_entry.dart';
import 'package:rainwater_calculator/models/rental_library_entry.dart';
import 'package:rainwater_calculator/screens/guide_screen.dart';
import 'package:rainwater_calculator/screens/learning_recommendations_screen.dart';
import 'package:rainwater_calculator/screens/rental_library_screen.dart';
import 'package:rainwater_calculator/services/learning_recommendation_service.dart';
import 'package:rainwater_calculator/services/reading_history_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('LearningRecommendationService ranking & storage', () {
    test('ranks unread focus topics higher and respects signals & dismissed ids', () {
      final ranked = LearningRecommendationService.rankRecommendations(
        allEntries: RentalLibraryEntry.builtInEntries,
        history: [
          ReadingHistoryEntry(
            entryId: 'faq_deposit_refund',
            title: 'When must a security deposit be refunded?',
            kind: LibraryEntryKind.faq,
            topic: LibraryTopic.depositsAndRent,
            viewedAt: DateTime(2026, 12, 31, 10, 0),
            viewCount: 2,
          ),
        ],
        bookmarks: const {'guide_agreement_checklist'},
        focusTopics: const {LibraryTopic.maintenance},
        dismissedIds: const {'faq_landlord_entry'},
        complaintsCount: 2,
      );

      // Dismissed entry excluded
      expect(
        ranked.any((r) => r.entry.id == 'faq_landlord_entry'),
        isFalse,
      );

      // Maintenance FAQ matches explicit focus topic + complaint signal + unread
      expect(ranked.first.entry.id, 'faq_repairs_responsibility');
      expect(ranked.first.reason, RecommendationReason.preferredTopic);

      // Bookmarked agreement checklist sibling ('faq_lock_in') gets bookmarked boost
      final lockInRec = ranked.firstWhere((r) => r.entry.id == 'faq_lock_in');
      expect(lockInRec.isRead, isFalse);

      // Already read deposit FAQ has lower rank than unread deposit guide
      final readDeposit =
          ranked.firstWhere((r) => r.entry.id == 'faq_deposit_refund');
      final unreadDepositGuide =
          ranked.firstWhere((r) => r.entry.id == 'guide_rent_receipts');
      expect(unreadDepositGuide.score, greaterThan(readDeposit.score));
    });

    test('boosts agreement and inspection picks when active lease or inspection signals exist', () {
      final agreementRanked = LearningRecommendationService.rankRecommendations(
        allEntries: RentalLibraryEntry.builtInEntries,
        history: const [],
        bookmarks: const {},
        focusTopics: const {},
        agreementsCount: 1,
      );
      expect(
        agreementRanked.first.reason,
        RecommendationReason.activeLeaseSignal,
      );

      final inspectionRanked =
          LearningRecommendationService.rankRecommendations(
        allEntries: RentalLibraryEntry.builtInEntries,
        history: const [],
        bookmarks: const {},
        focusTopics: const {},
        inspectionsCount: 1,
      );
      expect(
        inspectionRanked.first.reason,
        RecommendationReason.inspectionSignal,
      );
    });

    test('persists focus topics and dismissed recommendation ids', () async {
      SharedPreferences.setMockInitialValues({});
      const service = LearningRecommendationService();

      await service.toggleFocusTopic(LibraryTopic.tenantRights);
      expect(await service.loadFocusTopics(), {LibraryTopic.tenantRights});

      await service.dismissRecommendation('faq_deposit_refund');
      var result = await service.loadRecommendations();
      expect(
        result.recommendations.any((r) => r.entry.id == 'faq_deposit_refund'),
        isFalse,
      );

      await service.clearDismissed();
      result = await service.loadRecommendations();
      expect(
        result.recommendations.any((r) => r.entry.id == 'faq_deposit_refund'),
        isTrue,
      );
    });
  });

  group('LearningRecommendationsScreen UI', () {
    testWidgets(
      'selects focus topics, filters picks, opens lesson updating progress, bookmarks, and dismisses',
      (tester) async {
        SharedPreferences.setMockInitialValues({});

        await tester.pumpWidget(
          const MaterialApp(home: LearningRecommendationsScreen()),
        );
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('learning_progress_card')), findsOneWidget);
        expect(find.textContaining('0 of 8 topics completed'), findsOneWidget);

        // Toggle Maintenance focus topic
        await tester.tap(find.byKey(const Key('focus_topic_chip_maintenance')));
        await tester.pumpAndSettle();

        expect(
          find.byKey(const Key('recommendation_card_faq_repairs_responsibility')),
          findsOneWidget,
        );
        expect(find.textContaining('Matches Focus Topic'), findsWidgets);

        // Open the recommended FAQ -> records reading view & updates progress
        await tester.ensureVisible(
          find.byKey(const Key('recommendation_card_faq_repairs_responsibility')),
        );
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(const Key('recommendation_card_faq_repairs_responsibility')),
        );
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('library_detail_dialog')), findsOneWidget);
        await tester.tap(find.text('Close'));
        await tester.pumpAndSettle();

        await tester.scrollUntilVisible(
          find.byKey(const Key('learning_progress_card')),
          -200,
          scrollable: find.descendant(
            of: find.byType(LearningRecommendationsScreen),
            matching: find.byType(Scrollable),
          ).first,
        );
        await tester.pumpAndSettle();
        expect(find.textContaining('1 of 8 topics completed'), findsOneWidget);
        expect(
          await const ReadingHistoryStorage().loadHistory(),
          hasLength(1),
        );

        // Filter Unread Next hides the read FAQ
        await tester.ensureVisible(find.byKey(const Key('rec_filter_unread')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('rec_filter_unread')));
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('recommendation_card_faq_repairs_responsibility')),
          findsNothing,
        );

        // Switch back to All, bookmark, dismiss, then restore
        final recScrollable = find
            .descendant(
              of: find.byType(LearningRecommendationsScreen),
              matching: find.byType(Scrollable),
            )
            .first;
        await tester.ensureVisible(find.byKey(const Key('rec_filter_all')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('rec_filter_all')));
        await tester.pumpAndSettle();
        await tester.scrollUntilVisible(
          find.byKey(const Key('rec_bookmark_faq_repairs_responsibility')),
          200,
          scrollable: recScrollable,
        );
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(const Key('rec_bookmark_faq_repairs_responsibility')),
        );
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(const Key('rec_dismiss_faq_repairs_responsibility')),
        );
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('recommendation_card_faq_repairs_responsibility')),
          findsNothing,
        );

        await tester.tap(
          find.byKey(const Key('reset_dismissed_recommendations_button')),
        );
        await tester.pumpAndSettle();
        await tester.scrollUntilVisible(
          find.byKey(const Key('recommendation_card_faq_repairs_responsibility')),
          200,
          scrollable: recScrollable,
        );
        expect(
          find.byKey(const Key('recommendation_card_faq_repairs_responsibility')),
          findsOneWidget,
        );
      },
    );

    testWidgets('opens from RentalLibraryScreen and Guide tab', (tester) async {
      SharedPreferences.setMockInitialValues({});

      await tester.pumpWidget(
        const MaterialApp(home: RentalLibraryScreen()),
      );
      await tester.pumpAndSettle();

      await tester.tap(
        find.byKey(const Key('library_open_recommendations_button')),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('learning_progress_card')), findsOneWidget);

      await tester.pumpWidget(const RainWaterApp());
      await tester.pumpAndSettle();

      await tester.tap(find.text('Guide'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.byKey(const Key('guide_recommendations_tile')),
        200,
        scrollable: find.descendant(
          of: find.byType(GuideScreen),
          matching: find.byType(Scrollable),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('guide_recommendations_tile')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('learning_progress_card')), findsOneWidget);
    });
  });
}
