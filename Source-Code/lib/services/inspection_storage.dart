import 'package:shared_preferences/shared_preferences.dart';

import '../models/inspection_report.dart';

class InspectionStorage {
  const InspectionStorage();

  static const storageKey = 'inspection_reports_v1';

  Future<List<InspectionReport>> loadReports() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(storageKey);
    if (raw == null || raw.isEmpty) return [];
    try {
      return InspectionReport.decodeList(raw);
    } on FormatException {
      return [];
    } on TypeError {
      return [];
    }
  }

  Future<void> saveReports(List<InspectionReport> reports) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      storageKey,
      InspectionReport.encodeList(reports),
    );
  }
}
