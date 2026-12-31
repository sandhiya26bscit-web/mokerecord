import 'dart:convert';

import 'rental_agreement.dart';

enum PaymentCategory {
  rent('Rent'),
  utilities('Utilities'),
  internet('Internet'),
  maintenance('Maintenance'),
  other('Other');

  const PaymentCategory(this.label);

  final String label;

  static PaymentCategory fromName(String? value) {
    return PaymentCategory.values.firstWhere(
      (c) => c.name == value,
      orElse: () => PaymentCategory.rent,
    );
  }
}

enum PaymentStatus {
  upcoming('Upcoming'),
  dueSoon('Due Soon'),
  overdue('Overdue'),
  paid('Paid');

  const PaymentStatus(this.label);

  final String label;
}

class PaymentEntry {
  const PaymentEntry({
    required this.id,
    required this.title,
    this.category = PaymentCategory.rent,
    required this.amount,
    required this.dueDate,
    this.reminderDaysBefore = 3,
    this.isPaid = false,
    this.paidAt,
    this.notes = '',
  });

  final String id;
  final String title;
  final PaymentCategory category;
  final double amount;
  final DateTime dueDate;
  final int reminderDaysBefore;
  final bool isPaid;
  final DateTime? paidAt;
  final String notes;

  static DateTime dateOnly(DateTime value) =>
      DateTime(value.year, value.month, value.day);

  int daysUntilDue({DateTime? from}) {
    final today = dateOnly(from ?? DateTime.now());
    final due = dateOnly(dueDate);
    return due.difference(today).inDays;
  }

  PaymentStatus status({DateTime? from}) {
    if (isPaid) return PaymentStatus.paid;
    final remaining = daysUntilDue(from: from);
    if (remaining < 0) return PaymentStatus.overdue;
    if (remaining <= reminderDaysBefore) return PaymentStatus.dueSoon;
    return PaymentStatus.upcoming;
  }

  bool needsReminder({DateTime? from}) {
    final current = status(from: from);
    return current == PaymentStatus.overdue || current == PaymentStatus.dueSoon;
  }

  String reminderLabel({DateTime? from}) {
    if (isPaid) {
      return paidAt != null
          ? 'Paid on ${formatIsoDate(paidAt!)}'
          : 'Paid';
    }
    final remaining = daysUntilDue(from: from);
    if (remaining < 0) {
      final overdue = -remaining;
      return overdue == 1
          ? 'Overdue by 1 day'
          : 'Overdue by $overdue days';
    }
    if (remaining == 0) return 'Due today';
    if (remaining == 1) return 'Due tomorrow';
    if (remaining <= reminderDaysBefore) return 'Due in $remaining days';
    return 'Due ${formatIsoDate(dueDate)}';
  }

  PaymentEntry copyWith({
    String? id,
    String? title,
    PaymentCategory? category,
    double? amount,
    DateTime? dueDate,
    int? reminderDaysBefore,
    bool? isPaid,
    DateTime? paidAt,
    bool clearPaidAt = false,
    String? notes,
  }) {
    return PaymentEntry(
      id: id ?? this.id,
      title: title ?? this.title,
      category: category ?? this.category,
      amount: amount ?? this.amount,
      dueDate: dueDate ?? this.dueDate,
      reminderDaysBefore: reminderDaysBefore ?? this.reminderDaysBefore,
      isPaid: isPaid ?? this.isPaid,
      paidAt: clearPaidAt ? null : (paidAt ?? this.paidAt),
      notes: notes ?? this.notes,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'category': category.name,
        'amount': amount,
        'dueDate': dateOnly(dueDate).toIso8601String(),
        'reminderDaysBefore': reminderDaysBefore,
        'isPaid': isPaid,
        if (paidAt != null) 'paidAt': paidAt!.toIso8601String(),
        'notes': notes,
      };

  factory PaymentEntry.fromJson(Map<String, dynamic> json) {
    final rawPaidAt = json['paidAt'] as String?;
    return PaymentEntry(
      id: json['id'] as String,
      title: json['title'] as String,
      category: PaymentCategory.fromName(json['category'] as String?),
      amount: (json['amount'] as num).toDouble(),
      dueDate: DateTime.parse(json['dueDate'] as String),
      reminderDaysBefore: (json['reminderDaysBefore'] as num?)?.toInt() ?? 3,
      isPaid: (json['isPaid'] as bool?) ?? false,
      paidAt: rawPaidAt != null ? DateTime.parse(rawPaidAt) : null,
      notes: (json['notes'] as String?) ?? '',
    );
  }

  static String encodeList(List<PaymentEntry> items) =>
      jsonEncode(items.map((item) => item.toJson()).toList());

  static List<PaymentEntry> decodeList(String raw) {
    final decoded = jsonDecode(raw);
    if (decoded is! List) return const [];
    return decoded
        .whereType<Map<String, dynamic>>()
        .map(PaymentEntry.fromJson)
        .toList();
  }
}
