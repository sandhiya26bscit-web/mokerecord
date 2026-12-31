import 'dart:convert';

import 'rental_agreement.dart';

enum UtilityType {
  electricity('Electricity'),
  water('Water'),
  gas('Gas'),
  internet('Internet'),
  trash('Waste & Trash'),
  other('Other');

  const UtilityType(this.label);

  final String label;

  static UtilityType fromName(String? value) {
    return UtilityType.values.firstWhere(
      (t) => t.name == value,
      orElse: () => UtilityType.electricity,
    );
  }
}

class UtilityBill {
  const UtilityBill({
    required this.id,
    required this.title,
    this.type = UtilityType.electricity,
    this.provider = '',
    this.billingPeriod = '',
    required this.amount,
    required this.dueDate,
    this.meterReading = '',
    this.isPaid = false,
    this.paidAt,
    this.paymentMethod = '',
    this.paymentReference = '',
    required this.createdAt,
  });

  final String id;
  final String title;
  final UtilityType type;
  final String provider;
  final String billingPeriod;
  final double amount;
  final DateTime dueDate;
  final String meterReading;
  final bool isPaid;
  final DateTime? paidAt;
  final String paymentMethod;
  final String paymentReference;
  final DateTime createdAt;

  static DateTime dateOnly(DateTime value) =>
      DateTime(value.year, value.month, value.day);

  bool isOverdue({DateTime? from}) {
    if (isPaid) return false;
    final today = dateOnly(from ?? DateTime.now());
    return dateOnly(dueDate).isBefore(today);
  }

  String statusLabel({DateTime? from}) {
    if (isPaid) {
      return paidAt != null
          ? 'Paid on ${formatIsoDate(paidAt!)}'
          : 'Paid';
    }
    if (isOverdue(from: from)) {
      return 'Overdue · Due ${formatIsoDate(dueDate)}';
    }
    return 'Due ${formatIsoDate(dueDate)}';
  }

  static double totalUnpaid(List<UtilityBill> bills) => bills
      .where((b) => !b.isPaid)
      .fold(0.0, (sum, b) => sum + b.amount);

  static double totalPaid(List<UtilityBill> bills) => bills
      .where((b) => b.isPaid)
      .fold(0.0, (sum, b) => sum + b.amount);

  static Map<UtilityType, double> totalsByType(List<UtilityBill> bills) {
    final totals = <UtilityType, double>{};
    for (final bill in bills) {
      totals[bill.type] = (totals[bill.type] ?? 0.0) + bill.amount;
    }
    return totals;
  }

  UtilityBill copyWith({
    String? id,
    String? title,
    UtilityType? type,
    String? provider,
    String? billingPeriod,
    double? amount,
    DateTime? dueDate,
    String? meterReading,
    bool? isPaid,
    DateTime? paidAt,
    bool clearPaidAt = false,
    String? paymentMethod,
    String? paymentReference,
    DateTime? createdAt,
  }) {
    return UtilityBill(
      id: id ?? this.id,
      title: title ?? this.title,
      type: type ?? this.type,
      provider: provider ?? this.provider,
      billingPeriod: billingPeriod ?? this.billingPeriod,
      amount: amount ?? this.amount,
      dueDate: dueDate ?? this.dueDate,
      meterReading: meterReading ?? this.meterReading,
      isPaid: isPaid ?? this.isPaid,
      paidAt: clearPaidAt ? null : (paidAt ?? this.paidAt),
      paymentMethod: paymentMethod ?? this.paymentMethod,
      paymentReference: paymentReference ?? this.paymentReference,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'type': type.name,
        'provider': provider,
        'billingPeriod': billingPeriod,
        'amount': amount,
        'dueDate': dateOnly(dueDate).toIso8601String(),
        'meterReading': meterReading,
        'isPaid': isPaid,
        if (paidAt != null) 'paidAt': paidAt!.toIso8601String(),
        'paymentMethod': paymentMethod,
        'paymentReference': paymentReference,
        'createdAt': createdAt.toIso8601String(),
      };

  factory UtilityBill.fromJson(Map<String, dynamic> json) {
    final rawPaidAt = json['paidAt'] as String?;
    return UtilityBill(
      id: json['id'] as String,
      title: json['title'] as String,
      type: UtilityType.fromName(json['type'] as String?),
      provider: (json['provider'] as String?) ?? '',
      billingPeriod: (json['billingPeriod'] as String?) ?? '',
      amount: (json['amount'] as num).toDouble(),
      dueDate: DateTime.parse(json['dueDate'] as String),
      meterReading: (json['meterReading'] as String?) ?? '',
      isPaid: (json['isPaid'] as bool?) ?? false,
      paidAt: rawPaidAt != null ? DateTime.parse(rawPaidAt) : null,
      paymentMethod: (json['paymentMethod'] as String?) ?? '',
      paymentReference: (json['paymentReference'] as String?) ?? '',
      createdAt: DateTime.parse(json['createdAt'] as String),
    );
  }

  static String encodeList(List<UtilityBill> items) =>
      jsonEncode(items.map((item) => item.toJson()).toList());

  static List<UtilityBill> decodeList(String raw) {
    final decoded = jsonDecode(raw);
    if (decoded is! List) return const [];
    return decoded
        .whereType<Map<String, dynamic>>()
        .map(UtilityBill.fromJson)
        .toList();
  }
}

class UtilityPaymentRecord {
  const UtilityPaymentRecord({
    required this.id,
    required this.billId,
    required this.billTitle,
    required this.type,
    required this.amount,
    required this.paidAt,
    this.method = 'UPI',
    this.reference = '',
  });

  final String id;
  final String billId;
  final String billTitle;
  final UtilityType type;
  final double amount;
  final DateTime paidAt;
  final String method;
  final String reference;

  Map<String, dynamic> toJson() => {
        'id': id,
        'billId': billId,
        'billTitle': billTitle,
        'type': type.name,
        'amount': amount,
        'paidAt': paidAt.toIso8601String(),
        'method': method,
        'reference': reference,
      };

  factory UtilityPaymentRecord.fromJson(Map<String, dynamic> json) {
    return UtilityPaymentRecord(
      id: json['id'] as String,
      billId: json['billId'] as String,
      billTitle: json['billTitle'] as String,
      type: UtilityType.fromName(json['type'] as String?),
      amount: (json['amount'] as num).toDouble(),
      paidAt: DateTime.parse(json['paidAt'] as String),
      method: (json['method'] as String?) ?? 'UPI',
      reference: (json['reference'] as String?) ?? '',
    );
  }

  static String encodeList(List<UtilityPaymentRecord> items) =>
      jsonEncode(items.map((item) => item.toJson()).toList());

  static List<UtilityPaymentRecord> decodeList(String raw) {
    final decoded = jsonDecode(raw);
    if (decoded is! List) return const [];
    return decoded
        .whereType<Map<String, dynamic>>()
        .map(UtilityPaymentRecord.fromJson)
        .toList();
  }
}

