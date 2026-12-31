import 'package:shared_preferences/shared_preferences.dart';

import '../models/complaint_ticket.dart';

class ComplaintStorage {
  const ComplaintStorage();

  static const storageKey = 'complaint_tickets_v1';

  Future<List<ComplaintTicket>> loadComplaints() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(storageKey);
    if (raw == null || raw.isEmpty) return [];
    try {
      return ComplaintTicket.decodeList(raw);
    } on FormatException {
      return [];
    } on TypeError {
      return [];
    }
  }

  Future<void> saveComplaints(List<ComplaintTicket> complaints) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      storageKey,
      ComplaintTicket.encodeList(complaints),
    );
  }
}
