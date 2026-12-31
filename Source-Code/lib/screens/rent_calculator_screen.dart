import 'package:material_ui/material_ui.dart';

import '../models/rent_calculation.dart';
import 'agreement_checklist_screen.dart';
import 'agreements_screen.dart';
import 'complaints_screen.dart';
import 'document_vault_screen.dart';
import 'emergency_safety_screen.dart';
import 'expense_analytics_screen.dart';
import 'inspection_reports_screen.dart';
import 'payment_calendar_screen.dart';
import 'pdf_export_screen.dart';
import 'property_comparison_screen.dart';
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

  String _formatAmount(double value) => '₹${value.toStringAsFixed(2)}';

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final result = _result;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Rent Calculator'),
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
                        'Enter rental details',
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
                        decoration: const InputDecoration(
                          labelText: 'Monthly rent',
                          prefixText: '₹ ',
                          border: OutlineInputBorder(),
                        ),
                        validator: (v) =>
                            _validateRequiredAmount(v, 'monthly rent'),
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        key: const Key('rent_months_field'),
                        controller: _monthsController,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Months',
                          border: OutlineInputBorder(),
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
                        decoration: const InputDecoration(
                          labelText: 'Advance',
                          prefixText: '₹ ',
                          border: OutlineInputBorder(),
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
                        decoration: const InputDecoration(
                          labelText: 'Fees',
                          helperText: 'Maintenance, brokerage, or other fees',
                          prefixText: '₹ ',
                          border: OutlineInputBorder(),
                        ),
                        validator: _validateOptionalAmount,
                      ),
                      const SizedBox(height: 20),
                      FilledButton.icon(
                        key: const Key('rent_calculate_button'),
                        onPressed: _calculate,
                        icon: const Icon(Icons.calculate),
                        label: const Text('Calculate Total'),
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
                      Text(
                        'Cost Summary',
                        style: textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: colors.onPrimaryContainer,
                        ),
                      ),
                      const SizedBox(height: 12),
                      _SummaryRow(
                        label: 'Rent (${result.months} mo)',
                        value: _formatAmount(result.rentSubtotal),
                        color: colors.onPrimaryContainer,
                      ),
                      const SizedBox(height: 8),
                      _SummaryRow(
                        label: 'Advance',
                        value: _formatAmount(result.advance),
                        color: colors.onPrimaryContainer,
                      ),
                      const SizedBox(height: 8),
                      _SummaryRow(
                        label: 'Fees',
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
                            'Total',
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
                title: const Text('Agreement expiry & alerts'),
                subtitle: const Text('Track lease end dates and renewal reminders'),
                trailing: const Icon(Icons.chevron_right),
                onTap: _openAgreements,
              ),
            ),
            const SizedBox(height: 12),
            Card(
              key: const Key('vault_entry_card'),
              child: ListTile(
                leading: const Icon(Icons.folder_copy_outlined),
                title: const Text('Document vault'),
                subtitle: const Text('Store agreements, receipts, and photos'),
                trailing: const Icon(Icons.chevron_right),
                onTap: _openVault,
              ),
            ),
            const SizedBox(height: 12),
            Card(
              key: const Key('inspections_entry_card'),
              child: ListTile(
                leading: const Icon(Icons.fact_check_outlined),
                title: const Text('House inspections'),
                subtitle: const Text('Record room photos and damage notes'),
                trailing: const Icon(Icons.chevron_right),
                onTap: _openInspections,
              ),
            ),
            const SizedBox(height: 12),
            Card(
              key: const Key('expenses_entry_card'),
              child: ListTile(
                leading: const Icon(Icons.call_split_outlined),
                title: const Text('Shared expenses & split'),
                subtitle: const Text('Split bills and settle balances'),
                trailing: const Icon(Icons.chevron_right),
                onTap: _openExpenses,
              ),
            ),
            const SizedBox(height: 12),
            Card(
              key: const Key('budget_entry_card'),
              child: ListTile(
                leading: const Icon(Icons.account_balance_wallet_outlined),
                title: const Text('Rental budget planner'),
                subtitle: const Text('Plan monthly & annual estimates'),
                trailing: const Icon(Icons.chevron_right),
                onTap: _openBudgetPlanner,
              ),
            ),
            const SizedBox(height: 12),
            Card(
              key: const Key('complaints_entry_card'),
              child: ListTile(
                leading: const Icon(Icons.support_agent_outlined),
                title: const Text('Complaints & tracking'),
                subtitle: const Text('Submit issues and track resolution status'),
                trailing: const Icon(Icons.chevron_right),
                onTap: _openComplaints,
              ),
            ),
            const SizedBox(height: 12),
            Card(
              key: const Key('repairs_entry_card'),
              child: ListTile(
                leading: const Icon(Icons.build_outlined),
                title: const Text('Repairs & pending tasks'),
                subtitle: const Text('Track repair costs and pending fixes'),
                trailing: const Icon(Icons.chevron_right),
                onTap: _openRepairs,
              ),
            ),
            const SizedBox(height: 12),
            Card(
              key: const Key('checklist_entry_card'),
              child: ListTile(
                leading: const Icon(Icons.checklist_rtl_outlined),
                title: const Text('Agreement checklist & sign'),
                subtitle: const Text('Verify clauses and capture signature'),
                trailing: const Icon(Icons.chevron_right),
                onTap: _openChecklist,
              ),
            ),
            const SizedBox(height: 12),
            Card(
              key: const Key('payments_entry_card'),
              child: ListTile(
                leading: const Icon(Icons.calendar_month_outlined),
                title: const Text('Payment calendar & reminders'),
                subtitle: const Text('Schedule due dates and reminders'),
                trailing: const Icon(Icons.chevron_right),
                onTap: _openPaymentCalendar,
              ),
            ),
            const SizedBox(height: 12),
            Card(
              key: const Key('utilities_entry_card'),
              child: ListTile(
                leading: const Icon(Icons.bolt_outlined),
                title: const Text('Utility bills & history'),
                subtitle: const Text('Track utility bills and payment history'),
                trailing: const Icon(Icons.chevron_right),
                onTap: _openUtilityBills,
              ),
            ),
            const SizedBox(height: 12),
            Card(
              key: const Key('compare_entry_card'),
              child: ListTile(
                leading: const Icon(Icons.compare_arrows_outlined),
                title: const Text('Compare properties'),
                subtitle: const Text('Compare rent, deposits, and facilities'),
                trailing: const Icon(Icons.chevron_right),
                onTap: _openPropertyComparison,
              ),
            ),
            const SizedBox(height: 12),
            Card(
              key: const Key('safety_entry_card'),
              child: ListTile(
                leading: const Icon(Icons.shield_outlined),
                title: const Text('Emergency & rental safety'),
                subtitle: const Text('Quick helplines, contacts, and safety tips'),
                trailing: const Icon(Icons.chevron_right),
                onTap: _openEmergencySafety,
              ),
            ),
            const SizedBox(height: 12),
            Card(
              key: const Key('library_entry_card'),
              child: ListTile(
                leading: const Icon(Icons.menu_book_outlined),
                title: const Text('Rental library (FAQs & guides)'),
                subtitle: const Text('Search FAQs and step-by-step rental guides'),
                trailing: const Icon(Icons.chevron_right),
                onTap: _openRentalLibrary,
              ),
            ),
            const SizedBox(height: 12),
            Card(
              key: const Key('timeline_entry_card'),
              child: ListTile(
                leading: const Icon(Icons.timeline_outlined),
                title: const Text('Rental timeline'),
                subtitle: const Text('View payments and rental activities'),
                trailing: const Icon(Icons.chevron_right),
                onTap: _openRentalTimeline,
              ),
            ),
            const SizedBox(height: 12),
            Card(
              key: const Key('feedback_entry_card'),
              child: ListTile(
                leading: const Icon(Icons.star_rate_outlined),
                title: const Text('Ratings, feedback & suggestions'),
                subtitle: const Text('Rate rental experience and share ideas'),
                trailing: const Icon(Icons.chevron_right),
                onTap: _openTenantFeedback,
              ),
            ),
            const SizedBox(height: 12),
            Card(
              key: const Key('analytics_entry_card'),
              child: ListTile(
                leading: const Icon(Icons.bar_chart_outlined),
                title: const Text('Expense analytics & charts'),
                subtitle: const Text('Monthly spend trends and category breakdown'),
                trailing: const Icon(Icons.chevron_right),
                onTap: _openExpenseAnalytics,
              ),
            ),
            const SizedBox(height: 12),
            Card(
              key: const Key('pdf_export_entry_card'),
              child: ListTile(
                leading: const Icon(Icons.picture_as_pdf_outlined),
                title: const Text('PDF export & reports'),
                subtitle: const Text('Generate PDF summary of rental records'),
                trailing: const Icon(Icons.chevron_right),
                onTap: _openPdfExport,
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
