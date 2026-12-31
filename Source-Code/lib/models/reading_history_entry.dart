import 'dart:convert';

import 'rental_library_entry.dart';

class ReadingHistoryEntry {
  const ReadingHistoryEntry({
    required this.entryId,
    required this.title,
    required this.kind,
    required this.topic,
    required this.viewedAt,
    this.viewCount = 1,
  });

  final String entryId;
  final String title;
  final LibraryEntryKind kind;
  final LibraryTopic topic;
  final DateTime viewedAt;
  final int viewCount;

  ReadingHistoryEntry copyWith({
    String? entryId,
    String? title,
    LibraryEntryKind? kind,
    LibraryTopic? topic,
    DateTime? viewedAt,
    int? viewCount,
  }) {
    return ReadingHistoryEntry(
      entryId: entryId ?? this.entryId,
      title: title ?? this.title,
      kind: kind ?? this.kind,
      topic: topic ?? this.topic,
      viewedAt: viewedAt ?? this.viewedAt,
      viewCount: viewCount ?? this.viewCount,
    );
  }

  Map<String, dynamic> toJson() => {
        'entryId': entryId,
        'title': title,
        'kind': kind.name,
        'topic': topic.name,
        'viewedAt': viewedAt.toIso8601String(),
        'viewCount': viewCount,
      };

  factory ReadingHistoryEntry.fromJson(Map<String, dynamic> json) {
    final parsedCount = (json['viewCount'] as num?)?.toInt() ?? 1;
    return ReadingHistoryEntry(
      entryId: json['entryId'] as String,
      title: json['title'] as String,
      kind: LibraryEntryKind.fromName(json['kind'] as String?),
      topic: LibraryTopic.fromName(json['topic'] as String?),
      viewedAt: DateTime.parse(json['viewedAt'] as String),
      viewCount: parsedCount < 1 ? 1 : parsedCount,
    );
  }

  static String encodeList(List<ReadingHistoryEntry> items) =>
      jsonEncode(items.map((item) => item.toJson()).toList());

  static List<ReadingHistoryEntry> decodeList(String raw) {
    final decoded = jsonDecode(raw) as List<dynamic>;
    final list = decoded
        .map((e) => ReadingHistoryEntry.fromJson(e as Map<String, dynamic>))
        .toList();
    list.sort((a, b) => b.viewedAt.compareTo(a.viewedAt));
    return list;
  }
}
