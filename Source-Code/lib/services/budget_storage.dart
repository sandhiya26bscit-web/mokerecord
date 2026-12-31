import 'package:shared_preferences/shared_preferences.dart';

import '../models/rental_budget.dart';

class BudgetStorage {
  const BudgetStorage();

  static const storageKey = 'rental_budgets_v1';

  Future<List<RentalBudget>> loadBudgets() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(storageKey);
    if (raw == null || raw.isEmpty) return [];
    try {
      return RentalBudget.decodeList(raw);
    } on FormatException {
      return [];
    } on TypeError {
      return [];
    }
  }

  Future<void> saveBudgets(List<RentalBudget> budgets) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      storageKey,
      RentalBudget.encodeList(budgets),
    );
  }
}
