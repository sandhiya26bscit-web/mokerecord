import 'payment_schedule.dart';
import 'repair_record.dart';
import 'shared_expense.dart';
import 'utility_bill.dart';

enum ExpenseAnalyticsCategory {
  rent('Rent'),
  utilities('Utilities'),
  shared('Shared Bills'),
  repairs('Repairs');

  const ExpenseAnalyticsCategory(this.label);

  final String label;
}

class MonthlyExpenseSummary {
  const MonthlyExpenseSummary({
    required this.month,
    this.rentTotal = 0,
    this.utilitiesTotal = 0,
    this.sharedTotal = 0,
    this.repairsTotal = 0,
  });

  final DateTime month;
  final double rentTotal;
  final double utilitiesTotal;
  final double sharedTotal;
  final double repairsTotal;

  double get total => rentTotal + utilitiesTotal + sharedTotal + repairsTotal;

  String get monthKey {
    final y = month.year.toString().padLeft(4, '0');
    final m = month.month.toString().padLeft(2, '0');
    return '$y-$m';
  }

  String get shortLabel {
    const names = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return names[month.month - 1];
  }

  double amountFor(ExpenseAnalyticsCategory category) => switch (category) {
        ExpenseAnalyticsCategory.rent => rentTotal,
        ExpenseAnalyticsCategory.utilities => utilitiesTotal,
        ExpenseAnalyticsCategory.shared => sharedTotal,
        ExpenseAnalyticsCategory.repairs => repairsTotal,
      };
}

class ExpenseAnalyticsReport {
  const ExpenseAnalyticsReport({required this.months});

  final List<MonthlyExpenseSummary> months;

  double get totalSpend => months.fold(0.0, (sum, m) => sum + m.total);

  double get averageMonthlySpend =>
      months.isEmpty ? 0.0 : totalSpend / months.length;

  MonthlyExpenseSummary? get highestMonth {
    if (months.isEmpty || totalSpend <= 0) return null;
    return months.reduce(
      (best, item) => item.total > best.total ? item : best,
    );
  }

  double get maxMonthlyTotal {
    var maxVal = 0.0;
    for (final m in months) {
      if (m.total > maxVal) maxVal = m.total;
    }
    return maxVal;
  }

  Map<ExpenseAnalyticsCategory, double> get categoryTotals => {
        for (final category in ExpenseAnalyticsCategory.values)
          category: months.fold(0.0, (sum, m) => sum + m.amountFor(category)),
      };

  Map<ExpenseAnalyticsCategory, double> get categoryPercentages {
    final total = totalSpend;
    final totals = categoryTotals;
    return {
      for (final category in ExpenseAnalyticsCategory.values)
        category: total <= 0 ? 0.0 : (totals[category]! / total) * 100,
    };
  }

  static DateTime monthStart(DateTime date) =>
      DateTime(date.year, date.month, 1);

  static ExpenseAnalyticsReport buildReport({
    required DateTime referenceDate,
    int monthCount = 6,
    List<PaymentEntry> payments = const [],
    List<UtilityBill> utilityBills = const [],
    List<UtilityPaymentRecord> utilityHistory = const [],
    List<SharedExpense> sharedExpenses = const [],
    List<RepairRecord> repairs = const [],
  }) {
    final count = monthCount < 1 ? 1 : monthCount;
    final endMonth = monthStart(referenceDate);
    final windowMonths = <DateTime>[
      for (var i = count - 1; i >= 0; i--)
        DateTime(endMonth.year, endMonth.month - i, 1),
    ];

    final rentMap = <DateTime, double>{};
    final utilitiesMap = <DateTime, double>{};
    final sharedMap = <DateTime, double>{};
    final repairsMap = <DateTime, double>{};

    void addTo(Map<DateTime, double> target, DateTime date, double amount) {
      if (amount <= 0) return;
      final key = monthStart(date);
      target[key] = (target[key] ?? 0.0) + amount;
    }

    for (final payment in payments) {
      if (!payment.isPaid) continue;
      final date = payment.paidAt ?? payment.dueDate;
      switch (payment.category) {
        case PaymentCategory.rent:
          addTo(rentMap, date, payment.amount);
        case PaymentCategory.utilities:
        case PaymentCategory.internet:
          addTo(utilitiesMap, date, payment.amount);
        case PaymentCategory.maintenance:
          addTo(repairsMap, date, payment.amount);
        case PaymentCategory.other:
          addTo(sharedMap, date, payment.amount);
      }
    }

    final paidBillIdsInHistory = <String>{};
    for (final record in utilityHistory) {
      paidBillIdsInHistory.add(record.billId);
      addTo(utilitiesMap, record.paidAt, record.amount);
    }

    for (final bill in utilityBills) {
      if (bill.isPaid && !paidBillIdsInHistory.contains(bill.id)) {
        addTo(utilitiesMap, bill.paidAt ?? bill.dueDate, bill.amount);
      }
    }

    for (final expense in sharedExpenses) {
      addTo(sharedMap, expense.createdAt, expense.amount);
    }

    for (final repair in repairs) {
      if (repair.status == RepairStatus.completed) {
        addTo(repairsMap, repair.completedAt ?? repair.recordedAt, repair.cost);
      }
    }

    final summaries = [
      for (final m in windowMonths)
        MonthlyExpenseSummary(
          month: m,
          rentTotal: rentMap[m] ?? 0.0,
          utilitiesTotal: utilitiesMap[m] ?? 0.0,
          sharedTotal: sharedMap[m] ?? 0.0,
          repairsTotal: repairsMap[m] ?? 0.0,
        ),
    ];

    return ExpenseAnalyticsReport(months: summaries);
  }
}
