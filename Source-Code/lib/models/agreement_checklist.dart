import 'dart:convert';

class SignaturePoint {
  const SignaturePoint(this.dx, this.dy);

  final double dx;
  final double dy;

  Map<String, dynamic> toJson() => {'dx': dx, 'dy': dy};

  factory SignaturePoint.fromJson(Map<String, dynamic> json) {
    return SignaturePoint(
      (json['dx'] as num).toDouble(),
      (json['dy'] as num).toDouble(),
    );
  }
}

class ChecklistItem {
  const ChecklistItem({
    required this.id,
    required this.title,
    this.notes = '',
    this.isVerified = false,
    this.verifiedBy = '',
    this.verifiedAt,
  });

  final String id;
  final String title;
  final String notes;
  final bool isVerified;
  final String verifiedBy;
  final DateTime? verifiedAt;

  ChecklistItem copyWith({
    String? id,
    String? title,
    String? notes,
    bool? isVerified,
    String? verifiedBy,
    DateTime? verifiedAt,
    bool clearVerifiedAt = false,
  }) {
    return ChecklistItem(
      id: id ?? this.id,
      title: title ?? this.title,
      notes: notes ?? this.notes,
      isVerified: isVerified ?? this.isVerified,
      verifiedBy: verifiedBy ?? this.verifiedBy,
      verifiedAt: clearVerifiedAt ? null : (verifiedAt ?? this.verifiedAt),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'notes': notes,
        'isVerified': isVerified,
        'verifiedBy': verifiedBy,
        if (verifiedAt != null) 'verifiedAt': verifiedAt!.toIso8601String(),
      };

  factory ChecklistItem.fromJson(Map<String, dynamic> json) {
    final rawVerifiedAt = json['verifiedAt'] as String?;
    return ChecklistItem(
      id: json['id'] as String,
      title: json['title'] as String,
      notes: (json['notes'] as String?) ?? '',
      isVerified: (json['isVerified'] as bool?) ?? false,
      verifiedBy: (json['verifiedBy'] as String?) ?? '',
      verifiedAt:
          rawVerifiedAt != null ? DateTime.parse(rawVerifiedAt) : null,
    );
  }
}

enum SignerRole {
  tenant('Tenant'),
  landlord('Landlord'),
  witness('Witness');

  const SignerRole(this.label);

  final String label;

  static SignerRole fromName(String? value) {
    return SignerRole.values.firstWhere(
      (role) => role.name == value,
      orElse: () => SignerRole.tenant,
    );
  }
}

class AgreementChecklist {
  const AgreementChecklist({
    required this.id,
    required this.agreementName,
    this.items = const [],
    this.signerName = '',
    this.signerRole = SignerRole.tenant,
    this.signatureStrokes = const [],
    this.signedAt,
    required this.updatedAt,
  });

  final String id;
  final String agreementName;
  final List<ChecklistItem> items;
  final String signerName;
  final SignerRole signerRole;
  final List<List<SignaturePoint>> signatureStrokes;
  final DateTime? signedAt;
  final DateTime updatedAt;

  int get totalCount => items.length;

  int get verifiedCount => items.where((item) => item.isVerified).length;

  double get progress => items.isEmpty ? 0.0 : verifiedCount / items.length;

  bool get allItemsVerified =>
      items.isNotEmpty && verifiedCount == items.length;

  bool get hasDrawnSignature =>
      signatureStrokes.any((stroke) => stroke.isNotEmpty);

  bool get isSigned =>
      signedAt != null &&
      signerName.trim().isNotEmpty &&
      hasDrawnSignature;

  bool get isVerifiedAndSigned => allItemsVerified && isSigned;

  static List<ChecklistItem> defaultItems() => const [
        ChecklistItem(
          id: 'std_1',
          title: 'Verify monthly rent, advance & fees',
          notes: 'Confirm amounts match agreed rental terms.',
        ),
        ChecklistItem(
          id: 'std_2',
          title: 'Check notice period & lock-in clause',
          notes: 'Review early termination and renewal notice terms.',
        ),
        ChecklistItem(
          id: 'std_3',
          title: 'Confirm utility & maintenance split',
          notes: 'Clarify water, electricity, internet, and repair duties.',
        ),
        ChecklistItem(
          id: 'std_4',
          title: 'Verify move-in inventory & meter readings',
          notes: 'Match fixtures and baseline utility meter readings.',
        ),
        ChecklistItem(
          id: 'std_5',
          title: 'Confirm landlord & tenant ID details',
          notes: 'Verify names, contact details, and property address.',
        ),
      ];

  AgreementChecklist copyWith({
    String? id,
    String? agreementName,
    List<ChecklistItem>? items,
    String? signerName,
    SignerRole? signerRole,
    List<List<SignaturePoint>>? signatureStrokes,
    DateTime? signedAt,
    bool clearSignedAt = false,
    DateTime? updatedAt,
  }) {
    return AgreementChecklist(
      id: id ?? this.id,
      agreementName: agreementName ?? this.agreementName,
      items: items ?? this.items,
      signerName: signerName ?? this.signerName,
      signerRole: signerRole ?? this.signerRole,
      signatureStrokes: signatureStrokes ?? this.signatureStrokes,
      signedAt: clearSignedAt ? null : (signedAt ?? this.signedAt),
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'agreementName': agreementName,
        'items': items.map((item) => item.toJson()).toList(),
        'signerName': signerName,
        'signerRole': signerRole.name,
        'signatureStrokes': signatureStrokes
            .map((stroke) => stroke.map((p) => p.toJson()).toList())
            .toList(),
        if (signedAt != null) 'signedAt': signedAt!.toIso8601String(),
        'updatedAt': updatedAt.toIso8601String(),
      };

  factory AgreementChecklist.fromJson(Map<String, dynamic> json) {
    final rawItems = json['items'];
    final items = rawItems is List
        ? rawItems
            .whereType<Map<String, dynamic>>()
            .map(ChecklistItem.fromJson)
            .toList()
        : const <ChecklistItem>[];

    final rawStrokes = json['signatureStrokes'];
    final strokes = <List<SignaturePoint>>[];
    if (rawStrokes is List) {
      for (final rawStroke in rawStrokes) {
        if (rawStroke is List) {
          strokes.add(
            rawStroke
                .whereType<Map<String, dynamic>>()
                .map(SignaturePoint.fromJson)
                .toList(),
          );
        }
      }
    }

    final rawSignedAt = json['signedAt'] as String?;
    return AgreementChecklist(
      id: json['id'] as String,
      agreementName: json['agreementName'] as String,
      items: items,
      signerName: (json['signerName'] as String?) ?? '',
      signerRole: SignerRole.fromName(json['signerRole'] as String?),
      signatureStrokes: strokes,
      signedAt: rawSignedAt != null ? DateTime.parse(rawSignedAt) : null,
      updatedAt: DateTime.parse(json['updatedAt'] as String),
    );
  }

  static String encodeList(List<AgreementChecklist> items) =>
      jsonEncode(items.map((item) => item.toJson()).toList());

  static List<AgreementChecklist> decodeList(String raw) {
    final decoded = jsonDecode(raw);
    if (decoded is! List) return const [];
    return decoded
        .whereType<Map<String, dynamic>>()
        .map(AgreementChecklist.fromJson)
        .toList();
  }
}
