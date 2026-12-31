import 'dart:convert';

enum ComplaintCategory {
  plumbing('Plumbing'),
  electrical('Electrical'),
  appliance('Appliance'),
  security('Security'),
  noise('Noise'),
  other('Other');

  const ComplaintCategory(this.label);

  final String label;

  static ComplaintCategory fromName(String? value) {
    return ComplaintCategory.values.firstWhere(
      (c) => c.name == value,
      orElse: () => ComplaintCategory.plumbing,
    );
  }
}

enum ComplaintPriority {
  low('Low'),
  medium('Medium'),
  high('High');

  const ComplaintPriority(this.label);

  final String label;

  static ComplaintPriority fromName(String? value) {
    return ComplaintPriority.values.firstWhere(
      (p) => p.name == value,
      orElse: () => ComplaintPriority.medium,
    );
  }
}

enum ComplaintStatus {
  submitted('Submitted'),
  inProgress('In Progress'),
  resolved('Resolved');

  const ComplaintStatus(this.label);

  final String label;

  static ComplaintStatus fromName(String? value) {
    return ComplaintStatus.values.firstWhere(
      (s) => s.name == value,
      orElse: () => ComplaintStatus.submitted,
    );
  }
}

class ComplaintTicket {
  const ComplaintTicket({
    required this.id,
    required this.title,
    required this.description,
    this.category = ComplaintCategory.plumbing,
    this.priority = ComplaintPriority.medium,
    this.status = ComplaintStatus.submitted,
    this.resolutionNote = '',
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String title;
  final String description;
  final ComplaintCategory category;
  final ComplaintPriority priority;
  final ComplaintStatus status;
  final String resolutionNote;
  final DateTime createdAt;
  final DateTime updatedAt;

  bool get isOpen => status != ComplaintStatus.resolved;

  ComplaintStatus? get nextStatus => switch (status) {
        ComplaintStatus.submitted => ComplaintStatus.inProgress,
        ComplaintStatus.inProgress => ComplaintStatus.resolved,
        ComplaintStatus.resolved => null,
      };

  ComplaintTicket copyWith({
    String? id,
    String? title,
    String? description,
    ComplaintCategory? category,
    ComplaintPriority? priority,
    ComplaintStatus? status,
    String? resolutionNote,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return ComplaintTicket(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      category: category ?? this.category,
      priority: priority ?? this.priority,
      status: status ?? this.status,
      resolutionNote: resolutionNote ?? this.resolutionNote,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'description': description,
        'category': category.name,
        'priority': priority.name,
        'status': status.name,
        'resolutionNote': resolutionNote,
        'createdAt': createdAt.toIso8601String(),
        'updatedAt': updatedAt.toIso8601String(),
      };

  factory ComplaintTicket.fromJson(Map<String, dynamic> json) {
    final created = DateTime.parse(json['createdAt'] as String);
    final rawUpdated = json['updatedAt'] as String?;
    return ComplaintTicket(
      id: json['id'] as String,
      title: json['title'] as String,
      description: (json['description'] as String?) ?? '',
      category: ComplaintCategory.fromName(json['category'] as String?),
      priority: ComplaintPriority.fromName(json['priority'] as String?),
      status: ComplaintStatus.fromName(json['status'] as String?),
      resolutionNote: (json['resolutionNote'] as String?) ?? '',
      createdAt: created,
      updatedAt: rawUpdated != null ? DateTime.parse(rawUpdated) : created,
    );
  }

  static String encodeList(List<ComplaintTicket> items) =>
      jsonEncode(items.map((item) => item.toJson()).toList());

  static List<ComplaintTicket> decodeList(String raw) {
    final decoded = jsonDecode(raw);
    if (decoded is! List) return const [];
    return decoded
        .whereType<Map<String, dynamic>>()
        .map(ComplaintTicket.fromJson)
        .toList();
  }
}
