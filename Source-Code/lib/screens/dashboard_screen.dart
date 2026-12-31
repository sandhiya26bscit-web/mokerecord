import 'package:material_ui/material_ui.dart';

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

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key, required this.onCalculate});

  final VoidCallback onCalculate;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
        children: [
          Text('RainWater', style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w800)),
          const SizedBox(height: 4),
          Text('Collection planner', style: Theme.of(context).textTheme.titleMedium?.copyWith(color: colors.onSurfaceVariant)),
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
                const Text('READY TO PLAN?', style: TextStyle(color: Colors.white70, fontWeight: FontWeight.w700)),
                const SizedBox(height: 8),
                const Text('Estimate your rainwater potential', style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w800)),
                const SizedBox(height: 18),
                FilledButton.icon(
                  onPressed: onCalculate,
                  style: FilledButton.styleFrom(backgroundColor: Colors.white, foregroundColor: colors.primary),
                  icon: const Icon(Icons.calculate),
                  label: const Text('Start calculation'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Card(
            child: ListTile(
              key: const Key('dashboard_agreements_tile'),
              leading: Icon(Icons.event_note_outlined, color: colors.primary),
              title: const Text('Agreement expiry & alerts'),
              subtitle: const Text('Track lease end dates and renewal alerts'),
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
              title: const Text('Document vault'),
              subtitle: const Text('Store documents, track expiry & renewal alerts'),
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
              title: const Text('House inspections'),
              subtitle: const Text('Log move-in/out photos and damage notes'),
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
              title: const Text('Shared expenses & split'),
              subtitle: const Text('Track roommate bills and settle balances'),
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
              title: const Text('Rental budget planner'),
              subtitle: const Text('Estimate monthly and annual housing costs'),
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
              title: const Text('Complaints & tracking'),
              subtitle: const Text('Submit maintenance issues and track status'),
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
              title: const Text('Repairs & pending tasks'),
              subtitle: const Text('Log repair costs and upcoming fixes'),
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
              title: const Text('Agreement checklist & sign'),
              subtitle: const Text('Verify lease clauses and sign digitally'),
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
              title: const Text('Payment calendar & reminders'),
              subtitle: const Text('Track rent due dates and alerts'),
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
              title: const Text('Utility bills & history'),
              subtitle: const Text('Track electricity, water, gas, and payments'),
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
              title: const Text('Compare properties'),
              subtitle: const Text('Compare rent, deposits, and facilities'),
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
              title: const Text('Emergency & rental safety'),
              subtitle: const Text('Quick helplines, contacts, and safety checks'),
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
              title: const Text('Rental library (FAQs & guides)'),
              subtitle: const Text('Search FAQs, move-in guides, and tenant tips'),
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
              title: const Text('Rental timeline'),
              subtitle: const Text('Chronological feed of payments and activities'),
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
              title: const Text('Ratings, feedback & suggestions'),
              subtitle: const Text('Rate stays and submit improvement suggestions'),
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
              title: const Text('Expense analytics & charts'),
              subtitle: const Text('Monthly spend trends and category breakdown'),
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
              title: const Text('PDF export & reports'),
              subtitle: const Text('Export rental records and reports as PDF'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const PdfExportScreen(),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
