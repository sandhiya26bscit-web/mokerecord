import 'dart:convert';

enum InspectionType {
  moveIn('Move-In'),
  moveOut('Move-Out'),
  routine('Routine');

  const InspectionType(this.label);

  final String label;

  static InspectionType fromName(String? value) {
    return InspectionType.values.firstWhere(
      (t) => t.name == value,
      orElse: () => InspectionType.moveIn,
    );
  }
}

enum DamageSeverity {
  none('No Damage', 0),
  minor('Minor', 1),
  moderate('Moderate', 2),
  major('Major', 3);

  const DamageSeverity(this.label, this.rank);

  final String label;
  final int rank;

  static DamageSeverity fromName(String? value) {
    return DamageSeverity.values.firstWhere(
      (s) => s.name == value,
      orElse: () => DamageSeverity.none,
    );
  }
}

class InspectionPhoto {
  const InspectionPhoto({
    required this.id,
    required this.label,
    this.fileName = '',
    this.imageBase64,
  });

  final String id;
  final String label;
  final String fileName;
  final String? imageBase64;

  Map<String, dynamic> toJson() => {
        'id': id,
        'label': label,
        'fileName': fileName,
        if (imageBase64 != null) 'imageBase64': imageBase64,
      };

  factory InspectionPhoto.fromJson(Map<String, dynamic> json) {
    return InspectionPhoto(
      id: json['id'] as String,
      label: json['label'] as String,
      fileName: (json['fileName'] as String?) ?? '',
      imageBase64: json['imageBase64'] as String?,
    );
  }
}

class InspectionItem {
  const InspectionItem({
    required this.id,
    required this.room,
    this.severity = DamageSeverity.none,
    this.damageNotes = '',
    this.photos = const [],
  });

  final String id;
  final String room;
  final DamageSeverity severity;
  final String damageNotes;
  final List<InspectionPhoto> photos;

  bool get hasDamage => severity != DamageSeverity.none;

  InspectionItem copyWith({
    String? id,
    String? room,
    DamageSeverity? severity,
    String? damageNotes,
    List<InspectionPhoto>? photos,
  }) {
    return InspectionItem(
      id: id ?? this.id,
      room: room ?? this.room,
      severity: severity ?? this.severity,
      damageNotes: damageNotes ?? this.damageNotes,
      photos: photos ?? this.photos,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'room': room,
        'severity': severity.name,
        'damageNotes': damageNotes,
        'photos': photos.map((p) => p.toJson()).toList(),
      };

  factory InspectionItem.fromJson(Map<String, dynamic> json) {
    final rawPhotos = json['photos'];
    final photos = rawPhotos is List
        ? rawPhotos
            .whereType<Map<String, dynamic>>()
            .map(InspectionPhoto.fromJson)
            .toList()
        : const <InspectionPhoto>[];
    return InspectionItem(
      id: json['id'] as String,
      room: json['room'] as String,
      severity: DamageSeverity.fromName(json['severity'] as String?),
      damageNotes: (json['damageNotes'] as String?) ?? '',
      photos: photos,
    );
  }
}

class InspectionReport {
  const InspectionReport({
    required this.id,
    required this.propertyName,
    required this.type,
    required this.inspectedAt,
    this.generalNotes = '',
    this.items = const [],
  });

  final String id;
  final String propertyName;
  final InspectionType type;
  final DateTime inspectedAt;
  final String generalNotes;
  final List<InspectionItem> items;

  int get damageCount => items.where((item) => item.hasDamage).length;

  int get photoCount =>
      items.fold(0, (sum, item) => sum + item.photos.length);

  DamageSeverity get highestSeverity {
    var highest = DamageSeverity.none;
    for (final item in items) {
      if (item.severity.rank > highest.rank) {
        highest = item.severity;
      }
    }
    return highest;
  }

  InspectionReport copyWith({
    String? id,
    String? propertyName,
    InspectionType? type,
    DateTime? inspectedAt,
    String? generalNotes,
    List<InspectionItem>? items,
  }) {
    return InspectionReport(
      id: id ?? this.id,
      propertyName: propertyName ?? this.propertyName,
      type: type ?? this.type,
      inspectedAt: inspectedAt ?? this.inspectedAt,
      generalNotes: generalNotes ?? this.generalNotes,
      items: items ?? this.items,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'propertyName': propertyName,
        'type': type.name,
        'inspectedAt': inspectedAt.toIso8601String(),
        'generalNotes': generalNotes,
        'items': items.map((item) => item.toJson()).toList(),
      };

  factory InspectionReport.fromJson(Map<String, dynamic> json) {
    final rawItems = json['items'];
    final items = rawItems is List
        ? rawItems
            .whereType<Map<String, dynamic>>()
            .map(InspectionItem.fromJson)
            .toList()
        : const <InspectionItem>[];
    return InspectionReport(
      id: json['id'] as String,
      propertyName: json['propertyName'] as String,
      type: InspectionType.fromName(json['type'] as String?),
      inspectedAt: DateTime.parse(json['inspectedAt'] as String),
      generalNotes: (json['generalNotes'] as String?) ?? '',
      items: items,
    );
  }

  static String encodeList(List<InspectionReport> reports) =>
      jsonEncode(reports.map((report) => report.toJson()).toList());

  static List<InspectionReport> decodeList(String raw) {
    final decoded = jsonDecode(raw);
    if (decoded is! List) return const [];
    return decoded
        .whereType<Map<String, dynamic>>()
        .map(InspectionReport.fromJson)
        .toList();
  }
}
