import 'dart:io';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../models/rental_agreement.dart';
import '../models/rental_pdf_report.dart';
import '../services/pdf_export_service.dart';

class PdfExportScreen extends StatefulWidget {
  const PdfExportScreen({
    super.key,
    this.service = const PdfExportService(),
    this.outputDirectory,
    this.clock,
  });

  final PdfExportService service;
  final Directory? outputDirectory;
  final DateTime Function()? clock;

  @override
  State<PdfExportScreen> createState() => _PdfExportScreenState();
}

class _PdfExportScreenState extends State<PdfExportScreen> {
  final Set<PdfReportSection> _selectedSections =
      Set<PdfReportSection>.from(PdfReportSection.values);

  List<PdfExportHistoryItem> _history = [];
  PdfExportResult? _latestResult;
  bool _loading = true;
  bool _exporting = false;
  String? _error;

  DateTime get _now => (widget.clock ?? DateTime.now)();

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final history = await widget.service.loadHistory();
    if (!mounted) return;
    setState(() {
      _history = history;
      _loading = false;
    });
  }

  Future<void> _exportPdf() async {
    if (_selectedSections.isEmpty) {
      setState(() => _error = 'Select at least one section to export.');
      return;
    }

    setState(() {
      _exporting = true;
      _error = null;
    });

    final result = await widget.service.exportReport(
      sections: _selectedSections,
      outputDirectory: widget.outputDirectory,
      clock: _now,
    );
    final updatedHistory = await widget.service.loadHistory();
    if (!mounted) return;
    setState(() {
      _latestResult = result;
      _history = updatedHistory;
      _exporting = false;
    });
  }

  Future<void> _deleteHistoryItem(PdfExportHistoryItem item) async {
    final next = _history.where((h) => h.id != item.id).toList();
    setState(() => _history = next);
    await widget.service.saveHistory(next);
  }

  void _showPreview(PdfExportResult result) {
    showDialog<void>(
      context: context,
      builder: (_) => AlertDialog(
        key: const Key('pdf_preview_dialog'),
        title: Text('Preview · ${result.fileName}'),
        content: SizedBox(
          width: double.maxFinite,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'File size: ${(result.sizeBytes / 1024).toStringAsFixed(1)} KB · ${result.totalRecords} records',
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                ),
                const SizedBox(height: 10),
                for (final line in result.previewLines)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Text(
                      line,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            fontWeight: line.startsWith('==')
                                ? FontWeight.w700
                                : FontWeight.w400,
                          ),
                    ),
                  ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  void _copyPath(String path) {
    Clipboard.setData(ClipboardData(text: path)).catchError((_) {});
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Copied path: $path')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final latest = _latestResult;

    return Scaffold(
      appBar: AppBar(
        title: const Text('PDF Export & Reports'),
      ),
      body: SafeArea(
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : ListView(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
                children: [
                  Card(
                    key: const Key('pdf_sections_card'),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Include in PDF Report',
                                style: textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  TextButton(
                                    key: const Key('pdf_select_all_button'),
                                    onPressed: () => setState(() {
                                      _selectedSections.addAll(
                                        PdfReportSection.values,
                                      );
                                      _error = null;
                                    }),
                                    child: const Text('All'),
                                  ),
                                  TextButton(
                                    key: const Key('pdf_clear_all_button'),
                                    onPressed: () => setState(() {
                                      _selectedSections.clear();
                                    }),
                                    child: const Text('Clear'),
                                  ),
                                ],
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              for (final section in PdfReportSection.values)
                                FilterChip(
                                  key: Key('pdf_section_${section.name}'),
                                  label: Text(section.label),
                                  selected: _selectedSections.contains(section),
                                  onSelected: (selected) => setState(() {
                                    if (selected) {
                                      _selectedSections.add(section);
                                    } else {
                                      _selectedSections.remove(section);
                                    }
                                    _error = null;
                                  }),
                                ),
                            ],
                          ),
                          if (_error != null) ...[
                            const SizedBox(height: 10),
                            Text(
                              _error!,
                              key: const Key('pdf_export_error'),
                              style: TextStyle(
                                color: colors.error,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                          const SizedBox(height: 16),
                          FilledButton.icon(
                            key: const Key('export_pdf_button'),
                            onPressed: _exporting ? null : _exportPdf,
                            icon: const Icon(Icons.picture_as_pdf_outlined),
                            label: Text(
                              _exporting
                                  ? 'Generating PDF...'
                                  : 'Export PDF Report (${_selectedSections.length})',
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (latest != null) ...[
                    const SizedBox(height: 16),
                    Card(
                      key: const Key('pdf_export_result_card'),
                      color: colors.primaryContainer,
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(
                                  Icons.check_circle_outline,
                                  color: colors.onPrimaryContainer,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    'PDF Export Ready',
                                    style: textTheme.titleMedium?.copyWith(
                                      fontWeight: FontWeight.w700,
                                      color: colors.onPrimaryContainer,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Text(
                              latest.fileName,
                              style: textTheme.bodyMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                                color: colors.onPrimaryContainer,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${(latest.sizeBytes / 1024).toStringAsFixed(1)} KB · ${latest.totalRecords} records · ${latest.sectionCounts.length} sections',
                              style: textTheme.bodySmall?.copyWith(
                                color: colors.onPrimaryContainer,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Saved to: ${latest.savedPath}',
                              style: textTheme.labelSmall?.copyWith(
                                color: colors.onPrimaryContainer,
                              ),
                            ),
                            const SizedBox(height: 12),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                TextButton.icon(
                                  key: const Key('pdf_copy_path_button'),
                                  onPressed: () => _copyPath(latest.savedPath),
                                  icon: const Icon(Icons.copy, size: 18),
                                  label: const Text('Copy Path'),
                                ),
                                const SizedBox(width: 8),
                                FilledButton.tonalIcon(
                                  key: const Key('pdf_preview_button'),
                                  onPressed: () => _showPreview(latest),
                                  icon: const Icon(Icons.visibility_outlined,
                                      size: 18),
                                  label: const Text('Preview'),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 20),
                  Text(
                    'Export History (${_history.length})',
                    style: textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  if (_history.isEmpty)
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Text(
                          'No PDF reports exported yet. Choose sections above and tap "Export PDF Report".',
                          style: textTheme.bodyMedium?.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                      ),
                    )
                  else
                    for (final item in _history) ...[
                      Card(
                        key: Key('pdf_history_card_${item.id}'),
                        child: ListTile(
                          leading: Icon(
                            Icons.picture_as_pdf_outlined,
                            color: colors.primary,
                          ),
                          title: Text(
                            item.fileName,
                            style: textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          subtitle: Text(
                            '${formatIsoDate(item.exportedAt)} · ${(item.sizeBytes / 1024).toStringAsFixed(1)} KB · ${item.recordCount} records (${item.sections.length} sections)',
                          ),
                          trailing: IconButton(
                            key: Key('delete_pdf_history_${item.id}'),
                            onPressed: () => _deleteHistoryItem(item),
                            tooltip: 'Remove',
                            icon: const Icon(Icons.delete_outline),
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                    ],
                ],
              ),
      ),
    );
  }
}
