import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:rainwater_calculator/app.dart';
import 'package:rainwater_calculator/models/tenant_feedback.dart';
import 'package:rainwater_calculator/screens/rent_calculator_screen.dart';
import 'package:rainwater_calculator/screens/tenant_feedback_screen.dart';
import 'package:rainwater_calculator/services/tenant_feedback_storage.dart';

void main() {
  final today = DateTime(2026, 12, 31);

  group('TenantFeedback', () {
    test('computes averageRating, recommendPercent, suggestionCount, and search', () {
      final items = [
        TenantFeedback(
          id: 'f1',
          subject: 'Oakwood 2BHK',
          category: FeedbackCategory.property,
          rating: 5,
          feedbackText: 'Bright rooms and clean staircase.',
          suggestionText: 'Add bicycle rack near gate.',
          wouldRecommend: true,
          createdAt: today,
        ),
        TenantFeedback(
          id: 'f2',
          subject: 'Plumbing Service',
          category: FeedbackCategory.maintenance,
          rating: 3,
          feedbackText: 'Fixed after second follow-up.',
          wouldRecommend: false,
          createdAt: today,
        ),
      ];

      expect(TenantFeedback.averageRating(items), 4.0);
      expect(TenantFeedback.recommendPercent(items), 50.0);
      expect(TenantFeedback.suggestionCount(items), 1);

      expect(items[0].hasSuggestion, isTrue);
      expect(items[1].hasSuggestion, isFalse);
      expect(items[0].matchesQuery('bicycle'), isTrue);
      expect(items[0].matchesQuery('oakwood'), isTrue);
      expect(items[0].matchesQuery('plumbing'), isFalse);
    });

    test('round-trips JSON list encoding and decoding', () {
      final items = [
        TenantFeedback(
          id: 'f10',
          subject: 'Landlord Support',
          category: FeedbackCategory.landlord,
          rating: 4,
          feedbackText: 'Responsive on WhatsApp.',
          suggestionText: 'Share monthly receipts automatically.',
          wouldRecommend: true,
          status: FeedbackStatus.reviewed,
          responseNote: 'Noted for next month',
          createdAt: today,
        ),
      ];

      final decoded =
          TenantFeedback.decodeList(TenantFeedback.encodeList(items));

      expect(decoded, hasLength(1));
      expect(decoded.first.category, FeedbackCategory.landlord);
      expect(decoded.first.rating, 4);
      expect(decoded.first.status, FeedbackStatus.reviewed);
      expect(decoded.first.responseNote, 'Noted for next month');
    });
  });

  group('TenantFeedbackStorage', () {
    test('saves and loads feedback items from SharedPreferences', () async {
      SharedPreferences.setMockInitialValues({});
      const storage = TenantFeedbackStorage();

      await storage.saveFeedbacks([
        TenantFeedback(
          id: 's1',
          subject: 'Neighborhood Safety',
          category: FeedbackCategory.neighborhood,
          rating: 5,
          feedbackText: 'Well-lit street at night.',
          createdAt: today,
        ),
      ]);

      final loaded = await storage.loadFeedbacks();
      expect(loaded, hasLength(1));
      expect(loaded.first.subject, 'Neighborhood Safety');
    });

    test('returns empty list when stored JSON is corrupt', () async {
      SharedPreferences.setMockInitialValues({
        TenantFeedbackStorage.storageKey: '{corrupt',
      });
      const storage = TenantFeedbackStorage();

      expect(await storage.loadFeedbacks(), isEmpty);
    });
  });

  group('TenantFeedbackScreen', () {
    testWidgets(
      'displays summary, filters suggestions/top-rated, and searches',
      (tester) async {
        SharedPreferences.setMockInitialValues({
          TenantFeedbackStorage.storageKey: TenantFeedback.encodeList([
            TenantFeedback(
              id: 'f1',
              subject: 'Maple Villa',
              category: FeedbackCategory.property,
              rating: 5,
              feedbackText: 'Quiet and spacious.',
              suggestionText: 'Install solar garden lights.',
              wouldRecommend: true,
              createdAt: today,
            ),
            TenantFeedback(
              id: 'f2',
              subject: 'Parking Lighting',
              category: FeedbackCategory.amenities,
              rating: 2,
              feedbackText: 'Basement corner is dim.',
              wouldRecommend: false,
              createdAt: today.subtract(const Duration(days: 1)),
            ),
          ]),
        });

        await tester.pumpWidget(
          MaterialApp(
            home: TenantFeedbackScreen(clock: () => today),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('feedback_summary_card')), findsOneWidget);
        expect(find.text('3.5 ★'), findsOneWidget);
        expect(find.text('50%'), findsOneWidget);
        expect(find.text('Maple Villa'), findsOneWidget);

        // Filter With Suggestions
        await tester.tap(find.byKey(const Key('feedback_filter_suggestions')));
        await tester.pumpAndSettle();
        expect(find.text('Maple Villa'), findsOneWidget);
        expect(find.text('Parking Lighting'), findsNothing);

        // Filter All & search
        await tester.tap(find.byKey(const Key('feedback_filter_all')));
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byKey(const Key('feedback_search_field')),
          'basement',
        );
        await tester.pumpAndSettle();
        expect(find.text('Parking Lighting'), findsOneWidget);
        expect(find.text('Maple Villa'), findsNothing);
      },
    );

    testWidgets(
      'submits rating with feedback and suggestion, updates status, and deletes',
      (tester) async {
        SharedPreferences.setMockInitialValues({});

        await tester.pumpWidget(
          MaterialApp(
            home: TenantFeedbackScreen(clock: () => today),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('No ratings or feedback yet'), findsOneWidget);

        // Submit rating + feedback + suggestion
        await tester.tap(find.byKey(const Key('add_feedback_fab')));
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byKey(const Key('feedback_subject_field')),
          'Water Supply & Pressure',
        );
        await tester.tap(find.byKey(const Key('rating_star_4')));
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byKey(const Key('feedback_text_field')),
          'Good supply in mornings.',
        );
        await tester.enterText(
          find.byKey(const Key('feedback_suggestion_field')),
          'Add pressure booster for 3rd floor.',
        );
        await tester.ensureVisible(
          find.byKey(const Key('save_feedback_button')),
        );
        await tester.tap(find.byKey(const Key('save_feedback_button')));
        await tester.pumpAndSettle();

        expect(find.text('Water Supply & Pressure'), findsOneWidget);
        expect(find.text('4/5'), findsOneWidget);
        expect(
          find.text('Suggestion: Add pressure booster for 3rd floor.'),
          findsOneWidget,
        );

        const storage = TenantFeedbackStorage();
        var saved = await storage.loadFeedbacks();
        expect(saved, hasLength(1));
        expect(saved.first.rating, 4);
        final id = saved.first.id;

        // Update status with response note
        await tester.ensureVisible(
          find.byKey(Key('review_feedback_$id')),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(Key('review_feedback_$id')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('feedback_status_dropdown')));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Implemented').last);
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byKey(const Key('feedback_response_field')),
          'Booster pump installed.',
        );
        await tester.tap(
          find.byKey(const Key('confirm_feedback_status_button')),
        );
        await tester.pumpAndSettle();

        expect(find.text('Response: Booster pump installed.'), findsOneWidget);
        saved = await storage.loadFeedbacks();
        expect(saved.first.status, FeedbackStatus.implemented);

        // Delete feedback
        await tester.ensureVisible(
          find.byKey(Key('delete_feedback_$id')),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(Key('delete_feedback_$id')));
        await tester.pumpAndSettle();
        expect(find.text('No ratings or feedback yet'), findsOneWidget);
        expect(await storage.loadFeedbacks(), isEmpty);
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
        const Offset(0, -1400),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('dashboard_feedback_tile')));
      await tester.pumpAndSettle();
      expect(find.text('Ratings & Feedback'), findsOneWidget);

      await tester.pageBack();
      await tester.pumpAndSettle();

      await tester.tap(find.text('Rent'));
      await tester.pumpAndSettle();
      await tester.drag(
        find.descendant(
          of: find.byType(RentCalculatorScreen),
          matching: find.byType(ListView),
        ),
        const Offset(0, -1600),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('feedback_entry_card')));
      await tester.pumpAndSettle();
      expect(find.text('Ratings & Feedback'), findsOneWidget);

      await tester.pageBack();
      await tester.pumpAndSettle();

      await tester.tap(find.text('Guide'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('guide_feedback_tile')));
      await tester.pumpAndSettle();
      expect(find.text('Ratings & Feedback'), findsOneWidget);
    });
  });
}
