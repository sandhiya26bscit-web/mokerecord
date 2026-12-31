import 'package:material_ui/material_ui.dart';

import '../models/rental_agreement.dart';
import '../models/rental_budget.dart';
import '../services/budget_storage.dart';
import '../services/privacy_security_service.dart';
import '../utils/formatters.dart' show formatCurrency;

enum _BudgetFilter { all, healthy, flagged }

class RentalBudgetScreen extends StatefulWidget {
  const RentalBudgetScreen({
    super.key,
    this.storage = const BudgetStorage(),
    this.clock,
  });

  final BudgetStorage storage;
  final DateTime Function()? clock;

  @override
  State<RentalBudgetScreen> createState() => _RentalBudgetScreenState();
}

class _RentalBudgetScreenState extends State<RentalBudgetScreen> {
  List<RentalBudget> _budgets = [];
  bool _loading = true;
  _BudgetFilter _filter = _BudgetFilter.all;

  DateTime get _now => (widget.clock ?? DateTime.now)();

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final loaded = await widget.storage.loadBudgets();
    if (!mounted) return;
    setState(() {
      _budgets = _sorted(loaded);
      _loading = false;
    });
  }

  List<RentalBudget> _sorted(List<RentalBudget> items) {
    final copy = List<RentalBudget>.from(items);
    copy.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    return copy;
  }

  Future<void> _persist(List<RentalBudget> next) async {
    final sorted = _sorted(next);
    setState(() => _budgets = sorted);
    await widget.storage.saveBudgets(sorted);
  }

  Future<void> _addBudget() async {
    final created = await showDialog<RentalBudget>(
      context: context,
      builder: (_) => _BudgetFormDialog(now: _now),
    );
    if (created == null) return;
    await _persist([..._budgets, created]);
  }

  Future<void> _editBudget(RentalBudget budget) async {
    final updated = await showDialog<RentalBudget>(
      context: context,
      builder: (_) => _BudgetFormDialog(now: _now, initial: budget),
    );
    if (updated == null) return;
    final next = _budgets
        .map((item) => item.id == budget.id ? updated : item)
        .toList();
    await _persist(next);
  }

  Future<void> _deleteBudget(RentalBudget budget) async {
    final next = _budgets.where((item) => item.id != budget.id).toList();
    await _persist(next);
  }

  bool _isFlagged(RentalBudget budget) =>
      budget.isOverBudget || budget.isHighHousingLoad;

  List<RentalBudget> _visibleBudgets() {
    switch (_filter) {
      case _BudgetFilter.all:
        return _budgets;
      case _BudgetFilter.healthy:
        return _budgets.where((b) => !_isFlagged(b)).toList();
      case _BudgetFilter.flagged:
        return _budgets.where(_isFlagged).toList();
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final visible = _visibleBudgets();
    final featured = _budgets.isNotEmpty ? _budgets.first : null;
    final flaggedCount = _budgets.where(_isFlagged).length;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Rental Budget Planner'),
      ),
      floatingActionButton: FloatingActionButton.extended(
        key: const Key('add_budget_fab'),
        onPressed: _addBudget,
        icon: const Icon(Icons.add),
        label: const Text('New Budget'),
      ),
      body: SafeArea(
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : ListView(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 96),
                children: [
                  if (featured != null) ...[
                    _BudgetEstimateCard(budget: featured),
                    const SizedBox(height: 16),
                    Wrap(
                      spacing: 8,
                      children: [
                        FilterChip(
                          key: const Key('budget_filter_all'),
                          label: Text('All (${_budgets.length})'),
                          selected: _filter == _BudgetFilter.all,
                          onSelected: (_) =>
                              setState(() => _filter = _BudgetFilter.all),
                        ),
                        FilterChip(
                          key: const Key('budget_filter_healthy'),
                          label: Text(
                            'On Track (${_budgets.length - flaggedCount})',
                          ),
                          selected: _filter == _BudgetFilter.healthy,
                          onSelected: (_) =>
                              setState(() => _filter = _BudgetFilter.healthy),
                        ),
                        FilterChip(
                          key: const Key('budget_filter_flagged'),
                          label: Text('High Load ($flaggedCount)'),
                          selected: _filter == _BudgetFilter.flagged,
                          onSelected: (_) =>
                              setState(() => _filter = _BudgetFilter.flagged),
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
                              Icons.account_balance_wallet_outlined,
                              size: 40,
                              color: colors.primary,
                            ),
                            const SizedBox(height: 12),
                            Text(
                              _budgets.isEmpty
                                  ? 'No rental budgets yet'
                                  : 'No budgets match this filter',
                              style: textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 6),
                            Text(
                              _budgets.isEmpty
                                  ? 'Estimate your monthly rent, utilities, internet, maintenance, and annual housing cost.'
                                  : 'Switch filters to inspect other saved budget plans.',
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
                    for (final budget in visible) ...[
                      _RentalBudgetCard(
                        budget: budget,
                        onEdit: () => _editBudget(budget),
                        onDelete: () => _deleteBudget(budget),
                      ),
                      const SizedBox(height: 12),
                    ],
                ],
              ),
      ),
    );
  }
}

class _BudgetEstimateCard extends StatelessWidget {
  const _BudgetEstimateCard({required this.budget});

  final RentalBudget budget;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final hideBalances =
        PrivacyScope.maybeOf(context)?.settings.hideSensitiveBalances ?? false;

    return Card(
      key: const Key('budget_summary_card'),
      color: colors.primaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Latest Estimate · ${budget.name}',
              style: textTheme.labelLarge?.copyWith(
                color: colors.onPrimaryContainer,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _EstimateStat(
                    label: 'Monthly',
                    value: formatCurrency(
                      budget.monthlyTotal,
                      mask: hideBalances,
                      decimals: 0,
                    ),
                    color: colors.onPrimaryContainer,
                    textTheme: textTheme,
                  ),
                ),
                Expanded(
                  child: _EstimateStat(
                    label: '6-Month',
                    value: formatCurrency(
                      budget.sixMonthEstimate,
                      mask: hideBalances,
                      decimals: 0,
                    ),
                    color: colors.onPrimaryContainer,
                    textTheme: textTheme,
                  ),
                ),
                Expanded(
                  child: _EstimateStat(
                    label: 'Annual',
                    value: formatCurrency(
                      budget.annualEstimate,
                      mask: hideBalances,
                      decimals: 0,
                    ),
                    color: colors.onPrimaryContainer,
                    textTheme: textTheme,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _EstimateStat extends StatelessWidget {
  const _EstimateStat({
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
        Text(label, style: textTheme.labelMedium?.copyWith(color: color)),
      ],
    );
  }
}

class _RentalBudgetCard extends StatelessWidget {
  const _RentalBudgetCard({
    required this.budget,
    required this.onEdit,
    required this.onDelete,
  });

  final RentalBudget budget;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final hideBalances =
        PrivacyScope.maybeOf(context)?.settings.hideSensitiveBalances ?? false;
    final breakdown = budget
        .categoryBreakdown()
        .entries
        .where((entry) => entry.value > 0)
        .toList();

    final (statusLabel, statusBg, statusFg) = budget.isOverBudget
        ? ('Over Budget', colors.errorContainer, colors.onErrorContainer)
        : budget.isHighHousingLoad
            ? (
                'High Load',
                colors.tertiaryContainer,
                colors.onTertiaryContainer,
              )
            : (
                'On Track',
                colors.secondaryContainer,
                colors.onSecondaryContainer,
              );

    return Card(
      key: Key('budget_card_${budget.id}'),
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
                        budget.name,
                        style: textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Updated ${formatIsoDate(budget.updatedAt)}',
                        style: textTheme.bodySmall?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: statusBg,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    statusLabel,
                    style: textTheme.labelSmall?.copyWith(
                      color: statusFg,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              'Monthly estimate: ${formatCurrency(budget.monthlyTotal, mask: hideBalances)}',
              style: textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w800,
                color: colors.primary,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Annual estimate: ${formatCurrency(budget.annualEstimate, mask: hideBalances)}',
              style: textTheme.bodySmall?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
            if (budget.remainingIncome != null &&
                budget.housingRatioPercent != null) ...[
              const SizedBox(height: 6),
              Text(
                budget.remainingIncome! >= 0
                    ? 'Income ratio: ${budget.housingRatioPercent!.toStringAsFixed(1)}% · Leftover: ${formatCurrency(budget.remainingIncome!, mask: hideBalances)}'
                    : 'Income ratio: ${budget.housingRatioPercent!.toStringAsFixed(1)}% · Deficit: ${formatCurrency(-budget.remainingIncome!, mask: hideBalances)}',
                style: textTheme.bodySmall?.copyWith(
                  color: budget.isOverBudget ? colors.error : colors.primary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
            if (breakdown.isNotEmpty) ...[
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  for (final entry in breakdown)
                    Chip(
                      label: Text(
                        '${entry.key}: ${formatCurrency(entry.value, mask: hideBalances, decimals: 0)}',
                      ),
                      visualDensity: VisualDensity.compact,
                    ),
                ],
              ),
            ],
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton.icon(
                  key: Key('delete_budget_${budget.id}'),
                  onPressed: onDelete,
                  icon: const Icon(Icons.delete_outline, size: 18),
                  label: const Text('Delete'),
                ),
                const SizedBox(width: 8),
                FilledButton.tonalIcon(
                  key: Key('edit_budget_${budget.id}'),
                  onPressed: onEdit,
                  icon: const Icon(Icons.edit_outlined, size: 18),
                  label: const Text('Edit'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _BudgetFormDialog extends StatefulWidget {
  const _BudgetFormDialog({required this.now, this.initial});

  final DateTime now;
  final RentalBudget? initial;

  @override
  State<_BudgetFormDialog> createState() => _BudgetFormDialogState();
}

class _BudgetFormDialogState extends State<_BudgetFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _incomeController;
  late final TextEditingController _rentController;
  late final TextEditingController _utilitiesController;
  late final TextEditingController _internetController;
  late final TextEditingController _maintenanceController;
  late final TextEditingController _householdController;
  late final TextEditingController _otherController;

  @override
  void initState() {
    super.initState();
    final initial = widget.initial;
    _nameController = TextEditingController(text: initial?.name ?? '');
    _incomeController = TextEditingController(
      text: initial != null && initial.monthlyIncome > 0
          ? initial.monthlyIncome.toStringAsFixed(0)
          : '',
    );
    _rentController = TextEditingController(
      text: initial != null ? initial.rent.toStringAsFixed(0) : '',
    );
    _utilitiesController = TextEditingController(
      text: initial != null && initial.utilities > 0
          ? initial.utilities.toStringAsFixed(0)
          : '',
    );
    _internetController = TextEditingController(
      text: initial != null && initial.internet > 0
          ? initial.internet.toStringAsFixed(0)
          : '',
    );
    _maintenanceController = TextEditingController(
      text: initial != null && initial.maintenance > 0
          ? initial.maintenance.toStringAsFixed(0)
          : '',
    );
    _householdController = TextEditingController(
      text: initial != null && initial.groceriesAndHousehold > 0
          ? initial.groceriesAndHousehold.toStringAsFixed(0)
          : '',
    );
    _otherController = TextEditingController(
      text: initial != null && initial.otherMonthly > 0
          ? initial.otherMonthly.toStringAsFixed(0)
          : '',
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _incomeController.dispose();
    _rentController.dispose();
    _utilitiesController.dispose();
    _internetController.dispose();
    _maintenanceController.dispose();
    _householdController.dispose();
    _otherController.dispose();
    super.dispose();
  }

  String? _validateOptionalAmount(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) return null;
    final parsed = double.tryParse(trimmed);
    if (parsed == null || parsed < 0) {
      return 'Enter a non-negative amount';
    }
    return null;
  }

  double _parseOptional(TextEditingController controller) {
    final trimmed = controller.text.trim();
    return trimmed.isEmpty ? 0 : double.parse(trimmed);
  }

  void _save() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final existing = widget.initial;
    final budget = RentalBudget(
      id: existing?.id ?? DateTime.now().microsecondsSinceEpoch.toString(),
      name: _nameController.text.trim(),
      monthlyIncome: _parseOptional(_incomeController),
      rent: double.parse(_rentController.text.trim()),
      utilities: _parseOptional(_utilitiesController),
      internet: _parseOptional(_internetController),
      maintenance: _parseOptional(_maintenanceController),
      groceriesAndHousehold: _parseOptional(_householdController),
      otherMonthly: _parseOptional(_otherController),
      updatedAt: widget.now,
    );
    Navigator.of(context).pop(budget);
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.initial != null;
    return AlertDialog(
      title: Text(isEdit ? 'Edit Rental Budget' : 'New Rental Budget'),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                key: const Key('budget_name_field'),
                controller: _nameController,
                decoration: const InputDecoration(
                  labelText: 'Budget name',
                  hintText: 'e.g. 2BHK Apartment',
                  border: OutlineInputBorder(),
                ),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Enter budget name' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                key: const Key('budget_income_field'),
                controller: _incomeController,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(
                  labelText: 'Monthly income (optional)',
                  prefixText: '₹ ',
                  border: OutlineInputBorder(),
                ),
                validator: _validateOptionalAmount,
              ),
              const SizedBox(height: 12),
              TextFormField(
                key: const Key('budget_rent_field'),
                controller: _rentController,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(
                  labelText: 'Monthly rent',
                  prefixText: '₹ ',
                  border: OutlineInputBorder(),
                ),
                validator: (v) {
                  final parsed = double.tryParse((v ?? '').trim());
                  if (parsed == null || parsed < 0) {
                    return 'Enter a valid non-negative rent';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                key: const Key('budget_utilities_field'),
                controller: _utilitiesController,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(
                  labelText: 'Utilities estimate (optional)',
                  prefixText: '₹ ',
                  border: OutlineInputBorder(),
                ),
                validator: _validateOptionalAmount,
              ),
              const SizedBox(height: 12),
              TextFormField(
                key: const Key('budget_internet_field'),
                controller: _internetController,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(
                  labelText: 'Internet estimate (optional)',
                  prefixText: '₹ ',
                  border: OutlineInputBorder(),
                ),
                validator: _validateOptionalAmount,
              ),
              const SizedBox(height: 12),
              TextFormField(
                key: const Key('budget_maintenance_field'),
                controller: _maintenanceController,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(
                  labelText: 'Maintenance fee (optional)',
                  prefixText: '₹ ',
                  border: OutlineInputBorder(),
                ),
                validator: _validateOptionalAmount,
              ),
              const SizedBox(height: 12),
              TextFormField(
                key: const Key('budget_household_field'),
                controller: _householdController,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(
                  labelText: 'Household & groceries (optional)',
                  prefixText: '₹ ',
                  border: OutlineInputBorder(),
                ),
                validator: _validateOptionalAmount,
              ),
              const SizedBox(height: 12),
              TextFormField(
                key: const Key('budget_other_field'),
                controller: _otherController,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(
                  labelText: 'Other monthly costs (optional)',
                  prefixText: '₹ ',
                  border: OutlineInputBorder(),
                ),
                validator: _validateOptionalAmount,
              ),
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
          key: const Key('save_budget_button'),
          onPressed: _save,
          child: const Text('Save'),
        ),
      ],
    );
  }
}

