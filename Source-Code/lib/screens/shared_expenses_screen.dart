import 'package:material_ui/material_ui.dart';

import '../models/rental_agreement.dart';
import '../models/shared_expense.dart';
import '../services/expense_storage.dart';

enum _ExpenseFilter { all, unsettled, settled }

class SharedExpensesScreen extends StatefulWidget {
  const SharedExpensesScreen({
    super.key,
    this.storage = const ExpenseStorage(),
    this.clock,
  });

  final ExpenseStorage storage;
  final DateTime Function()? clock;

  @override
  State<SharedExpensesScreen> createState() => _SharedExpensesScreenState();
}

class _SharedExpensesScreenState extends State<SharedExpensesScreen> {
  List<SharedExpense> _expenses = [];
  bool _loading = true;
  _ExpenseFilter _filter = _ExpenseFilter.all;

  DateTime get _now => (widget.clock ?? DateTime.now)();

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final loaded = await widget.storage.loadExpenses();
    if (!mounted) return;
    setState(() {
      _expenses = _sorted(loaded);
      _loading = false;
    });
  }

  List<SharedExpense> _sorted(List<SharedExpense> items) {
    final copy = List<SharedExpense>.from(items);
    copy.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return copy;
  }

  Future<void> _persist(List<SharedExpense> next) async {
    final sorted = _sorted(next);
    setState(() => _expenses = sorted);
    await widget.storage.saveExpenses(sorted);
  }

  Future<void> _addExpense() async {
    final created = await showDialog<SharedExpense>(
      context: context,
      builder: (_) => _AddExpenseDialog(now: _now),
    );
    if (created == null) return;
    await _persist([..._expenses, created]);
  }

  Future<void> _toggleSettled(SharedExpense expense) async {
    final next = _expenses
        .map(
          (item) => item.id == expense.id
              ? item.copyWith(settled: !item.settled)
              : item,
        )
        .toList();
    await _persist(next);
  }

  Future<void> _deleteExpense(SharedExpense expense) async {
    final next = _expenses.where((item) => item.id != expense.id).toList();
    await _persist(next);
  }

  List<SharedExpense> _visibleExpenses() {
    switch (_filter) {
      case _ExpenseFilter.all:
        return _expenses;
      case _ExpenseFilter.unsettled:
        return _expenses.where((e) => !e.settled).toList();
      case _ExpenseFilter.settled:
        return _expenses.where((e) => e.settled).toList();
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final visible = _visibleExpenses();

    final totalSpent = _expenses.fold(0.0, (sum, e) => sum + e.amount);
    final unsettledTotal = _expenses
        .where((e) => !e.settled)
        .fold(0.0, (sum, e) => sum + e.amount);
    final settlements = SharedExpense.calculateSettlements(_expenses);
    final unsettledCount = _expenses.where((e) => !e.settled).length;
    final settledCount = _expenses.length - unsettledCount;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Shared Expenses'),
      ),
      floatingActionButton: FloatingActionButton.extended(
        key: const Key('add_expense_fab'),
        onPressed: _addExpense,
        icon: const Icon(Icons.add),
        label: const Text('Add Expense'),
      ),
      body: SafeArea(
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : ListView(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 96),
                children: [
                  _ExpenseSummaryCard(
                    totalSpent: totalSpent,
                    unsettledTotal: unsettledTotal,
                    settlementCount: settlements.length,
                  ),
                  if (settlements.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    _SettlementsCard(settlements: settlements),
                  ],
                  const SizedBox(height: 16),
                  if (_expenses.isNotEmpty) ...[
                    Wrap(
                      spacing: 8,
                      children: [
                        FilterChip(
                          key: const Key('expense_filter_all'),
                          label: Text('All (${_expenses.length})'),
                          selected: _filter == _ExpenseFilter.all,
                          onSelected: (_) =>
                              setState(() => _filter = _ExpenseFilter.all),
                        ),
                        FilterChip(
                          key: const Key('expense_filter_unsettled'),
                          label: Text('Unsettled ($unsettledCount)'),
                          selected: _filter == _ExpenseFilter.unsettled,
                          onSelected: (_) => setState(
                            () => _filter = _ExpenseFilter.unsettled,
                          ),
                        ),
                        FilterChip(
                          key: const Key('expense_filter_settled'),
                          label: Text('Settled ($settledCount)'),
                          selected: _filter == _ExpenseFilter.settled,
                          onSelected: (_) =>
                              setState(() => _filter = _ExpenseFilter.settled),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                  ],
                  if (visible.isEmpty)
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          children: [
                            Icon(
                              Icons.receipt_outlined,
                              size: 40,
                              color: colors.primary,
                            ),
                            const SizedBox(height: 12),
                            Text(
                              _expenses.isEmpty
                                  ? 'No shared expenses yet'
                                  : 'No expenses match this filter',
                              style: textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 6),
                            Text(
                              _expenses.isEmpty
                                  ? 'Log utilities, internet, groceries, or cleaning bills and split them automatically.'
                                  : 'Switch filters to see other expenses.',
                              style: textTheme.bodyMedium?.copyWith(
                                color: colors.onSurfaceVariant,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ),
                      ),
                    )
                  else
                    for (final expense in visible) ...[
                      _SharedExpenseCard(
                        expense: expense,
                        onToggleSettled: () => _toggleSettled(expense),
                        onDelete: () => _deleteExpense(expense),
                      ),
                      const SizedBox(height: 12),
                    ],
                ],
              ),
      ),
    );
  }
}

