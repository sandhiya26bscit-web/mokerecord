import 'dart:io';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import '../models/data_backup.dart';
import '../services/data_backup_service.dart';
import '../services/privacy_security_service.dart';

class BackupRestoreScreen extends StatefulWidget {
  const BackupRestoreScreen({
    super.key,
    this.service = const DataBackupService(),
    this.outputDirectory,
    this.clock,
  });

  final DataBackupService service;
  final Directory? outputDirectory;
  final DateTime Function()? clock;

  @override
  State<BackupRestoreScreen> createState() => _BackupRestoreScreenState();
}

class _BackupRestoreScreenState extends State<BackupRestoreScreen> {
  final _restoreJsonController = TextEditingController();

  BackupSummary? _currentSummary;
  List<BackupHistoryRecord> _history = [];
  String? _latestBackupJson;
  String? _latestExportPath;
  RestoreReport? _lastRestoreReport;
  String? _errorText;
  bool _includePreferences = true;
  RestoreMode _restoreMode = RestoreMode.replace;
  bool _loading = true;
  bool _working = false;

  DateTime get _now => (widget.clock ?? DateTime.now)();

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _restoreJsonController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final summary = await widget.service.inspectCurrentData(
      includePreferences: _includePreferences,
    );
    final history = await widget.service.loadHistory();
    if (!mounted) return;
    setState(() {
      _currentSummary = summary;
      _history = history;
      _loading = false;
    });
  }

  Future<void> _createSnapshot({bool writeToFile = false}) async {
    setState(() {
      _working = true;
      _errorText = null;
    });

    final result = await widget.service.createBackup(
      includePreferences: _includePreferences,
      writeToFile: writeToFile,
      outputDirectory: widget.outputDirectory,
      now: _now,
    );
    final jsonText = result.backup.encodeJson(pretty: true);
    final updatedHistory = await widget.service.loadHistory();
    if (!mounted) return;
    setState(() {
      _latestBackupJson = jsonText;
      if (result.exportedFilePath != null) {
        _latestExportPath = result.exportedFilePath;
      }
      _currentSummary = result.summary;
      _history = updatedHistory;
      _working = false;
    });
  }

  Future<void> _copyBackupJson() async {
    final jsonText = _latestBackupJson;
    if (jsonText == null || jsonText.isEmpty) return;
    await Clipboard.setData(ClipboardData(text: jsonText));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Backup JSON copied to clipboard')),
    );
  }

  void _useLatestInRestoreField() {
    final jsonText = _latestBackupJson;
    if (jsonText == null || jsonText.isEmpty) return;
    setState(() {
      _restoreJsonController.text = jsonText;
      _errorText = null;
    });
  }

  Future<void> _restoreFromInput() async {
    setState(() {
      _working = true;
      _errorText = null;
      _lastRestoreReport = null;
    });

    try {
      final report = await widget.service.restoreFromJson(
        _restoreJsonController.text,
        mode: _restoreMode,
        restorePreferences: _includePreferences,
        now: _now,
      );
      await _refreshAppScopes();
      final summary = await widget.service.inspectCurrentData(
        includePreferences: _includePreferences,
      );
      final updatedHistory = await widget.service.loadHistory();
      if (!mounted) return;
      setState(() {
        _lastRestoreReport = report;
        _currentSummary = summary;
        _history = updatedHistory;
        _working = false;
      });
    } on FormatException catch (err) {
      if (!mounted) return;
      setState(() {
        _errorText = err.message;
        _working = false;
      });
    }
  }

  Future<void> _restoreFromExportedFile() async {
    final path = _latestExportPath;
    if (path == null) return;
    setState(() {
      _working = true;
      _errorText = null;
      _lastRestoreReport = null;
    });

    try {
      final backup = await widget.service.importBackupFromFile(path);
      final report = await widget.service.restoreBackup(
        backup,
        mode: _restoreMode,
        restorePreferences: _includePreferences,
        now: _now,
      );
      await _refreshAppScopes();
      final summary = await widget.service.inspectCurrentData(
        includePreferences: _includePreferences,
      );
      final updatedHistory = await widget.service.loadHistory();
      if (!mounted) return;
      setState(() {
        _lastRestoreReport = report;
        _currentSummary = summary;
        _history = updatedHistory;
        _working = false;
      });
    } on FormatException catch (err) {
      if (!mounted) return;
      setState(() {
        _errorText = err.message;
        _working = false;
      });
    }
  }

  Future<void> _refreshAppScopes() async {
    if (!mounted) return;
    final langController = AppLanguageScope.maybeOf(context);
    final privacyController = PrivacyScope.maybeOf(context);
    await langController?.loadSaved();
    await privacyController?.loadSaved();
  }

  Future<void> _deleteHistoryItem(BackupHistoryRecord item) async {
    await widget.service.deleteHistoryRecord(item.id);
    await _load();
  }

  String _formatDateTime(DateTime date) {
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    final hh = date.hour.toString().padLeft(2, '0');
    final mm = date.minute.toString().padLeft(2, '0');
    return '$y-$m-$d $hh:$mm';
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final strings = AppStrings.of(context);
    final summary = _currentSummary;

    return Scaffold(
      appBar: AppBar(
        title: Text(strings.backupRestoreTitle),
      ),
      body: SafeArea(
        child: _loading || summary == null
            ? const Center(child: CircularProgressIndicator())
            : ListView(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
                children: [
                  Card(
                    key: const Key('backup_summary_card'),
                    color: colors.primaryContainer,
                    child: Padding(
                      padding: const EdgeInsets.all(18),
                      child: Row(
                        children: [
                          Expanded(
                            child: _BackupStatColumn(
                              label: 'Active Modules',
                              value: '${summary.activeModules}',
                              color: colors.onPrimaryContainer,
                              textTheme: textTheme,
                            ),
                          ),
                          Expanded(
                            child: _BackupStatColumn(
                              label: 'Stored Records',
                              value: '${summary.totalItems}',
                              color: colors.onPrimaryContainer,
                              textTheme: textTheme,
                            ),
                          ),
                          Expanded(
                            child: _BackupStatColumn(
                              label: 'Backup Logs',
                              value: '${_history.length}',
                              color: colors.onPrimaryContainer,
                              textTheme: textTheme,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Card(
                    child: SwitchListTile(
                      key: const Key('backup_include_prefs_switch'),
                      secondary: const Icon(Icons.tune),
                      title: const Text('Include language & privacy settings'),
                      subtitle: const Text(
                        'Back up and restore all 24 storage modules including app lock preferences',
                      ),
                      value: _includePreferences,
                      onChanged: (value) async {
                        setState(() => _includePreferences = value);
                        await _load();
                      },
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Create Complete Backup',
                    style: textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      FilledButton.icon(
                        key: const Key('create_backup_button'),
                        onPressed:
                            _working ? null : () => _createSnapshot(writeToFile: false),
                        icon: const Icon(Icons.backup_outlined),
                        label: const Text('Create Backup Snapshot'),
                      ),
                      OutlinedButton.icon(
                        key: const Key('export_backup_file_button'),
                        onPressed:
                            _working ? null : () => _createSnapshot(writeToFile: true),
                        icon: const Icon(Icons.save_alt),
                        label: const Text('Export JSON File'),
                      ),
                    ],
                  ),
                  if (_latestBackupJson != null) ...[
                    const SizedBox(height: 14),
                    Card(
                      key: const Key('backup_json_preview'),
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(
                                  Icons.check_circle_outline,
                                  color: colors.primary,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    'Backup Snapshot Ready',
                                    style: textTheme.titleSmall?.copyWith(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                                TextButton.icon(
                                  key: const Key('copy_backup_button'),
                                  onPressed: _copyBackupJson,
                                  icon: const Icon(Icons.copy, size: 16),
                                  label: const Text('Copy'),
                                ),
                              ],
                            ),
                            if (_latestExportPath != null) ...[
                              const SizedBox(height: 4),
                              Text(
                                'Saved file: $_latestExportPath',
                                key: const Key('backup_exported_path_text'),
                                style: textTheme.bodySmall?.copyWith(
                                  color: colors.primary,
                                ),
                              ),
                            ],
                            const SizedBox(height: 8),
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: colors.surfaceContainerHighest,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                _latestBackupJson!.length > 360
                                    ? '${_latestBackupJson!.substring(0, 360)}...'
                                    : _latestBackupJson!,
                                style: textTheme.bodySmall?.copyWith(
                                  fontFamily: 'monospace',
                                ),
                              ),
                            ),
                            const SizedBox(height: 8),
                            Align(
                              alignment: Alignment.centerRight,
                              child: TextButton.icon(
                                key: const Key('load_snapshot_into_restore_button'),
                                onPressed: _useLatestInRestoreField,
                                icon: const Icon(Icons.input, size: 18),
                                label: const Text('Use in Restore Field'),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 20),
                  Text(
                    'Restore Data',
                    style: textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    children: [
                      ChoiceChip(
                        key: const Key('restore_mode_replace'),
                        label: Text(RestoreMode.replace.label),
                        selected: _restoreMode == RestoreMode.replace,
                        onSelected: (_) =>
                            setState(() => _restoreMode = RestoreMode.replace),
                      ),
                      ChoiceChip(
                        key: const Key('restore_mode_merge'),
                        label: Text(RestoreMode.merge.label),
                        selected: _restoreMode == RestoreMode.merge,
                        onSelected: (_) =>
                            setState(() => _restoreMode = RestoreMode.merge),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    key: const Key('restore_json_field'),
                    controller: _restoreJsonController,
                    maxLines: 5,
                    decoration: const InputDecoration(
                      labelText: 'Paste Backup JSON',
                      hintText: '{"schemaVersion": 1, "entries": {...}}',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      FilledButton.icon(
                        key: const Key('restore_backup_button'),
                        onPressed: _working ? null : _restoreFromInput,
                        icon: const Icon(Icons.restore_page_outlined),
                        label: const Text('Restore Backup'),
                      ),
                      if (_latestExportPath != null)
                        OutlinedButton.icon(
                          key: const Key('import_backup_file_button'),
                          onPressed:
                              _working ? null : _restoreFromExportedFile,
                          icon: const Icon(Icons.file_open_outlined),
                          label: const Text('Restore From Exported File'),
                        ),
                    ],
                  ),
                  if (_errorText != null) ...[
                    const SizedBox(height: 12),
                    Card(
                      key: const Key('backup_error_banner'),
                      color: colors.errorContainer,
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Text(
                          _errorText!,
                          style: TextStyle(
                            color: colors.onErrorContainer,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ],
                  if (_lastRestoreReport != null) ...[
                    const SizedBox(height: 12),
                    Card(
                      key: const Key('restore_result_banner'),
                      color: colors.secondaryContainer,
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Text(
                          'Restored ${_lastRestoreReport!.restoredModules} module(s) and ${_lastRestoreReport!.restoredItems} item(s) (${_lastRestoreReport!.mode.label}).',
                          style: TextStyle(
                            color: colors.onSecondaryContainer,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 20),
                  Text(
                    'Backup & Restore History',
                    style: textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  if (_history.isEmpty)
                    const Card(
                      child: Padding(
                        padding: EdgeInsets.all(18),
                        child: Text('No backup or restore activity recorded yet.'),
                      ),
                    )
                  else
                    for (final record in _history) ...[
                      Card(
                        key: Key('backup_history_item_${record.id}'),
                        child: ListTile(
                          leading: Icon(
                            record.action == 'restore'
                                ? Icons.restore
                                : Icons.backup,
                            color: colors.primary,
                          ),
                          title: Text(
                            record.action == 'restore'
                                ? 'Data Restored (${record.detail ?? "Replace"})'
                                : 'Backup Snapshot Created',
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                          subtitle: Text(
                            '${record.modulesCount} modules · ${record.itemsCount} items · ${_formatDateTime(record.timestamp)}',
                          ),
                          trailing: IconButton(
                            key: Key('delete_backup_history_${record.id}'),
                            onPressed: () => _deleteHistoryItem(record),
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

class _BackupStatColumn extends StatelessWidget {
  const _BackupStatColumn({
    required this.label,
    required this.value,
    required this.color,
    required this.textTheme,
  });

  final String label;
  final String value;
  final Color color;
  final TextTheme textTheme;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          style: textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.w800,
            color: color,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: textTheme.labelMedium?.copyWith(color: color),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}
