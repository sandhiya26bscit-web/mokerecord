import 'dart:convert';

enum VaultCategory {
  agreement('Agreement', 'Agreements'),
  receipt('Receipt', 'Receipts'),
  photo('Photo', 'Photos');

  const VaultCategory(this.singularLabel, this.pluralLabel);

  final String singularLabel;
  final String pluralLabel;

  static VaultCategory fromName(String? value) {
    return VaultCategory.values.firstWhere(
      (c) => c.name == value,
      orElse: () => VaultCategory.agreement,
    );
  }
}

class VaultDocument {
  const VaultDocument({
    required this.id,
    required this.title,
    required this.category,
    this.fileName = '',
    this.filePath = '',
    this.notes = '',
    this.imageBase64,
    required this.addedAt,
  });

  final String id;
  final String title;
  final VaultCategory category;
  final String fileName;
  final String filePath;
  final String notes;
  final String? imageBase64;
  final DateTime addedAt;

  bool matchesQuery(String query) {
    final normalized = query.trim().toLowerCase();
    if (normalized.isEmpty) return true;
    return title.toLowerCase().contains(normalized) ||
        fileName.toLowerCase().contains(normalized) ||
        notes.toLowerCase().contains(normalized) ||
        category.singularLabel.toLowerCase().contains(normalized);
  }

  VaultDocument copyWith({
    String? id,
    String? title,
    VaultCategory? category,
    String? fileName,
    String? filePath,
    String? notes,
    String? imageBase64,
    DateTime? addedAt,
  }) {
    return VaultDocument(
      id: id ?? this.id,
      title: title ?? this.title,
      category: category ?? this.category,
      fileName: fileName ?? this.fileName,
      filePath: filePath ?? this.filePath,
      notes: notes ?? this.notes,
      imageBase64: imageBase64 ?? this.imageBase64,
      addedAt: addedAt ?? this.addedAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'category': category.name,
        'fileName': fileName,
        'filePath': filePath,
        'notes': notes,
        if (imageBase64 != null) 'imageBase64': imageBase64,
        'addedAt': addedAt.toIso8601String(),
      };

  factory VaultDocument.fromJson(Map<String, dynamic> json) {
    return VaultDocument(
      id: json['id'] as String,
      title: json['title'] as String,
      category: VaultCategory.fromName(json['category'] as String?),
      fileName: (json['fileName'] as String?) ?? '',
      filePath: (json['filePath'] as String?) ?? '',
      notes: (json['notes'] as String?) ?? '',
      imageBase64: json['imageBase64'] as String?,
      addedAt: DateTime.parse(json['addedAt'] as String),
    );
  }

  static String encodeList(List<VaultDocument> items) =>
      jsonEncode(items.map((item) => item.toJson()).toList());

  static List<VaultDocument> decodeList(String raw) {
    final decoded = jsonDecode(raw);
    if (decoded is! List) return const [];
    return decoded
        .whereType<Map<String, dynamic>>()
        .map(VaultDocument.fromJson)
        .toList();
  }
}
