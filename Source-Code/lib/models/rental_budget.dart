import 'dart:convert';

class RentalBudget {
  const RentalBudget({
    required this.id,
    required this.name,
    this.monthlyIncome = 0,
    required this.rent,
    this.utilities = 0,
    this.internet = 0,
    this.maintenance = 0,
    this.groceriesAndHousehold = 0,
    this.otherMonthly = 0,
    required this.updatedAt,
  });

  final String id;
  final String name;
  final double monthlyIncome;
  final double rent;
  final double utilities;
  final double internet;
  final double maintenance;
  final double groceriesAndHousehold;
  final double otherMonthly;
  final DateTime updatedAt;

  double get housingFixedTotal => rent + maintenance;

  double get billsTotal => utilities + internet;

  double get monthlyTotal =>
      rent +
      utilities +
      internet +
      maintenance +
      groceriesAndHousehold +
      otherMonthly;

  double get sixMonthEstimate => monthlyTotal * 6;

  double get annualEstimate => monthlyTotal * 12;

  double? get remainingIncome =>
      monthlyIncome > 0 ? monthlyIncome - monthlyTotal : null;

  double? get housingRatioPercent =>
      monthlyIncome > 0 ? (monthlyTotal / monthlyIncome) * 100 : null;

  bool get isOverBudget => monthlyIncome > 0 && monthlyTotal > monthlyIncome;

  bool get isHighHousingLoad =>
      housingRatioPercent != null && housingRatioPercent! > 40;

  Map<String, double> categoryBreakdown() => {
        'Rent': rent,
        'Utilities': utilities,
        'Internet': internet,
        'Maintenance': maintenance,
        'Household': groceriesAndHousehold,
        'Other': otherMonthly,
      };

  RentalBudget copyWith({
    String? id,
    String? name,
    double? monthlyIncome,
    double? rent,
    double? utilities,
    double? internet,
    double? maintenance,
    double? groceriesAndHousehold,
    double? otherMonthly,
    DateTime? updatedAt,
  }) {
    return RentalBudget(
      id: id ?? this.id,
      name: name ?? this.name,
      monthlyIncome: monthlyIncome ?? this.monthlyIncome,
      rent: rent ?? this.rent,
      utilities: utilities ?? this.utilities,
      internet: internet ?? this.internet,
      maintenance: maintenance ?? this.maintenance,
      groceriesAndHousehold:
          groceriesAndHousehold ?? this.groceriesAndHousehold,
      otherMonthly: otherMonthly ?? this.otherMonthly,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'monthlyIncome': monthlyIncome,
        'rent': rent,
        'utilities': utilities,
        'internet': internet,
        'maintenance': maintenance,
        'groceriesAndHousehold': groceriesAndHousehold,
        'otherMonthly': otherMonthly,
        'updatedAt': updatedAt.toIso8601String(),
      };

  factory RentalBudget.fromJson(Map<String, dynamic> json) {
    return RentalBudget(
      id: json['id'] as String,
      name: json['name'] as String,
      monthlyIncome: (json['monthlyIncome'] as num?)?.toDouble() ?? 0,
      rent: (json['rent'] as num).toDouble(),
      utilities: (json['utilities'] as num?)?.toDouble() ?? 0,
      internet: (json['internet'] as num?)?.toDouble() ?? 0,
      maintenance: (json['maintenance'] as num?)?.toDouble() ?? 0,
      groceriesAndHousehold:
          (json['groceriesAndHousehold'] as num?)?.toDouble() ?? 0,
      otherMonthly: (json['otherMonthly'] as num?)?.toDouble() ?? 0,
      updatedAt: DateTime.parse(json['updatedAt'] as String),
    );
  }

  static String encodeList(List<RentalBudget> items) =>
      jsonEncode(items.map((item) => item.toJson()).toList());

  static List<RentalBudget> decodeList(String raw) {
    final decoded = jsonDecode(raw);
    if (decoded is! List) return const [];
    return decoded
        .whereType<Map<String, dynamic>>()
        .map(RentalBudget.fromJson)
        .toList();
  }
}
