import 'dart:convert';

enum PropertyFacility {
  parking('Parking'),
  wifi('Wi-Fi'),
  ac('AC'),
  laundry('Laundry'),
  powerBackup('Power Backup'),
  security('Security'),
  gym('Gym'),
  lift('Lift'),
  furnished('Furnished'),
  petFriendly('Pet Friendly');

  const PropertyFacility(this.label);

  final String label;

  static PropertyFacility? tryFromName(String? value) {
    if (value == null) return null;
    for (final facility in PropertyFacility.values) {
      if (facility.name == value) return facility;
    }
    return null;
  }
}

class PropertyOption {
  const PropertyOption({
    required this.id,
    required this.name,
    this.location = '',
    required this.monthlyRent,
    this.deposit = 0,
    this.maintenanceFee = 0,
    this.areaSqFt = 0,
    this.facilities = const {},
    this.notes = '',
    required this.updatedAt,
  });

  final String id;
  final String name;
  final String location;
  final double monthlyRent;
  final double deposit;
  final double maintenanceFee;
  final double areaSqFt;
  final Set<PropertyFacility> facilities;
  final String notes;
  final DateTime updatedAt;

  double get monthlyTotal => monthlyRent + maintenanceFee;

  double get moveInCost => monthlyTotal + deposit;

  double? get costPerSqFt => areaSqFt > 0 ? monthlyTotal / areaSqFt : null;

  int get facilityCount => facilities.length;

  /// Facilities per ₹10,000 monthly cost (higher means better value).
  double get valueScore {
    if (monthlyTotal <= 0) return facilityCount.toDouble();
    return (facilityCount * 10000) / monthlyTotal;
  }

  static PropertyOption? cheapestMonthly(List<PropertyOption> options) {
    if (options.isEmpty) return null;
    return options.reduce(
      (best, item) => item.monthlyTotal < best.monthlyTotal ? item : best,
    );
  }

  static PropertyOption? mostFacilities(List<PropertyOption> options) {
    if (options.isEmpty) return null;
    return options.reduce(
      (best, item) => item.facilityCount > best.facilityCount ? item : best,
    );
  }

  static PropertyOption? bestValue(List<PropertyOption> options) {
    if (options.isEmpty) return null;
    return options.reduce((best, item) {
      if (item.valueScore > best.valueScore) return item;
      if (item.valueScore == best.valueScore &&
          item.monthlyTotal < best.monthlyTotal) {
        return item;
      }
      return best;
    });
  }

  PropertyOption copyWith({
    String? id,
    String? name,
    String? location,
    double? monthlyRent,
    double? deposit,
    double? maintenanceFee,
    double? areaSqFt,
    Set<PropertyFacility>? facilities,
    String? notes,
    DateTime? updatedAt,
  }) {
    return PropertyOption(
      id: id ?? this.id,
      name: name ?? this.name,
      location: location ?? this.location,
      monthlyRent: monthlyRent ?? this.monthlyRent,
      deposit: deposit ?? this.deposit,
      maintenanceFee: maintenanceFee ?? this.maintenanceFee,
      areaSqFt: areaSqFt ?? this.areaSqFt,
      facilities: facilities ?? this.facilities,
      notes: notes ?? this.notes,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'location': location,
        'monthlyRent': monthlyRent,
        'deposit': deposit,
        'maintenanceFee': maintenanceFee,
        'areaSqFt': areaSqFt,
        'facilities': facilities.map((f) => f.name).toList(),
        'notes': notes,
        'updatedAt': updatedAt.toIso8601String(),
      };

  factory PropertyOption.fromJson(Map<String, dynamic> json) {
    final rawFacilities = json['facilities'];
    final facilities = <PropertyFacility>{};
    if (rawFacilities is List) {
      for (final raw in rawFacilities) {
        if (raw is String) {
          final parsed = PropertyFacility.tryFromName(raw);
          if (parsed != null) facilities.add(parsed);
        }
      }
    }

    return PropertyOption(
      id: json['id'] as String,
      name: json['name'] as String,
      location: (json['location'] as String?) ?? '',
      monthlyRent: (json['monthlyRent'] as num).toDouble(),
      deposit: (json['deposit'] as num?)?.toDouble() ?? 0,
      maintenanceFee: (json['maintenanceFee'] as num?)?.toDouble() ?? 0,
      areaSqFt: (json['areaSqFt'] as num?)?.toDouble() ?? 0,
      facilities: facilities,
      notes: (json['notes'] as String?) ?? '',
      updatedAt: DateTime.parse(json['updatedAt'] as String),
    );
  }

  static String encodeList(List<PropertyOption> items) =>
      jsonEncode(items.map((item) => item.toJson()).toList());

  static List<PropertyOption> decodeList(String raw) {
    final decoded = jsonDecode(raw);
    if (decoded is! List) return const [];
    return decoded
        .whereType<Map<String, dynamic>>()
        .map(PropertyOption.fromJson)
        .toList();
  }
}
