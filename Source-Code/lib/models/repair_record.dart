import 'dart:convert';

enum RepairCategory {
  plumbing('Plumbing'),
  electrical('Electrical'),
  carpentry('Carpentry'),
  painting('Painting'),
  appliance('Appliance'),
  other('Other');

  const RepairCategory(this.label);

  final String label;

  static RepairCategory fromName(String? value) {
    return RepairCategory.values.firstWhere(
      (c) => c.name == value,
      orElse: () => RepairCategory.plumbing,
    );
  }
}

enum RepairStatus {
  pending('Pending'),
  completed('Completed');

  const RepairStatus(this.label);

  final String label;

  static RepairStatus fromName(String? value) {
    return RepairStatus.values.firstWhere(
      (s) => s.name == value,
      orElse: () => RepairStatus.pending,
    );
  }
}

class RepairRecord {
  const RepairRecord({
    required this.id,
    required this.title,
    this.category = RepairCategory.plumbing,
    this.status = RepairStatus.pending,
    this.cost = 0,
    this.vendorOrNotes = '',
    required this.recordedAt,
    this.completedAt,
  });

  final String id;
  final String title;
  final RepairCategory category;
  final RepairStatus status;
  final double cost;
  final String vendorOrNotes;
  final DateTime recordedAt;
  final DateTime? completedAt;

  bool get isPending => status == RepairStatus.pending;

  static double totalCompletedCost(List<RepairRecord> records) => records
      .where((r) => r.status == RepairStatus.completed)
      .fold(0.0, (sum, r) => sum + r.cost);

  static double totalPendingEstimate(List<RepairRecord> records) => records
      .where((r) => r.status == RepairStatus.pending)
      .fold(0.0, (sum, r) => sum + r.cost);

  static int pendingCount(List<RepairRecord> records) =>
      records.where((r) => r.isPending).length;

  static int completedCount(List<RepairRecord> records) =>
      records.where((r) => !r.isPending).length;

  RepairRecord copyWith({
    String? id,
    String? title,
    RepairCategory? category,
    RepairStatus? status,
    double? cost,
    String? vendorOrNotes,
    DateTime? recordedAt,
    DateTime? completedAt,
    bool clearCompletedAt = false,
  }) {
    return RepairRecord(
      id: id ?? this.id,
      title: title ?? this.title,
      category: category ?? this.category,
      status: status ?? this.status,
      cost: cost ?? this.cost,
      vendorOrNotes: vendorOrNotes ?? this.vendorOrNotes,
      recordedAt: recordedAt ?? this.recordedAt,
      completedAt: clearCompletedAt ? null : (completedAt ?? this.completedAt),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'category': category.name,
        'status': status.name,
        'cost': cost,
        'vendorOrNotes': vendorOrNotes,
        'recordedAt': recordedAt.toIso8601String(),
        if (completedAt != null) 'completedAt': completedAt!.toIso8601String(),
      };

  factory RepairRecord.fromJson(Map<String, dynamic> json) {
    final rawCompleted = json['completedAt'] as String?;
    return RepairRecord(
      id: json['id'] as String,
      title: json['title'] as String,
      category: RepairCategory.fromName(json['category'] as String?),
      status: RepairStatus.fromName(json['status'] as String?),
      cost: (json['cost'] as num?)?.toDouble() ?? 0,
      vendorOrNotes: (json['vendorOrNotes'] as String?) ?? '',
      recordedAt: DateTime.parse(json['recordedAt'] as String),
      completedAt: rawCompleted != null ? DateTime.parse(rawCompleted) : null,
    );
  }

  static String encodeList(List<RepairRecord> items) =>
      jsonEncode(items.map((item) => item.toJson()).toList());

  static List<RepairRecord> decodeList(String raw) {
    final decoded = jsonDecode(raw);
    if (decoded is! List) return const [];
    return decoded
        .whereType<Map<String, dynamic>>()
        .map(RepairRecord.fromJson)
        .toList();
  }
}
