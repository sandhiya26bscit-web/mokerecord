import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import 'emergency_safety_screen.dart';
import 'language_settings_screen.dart';
import 'learning_recommendations_screen.dart';
import 'privacy_settings_screen.dart';
import 'reading_history_screen.dart';
import 'rental_library_screen.dart';
import 'tenant_feedback_screen.dart';

class GuideScreen extends StatelessWidget {
  const GuideScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final strings = AppStrings.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(strings.guideTitle),
        actions: [
          IconButton(
            key: const Key('guide_open_language_button'),
            tooltip: strings.languageTitle,
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const LanguageSettingsScreen(),
              ),
            ),
            icon: const Icon(Icons.translate),
          ),
          IconButton(
            key: const Key('guide_open_privacy_button'),
            tooltip: strings.privacySecurityTitle,
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const PrivacySettingsScreen(),
              ),
            ),
            icon: const Icon(Icons.lock_outline),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Card(
            child: ListTile(
              leading: const Icon(Icons.water_drop_outlined),
              title: Text(strings.harvestingTipsTitle),
              subtitle: Text(strings.harvestingTipsSubtitle),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: ListTile(
              key: const Key('guide_safety_tile'),
              leading: Icon(Icons.shield_outlined, color: colors.primary),
              title: Text(strings.safetyTitle),
              subtitle: Text(strings.safetySubtitle),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const EmergencySafetyScreen(),
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: ListTile(
              key: const Key('guide_library_tile'),
              leading: Icon(Icons.menu_book_outlined, color: colors.primary),
              title: Text(strings.libraryTitle),
              subtitle: Text(strings.librarySubtitle),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const RentalLibraryScreen(),
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: ListTile(
              key: const Key('guide_feedback_tile'),
              leading: Icon(Icons.star_rate_outlined, color: colors.primary),
              title: Text(strings.feedbackTitle),
              subtitle: Text(strings.feedbackSubtitle),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const TenantFeedbackScreen(),
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: ListTile(
              key: const Key('guide_language_tile'),
              leading: Icon(Icons.translate, color: colors.primary),
              title: Text(strings.languageTitle),
              subtitle: Text(strings.languageSubtitle),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const LanguageSettingsScreen(),
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: ListTile(
              key: const Key('guide_reading_history_tile'),
              leading: Icon(Icons.auto_stories_outlined, color: colors.primary),
              title: Text(strings.readingHistoryTitle),
              subtitle: Text(strings.readingHistorySubtitle),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const ReadingHistoryScreen(),
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: ListTile(
              key: const Key('guide_recommendations_tile'),
              leading: Icon(Icons.auto_awesome_outlined, color: colors.primary),
              title: Text(strings.recommendationsTitle),
              subtitle: Text(strings.recommendationsSubtitle),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const LearningRecommendationsScreen(),
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: ListTile(
              key: const Key('guide_privacy_tile'),
              leading: Icon(Icons.lock_outline, color: colors.primary),
              title: Text(strings.privacySecurityTitle),
              subtitle: Text(strings.privacySecuritySubtitle),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const PrivacySettingsScreen(),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