class _ExpenseSummaryCard extends StatelessWidget {
  const _ExpenseSummaryCard({
    required this.totalSpent,
    required this.unsettledTotal,
    required this.settlementCount,
  });

  final double totalSpent;
  final double unsettledTotal;
  final int settlementCount;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Card(
      key: const Key('expense_summary_card'),
      color: colors.primaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Expanded(
              child: _SummaryMetric(
                label: 'Total Spent',
                value: '₹${totalSpent.toStringAsFixed(2)}',
                color: colors.onPrimaryContainer,
                textTheme: textTheme,
              ),
            ),
            Expanded(
              child: _SummaryMetric(
                label: 'Unsettled',
                value: '₹${unsettledTotal.toStringAsFixed(2)}',
                color: colors.onPrimaryContainer,
                textTheme: textTheme,
              ),
            ),
            Expanded(
              child: _SummaryMetric(
                label: 'Transfers',
                value: '$settlementCount',
                color: colors.onPrimaryContainer,
                textTheme: textTheme,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SummaryMetric extends StatelessWidget {
  const _SummaryMetric({
    required this.label,
    required this.value,
    required this.color,
    required this.textTheme,
  });

  final String label;
  final String value;
  final Color color;
  final TextTheme textTheme;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          value,
          style: textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w800,
            color: color,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: textTheme.labelMedium?.copyWith(color: color),
        ),
      ],
    );
  }
}

class _SettlementsCard extends StatelessWidget {
  const _SettlementsCard({required this.settlements});

