import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import '../models/rent_calculation.dart';
import '../services/privacy_security_service.dart';
import '../utils/formatters.dart';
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

class RentCalculatorScreen extends StatefulWidget {
  const RentCalculatorScreen({super.key});

  @override
  State<RentCalculatorScreen> createState() => _RentCalculatorScreenState();
}

class _RentCalculatorScreenState extends State<RentCalculatorScreen> {
  final _formKey = GlobalKey<FormState>();
  final _rentController = TextEditingController();
  final _monthsController = TextEditingController(text: '1');
  final _advanceController = TextEditingController();
  final _feesController = TextEditingController();

  RentCalculation? _result;

  @override
  void dispose() {
    _rentController.dispose();
    _monthsController.dispose();
    _advanceController.dispose();
    _feesController.dispose();
    super.dispose();
  }

  String? _validateRequiredAmount(String? value, String label) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return 'Enter $label';
    }
    final parsed = double.tryParse(trimmed);
    if (parsed == null || parsed < 0) {
      return 'Enter a valid non-negative amount';
    }
    return null;
  }

  String? _validateOptionalAmount(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return null;
    }
    final parsed = double.tryParse(trimmed);
    if (parsed == null || parsed < 0) {
      return 'Enter a valid non-negative amount';
    }
    return null;
  }

  String? _validateMonths(String? value) {
    final trimmed = value?.trim() ?? '';
    final parsed = int.tryParse(trimmed);
    if (parsed == null || parsed < 1) {
      return 'Enter at least 1 month';
    }
    return null;
  }

  void _calculate() {
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }
    final result = RentCalculation.tryParse(
      monthlyRentText: _rentController.text,
      monthsText: _monthsController.text,
      advanceText: _advanceController.text,
      feesText: _feesController.text,
    );
    setState(() => _result = result);
  }

  void _reset() {
    _formKey.currentState?.reset();
    _rentController.clear();
    _monthsController.text = '1';
    _advanceController.clear();
    _feesController.clear();
    setState(() => _result = null);
  }

  void _openAgreements() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const AgreementsScreen()),
    );
  }

  void _openVault() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const DocumentVaultScreen()),
    );
  }

  void _openInspections() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const InspectionReportsScreen(),
      ),
    );
  }

  void _openExpenses() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const SharedExpensesScreen(),
      ),
    );
  }

  void _openBudgetPlanner() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const RentalBudgetScreen(),
      ),
    );
  }

  void _openComplaints() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const ComplaintsScreen(),
      ),
    );
  }

  void _openRepairs() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const RepairsScreen(),
      ),
    );
  }

  void _openChecklist() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const AgreementChecklistScreen(),
      ),
    );
  }

  void _openPaymentCalendar() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const PaymentCalendarScreen(),
      ),
    );
  }

  void _openUtilityBills() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const UtilityBillsScreen(),
      ),
    );
  }

  void _openPropertyComparison() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const PropertyComparisonScreen(),
      ),
    );
  }

  void _openEmergencySafety() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const EmergencySafetyScreen(),
      ),
    );
  }

  void _openRentalLibrary() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const RentalLibraryScreen(),
      ),
    );
  }

  void _openRentalTimeline() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const RentalTimelineScreen(),
      ),
    );
  }

  void _openTenantFeedback() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const TenantFeedbackScreen(),
      ),
    );
  }

  void _openExpenseAnalytics() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const ExpenseAnalyticsScreen(),
      ),
    );
  }

  void _openPdfExport() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const PdfExportScreen(),
      ),
    );
  }

  String _formatAmount(double value) {
    final hide =
        PrivacyScope.maybeOf(context)?.settings.hideSensitiveBalances ?? false;
    return formatCurrency(value, mask: hide);
  }

  Future<void> _copySummary(RentCalculation result) async {
    final summary =
        'Rent (${result.months} mo): ${formatCurrency(result.rentSubtotal)}, '
        'Advance: ${formatCurrency(result.advance)}, '
        'Fees: ${formatCurrency(result.fees)}, '
        'Total: ${formatCurrency(result.total)}';
    await Clipboard.setData(ClipboardData(text: summary));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Rent summary copied')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final strings = AppStrings.of(context);
    final result = _result;

    return Scaffold(
      appBar: AppBar(
        title: Text(strings.rentCalculatorTitle),
        actions: [
          IconButton(
            key: const Key('open_agreements_button'),
            onPressed: _openAgreements,
            tooltip: 'Agreements & Alerts',
            icon: const Icon(Icons.event_note_outlined),
          ),
          IconButton(
            key: const Key('rent_reset_button'),
            onPressed: _reset,
            tooltip: 'Reset',
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        strings.enterRentalDetails,
                        style: textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        key: const Key('rent_amount_field'),
                        controller: _rentController,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: InputDecoration(
                          labelText: strings.monthlyRentLabel,
                          prefixText: '₹ ',
                          border: const OutlineInputBorder(),
                        ),
                        validator: (v) =>
                            _validateRequiredAmount(v, 'monthly rent'),
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        key: const Key('rent_months_field'),
                        controller: _monthsController,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                          labelText: strings.monthsLabel,
                          border: const OutlineInputBorder(),
                        ),
                        validator: _validateMonths,
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        key: const Key('rent_advance_field'),
                        controller: _advanceController,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: InputDecoration(
                          labelText: strings.advanceLabel,
                          prefixText: '₹ ',
                          border: const OutlineInputBorder(),
                        ),
                        validator: _validateOptionalAmount,
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        key: const Key('rent_fees_field'),
                        controller: _feesController,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: InputDecoration(
                          labelText: strings.feesLabel,
                          helperText: strings.feesHelper,
                          prefixText: '₹ ',
                          border: const OutlineInputBorder(),
                        ),
                        validator: _validateOptionalAmount,
                      ),
                      const SizedBox(height: 20),
                      FilledButton.icon(
                        key: const Key('rent_calculate_button'),
                        onPressed: _calculate,
                        icon: const Icon(Icons.calculate),
                        label: Text(strings.calculateTotal),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            if (result != null) ...[
              const SizedBox(height: 16),
              Card(
                key: const Key('rent_result_card'),
                color: colors.primaryContainer,
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              strings.costSummary,
                              style: textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                                color: colors.onPrimaryContainer,
                              ),
                            ),
                          ),
                          IconButton(
                            key: const Key('rent_copy_summary_button'),
                            tooltip: 'Copy summary',
                            onPressed: () => _copySummary(result),
                            color: colors.onPrimaryContainer,
                            icon: const Icon(Icons.copy_outlined, size: 18),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      _SummaryRow(
                        label: 'Rent (${result.months} mo)',
                        value: _formatAmount(result.rentSubtotal),
                        color: colors.onPrimaryContainer,
                      ),
                      const SizedBox(height: 8),
                      _SummaryRow(
                        label: strings.advanceLabel,
                        value: _formatAmount(result.advance),
                        color: colors.onPrimaryContainer,
                      ),
                      const SizedBox(height: 8),
                      _SummaryRow(
                        label: strings.feesLabel,
                        value: _formatAmount(result.fees),
                        color: colors.onPrimaryContainer,
                      ),
                      Divider(
                        height: 24,
                        color: colors.onPrimaryContainer.withValues(alpha: 0.25),
                      ),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            strings.totalLabel,
                            style: textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.w800,
                              color: colors.onPrimaryContainer,
                            ),
                          ),
                          Text(
                            _formatAmount(result.total),
                            key: const Key('rent_total_value'),
                            style: textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.w800,
                              color: colors.onPrimaryContainer,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
            const SizedBox(height: 16),
            Card(
              key: const Key('agreements_entry_card'),
              child: ListTile(
                leading: const Icon(Icons.notifications_active_outlined),
                title: Text(strings.agreementsTitle),
                subtitle: Text(strings.agreementsSubtitle),
                trailing: const Icon(Icons.chevron_right),
                onTap: _openAgreements,
              ),
            ),
            const SizedBox(height: 12),
            Card(
              key: const Key('vault_entry_card'),
              child: ListTile(
                leading: const Icon(Icons.folder_copy_outlined),
                title: Text(strings.vaultTitle),
                subtitle: Text(strings.vaultSubtitle),
                trailing: const Icon(Icons.chevron_right),
                onTap: _openVault,
              ),
            ),
            const SizedBox(height: 12),
            Card(
              key: const Key('inspections_entry_card'),
              child: ListTile(
                leading: const Icon(Icons.fact_check_outlined),
                title: Text(strings.inspectionsTitle),
                subtitle: Text(strings.inspectionsSubtitle),
                trailing: const Icon(Icons.chevron_right),
                onTap: _openInspections,
              ),
            ),
            const SizedBox(height: 12),
            Card(
              key: const Key('expenses_entry_card'),
              child: ListTile(
                leading: const Icon(Icons.call_split_outlined),
                title: Text(strings.expensesTitle),
                subtitle: Text(strings.expensesSubtitle),
                trailing: const Icon(Icons.chevron_right),
                onTap: _openExpenses,
              ),
            ),
            const SizedBox(height: 12),
            Card(
              key: const Key('budget_entry_card'),
              child: ListTile(
                leading: const Icon(Icons.account_balance_wallet_outlined),
                title: Text(strings.budgetTitle),
                subtitle: Text(strings.budgetSubtitle),
                trailing: const Icon(Icons.chevron_right),
                onTap: _openBudgetPlanner,
              ),
            ),
            const SizedBox(height: 12),
            Card(
              key: const Key('complaints_entry_card'),
              child: ListTile(
                leading: const Icon(Icons.support_agent_outlined),
                title: Text(strings.complaintsTitle),
                subtitle: Text(strings.complaintsSubtitle),
                trailing: const Icon(Icons.chevron_right),
                onTap: _openComplaints,
              ),
            ),
            const SizedBox(height: 12),
            Card(
              key: const Key('repairs_entry_card'),
              child: ListTile(
                leading: const Icon(Icons.build_outlined),
                title: Text(strings.repairsTitle),
                subtitle: Text(strings.repairsSubtitle),
                trailing: const Icon(Icons.chevron_right),
                onTap: _openRepairs,
              ),
            ),
            const SizedBox(height: 12),
            Card(
              key: const Key('checklist_entry_card'),
              child: ListTile(
                leading: const Icon(Icons.checklist_rtl_outlined),
                title: Text(strings.checklistTitle),
                subtitle: Text(strings.checklistSubtitle),
                trailing: const Icon(Icons.chevron_right),
                onTap: _openChecklist,
              ),
            ),
            const SizedBox(height: 12),
            Card(
              key: const Key('payments_entry_card'),
              child: ListTile(
                leading: const Icon(Icons.calendar_month_outlined),
                title: Text(strings.paymentsTitle),
                subtitle: Text(strings.paymentsSubtitle),
                trailing: const Icon(Icons.chevron_right),
                onTap: _openPaymentCalendar,
              ),
            ),
            const SizedBox(height: 12),
            Card(
              key: const Key('utilities_entry_card'),
              child: ListTile(
                leading: const Icon(Icons.bolt_outlined),
                title: Text(strings.utilitiesTitle),
                subtitle: Text(strings.utilitiesSubtitle),
                trailing: const Icon(Icons.chevron_right),
                onTap: _openUtilityBills,
              ),
            ),
            const SizedBox(height: 12),
            Card(
              key: const Key('compare_entry_card'),
              child: ListTile(
                leading: const Icon(Icons.compare_arrows_outlined),
                title: Text(strings.compareTitle),
                subtitle: Text(strings.compareSubtitle),
                trailing: const Icon(Icons.chevron_right),
                onTap: _openPropertyComparison,
              ),
            ),
            const SizedBox(height: 12),
            Card(
              key: const Key('safety_entry_card'),
              child: ListTile(
                leading: const Icon(Icons.shield_outlined),
                title: Text(strings.safetyTitle),
                subtitle: Text(strings.safetySubtitle),
                trailing: const Icon(Icons.chevron_right),
                onTap: _openEmergencySafety,
              ),
            ),
            const SizedBox(height: 12),
            Card(
              key: const Key('library_entry_card'),
              child: ListTile(
                leading: const Icon(Icons.menu_book_outlined),
                title: Text(strings.libraryTitle),
                subtitle: Text(strings.librarySubtitle),
                trailing: const Icon(Icons.chevron_right),
                onTap: _openRentalLibrary,
              ),
            ),
            const SizedBox(height: 12),
            Card(
              key: const Key('timeline_entry_card'),
              child: ListTile(
                leading: const Icon(Icons.timeline_outlined),
                title: Text(strings.timelineTitle),
                subtitle: Text(strings.timelineSubtitle),
                trailing: const Icon(Icons.chevron_right),
                onTap: _openRentalTimeline,
              ),
            ),
            const SizedBox(height: 12),
            Card(
              key: const Key('feedback_entry_card'),
              child: ListTile(
                leading: const Icon(Icons.star_rate_outlined),
                title: Text(strings.feedbackTitle),
                subtitle: Text(strings.feedbackSubtitle),
                trailing: const Icon(Icons.chevron_right),
                onTap: _openTenantFeedback,
              ),
            ),
            const SizedBox(height: 12),
            Card(
              key: const Key('analytics_entry_card'),
              child: ListTile(
                leading: const Icon(Icons.bar_chart_outlined),
                title: Text(strings.analyticsTitle),
                subtitle: Text(strings.analyticsSubtitle),
                trailing: const Icon(Icons.chevron_right),
                onTap: _openExpenseAnalytics,
              ),
            ),
            const SizedBox(height: 12),
            Card(
              key: const Key('pdf_export_entry_card'),
              child: ListTile(
                leading: const Icon(Icons.picture_as_pdf_outlined),
                title: Text(strings.pdfExportTitle),
                subtitle: Text(strings.pdfExportSubtitle),
                trailing: const Icon(Icons.chevron_right),
                onTap: _openPdfExport,
              ),
            ),
            const SizedBox(height: 12),
            Card(
              key: const Key('reading_history_entry_card'),
              child: ListTile(
                leading: const Icon(Icons.auto_stories_outlined),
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
              key: const Key('recommendations_entry_card'),
              child: ListTile(
                leading: const Icon(Icons.auto_awesome_outlined),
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
              key: const Key('language_entry_card'),
              child: ListTile(
                leading: const Icon(Icons.translate),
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
              key: const Key('privacy_entry_card'),
              child: ListTile(
                leading: const Icon(Icons.lock_outline),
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
              key: const Key('backup_entry_card'),
              child: ListTile(
                leading: const Icon(Icons.backup_outlined),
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
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: TextStyle(color: color)),
        Text(
          value,
          style: TextStyle(color: color, fontWeight: FontWeight.w600),
        ),
      ],
    );
  }
}
