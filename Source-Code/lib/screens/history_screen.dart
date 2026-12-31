import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import 'backup_restore_screen.dart';
import 'expense_analytics_screen.dart';
import 'pdf_export_screen.dart';
import 'reading_history_screen.dart';
import 'rental_timeline_screen.dart';

class HistoryScreen extends StatelessWidget {
  const HistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final strings = AppStrings.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(strings.historyTitle),
        actions: [
          IconButton(
            key: const Key('history_open_backup_button'),
            tooltip: strings.backupRestoreTitle,
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const BackupRestoreScreen(),
              ),
            ),
            icon: const Icon(Icons.backup_outlined),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Card(
            child: ListTile(
              key: const Key('history_timeline_tile'),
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
              key: const Key('history_analytics_tile'),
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
              key: const Key('history_pdf_export_tile'),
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
              key: const Key('history_reading_history_tile'),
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
              key: const Key('history_backup_tile'),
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
