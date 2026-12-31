import 'package:shared_preferences/shared_preferences.dart';

import '../models/repair_record.dart';

class RepairStorage {
  const RepairStorage();

  static const storageKey = 'repair_records_v1';

  Future<List<RepairRecord>> loadRepairs() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(storageKey);
    if (raw == null || raw.isEmpty) return [];
    try {
      return RepairRecord.decodeList(raw);
    } on FormatException {
      return [];
    } on TypeError {
      return [];
    }
  }

  Future<void> saveRepairs(List<RepairRecord> repairs) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      storageKey,
      RepairRecord.encodeList(repairs),
    );
  }
}
