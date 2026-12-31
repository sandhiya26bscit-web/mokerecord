import '../models/expense_analytics.dart';
import 'expense_storage.dart';
import 'payment_storage.dart';
import 'repair_storage.dart';
import 'utility_storage.dart';

class ExpenseAnalyticsService {
  const ExpenseAnalyticsService({
    this.paymentStorage = const PaymentStorage(),
    this.utilityStorage = const UtilityStorage(),
    this.expenseStorage = const ExpenseStorage(),
    this.repairStorage = const RepairStorage(),
  });

  final PaymentStorage paymentStorage;
  final UtilityStorage utilityStorage;
  final ExpenseStorage expenseStorage;
  final RepairStorage repairStorage;

  Future<ExpenseAnalyticsReport> loadReport({
    DateTime? referenceDate,
    int monthCount = 6,
  }) async {
    final payments = await paymentStorage.loadPayments();
    final utilityBills = await utilityStorage.loadBills();
    final utilityHistory = await utilityStorage.loadHistory();
    final sharedExpenses = await expenseStorage.loadExpenses();
    final repairs = await repairStorage.loadRepairs();

    return ExpenseAnalyticsReport.buildReport(
      referenceDate: referenceDate ?? DateTime.now(),
      monthCount: monthCount,
      payments: payments,
      utilityBills: utilityBills,
      utilityHistory: utilityHistory,
      sharedExpenses: sharedExpenses,
      repairs: repairs,
    );
  }
}
