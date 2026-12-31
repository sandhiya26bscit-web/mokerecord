import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rainwater_calculator/app.dart';
import 'package:rainwater_calculator/models/privacy_settings.dart';
import 'package:rainwater_calculator/models/reading_history_entry.dart';
import 'package:rainwater_calculator/models/rental_library_entry.dart';
import 'package:rainwater_calculator/screens/document_vault_screen.dart';
import 'package:rainwater_calculator/services/learning_recommendation_service.dart';
import 'package:rainwater_calculator/services/privacy_security_service.dart';
import 'package:rainwater_calculator/services/reading_history_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('Cross-feature integration & bug-fix verification', () {
    testWidgets('Rainwater calculator computes collection potential from Dashboard CTA',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      await tester.pumpWidget(const RainWaterApp());
      await tester.pumpAndSettle();

      await tester.tap(find.text('Start calculation'));
      await tester.pumpAndSettle();

      expect(find.text('Rainwater calculator'), findsOneWidget);
      await tester.enterText(
        find.byKey(const Key('rainwater_area_field')),
        '150',
      );
      await tester.enterText(
        find.byKey(const Key('rainwater_rainfall_field')),
        '1000',
      );
      await tester.tap(find.byKey(const Key('rainwater_calculate_button')));
      await tester.pumpAndSettle();

      // 150 * 1000 * 0.80 = 120000 L / year
      expect(find.text('120000 L / year'), findsOneWidget);
    });

    testWidgets('DocumentVaultScreen enforces separate vault lock when enabled',
        (tester) async {
      final settings = PrivacySettings(
        lockVaultSeparately: true,
        pinHash: PrivacySettings.hashPin('2580'),
      );
      SharedPreferences.setMockInitialValues({});

      final controller = PrivacyController(initialSettings: settings);

      await tester.pumpWidget(
        PrivacyScope(
          controller: controller,
          child: const MaterialApp(home: DocumentVaultScreen()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('vault_lock_gate')), findsOneWidget);

      await tester.enterText(
        find.byKey(const Key('vault_unlock_pin_field')),
        '0000',
      );
      await tester.tap(find.byKey(const Key('vault_unlock_pin_button')));
      await tester.pumpAndSettle();
      expect(find.text('Incorrect 4-digit PIN'), findsOneWidget);

      await tester.enterText(
        find.byKey(const Key('vault_unlock_pin_field')),
        '2580',
      );
      await tester.tap(find.byKey(const Key('vault_unlock_pin_button')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('vault_lock_gate')), findsNothing);
      expect(find.byKey(const Key('add_vault_doc_fab')), findsOneWidget);
    });

    test('LearningRecommendationService respects privacy analyticsConsent setting',
        () async {
      final historyRaw = ReadingHistoryEntry.encodeList([
        ReadingHistoryEntry(
          entryId: 'faq_deposit_refund',
          title: 'When must a security deposit be refunded?',
          kind: LibraryEntryKind.faq,
          topic: LibraryTopic.depositsAndRent,
          viewedAt: DateTime(2026, 12, 31, 12, 0),
        ),
      ]);
      SharedPreferences.setMockInitialValues({
        ReadingHistoryStorage.storageKey: historyRaw,
        PrivacyStorage.storageKey:
            const PrivacySettings(analyticsConsent: false).encode(),
      });

      const service = LearningRecommendationService();
      final result = await service.loadRecommendations();

      expect(result.profile.totalEntriesRead, 0);
      expect(result.recommendations.first.isRead, isFalse);
    });

    testWidgets('all integrated tabs and quick-action entry points work end to end',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      await tester.pumpWidget(const RainWaterApp());
      await tester.pumpAndSettle();

      // History tab has Reading History, Timeline, Analytics, PDF, Backup
      await tester.tap(find.text('History'));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('history_timeline_tile')), findsOneWidget);
      expect(find.byKey(const Key('history_analytics_tile')), findsOneWidget);
      expect(find.byKey(const Key('history_pdf_export_tile')), findsOneWidget);
      expect(
        find.byKey(const Key('history_reading_history_tile')),
        findsOneWidget,
      );
      expect(find.byKey(const Key('history_backup_tile')), findsOneWidget);
      expect(
        find.byKey(const Key('history_open_backup_button')),
        findsOneWidget,
      );

      // Guide tab has Language & Privacy AppBar shortcuts
      await tester.tap(find.text('Guide'));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const Key('guide_open_language_button')),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('guide_open_privacy_button')),
        findsOneWidget,
      );
    });
  });
}
