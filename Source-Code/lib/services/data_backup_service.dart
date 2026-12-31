import 'dart:convert';
import 'dart:io';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/data_backup.dart';

class BackupCreationResult {
  const BackupCreationResult({
    required this.backup,
    required this.summary,
    this.exportedFilePath,
  });

  final AppDataBackup backup;
  final BackupSummary summary;
  final String? exportedFilePath;
}

typedef BackupFileWriter = Future<String> Function(
  String fileName,
  String content,
  Directory? outputDirectory,
);

typedef BackupFileReader = Future<String> Function(String filePath);

class DataBackupService {
  const DataBackupService({
    this.fileWriter,
    this.fileReader,
  });

  final BackupFileWriter? fileWriter;
  final BackupFileReader? fileReader;

  static const historyStorageKey = 'data_backup_logs_v1';

  static const List<BackupKeyDescriptor> registry = [
    BackupKeyDescriptor(
      key: 'rental_agreements_v1',
      label: 'Rental Agreements',
      category: BackupModuleCategory.rentalRecords,
      valueType: BackupValueType.jsonString,
    ),
    BackupKeyDescriptor(
      key: 'rental_budgets_v1',
      label: 'Rental Budgets',
      category: BackupModuleCategory.rentalRecords,
      valueType: BackupValueType.jsonString,
    ),
    BackupKeyDescriptor(
      key: 'agreement_checklists_v1',
      label: 'Agreement Checklists',
      category: BackupModuleCategory.rentalRecords,
      valueType: BackupValueType.jsonString,
    ),
    BackupKeyDescriptor(
      key: 'complaint_tickets_v1',
      label: 'Complaints',
      category: BackupModuleCategory.rentalRecords,
      valueType: BackupValueType.jsonString,
    ),
    BackupKeyDescriptor(
      key: 'emergency_contacts_v1',
      label: 'Emergency Contacts',
      category: BackupModuleCategory.rentalRecords,
      valueType: BackupValueType.jsonString,
    ),
    BackupKeyDescriptor(
      key: 'rental_safety_checked_v1',
      label: 'Safety Checklist Marks',
      category: BackupModuleCategory.rentalRecords,
      valueType: BackupValueType.stringList,
    ),
    BackupKeyDescriptor(
      key: 'shared_expenses_v1',
      label: 'Shared Expenses',
      category: BackupModuleCategory.rentalRecords,
      valueType: BackupValueType.jsonString,
    ),
    BackupKeyDescriptor(
      key: 'inspection_reports_v1',
      label: 'Inspection Reports',
      category: BackupModuleCategory.rentalRecords,
      valueType: BackupValueType.jsonString,
    ),
    BackupKeyDescriptor(
      key: 'payment_calendar_v1',
      label: 'Payment Calendar',
      category: BackupModuleCategory.rentalRecords,
      valueType: BackupValueType.jsonString,
    ),
    BackupKeyDescriptor(
      key: 'property_comparisons_v1',
      label: 'Property Comparisons',
      category: BackupModuleCategory.rentalRecords,
      valueType: BackupValueType.jsonString,
    ),
    BackupKeyDescriptor(
      key: 'repair_records_v1',
      label: 'Repair Records',
      category: BackupModuleCategory.rentalRecords,
      valueType: BackupValueType.jsonString,
    ),
    BackupKeyDescriptor(
      key: 'tenant_feedback_v1',
      label: 'Tenant Feedback',
      category: BackupModuleCategory.rentalRecords,
      valueType: BackupValueType.jsonString,
    ),
    BackupKeyDescriptor(
      key: 'rental_timeline_custom_v1',
      label: 'Custom Timeline Events',
      category: BackupModuleCategory.rentalRecords,
      valueType: BackupValueType.jsonString,
    ),
    BackupKeyDescriptor(
      key: 'utility_bills_v1',
      label: 'Utility Bills',
      category: BackupModuleCategory.rentalRecords,
      valueType: BackupValueType.jsonString,
    ),
    BackupKeyDescriptor(
      key: 'utility_payment_history_v1',
      label: 'Utility Payments',
      category: BackupModuleCategory.rentalRecords,
      valueType: BackupValueType.jsonString,
    ),
    BackupKeyDescriptor(
      key: 'document_vault_v1',
      label: 'Document Vault',
      category: BackupModuleCategory.rentalRecords,
      valueType: BackupValueType.jsonString,
    ),
    BackupKeyDescriptor(
      key: 'pdf_export_history_v1',
      label: 'PDF Export History',
      category: BackupModuleCategory.rentalRecords,
      valueType: BackupValueType.jsonString,
    ),
    BackupKeyDescriptor(
      key: 'rental_library_custom_v1',
      label: 'Custom Library FAQs',
      category: BackupModuleCategory.libraryAndLearning,
      valueType: BackupValueType.jsonString,
    ),
    BackupKeyDescriptor(
      key: 'rental_library_bookmarks_v1',
      label: 'Library Bookmarks',
      category: BackupModuleCategory.libraryAndLearning,
      valueType: BackupValueType.stringList,
    ),
    BackupKeyDescriptor(
      key: 'rental_reading_history_v1',
      label: 'Reading History',
      category: BackupModuleCategory.libraryAndLearning,
      valueType: BackupValueType.jsonString,
    ),
    BackupKeyDescriptor(
      key: 'learning_focus_topics_v1',
      label: 'Learning Focus Topics',
      category: BackupModuleCategory.libraryAndLearning,
      valueType: BackupValueType.stringList,
    ),
    BackupKeyDescriptor(
      key: 'learning_dismissed_ids_v1',
      label: 'Dismissed Recommendations',
      category: BackupModuleCategory.libraryAndLearning,
      valueType: BackupValueType.stringList,
    ),
    BackupKeyDescriptor(
      key: 'app_language_v1',
      label: 'App Language',
      category: BackupModuleCategory.preferences,
      valueType: BackupValueType.jsonString,
    ),
    BackupKeyDescriptor(
      key: 'privacy_security_settings_v1',
      label: 'Privacy & Lock Settings',
      category: BackupModuleCategory.preferences,
      valueType: BackupValueType.jsonString,
    ),
  ];

