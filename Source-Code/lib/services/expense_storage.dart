import 'package:shared_preferences/shared_preferences.dart';

import '../models/shared_expense.dart';

class ExpenseStorage {
  const ExpenseStorage();

  static const storageKey = 'shared_expenses_v1';

  Future<List<SharedExpense>> loadExpenses() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(storageKey);
    if (raw == null || raw.isEmpty) return [];
    try {
      return SharedExpense.decodeList(raw);
    } on FormatException {
      return [];
    } on TypeError {
      return [];
    }
  }

  Future<void> saveExpenses(List<SharedExpense> expenses) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      storageKey,
      SharedExpense.encodeList(expenses),
    );
  }
}
