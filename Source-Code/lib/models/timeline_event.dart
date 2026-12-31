import 'dart:convert';

enum TimelineCategory {
  payment('Payment'),
  agreement('Agreement'),
  inspection('Inspection'),
  maintenance('Maintenance'),
  document('Document'),
  milestone('Milestone');

  const TimelineCategory(this.label);

  final String label;

  static TimelineCategory fromName(String? value) {
    return TimelineCategory.values.firstWhere(
      (c) => c.name == value,
      orElse: () => TimelineCategory.milestone,
    );
  }
}

class TimelineEvent {
  const TimelineEvent({
    required this.id,
    required this.title,
    this.subtitle = '',
    required this.category,
    required this.occurredAt,
    this.amount,
    this.statusLabel = '',
    this.isPayment = false,
    this.isCustom = false,
  });

  final String id;
  final String title;
  final String subtitle;
  final TimelineCategory category;
  final DateTime occurredAt;
  final double? amount;
  final String statusLabel;
  final bool isPayment;
  final bool isCustom;

  bool matchesQuery(String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return true;
    return title.toLowerCase().contains(q) ||
        subtitle.toLowerCase().contains(q) ||
        statusLabel.toLowerCase().contains(q) ||
        category.label.toLowerCase().contains(q);
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'subtitle': subtitle,
        'category': category.name,
        'occurredAt': occurredAt.toIso8601String(),
        if (amount != null) 'amount': amount,
        'statusLabel': statusLabel,
        'isPayment': isPayment,
        'isCustom': isCustom,
      };

  factory TimelineEvent.fromJson(Map<String, dynamic> json) {
    return TimelineEvent(
      id: json['id'] as String,
      title: json['title'] as String,
      subtitle: (json['subtitle'] as String?) ?? '',
      category: TimelineCategory.fromName(json['category'] as String?),
      occurredAt: DateTime.parse(json['occurredAt'] as String),
      amount: (json['amount'] as num?)?.toDouble(),
      statusLabel: (json['statusLabel'] as String?) ?? '',
      isPayment: (json['isPayment'] as bool?) ?? false,
      isCustom: (json['isCustom'] as bool?) ?? true,
    );
  }

  static String encodeList(List<TimelineEvent> items) =>
      jsonEncode(items.map((item) => item.toJson()).toList());

  static List<TimelineEvent> decodeList(String raw) {
    final decoded = jsonDecode(raw);
    if (decoded is! List) return const [];
    return decoded
        .whereType<Map<String, dynamic>>()
        .map(TimelineEvent.fromJson)
        .toList();
  }
}
