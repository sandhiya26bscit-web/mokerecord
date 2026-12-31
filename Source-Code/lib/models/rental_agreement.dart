import 'dart:convert';

enum AgreementStatus {
  active,
  expiringSoon,
  expired,
}

class RentalAgreement {
  const RentalAgreement({
    required this.id,
    required this.propertyName,
    this.contactName = '',
    required this.monthlyRent,
    required this.startDate,
    required this.expiryDate,
    this.alertDaysBefore = 30,
  });

  final String id;
  final String propertyName;
  final String contactName;
  final double monthlyRent;
  final DateTime startDate;
  final DateTime expiryDate;
  final int alertDaysBefore;

  static DateTime dateOnly(DateTime value) =>
      DateTime(value.year, value.month, value.day);

  int daysRemaining({DateTime? from}) {
    final today = dateOnly(from ?? DateTime.now());
    final expiry = dateOnly(expiryDate);
    return expiry.difference(today).inDays;
  }

  AgreementStatus status({DateTime? from}) {
    final remaining = daysRemaining(from: from);
    if (remaining < 0) return AgreementStatus.expired;
    if (remaining <= alertDaysBefore) return AgreementStatus.expiringSoon;
    return AgreementStatus.active;
  }

  bool needsRenewalAlert({DateTime? from}) =>
      status(from: from) != AgreementStatus.active;

  String alertLabel({DateTime? from}) {
    final remaining = daysRemaining(from: from);
    if (remaining < 0) {
      final overdue = -remaining;
      return overdue == 1
          ? 'Expired 1 day ago'
          : 'Expired $overdue days ago';
    }
    if (remaining == 0) return 'Expires today';
    if (remaining == 1) return 'Expires in 1 day';
    if (remaining <= alertDaysBefore) return 'Expires in $remaining days';
    return 'Active · $remaining days left';
  }

  RentalAgreement copyWith({
    String? id,
    String? propertyName,
    String? contactName,
    double? monthlyRent,
    DateTime? startDate,
    DateTime? expiryDate,
    int? alertDaysBefore,
  }) {
    return RentalAgreement(
      id: id ?? this.id,
      propertyName: propertyName ?? this.propertyName,
      contactName: contactName ?? this.contactName,
      monthlyRent: monthlyRent ?? this.monthlyRent,
      startDate: startDate ?? this.startDate,
      expiryDate: expiryDate ?? this.expiryDate,
      alertDaysBefore: alertDaysBefore ?? this.alertDaysBefore,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'propertyName': propertyName,
        'contactName': contactName,
        'monthlyRent': monthlyRent,
        'startDate': dateOnly(startDate).toIso8601String(),
        'expiryDate': dateOnly(expiryDate).toIso8601String(),
        'alertDaysBefore': alertDaysBefore,
      };

  factory RentalAgreement.fromJson(Map<String, dynamic> json) {
    return RentalAgreement(
      id: json['id'] as String,
      propertyName: json['propertyName'] as String,
      contactName: (json['contactName'] as String?) ?? '',
      monthlyRent: (json['monthlyRent'] as num).toDouble(),
      startDate: DateTime.parse(json['startDate'] as String),
      expiryDate: DateTime.parse(json['expiryDate'] as String),
      alertDaysBefore: (json['alertDaysBefore'] as num?)?.toInt() ?? 30,
    );
  }

  static String encodeList(List<RentalAgreement> items) =>
      jsonEncode(items.map((item) => item.toJson()).toList());

  static List<RentalAgreement> decodeList(String raw) {
    final decoded = jsonDecode(raw);
    if (decoded is! List) return const [];
    return decoded
        .whereType<Map<String, dynamic>>()
        .map(RentalAgreement.fromJson)
        .toList();
  }
}

String formatIsoDate(DateTime date) {
  final year = date.year.toString().padLeft(4, '0');
  final month = date.month.toString().padLeft(2, '0');
  final day = date.day.toString().padLeft(2, '0');
  return '$year-$month-$day';
}
