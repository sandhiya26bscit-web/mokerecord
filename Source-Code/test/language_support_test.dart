import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rainwater_calculator/app.dart';
import 'package:rainwater_calculator/l10n/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('AppLanguage & AppStrings unit tests', () {
    test('fromCode resolves en, ta, hi and falls back to english', () {
      expect(AppLanguage.fromCode('en'), AppLanguage.english);
      expect(AppLanguage.fromCode('ta'), AppLanguage.tamil);
      expect(AppLanguage.fromCode('hi'), AppLanguage.hindi);
      expect(AppLanguage.fromCode(null), AppLanguage.english);
      expect(AppLanguage.fromCode('fr'), AppLanguage.english);
    });

    test('forLanguage provides distinct localized strings for all 3 languages', () {
      final en = AppStrings.forLanguage(AppLanguage.english);
      final ta = AppStrings.forLanguage(AppLanguage.tamil);
      final hi = AppStrings.forLanguage(AppLanguage.hindi);

      expect(en.language, AppLanguage.english);
      expect(ta.language, AppLanguage.tamil);
      expect(hi.language, AppLanguage.hindi);

      expect(en.navHome, 'Home');
      expect(ta.navHome, 'முகப்பு');
      expect(hi.navHome, 'होम');

      expect(en.rentCalculatorTitle, 'Rent Calculator');
      expect(ta.rentCalculatorTitle, 'வாடகை கணக்கிடும் கருவி');
      expect(hi.rentCalculatorTitle, 'किराया कैलकुलेटर');
    });

    test('LanguageStorage and LanguageController persist selected language', () async {
      SharedPreferences.setMockInitialValues({});
      const storage = LanguageStorage();
      final controller = LanguageController(storage: storage);

      expect(controller.language, AppLanguage.english);

      await controller.setLanguage(AppLanguage.tamil);
      expect(controller.language, AppLanguage.tamil);
      expect(await storage.loadLanguage(), AppLanguage.tamil);

      final restored = LanguageController(storage: storage);
      await restored.loadSaved();
      expect(restored.language, AppLanguage.tamil);

      await restored.setLanguage(AppLanguage.hindi);
      expect(await storage.loadLanguage(), AppLanguage.hindi);
    });
  });

  group('Multi-language UI widget tests', () {
    testWidgets('switches UI between English, Tamil, and Hindi and persists',
        (tester) async {
      SharedPreferences.setMockInitialValues({});

      await tester.pumpWidget(const RainWaterApp());
      await tester.pumpAndSettle();

      // Starts in English
      expect(find.text('Home'), findsOneWidget);
      expect(find.text('Collection planner'), findsOneWidget);

      // Open language settings from Dashboard top action button
      await tester.tap(find.byKey(const Key('dashboard_language_button')));
      await tester.pumpAndSettle();

      // Switch to Tamil
      await tester.tap(find.byKey(const Key('language_option_ta')));
      await tester.pumpAndSettle();

      expect(
        find.textContaining(AppStrings.tamil.previewSampleLabel),
        findsOneWidget,
      );

      // Return to Dashboard and verify Tamil navigation + content
      await tester.pageBack();
      await tester.pumpAndSettle();

      expect(find.text('முகப்பு'), findsOneWidget);
      expect(find.text('கணக்கிடு'), findsOneWidget);
      expect(find.text('வாடகை'), findsOneWidget);
      expect(find.text('வரலாறு'), findsOneWidget);
      expect(find.text('வழிகாட்டி'), findsOneWidget);
      expect(find.text('சேகரிப்பு திட்டமிடுபவர்'), findsOneWidget);

      // Switch to Calculate tab in Tamil
      await tester.tap(find.text('கணக்கிடு'));
      await tester.pumpAndSettle();
      expect(find.text('மழைநீர் கணக்கிடும் கருவி'), findsOneWidget);
      expect(find.text('திறனை கணக்கிடு'), findsOneWidget);

      // Switch to Rent tab in Tamil
      await tester.tap(find.text('வாடகை'));
      await tester.pumpAndSettle();
      expect(find.text('வாடகை கணக்கிடும் கருவி'), findsOneWidget);
      expect(find.text('மொத்தத்தை கணக்கிடு'), findsOneWidget);

      // Switch to History tab in Tamil
      await tester.tap(find.text('வரலாறு'));
      await tester.pumpAndSettle();
      expect(find.text('வாடகை காலவரிசை'), findsOneWidget);

      // Switch to Guide tab and open language settings via Guide tile
      await tester.tap(find.text('வழிகாட்டி'));
      await tester.pumpAndSettle();
      expect(find.text('நீர் & பாதுகாப்பு வழிகாட்டி'), findsOneWidget);

      await tester.tap(find.byKey(const Key('guide_language_tile')));
      await tester.pumpAndSettle();

      // Switch to Hindi
      await tester.tap(find.byKey(const Key('language_option_hi')));
      await tester.pumpAndSettle();

      expect(
        find.textContaining(AppStrings.hindi.previewSampleLabel),
        findsOneWidget,
      );

      await tester.pageBack();
      await tester.pumpAndSettle();

      expect(find.text('होम'), findsOneWidget);
      expect(find.text('गणना'), findsOneWidget);
      expect(find.text('किराया'), findsOneWidget);
      expect(find.text('इतिहास'), findsOneWidget);
      expect(find.text('मार्गदर्शिका'), findsOneWidget);
      expect(find.text('जल और सुरक्षा मार्गदर्शिका'), findsOneWidget);

      // Verify persisted selection
      expect(await const LanguageStorage().loadLanguage(), AppLanguage.hindi);
    });

    testWidgets('restores saved Hindi language on app startup', (tester) async {
      SharedPreferences.setMockInitialValues({
        LanguageStorage.storageKey: 'hi',
      });

      await tester.pumpWidget(const RainWaterApp());
      await tester.pumpAndSettle();

      expect(find.text('होम'), findsOneWidget);
      expect(find.text('जल संग्रहण योजनाकार'), findsOneWidget);
    });
  });
}
