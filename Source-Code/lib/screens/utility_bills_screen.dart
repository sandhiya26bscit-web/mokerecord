import 'package:material_ui/material_ui.dart';

import '../models/rental_agreement.dart';
import '../models/utility_bill.dart';
import '../services/utility_storage.dart';

enum _BillFilter { all, unpaid, paid, overdue }

enum _UtilityTab { bills, history }

class UtilityBillsScreen extends StatefulWidget {
  const UtilityBillsScreen({
    super.key,
    this.storage = const UtilityStorage(),
    this.clock,
  });

  final UtilityStorage storage;
  final DateTime Function()? clock;

  @override
  State<UtilityBillsScreen> createState() => _UtilityBillsScreenState();
}

class _UtilityBillsScreenState extends State<UtilityBillsScreen> {
  List<UtilityBill> _bills = [];
  List<UtilityPaymentRecord> _history = [];
  bool _loading = true;
  _UtilityTab _tab = _UtilityTab.bills;
  _BillFilter _filter = _BillFilter.all;

  DateTime get _today => UtilityBill.dateOnly((widget.clock ?? DateTime.now)());

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final bills = await widget.storage.loadBills();
    final history = await widget.storage.loadHistory();
    if (!mounted) return;
    setState(() {
      _bills = _sortedBills(bills);
      _history = _sortedHistory(history);
      _loading = false;
    });
  }

  List<UtilityBill> _sortedBills(List<UtilityBill> items) {
    final copy = List<UtilityBill>.from(items);
    copy.sort((a, b) {
      if (a.isPaid != b.isPaid) return a.isPaid ? 1 : -1;
      return a.dueDate.compareTo(b.dueDate);
    });
    return copy;
  }

  List<UtilityPaymentRecord> _sortedHistory(List<UtilityPaymentRecord> items) {
    final copy = List<UtilityPaymentRecord>.from(items);
    copy.sort((a, b) => b.paidAt.compareTo(a.paidAt));
    return copy;
  }

  Future<void> _persistBills(List<UtilityBill> nextBills) async {
    final sorted = _sortedBills(nextBills);
    setState(() => _bills = sorted);
    await widget.storage.saveBills(sorted);
  }

  Future<void> _persistAll(
    List<UtilityBill> nextBills,
    List<UtilityPaymentRecord> nextHistory,
  ) async {
    final sortedBills = _sortedBills(nextBills);
    final sortedHistory = _sortedHistory(nextHistory);
    setState(() {
      _bills = sortedBills;
      _history = sortedHistory;
    });
    await widget.storage.saveBills(sortedBills);
    await widget.storage.saveHistory(sortedHistory);
  }

  Future<void> _addBill() async {
    final created = await showDialog<UtilityBill>(
      context: context,
      builder: (_) => _AddUtilityBillDialog(today: _today),
    );
    if (created == null) return;
    await _persistBills([..._bills, created]);
  }

  Future<void> _recordPayment(UtilityBill bill) async {
    final payment = await showDialog<UtilityPaymentRecord>(
      context: context,
      builder: (_) => _RecordPaymentDialog(bill: bill, today: _today),
    );
    if (payment == null) return;

    final updatedBills = _bills
        .map(
          (item) => item.id == bill.id
              ? item.copyWith(
                  isPaid: true,
                  paidAt: payment.paidAt,
                  paymentMethod: payment.method,
                  paymentReference: payment.reference,
                )
              : item,
        )
        .toList();

    await _persistAll(updatedBills, [..._history, payment]);
  }

  Future<void> _deleteBill(UtilityBill bill) async {
    final next = _bills.where((item) => item.id != bill.id).toList();
    await _persistBills(next);
  }

  Future<void> _deleteHistoryRecord(UtilityPaymentRecord record) async {
    final nextHistory =
        _history.where((item) => item.id != record.id).toList();
    setState(() => _history = nextHistory);
    await widget.storage.saveHistory(nextHistory);
  }

  List<UtilityBill> _visibleBills() {
    final now = _today;
    switch (_filter) {
      case _BillFilter.all:
        return _bills;
      case _BillFilter.unpaid:
        return _bills.where((b) => !b.isPaid).toList();
      case _BillFilter.paid:
        return _bills.where((b) => b.isPaid).toList();
      case _BillFilter.overdue:
        return _bills.where((b) => b.isOverdue(from: now)).toList();
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final now = _today;
    final visibleBills = _visibleBills();

    final unpaidTotal = UtilityBill.totalUnpaid(_bills);
    final paidTotal = UtilityBill.totalPaid(_bills);
    final overdueCount = _bills.where((b) => b.isOverdue(from: now)).length;
    final typeTotals = UtilityBill.totalsByType(_bills);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Utility Bills & History'),
      ),
      floatingActionButton: FloatingActionButton.extended(
        key: const Key('add_utility_bill_fab'),
        onPressed: _addBill,
        icon: const Icon(Icons.add),
        label: const Text('Add Bill'),
      ),
      body: SafeArea(
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : ListView(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 96),
                children: [
                  _UtilitySummaryCard(
                    unpaidTotal: unpaidTotal,
                    paidTotal: paidTotal,
                    historyCount: _history.length,
                  ),
                  if (typeTotals.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          for (final entry in typeTotals.entries) ...[
                            Chip(
                              label: Text(
                                '${entry.key.label}: ₹${entry.value.toStringAsFixed(0)}',
                              ),
                              visualDensity: VisualDensity.compact,
                            ),
                            const SizedBox(width: 8),
                          ],
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 14),
                  SegmentedButton<_UtilityTab>(
                    key: const Key('utility_tab_switcher'),
                    segments: [
                      ButtonSegment(
                        value: _UtilityTab.bills,
                        icon: const Icon(Icons.receipt_outlined),
                        label: Text('Bills (${_bills.length})'),
                      ),
                      ButtonSegment(
                        value: _UtilityTab.history,
                        icon: const Icon(Icons.history),
                        label: Text('History (${_history.length})'),
                      ),
                    ],
                    selected: {_tab},
                    onSelectionChanged: (selection) {
                      setState(() => _tab = selection.first);
                    },
                  ),
                  const SizedBox(height: 14),
                  if (_tab == _UtilityTab.bills) ...[
                    if (_bills.isNotEmpty) ...[
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            FilterChip(
                              key: const Key('utility_filter_all'),
                              label: Text('All (${_bills.length})'),
                              selected: _filter == _BillFilter.all,
                              onSelected: (_) =>
                                  setState(() => _filter = _BillFilter.all),
                            ),
                            const SizedBox(width: 8),
                            FilterChip(
                              key: const Key('utility_filter_unpaid'),
                              label: Text(
                                'Unpaid (${_bills.where((b) => !b.isPaid).length})',
                              ),
                              selected: _filter == _BillFilter.unpaid,
                              onSelected: (_) =>
                                  setState(() => _filter = _BillFilter.unpaid),
                            ),
                            const SizedBox(width: 8),
                            FilterChip(
                              key: const Key('utility_filter_paid'),
                              label: Text(
                                'Paid (${_bills.where((b) => b.isPaid).length})',
                              ),
                              selected: _filter == _BillFilter.paid,
                              onSelected: (_) =>
                                  setState(() => _filter = _BillFilter.paid),
                            ),
                            const SizedBox(width: 8),
                            FilterChip(
                              key: const Key('utility_filter_overdue'),
                              label: Text('Overdue ($overdueCount)'),
                              selected: _filter == _BillFilter.overdue,
                              onSelected: (_) => setState(
                                () => _filter = _BillFilter.overdue,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                    ],
                    if (visibleBills.isEmpty)
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            children: [
                              Icon(
                                Icons.bolt_outlined,
                                size: 40,
                                color: colors.primary,
                              ),
                              const SizedBox(height: 12),
                              Text(
                                _bills.isEmpty
                                    ? 'No utility bills tracked yet'
                                    : 'No bills match this filter',
                                style: textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                                textAlign: TextAlign.center,
                              ),
                              const SizedBox(height: 6),
                              Text(
                                _bills.isEmpty
                                    ? 'Track electricity, water, gas, and internet bills and log every payment.'
                                    : 'Switch filters to inspect other bills.',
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
                      for (final bill in visibleBills) ...[
                        _UtilityBillCard(
                          bill: bill,
                          today: now,
                          onRecordPayment: () => _recordPayment(bill),
                          onDelete: () => _deleteBill(bill),
                        ),
                        const SizedBox(height: 12),
                      ],
                  ] else ...[
                    if (_history.isEmpty)
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            children: [
                              Icon(
                                Icons.history,
                                size: 40,
                                color: colors.primary,
                              ),
                              const SizedBox(height: 12),
                              Text(
                                'No utility payments recorded yet',
                                style: textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                                textAlign: TextAlign.center,
                              ),
                              const SizedBox(height: 6),
                              Text(
                                'Pay any utility bill to automatically record its method, date, and reference here.',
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
                      for (final record in _history) ...[
                        _UtilityHistoryCard(
                          record: record,
                          onDelete: () => _deleteHistoryRecord(record),
                        ),
                        const SizedBox(height: 12),
                      ],
                  ],
                ],
              ),
      ),
    );
  }
}

class _UtilitySummaryCard extends StatelessWidget {
  const _UtilitySummaryCard({
    required this.unpaidTotal,
    required this.paidTotal,
    required this.historyCount,
  });

  final double unpaidTotal;
  final double paidTotal;
  final int historyCount;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Card(
      key: const Key('utility_summary_card'),
      color: colors.primaryContainer,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
        child: Row(
          children: [
            Expanded(
              child: _UtilityMetric(
                label: 'Unpaid',
                value: '₹${unpaidTotal.toStringAsFixed(0)}',
                color: colors.onPrimaryContainer,
                textTheme: textTheme,
              ),
            ),
            Expanded(
              child: _UtilityMetric(
                label: 'Paid Total',
                value: '₹${paidTotal.toStringAsFixed(0)}',
                color: colors.onPrimaryContainer,
                textTheme: textTheme,
              ),
            ),
            Expanded(
              child: _UtilityMetric(
                label: 'Payments',
                value: '$historyCount',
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

class _UtilityMetric extends StatelessWidget {
  const _UtilityMetric({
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

class _UtilityBillCard extends StatelessWidget {
  const _UtilityBillCard({
    required this.bill,
    required this.today,
    required this.onRecordPayment,
    required this.onDelete,
  });

  final UtilityBill bill;
  final DateTime today;
  final VoidCallback onRecordPayment;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final overdue = bill.isOverdue(from: today);

    final (badgeLabel, badgeBg, badgeFg) = bill.isPaid
        ? ('Paid', colors.secondaryContainer, colors.onSecondaryContainer)
        : overdue
            ? ('Overdue', colors.errorContainer, colors.onErrorContainer)
            : ('Unpaid', colors.tertiaryContainer, colors.onTertiaryContainer);

    final metaParts = <String>[
      bill.type.label,
      if (bill.provider.isNotEmpty) bill.provider,
      if (bill.billingPeriod.isNotEmpty) bill.billingPeriod,
    ];

    return Card(
      key: Key('utility_bill_card_${bill.id}'),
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
                        bill.title,
                        style: textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        metaParts.join(' · '),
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
                      '₹${bill.amount.toStringAsFixed(2)}',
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
                        color: badgeBg,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        badgeLabel,
                        style: textTheme.labelSmall?.copyWith(
                          color: badgeFg,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              bill.statusLabel(from: today),
              style: textTheme.bodySmall?.copyWith(
                color: overdue ? colors.error : badgeFg,
                fontWeight: FontWeight.w700,
              ),
            ),
            if (bill.meterReading.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                'Meter / Usage: ${bill.meterReading}',
                style: textTheme.bodySmall?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
            ],
            if (bill.isPaid && bill.paymentMethod.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                bill.paymentReference.isNotEmpty
                    ? 'Paid via ${bill.paymentMethod} (${bill.paymentReference})'
                    : 'Paid via ${bill.paymentMethod}',
                style: textTheme.bodySmall?.copyWith(
                  color: colors.primary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton.icon(
                  key: Key('delete_utility_bill_${bill.id}'),
                  onPressed: onDelete,
                  icon: const Icon(Icons.delete_outline, size: 18),
                  label: const Text('Delete'),
                ),
                if (!bill.isPaid) ...[
                  const SizedBox(width: 8),
                  FilledButton.tonalIcon(
                    key: Key('pay_utility_bill_${bill.id}'),
                    onPressed: onRecordPayment,
                    icon: const Icon(Icons.payments_outlined, size: 18),
                    label: const Text('Record Payment'),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _UtilityHistoryCard extends StatelessWidget {
  const _UtilityHistoryCard({
    required this.record,
    required this.onDelete,
  });

  final UtilityPaymentRecord record;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Card(
      key: Key('utility_history_card_${record.id}'),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: colors.secondaryContainer,
          foregroundColor: colors.onSecondaryContainer,
          child: const Icon(Icons.check),
        ),
        title: Text(
          record.billTitle,
          style: textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
        ),
        subtitle: Text(
          [
            record.type.label,
            formatIsoDate(record.paidAt),
            record.method,
            if (record.reference.isNotEmpty) 'Ref: ${record.reference}',
          ].join(' · '),
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '₹${record.amount.toStringAsFixed(2)}',
              style: textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w800,
                color: colors.primary,
              ),
            ),
            IconButton(
              key: Key('delete_utility_history_${record.id}'),
              onPressed: onDelete,
              tooltip: 'Remove entry',
              icon: const Icon(Icons.delete_outline, size: 20),
            ),
          ],
        ),
      ),
    );
  }
}

class _AddUtilityBillDialog extends StatefulWidget {
  const _AddUtilityBillDialog({required this.today});

  final DateTime today;

  @override
  State<_AddUtilityBillDialog> createState() => _AddUtilityBillDialogState();
}

class _AddUtilityBillDialogState extends State<_AddUtilityBillDialog> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _providerController = TextEditingController();
  final _periodController = TextEditingController();
  final _amountController = TextEditingController();
  final _meterController = TextEditingController();

  UtilityType _type = UtilityType.electricity;
  late DateTime _dueDate;

  @override
  void initState() {
    super.initState();
    _dueDate = widget.today.add(const Duration(days: 7));
  }

  @override
  void dispose() {
    _titleController.dispose();
    _providerController.dispose();
    _periodController.dispose();
    _amountController.dispose();
    _meterController.dispose();
    super.dispose();
  }

  Future<void> _pickDueDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _dueDate,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked == null) return;
    setState(() => _dueDate = UtilityBill.dateOnly(picked));
  }

  void _save() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final bill = UtilityBill(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      title: _titleController.text.trim(),
      type: _type,
      provider: _providerController.text.trim(),
      billingPeriod: _periodController.text.trim(),
      amount: double.parse(_amountController.text.trim()),
      dueDate: _dueDate,
      meterReading: _meterController.text.trim(),
      createdAt: widget.today,
    );
    Navigator.of(context).pop(bill);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Add Utility Bill'),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                key: const Key('utility_title_field'),
                controller: _titleController,
                decoration: const InputDecoration(
                  labelText: 'Bill title',
                  hintText: 'e.g. BESCOM Electricity',
                  border: OutlineInputBorder(),
                ),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Enter bill title' : null,
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<UtilityType>(
                key: const Key('utility_type_field'),
                initialValue: _type,
                decoration: const InputDecoration(
                  labelText: 'Utility type',
                  border: OutlineInputBorder(),
                ),
                items: [
                  for (final t in UtilityType.values)
                    DropdownMenuItem(value: t, child: Text(t.label)),
                ],
                onChanged: (value) {
                  if (value != null) setState(() => _type = value);
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                key: const Key('utility_amount_field'),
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
              OutlinedButton.icon(
                key: const Key('utility_due_date_button'),
                onPressed: _pickDueDate,
                icon: const Icon(Icons.event_outlined, size: 18),
                label: Text('Due date: ${formatIsoDate(_dueDate)}'),
              ),
              const SizedBox(height: 12),
              TextFormField(
                key: const Key('utility_provider_field'),
                controller: _providerController,
                decoration: const InputDecoration(
                  labelText: 'Provider (optional)',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                key: const Key('utility_period_field'),
                controller: _periodController,
                decoration: const InputDecoration(
                  labelText: 'Billing period (optional)',
                  hintText: 'e.g. Dec 2026',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                key: const Key('utility_meter_field'),
                controller: _meterController,
                decoration: const InputDecoration(
                  labelText: 'Meter reading / usage (optional)',
                  hintText: 'e.g. 240 kWh',
                  border: OutlineInputBorder(),
                ),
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
          key: const Key('save_utility_bill_button'),
          onPressed: _save,
          child: const Text('Save'),
        ),
      ],
    );
  }
}

class _RecordPaymentDialog extends StatefulWidget {
  const _RecordPaymentDialog({
    required this.bill,
    required this.today,
  });

  final UtilityBill bill;
  final DateTime today;

  @override
  State<_RecordPaymentDialog> createState() => _RecordPaymentDialogState();
}

class _RecordPaymentDialogState extends State<_RecordPaymentDialog> {
  static const _methods = ['UPI', 'Bank Transfer', 'Card', 'Cash'];

  String _method = _methods.first;
  final _refController = TextEditingController();

  @override
  void dispose() {
    _refController.dispose();
    super.dispose();
  }

  void _confirm() {
    Navigator.of(context).pop(
      UtilityPaymentRecord(
        id: DateTime.now().microsecondsSinceEpoch.toString(),
        billId: widget.bill.id,
        billTitle: widget.bill.title,
        type: widget.bill.type,
        amount: widget.bill.amount,
        paidAt: widget.today,
        method: _method,
        reference: _refController.text.trim(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('Pay ${widget.bill.title}'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Amount: ₹${widget.bill.amount.toStringAsFixed(2)}'),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            key: const Key('utility_payment_method_field'),
            initialValue: _method,
            decoration: const InputDecoration(
              labelText: 'Payment method',
              border: OutlineInputBorder(),
            ),
            items: [
              for (final m in _methods)
                DropdownMenuItem(value: m, child: Text(m)),
            ],
            onChanged: (value) {
              if (value != null) setState(() => _method = value);
            },
          ),
          const SizedBox(height: 12),
          TextFormField(
            key: const Key('utility_payment_ref_field'),
            controller: _refController,
            decoration: const InputDecoration(
              labelText: 'Transaction reference (optional)',
              border: OutlineInputBorder(),
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          key: const Key('confirm_utility_payment_button'),
          onPressed: _confirm,
          child: const Text('Confirm Payment'),
        ),
      ],
    );
  }
}
