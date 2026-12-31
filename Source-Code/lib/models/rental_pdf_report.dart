import 'dart:convert';
import 'dart:typed_data';

enum PdfReportSection {
  agreements('Agreements & Alerts'),
  payments('Payment Calendar'),
  utilities('Utility Bills & History'),
  sharedExpenses('Shared Expenses'),
  inspections('House Inspections'),
  repairs('Repairs & Tasks'),
  complaints('Complaints & Tracking'),
  documents('Document Vault'),
  budgets('Rental Budgets'),
  analytics('Expense Analytics');

  const PdfReportSection(this.label);

  final String label;

  static PdfReportSection? tryFromName(String? value) {
    if (value == null) return null;
    for (final s in PdfReportSection.values) {
      if (s.name == value) return s;
    }
    return null;
  }
}

class PdfExportResult {
  const PdfExportResult({
    required this.fileName,
    required this.savedPath,
    required this.bytes,
    required this.sectionCounts,
    required this.previewLines,
    required this.generatedAt,
  });

  final String fileName;
  final String savedPath;
  final Uint8List bytes;
  final Map<PdfReportSection, int> sectionCounts;
  final List<String> previewLines;
  final DateTime generatedAt;

  int get sizeBytes => bytes.length;

  int get totalRecords =>
      sectionCounts.values.fold(0, (sum, count) => sum + count);
}

class PdfExportHistoryItem {
  const PdfExportHistoryItem({
    required this.id,
    required this.fileName,
    required this.filePath,
    required this.sizeBytes,
    required this.recordCount,
    required this.sections,
    required this.exportedAt,
  });

  final String id;
  final String fileName;
  final String filePath;
  final int sizeBytes;
  final int recordCount;
  final List<PdfReportSection> sections;
  final DateTime exportedAt;

  Map<String, dynamic> toJson() => {
        'id': id,
        'fileName': fileName,
        'filePath': filePath,
        'sizeBytes': sizeBytes,
        'recordCount': recordCount,
        'sections': sections.map((s) => s.name).toList(),
        'exportedAt': exportedAt.toIso8601String(),
      };

  factory PdfExportHistoryItem.fromJson(Map<String, dynamic> json) {
    final rawSections = json['sections'];
    final parsedSections = <PdfReportSection>[];
    if (rawSections is List) {
      for (final item in rawSections) {
        if (item is String) {
          final parsed = PdfReportSection.tryFromName(item);
          if (parsed != null) parsedSections.add(parsed);
        }
      }
    }
    return PdfExportHistoryItem(
      id: json['id'] as String,
      fileName: json['fileName'] as String,
      filePath: json['filePath'] as String,
      sizeBytes: (json['sizeBytes'] as num).toInt(),
      recordCount: (json['recordCount'] as num).toInt(),
      sections: parsedSections,
      exportedAt: DateTime.parse(json['exportedAt'] as String),
    );
  }

  static String encodeList(List<PdfExportHistoryItem> items) =>
      jsonEncode(items.map((item) => item.toJson()).toList());

  static List<PdfExportHistoryItem> decodeList(String raw) {
    final decoded = jsonDecode(raw);
    if (decoded is! List) return const [];
    return decoded
        .whereType<Map<String, dynamic>>()
        .map(PdfExportHistoryItem.fromJson)
        .toList();
  }
}
