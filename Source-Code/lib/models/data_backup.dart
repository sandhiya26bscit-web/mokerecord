import 'dart:convert';

enum BackupValueType {
  jsonString,
  stringList,
}

enum BackupModuleCategory {
  rentalRecords('Rental Records'),
  libraryAndLearning('Library & Learning'),
  preferences('Preferences & Security');

  const BackupModuleCategory(this.label);

  final String label;
}

enum RestoreMode {
  replace('Replace existing'),
  merge('Merge & keep existing');

  const RestoreMode(this.label);

  final String label;
}

class BackupKeyDescriptor {
  const BackupKeyDescriptor({
    required this.key,
    required this.label,
    required this.category,
    required this.valueType,
  });

  final String key;
  final String label;
  final BackupModuleCategory category;
  final BackupValueType valueType;
}

class BackupSummary {
  const BackupSummary({
    required this.moduleCounts,
    required this.activeModules,
    required this.totalItems,
  });

  final Map<String, int> moduleCounts;
  final int activeModules;
  final int totalItems;
}

class AppDataBackup {
  const AppDataBackup({
    required this.schemaVersion,
    required this.appName,
    required this.createdAt,
    required this.entries,
  });

  static const int currentSchemaVersion = 1;
  static const String expectedAppName = 'RainWater Calculator';

  final int schemaVersion;
  final String appName;
  final DateTime createdAt;
  final Map<String, dynamic> entries;

  Map<String, dynamic> toJson() => {
        'schemaVersion': schemaVersion,
        'appName': appName,
        'createdAt': createdAt.toIso8601String(),
        'entries': entries,
      };

  String encodeJson({bool pretty = true}) => pretty
      ? const JsonEncoder.withIndent('  ').convert(toJson())
      : jsonEncode(toJson());

  factory AppDataBackup.fromJson(Map<String, dynamic> json) {
    final version = (json['schemaVersion'] as num?)?.toInt();
    final createdAtRaw = json['createdAt'];
    final entriesRaw = json['entries'];
    if (version == null ||
        version < 1 ||
        createdAtRaw is! String ||
        entriesRaw is! Map) {
      throw const FormatException('Invalid backup schema.');
    }
    final createdAt = DateTime.tryParse(createdAtRaw);
    if (createdAt == null) {
      throw const FormatException('Invalid backup timestamp.');
    }

    final normalizedEntries = <String, dynamic>{};
    for (final entry in entriesRaw.entries) {
      if (entry.key is! String) continue;
      final value = entry.value;
      if (value is String) {
        normalizedEntries[entry.key as String] = value;
      } else if (value is List) {
        normalizedEntries[entry.key as String] =
            value.whereType<String>().toList();
      }
    }

    return AppDataBackup(
      schemaVersion: version,
      appName: (json['appName'] as String?) ?? expectedAppName,
      createdAt: createdAt,
      entries: normalizedEntries,
    );
  }

  static AppDataBackup decodeJson(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) {
      throw const FormatException('Backup JSON cannot be empty.');
    }
    final decoded = jsonDecode(trimmed);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Backup payload must be a JSON object.');
    }
    return AppDataBackup.fromJson(decoded);
  }
}

class RestoreReport {
  const RestoreReport({
    required this.mode,
    required this.restoredModules,
    required this.restoredItems,
    required this.restoredAt,
  });

  final RestoreMode mode;
  final int restoredModules;
  final int restoredItems;
  final DateTime restoredAt;
}

class BackupHistoryRecord {
  const BackupHistoryRecord({
    required this.id,
    required this.action,
    required this.timestamp,
    required this.modulesCount,
    required this.itemsCount,
    this.detail,
  });

  final String id;
  final String action; // 'backup' or 'restore'
  final DateTime timestamp;
  final int modulesCount;
  final int itemsCount;
  final String? detail;

  Map<String, dynamic> toJson() => {
        'id': id,
        'action': action,
        'timestamp': timestamp.toIso8601String(),
        'modulesCount': modulesCount,
        'itemsCount': itemsCount,
        'detail': detail,
      };

  factory BackupHistoryRecord.fromJson(Map<String, dynamic> json) {
    return BackupHistoryRecord(
      id: json['id'] as String,
      action: (json['action'] as String?) ?? 'backup',
      timestamp: DateTime.parse(json['timestamp'] as String),
      modulesCount: (json['modulesCount'] as num?)?.toInt() ?? 0,
      itemsCount: (json['itemsCount'] as num?)?.toInt() ?? 0,
      detail: json['detail'] as String?,
    );
  }

  static String encodeList(List<BackupHistoryRecord> items) =>
      jsonEncode(items.map((e) => e.toJson()).toList());

  static List<BackupHistoryRecord> decodeList(String raw) {
    final decoded = jsonDecode(raw) as List<dynamic>;
    final list = decoded
        .map((e) => BackupHistoryRecord.fromJson(e as Map<String, dynamic>))
        .toList();
    list.sort((a, b) => b.timestamp.compareTo(a.timestamp));
    return list;
  }
}
