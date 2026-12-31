import 'package:shared_preferences/shared_preferences.dart';

import '../models/reading_history_entry.dart';
import '../models/rental_library_entry.dart';

class ReadingHistoryStorage {
  const ReadingHistoryStorage();

  static const storageKey = 'rental_reading_history_v1';
  static const int maxHistoryEntries = 30;

  Future<List<ReadingHistoryEntry>> loadHistory() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(storageKey);
    if (raw == null || raw.isEmpty) return [];
    try {
      return ReadingHistoryEntry.decodeList(raw);
    } on FormatException {
      return [];
    } on TypeError {
      return [];
    }
  }

  Future<void> saveHistory(List<ReadingHistoryEntry> entries) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      storageKey,
      ReadingHistoryEntry.encodeList(entries),
    );
  }

  Future<List<ReadingHistoryEntry>> recordView(
    RentalLibraryEntry entry, {
    DateTime? now,
  }) async {
    final existing = await loadHistory();
    final timestamp = now ?? DateTime.now();
    final matchIndex = existing.indexWhere((item) => item.entryId == entry.id);
    final updatedItem = ReadingHistoryEntry(
      entryId: entry.id,
      title: entry.title,
      kind: entry.kind,
      topic: entry.topic,
      viewedAt: timestamp,
      viewCount: matchIndex >= 0 ? existing[matchIndex].viewCount + 1 : 1,
    );

    final next = <ReadingHistoryEntry>[
      updatedItem,
      for (var i = 0; i < existing.length; i++)
        if (i != matchIndex) existing[i],
    ];
    final capped = next.length > maxHistoryEntries
        ? next.sublist(0, maxHistoryEntries)
        : next;
    await saveHistory(capped);
    return capped;
  }

  Future<List<ReadingHistoryEntry>> removeEntry(String entryId) async {
    final existing = await loadHistory();
    final next = existing.where((item) => item.entryId != entryId).toList();
    await saveHistory(next);
    return next;
  }

  Future<void> clearHistory() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(storageKey);
  }

  static List<LibraryTopic> extractRecentTopics(
    List<ReadingHistoryEntry> history,
  ) {
    final seen = <LibraryTopic>{};
    final topics = <LibraryTopic>[];
    for (final item in history) {
      if (seen.add(item.topic)) {
        topics.add(item.topic);
      }
    }
    return topics;
  }
}
