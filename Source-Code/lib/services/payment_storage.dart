import 'package:shared_preferences/shared_preferences.dart';

import '../models/payment_schedule.dart';

class PaymentStorage {
  const PaymentStorage();

  static const storageKey = 'payment_calendar_v1';

  Future<List<PaymentEntry>> loadPayments() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(storageKey);
    if (raw == null || raw.isEmpty) return [];
    try {
      return PaymentEntry.decodeList(raw);
    } on FormatException {
      return [];
    } on TypeError {
      return [];
    }
  }

  Future<void> savePayments(List<PaymentEntry> payments) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      storageKey,
      PaymentEntry.encodeList(payments),
    );
  }
}
