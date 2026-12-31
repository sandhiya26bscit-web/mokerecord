import 'package:shared_preferences/shared_preferences.dart';

import '../models/rental_library_entry.dart';

class RentalLibraryStorage {
  const RentalLibraryStorage();

  static const bookmarksStorageKey = 'rental_library_bookmarks_v1';
  static const customEntriesStorageKey = 'rental_library_custom_v1';

  Future<Set<String>> loadBookmarks() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getStringList(bookmarksStorageKey);
    return raw != null ? raw.toSet() : <String>{};
  }

  Future<void> saveBookmarks(Set<String> ids) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(bookmarksStorageKey, ids.toList());
  }

  Future<List<RentalLibraryEntry>> loadCustomEntries() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(customEntriesStorageKey);
    if (raw == null || raw.isEmpty) return [];
    try {
      return RentalLibraryEntry.decodeList(raw);
    } on FormatException {
      return [];
    } on TypeError {
      return [];
    }
  }

  Future<void> saveCustomEntries(List<RentalLibraryEntry> entries) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      customEntriesStorageKey,
      RentalLibraryEntry.encodeList(entries),
    );
  }
}
