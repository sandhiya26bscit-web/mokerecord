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

enum DocumentExpiryStatus {
  noExpiry('No Expiry'),
  active('Valid'),
  expiringSoon('Renew Soon'),
  expired('Expired');

  const DocumentExpiryStatus(this.label);

  final String label;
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
    this.expiresAt,
    this.renewReminderDays = 30,
  });

  final String id;
  final String title;
  final VaultCategory category;
  final String fileName;
  final String filePath;
  final String notes;
  final String? imageBase64;
  final DateTime addedAt;
  final DateTime? expiresAt;
  final int renewReminderDays;

  static DateTime dateOnly(DateTime value) =>
      DateTime(value.year, value.month, value.day);

  int? daysUntilExpiry({DateTime? from}) {
    if (expiresAt == null) return null;
    final today = dateOnly(from ?? DateTime.now());
    final expiry = dateOnly(expiresAt!);
    return expiry.difference(today).inDays;
  }

  DocumentExpiryStatus expiryStatus({DateTime? from}) {
    final remaining = daysUntilExpiry(from: from);
    if (remaining == null) return DocumentExpiryStatus.noExpiry;
    if (remaining < 0) return DocumentExpiryStatus.expired;
    if (remaining <= renewReminderDays) {
      return DocumentExpiryStatus.expiringSoon;
    }
    return DocumentExpiryStatus.active;
  }

  bool needsRenewalNotification({DateTime? from}) {
    final status = expiryStatus(from: from);
    return status == DocumentExpiryStatus.expired ||
        status == DocumentExpiryStatus.expiringSoon;
  }

  String expiryLabel({DateTime? from}) {
    final remaining = daysUntilExpiry(from: from);
    if (remaining == null) return '';
    if (remaining < 0) {
      final overdue = -remaining;
      return overdue == 1
          ? 'Expired 1 day ago'
          : 'Expired $overdue days ago';
    }
    if (remaining == 0) return 'Expires today';
    if (remaining == 1) return 'Expires in 1 day';
    if (remaining <= renewReminderDays) return 'Renew in $remaining days';
    return 'Valid · $remaining days left';
  }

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
    DateTime? expiresAt,
    bool clearExpiresAt = false,
    int? renewReminderDays,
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
      expiresAt: clearExpiresAt ? null : (expiresAt ?? this.expiresAt),
      renewReminderDays: renewReminderDays ?? this.renewReminderDays,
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
        if (expiresAt != null) 'expiresAt': dateOnly(expiresAt!).toIso8601String(),
        'renewReminderDays': renewReminderDays,
      };

  factory VaultDocument.fromJson(Map<String, dynamic> json) {
    final rawExpiresAt = json['expiresAt'] as String?;
    return VaultDocument(
      id: json['id'] as String,
      title: json['title'] as String,
      category: VaultCategory.fromName(json['category'] as String?),
      fileName: (json['fileName'] as String?) ?? '',
      filePath: (json['filePath'] as String?) ?? '',
      notes: (json['notes'] as String?) ?? '',
      imageBase64: json['imageBase64'] as String?,
      addedAt: DateTime.parse(json['addedAt'] as String),
      expiresAt: rawExpiresAt != null ? DateTime.parse(rawExpiresAt) : null,
      renewReminderDays: (json['renewReminderDays'] as num?)?.toInt() ?? 30,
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
