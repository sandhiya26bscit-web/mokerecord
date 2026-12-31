import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import 'agreement_checklist_screen.dart';
import 'agreements_screen.dart';
import 'backup_restore_screen.dart';
import 'complaints_screen.dart';
import 'document_vault_screen.dart';
import 'emergency_safety_screen.dart';
import 'expense_analytics_screen.dart';
import 'inspection_reports_screen.dart';
import 'language_settings_screen.dart';
import 'learning_recommendations_screen.dart';
import 'payment_calendar_screen.dart';
import 'pdf_export_screen.dart';
import 'privacy_settings_screen.dart';
import 'property_comparison_screen.dart';
import 'reading_history_screen.dart';
import 'rental_budget_screen.dart';
import 'rental_library_screen.dart';
import 'rental_timeline_screen.dart';
import 'repairs_screen.dart';
import 'shared_expenses_screen.dart';
import 'tenant_feedback_screen.dart';
import 'utility_bills_screen.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key, required this.onCalculate});

  final VoidCallback onCalculate;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final strings = AppStrings.of(context);
    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      strings.appTitle,
                      style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      strings.dashboardSubtitle,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                    ),
                  ],
                ),
              ),
              IconButton(
                key: const Key('dashboard_privacy_button'),
                tooltip: strings.privacySecurityTitle,
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const PrivacySettingsScreen(),
                  ),
                ),
                icon: const Icon(Icons.lock_outline),
              ),
              IconButton(
                key: const Key('dashboard_language_button'),
                tooltip: strings.languageTitle,
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const LanguageSettingsScreen(),
                  ),
                ),
                icon: const Icon(Icons.translate),
              ),
            ],
          ),
          const SizedBox(height: 24),
          Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              gradient: LinearGradient(colors: [colors.primary, colors.tertiary]),
              borderRadius: BorderRadius.circular(24),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  strings.readyToPlan,
                  style: const TextStyle(
                    color: Colors.white70,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  strings.heroTitle,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 18),
                FilledButton.icon(
                  onPressed: onCalculate,
                  style: FilledButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: colors.primary,
                  ),
                  icon: const Icon(Icons.calculate),
                  label: Text(strings.startCalculation),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: ListTile(
              key: const Key('dashboard_agreements_tile'),
              leading: Icon(Icons.event_note_outlined, color: colors.primary),
              title: Text(strings.agreementsTitle),
              subtitle: Text(strings.agreementsSubtitle),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const AgreementsScreen(),
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: ListTile(
              key: const Key('dashboard_vault_tile'),
              leading: Icon(Icons.folder_copy_outlined, color: colors.primary),
              title: Text(strings.vaultTitle),
              subtitle: Text(strings.vaultSubtitle),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const DocumentVaultScreen(),
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: ListTile(
              key: const Key('dashboard_inspections_tile'),
              leading: Icon(Icons.fact_check_outlined, color: colors.primary),
              title: Text(strings.inspectionsTitle),
              subtitle: Text(strings.inspectionsSubtitle),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const InspectionReportsScreen(),
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: ListTile(
              key: const Key('dashboard_expenses_tile'),
              leading: Icon(Icons.receipt_long_outlined, color: colors.primary),
              title: Text(strings.expensesTitle),
              subtitle: Text(strings.expensesSubtitle),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const SharedExpensesScreen(),
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: ListTile(
              key: const Key('dashboard_budget_tile'),
              leading: Icon(
                Icons.account_balance_wallet_outlined,
                color: colors.primary,
              ),
              title: Text(strings.budgetTitle),
              subtitle: Text(strings.budgetSubtitle),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const RentalBudgetScreen(),
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: ListTile(
              key: const Key('dashboard_complaints_tile'),
              leading: Icon(Icons.support_agent_outlined, color: colors.primary),
              title: Text(strings.complaintsTitle),
              subtitle: Text(strings.complaintsSubtitle),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const ComplaintsScreen(),
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: ListTile(
              key: const Key('dashboard_repairs_tile'),
              leading: Icon(Icons.build_outlined, color: colors.primary),
              title: Text(strings.repairsTitle),
              subtitle: Text(strings.repairsSubtitle),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const RepairsScreen(),
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: ListTile(
              key: const Key('dashboard_checklist_tile'),
              leading: Icon(Icons.checklist_rtl_outlined, color: colors.primary),
              title: Text(strings.checklistTitle),
              subtitle: Text(strings.checklistSubtitle),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const AgreementChecklistScreen(),
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: ListTile(
              key: const Key('dashboard_payments_tile'),
              leading: Icon(Icons.calendar_month_outlined, color: colors.primary),
              title: Text(strings.paymentsTitle),
              subtitle: Text(strings.paymentsSubtitle),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const PaymentCalendarScreen(),
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: ListTile(
              key: const Key('dashboard_utilities_tile'),
              leading: Icon(Icons.bolt_outlined, color: colors.primary),
              title: Text(strings.utilitiesTitle),
              subtitle: Text(strings.utilitiesSubtitle),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const UtilityBillsScreen(),
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: ListTile(
              key: const Key('dashboard_compare_tile'),
              leading: Icon(Icons.compare_arrows_outlined, color: colors.primary),
              title: Text(strings.compareTitle),
              subtitle: Text(strings.compareSubtitle),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const PropertyComparisonScreen(),
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: ListTile(
              key: const Key('dashboard_safety_tile'),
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
              key: const Key('dashboard_library_tile'),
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
              key: const Key('dashboard_timeline_tile'),
              leading: Icon(Icons.timeline_outlined, color: colors.primary),
              title: Text(strings.timelineTitle),
              subtitle: Text(strings.timelineSubtitle),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const RentalTimelineScreen(),
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: ListTile(
              key: const Key('dashboard_feedback_tile'),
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
              key: const Key('dashboard_analytics_tile'),
              leading: Icon(Icons.bar_chart_outlined, color: colors.primary),
              title: Text(strings.analyticsTitle),
              subtitle: Text(strings.analyticsSubtitle),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const ExpenseAnalyticsScreen(),
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: ListTile(
              key: const Key('dashboard_pdf_export_tile'),
              leading: Icon(Icons.picture_as_pdf_outlined, color: colors.primary),
              title: Text(strings.pdfExportTitle),
              subtitle: Text(strings.pdfExportSubtitle),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const PdfExportScreen(),
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: ListTile(
              key: const Key('dashboard_language_tile'),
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
              key: const Key('dashboard_reading_history_tile'),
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
              key: const Key('dashboard_recommendations_tile'),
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
              key: const Key('dashboard_privacy_tile'),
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
          const SizedBox(height: 12),
          Card(
            child: ListTile(
              key: const Key('dashboard_backup_tile'),
              leading: Icon(Icons.backup_outlined, color: colors.primary),
              title: Text(strings.backupRestoreTitle),
              subtitle: Text(strings.backupRestoreSubtitle),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const BackupRestoreScreen(),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
