import 'package:shared_preferences/shared_preferences.dart';

import '../models/tenant_feedback.dart';

class TenantFeedbackStorage {
  const TenantFeedbackStorage();

  static const storageKey = 'tenant_feedback_v1';

  Future<List<TenantFeedback>> loadFeedbacks() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(storageKey);
    if (raw == null || raw.isEmpty) return [];
    try {
      return TenantFeedback.decodeList(raw);
    } on FormatException {
      return [];
    } on TypeError {
      return [];
    }
  }

  Future<void> saveFeedbacks(List<TenantFeedback> items) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      storageKey,
      TenantFeedback.encodeList(items),
    );
  }
}