  final List<SettlementTransfer> settlements;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Card(
      key: const Key('settlements_card'),
      color: colors.tertiaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.swap_horiz,
                  color: colors.onTertiaryContainer,
                ),
                const SizedBox(width: 8),
                Text(
                  'Suggested Settlements',
                  style: textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: colors.onTertiaryContainer,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            for (final transfer in settlements)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 3),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '${transfer.from} → ${transfer.to}',
                      style: textTheme.bodyMedium?.copyWith(
                        color: colors.onTertiaryContainer,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      '₹${transfer.amount.toStringAsFixed(2)}',
                      style: textTheme.bodyMedium?.copyWith(
                        color: colors.onTertiaryContainer,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _SharedExpenseCard extends StatelessWidget {
  const _SharedExpenseCard({
    required this.expense,
    required this.onToggleSettled,
    required this.onDelete,
  });

  final SharedExpense expense;
  final VoidCallback onToggleSettled;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final shares = expense.shareBreakdown();

    final splitSummary = expense.splitMode == SplitMode.equal
        ? 'Equal split (${expense.participants.length}) · ₹${expense.perPersonEqualShare.toStringAsFixed(2)} each'
        : shares.entries
            .map((e) => '${e.key}: ₹${e.value.toStringAsFixed(2)}')
            .join(' · ');

    return Card(
      key: Key('expense_card_${expense.id}'),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        expense.title,
                        style: textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${expense.category.label} · Paid by ${expense.paidBy} · ${formatIsoDate(expense.createdAt)}',
                        style: textTheme.bodySmall?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      '₹${expense.amount.toStringAsFixed(2)}',
                      style: textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: colors.primary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: expense.settled
                            ? colors.secondaryContainer
                            : colors.tertiaryContainer,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        expense.settled ? 'Settled' : 'Unsettled',
                        style: textTheme.labelSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: expense.settled
                              ? colors.onSecondaryContainer
                              : colors.onTertiaryContainer,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              splitSummary,
              style: textTheme.bodySmall?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton.icon(
                  key: Key('delete_expense_${expense.id}'),
                  onPressed: onDelete,
                  icon: const Icon(Icons.delete_outline, size: 18),
                  label: const Text('Delete'),
                ),
                const SizedBox(width: 8),
                FilledButton.tonalIcon(
                  key: Key('toggle_settle_expense_${expense.id}'),
                  onPressed: onToggleSettled,
                  icon: Icon(
                    expense.settled
                        ? Icons.undo
                        : Icons.check_circle_outline,
                    size: 18,
                  ),
                  label: Text(expense.settled ? 'Reopen' : 'Mark Settled'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _AddExpenseDialog extends StatefulWidget {
  const _AddExpenseDialog({required this.now});

  final DateTime now;

  @override
  State<_AddExpenseDialog> createState() => _AddExpenseDialogState();
}

class _AddExpenseDialogState extends State<_AddExpenseDialog> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _amountController = TextEditingController();
  final _paidByController = TextEditingController();
  final _participantsController = TextEditingController();
  final _customSharesController = TextEditingController();

  ExpenseCategory _category = ExpenseCategory.utilities;
  SplitMode _splitMode = SplitMode.equal;

  @override
  void dispose() {
    _titleController.dispose();
    _amountController.dispose();
    _paidByController.dispose();
    _participantsController.dispose();
    _customSharesController.dispose();
    super.dispose();
  }

  List<String> _parseParticipants() {
    return _participantsController.text
        .split(',')
        .map((name) => name.trim())
        .where((name) => name.isNotEmpty)
        .toSet()
        .toList();
  }

  String? _validateCustomShares(String? value) {
    if (_splitMode != SplitMode.custom) return null;
    final participants = _parseParticipants();
    if (participants.isEmpty) {
      return 'Enter participants first';
    }
    final parts = (value ?? '')
        .split(',')
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toList();
    if (parts.length != participants.length) {
      return 'Enter ${participants.length} comma-separated shares';
    }
    final parsed = <double>[];
    for (final part in parts) {
      final numValue = double.tryParse(part);
      if (numValue == null || numValue < 0) {
        return 'Enter valid non-negative share amounts';
      }
      parsed.add(numValue);
    }
    final total = double.tryParse(_amountController.text.trim());
    if (total != null) {
      final sum = parsed.fold(0.0, (a, b) => a + b);
      if ((sum - total).abs() > 0.05) {
        return 'Shares must sum to ₹${total.toStringAsFixed(2)}';
      }
    }
    return null;
  }

  void _save() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final participants = _parseParticipants();
    final amount = double.parse(_amountController.text.trim());

    final customShares = <String, double>{};
    if (_splitMode == SplitMode.custom) {
      final shareValues = _customSharesController.text
          .split(',')
          .map((s) => double.parse(s.trim()))
          .toList();
      for (var i = 0; i < participants.length; i++) {
        customShares[participants[i]] = shareValues[i];
      }
    }

    final expense = SharedExpense(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      title: _titleController.text.trim(),
      category: _category,
      amount: amount,
      paidBy: _paidByController.text.trim(),
      participants: participants,
      splitMode: _splitMode,
      customShares: customShares,
      createdAt: widget.now,
    );
    Navigator.of(context).pop(expense);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Add Shared Expense'),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                key: const Key('expense_title_field'),
                controller: _titleController,
                decoration: const InputDecoration(
                  labelText: 'Expense title',
                  hintText: 'e.g. Electricity Bill',
                  border: OutlineInputBorder(),
                ),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Enter a title' : null,
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<ExpenseCategory>(
                key: const Key('expense_category_field'),
                initialValue: _category,
                decoration: const InputDecoration(
                  labelText: 'Category',
                  border: OutlineInputBorder(),
                ),
                items: [
                  for (final c in ExpenseCategory.values)
                    DropdownMenuItem(value: c, child: Text(c.label)),
                ],
                onChanged: (value) {
                  if (value != null) setState(() => _category = value);
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                key: const Key('expense_amount_field'),
                controller: _amountController,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(
                  labelText: 'Amount',
                  prefixText: '₹ ',
                  border: OutlineInputBorder(),
                ),
                validator: (v) {
                  final parsed = double.tryParse((v ?? '').trim());
                  if (parsed == null || parsed <= 0) {
                    return 'Enter an amount greater than 0';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                key: const Key('expense_paid_by_field'),
                controller: _paidByController,
                decoration: const InputDecoration(
                  labelText: 'Paid by',
                  hintText: 'e.g. Alice',
                  border: OutlineInputBorder(),
                ),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Enter payer name' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                key: const Key('expense_participants_field'),
                controller: _participantsController,
                decoration: const InputDecoration(
                  labelText: 'Split among (comma-separated)',
                  hintText: 'e.g. Alice, Bob, Carol',
                  border: OutlineInputBorder(),
                ),
                validator: (_) =>
                    _parseParticipants().isEmpty ? 'Enter at least 1 person' : null,
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<SplitMode>(
                key: const Key('expense_split_mode_field'),
                initialValue: _splitMode,
                decoration: const InputDecoration(
                  labelText: 'Split mode',
                  border: OutlineInputBorder(),
                ),
                items: [
                  for (final m in SplitMode.values)
                    DropdownMenuItem(value: m, child: Text(m.label)),
                ],
                onChanged: (value) {
                  if (value != null) setState(() => _splitMode = value);
                },
              ),
              if (_splitMode == SplitMode.custom) ...[
                const SizedBox(height: 12),
                TextFormField(
                  key: const Key('expense_custom_shares_field'),
                  controller: _customSharesController,
                  decoration: const InputDecoration(
                    labelText: 'Custom shares (comma-separated)',
                    hintText: 'e.g. 600, 400',
                    border: OutlineInputBorder(),
                  ),
                  validator: _validateCustomShares,
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          key: const Key('save_expense_button'),
          onPressed: _save,
          child: const Text('Save'),
        ),
      ],
    );
  }
}
