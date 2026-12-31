import 'package:shared_preferences/shared_preferences.dart';

import '../models/utility_bill.dart';

class UtilityStorage {
  const UtilityStorage();

  static const billsStorageKey = 'utility_bills_v1';
  static const historyStorageKey = 'utility_payment_history_v1';

  Future<List<UtilityBill>> loadBills() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(billsStorageKey);
    if (raw == null || raw.isEmpty) return [];
    try {
      return UtilityBill.decodeList(raw);
    } on FormatException {
      return [];
    } on TypeError {
      return [];
    }
  }

  Future<void> saveBills(List<UtilityBill> bills) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      billsStorageKey,
      UtilityBill.encodeList(bills),
    );
  }

  Future<List<UtilityPaymentRecord>> loadHistory() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(historyStorageKey);
    if (raw == null || raw.isEmpty) return [];
    try {
      return UtilityPaymentRecord.decodeList(raw);
    } on FormatException {
      return [];
    } on TypeError {
      return [];
    }
  }

  Future<void> saveHistory(List<UtilityPaymentRecord> history) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      historyStorageKey,
      UtilityPaymentRecord.encodeList(history),
    );
  }
}