  static final Map<String, BackupKeyDescriptor> _byKey = {
    for (final descriptor in registry) descriptor.key: descriptor,
  };

  List<BackupKeyDescriptor> _descriptorsFor({
    required bool includePreferences,
  }) {
    return registry
        .where(
          (d) =>
              includePreferences ||
              d.category != BackupModuleCategory.preferences,
        )
        .toList();
  }

  Future<BackupSummary> inspectCurrentData({
    bool includePreferences = true,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final counts = <String, int>{};
    var totalItems = 0;

    for (final descriptor in _descriptorsFor(includePreferences: includePreferences)) {
      final count = _countInPrefs(prefs, descriptor);
      if (count > 0) {
        counts[descriptor.key] = count;
        totalItems += count;
      }
    }

    return BackupSummary(
      moduleCounts: counts,
      activeModules: counts.length,
      totalItems: totalItems,
    );
  }

  int _countInPrefs(SharedPreferences prefs, BackupKeyDescriptor descriptor) {
    switch (descriptor.valueType) {
      case BackupValueType.stringList:
        return prefs.getStringList(descriptor.key)?.length ?? 0;
      case BackupValueType.jsonString:
        final raw = prefs.getString(descriptor.key);
        if (raw == null || raw.isEmpty) return 0;
        return _countJsonValue(raw);
    }
  }

  static int _countJsonValue(String raw) {
    try {
      final decoded = jsonDecode(raw);
      if (decoded is List) return decoded.length;
      return 1;
    } on FormatException {
      return 1;
    }
  }

  static BackupSummary summarizeBackup(AppDataBackup backup) {
    final counts = <String, int>{};
    var totalItems = 0;
    for (final entry in backup.entries.entries) {
      final descriptor = _byKey[entry.key];
      if (descriptor == null) continue;
      final value = entry.value;
      int count = 0;
      if (value is List) {
        count = value.length;
      } else if (value is String && value.isNotEmpty) {
        count = _countJsonValue(value);
      }
      if (count > 0) {
        counts[entry.key] = count;
        totalItems += count;
      }
    }
    return BackupSummary(
      moduleCounts: counts,
      activeModules: counts.length,
      totalItems: totalItems,
    );
  }

  Future<BackupCreationResult> createBackup({
    bool includePreferences = true,
    bool writeToFile = false,
    Directory? outputDirectory,
    DateTime? now,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final createdAt = now ?? DateTime.now();
    final entries = <String, dynamic>{};

    for (final descriptor in _descriptorsFor(includePreferences: includePreferences)) {
      if (descriptor.valueType == BackupValueType.stringList) {
        final list = prefs.getStringList(descriptor.key);
        if (list != null && list.isNotEmpty) {
          entries[descriptor.key] = list;
        }
      } else {
        final str = prefs.getString(descriptor.key);
        if (str != null && str.isNotEmpty) {
          entries[descriptor.key] = str;
        }
      }
    }

    final backup = AppDataBackup(
      schemaVersion: AppDataBackup.currentSchemaVersion,
      appName: AppDataBackup.expectedAppName,
      createdAt: createdAt,
      entries: entries,
    );
    final summary = summarizeBackup(backup);

    String? exportedPath;
    if (writeToFile) {
      exportedPath = await exportBackupToFile(
        backup,
        outputDirectory: outputDirectory,
      );
    }

    await _appendHistory(
      BackupHistoryRecord(
        id: 'bkp_${createdAt.microsecondsSinceEpoch}',
        action: 'backup',
        timestamp: createdAt,
        modulesCount: summary.activeModules,
        itemsCount: summary.totalItems,
        detail: exportedPath,
      ),
    );

    return BackupCreationResult(
      backup: backup,
      summary: summary,
      exportedFilePath: exportedPath,
    );
  }

  Future<String> exportBackupToFile(
    AppDataBackup backup, {
    Directory? outputDirectory,
  }) async {
    final ts = backup.createdAt
        .toIso8601String()
        .replaceAll(':', '-')
        .split('.')
        .first;
    final fileName = 'rainwater_backup_$ts.json';
    final content = backup.encodeJson(pretty: true);

    final customWriter = fileWriter;
    if (customWriter != null) {
      return customWriter(fileName, content, outputDirectory);
    }

    final dir = outputDirectory ?? Directory.systemTemp;
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    final file = File('${dir.path}${Platform.pathSeparator}$fileName');
    await file.writeAsString(content);
    return file.path;
  }

  Future<AppDataBackup> importBackupFromFile(String filePath) async {
    final customReader = fileReader;
    if (customReader != null) {
      final raw = await customReader(filePath);
      return AppDataBackup.decodeJson(raw);
    }
    final file = File(filePath);
    if (!await file.exists()) {
      throw const FormatException('Backup file not found.');
    }
    final raw = await file.readAsString();
    return AppDataBackup.decodeJson(raw);
  }

  Future<RestoreReport> restoreFromJson(
    String rawJson, {
    RestoreMode mode = RestoreMode.replace,
    bool restorePreferences = true,
    DateTime? now,
  }) async {
    final backup = AppDataBackup.decodeJson(rawJson);
    return restoreBackup(
      backup,
      mode: mode,
      restorePreferences: restorePreferences,
      now: now,
    );
  }

  Future<RestoreReport> restoreBackup(
    AppDataBackup backup, {
    RestoreMode mode = RestoreMode.replace,
    bool restorePreferences = true,
    DateTime? now,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final timestamp = now ?? DateTime.now();
    final allowedDescriptors =
        _descriptorsFor(includePreferences: restorePreferences);
    final allowedKeys = {for (final d in allowedDescriptors) d.key};

    if (mode == RestoreMode.replace) {
      for (final descriptor in allowedDescriptors) {
        if (!backup.entries.containsKey(descriptor.key)) {
          await prefs.remove(descriptor.key);
        }
      }
    }

    var restoredModules = 0;
    var restoredItems = 0;

    for (final entry in backup.entries.entries) {
      if (!allowedKeys.contains(entry.key)) continue;
      final descriptor = _byKey[entry.key];
      if (descriptor == null) continue;

      if (descriptor.valueType == BackupValueType.stringList &&
          entry.value is List) {
        final incoming = (entry.value as List).whereType<String>().toList();
        if (mode == RestoreMode.merge) {
          final existing = prefs.getStringList(descriptor.key) ?? const [];
          final merged = <String>{...existing, ...incoming}.toList();
          await prefs.setStringList(descriptor.key, merged);
        } else {
          await prefs.setStringList(descriptor.key, incoming);
        }
        restoredModules += 1;
        restoredItems += incoming.length;
      } else if (descriptor.valueType == BackupValueType.jsonString &&
          entry.value is String) {
        final incomingStr = entry.value as String;
        if (mode == RestoreMode.merge) {
          final merged = _mergeJsonString(
            prefs.getString(descriptor.key),
            incomingStr,
          );
          await prefs.setString(descriptor.key, merged);
        } else {
          await prefs.setString(descriptor.key, incomingStr);
        }
        restoredModules += 1;
        restoredItems += _countJsonValue(incomingStr);
      }
    }

    final report = RestoreReport(
      mode: mode,
      restoredModules: restoredModules,
      restoredItems: restoredItems,
      restoredAt: timestamp,
    );

    await _appendHistory(
      BackupHistoryRecord(
        id: 'rst_${timestamp.microsecondsSinceEpoch}',
        action: 'restore',
        timestamp: timestamp,
        modulesCount: restoredModules,
        itemsCount: restoredItems,
        detail: mode.label,
      ),
    );

    return report;
  }

  String _mergeJsonString(String? existingRaw, String incomingRaw) {
    if (existingRaw == null || existingRaw.isEmpty) return incomingRaw;
    try {
      final existingDecoded = jsonDecode(existingRaw);
      final incomingDecoded = jsonDecode(incomingRaw);
      if (existingDecoded is List && incomingDecoded is List) {
        final merged = <dynamic>[...existingDecoded];
        final seenIds = <String>{};
        for (final item in existingDecoded) {
          final id = _extractMergeId(item);
          if (id != null) seenIds.add(id);
        }
        for (final item in incomingDecoded) {
          final id = _extractMergeId(item);
          if (id == null || !seenIds.contains(id)) {
            merged.add(item);
            if (id != null) seenIds.add(id);
          }
        }
        return jsonEncode(merged);
      }
    } on FormatException {
      return incomingRaw;
    }
    return incomingRaw;
  }

  static String? _extractMergeId(dynamic item) {
    if (item is Map) {
      final id = item['id'] ?? item['entryId'];
      if (id is String && id.isNotEmpty) return id;
    }
    return null;
  }

  Future<void> clearAllAppData({bool includePreferences = false}) async {
    final prefs = await SharedPreferences.getInstance();
    for (final descriptor in _descriptorsFor(includePreferences: includePreferences)) {
      await prefs.remove(descriptor.key);
    }
  }

  Future<List<BackupHistoryRecord>> loadHistory() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(historyStorageKey);
    if (raw == null || raw.isEmpty) return [];
    try {
      return BackupHistoryRecord.decodeList(raw);
    } on FormatException {
      return [];
    } on TypeError {
      return [];
    }
  }

  Future<void> saveHistory(List<BackupHistoryRecord> records) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      historyStorageKey,
      BackupHistoryRecord.encodeList(records),
    );
  }

  Future<void> _appendHistory(BackupHistoryRecord record) async {
    final existing = await loadHistory();
    final next = [record, ...existing];
    final capped = next.length > 20 ? next.sublist(0, 20) : next;
    await saveHistory(capped);
  }

  Future<void> deleteHistoryRecord(String id) async {
    final existing = await loadHistory();
    final next = existing.where((item) => item.id != id).toList();
    await saveHistory(next);
  }
}
