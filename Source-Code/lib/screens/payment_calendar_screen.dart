import 'package:material_ui/material_ui.dart';

import '../models/payment_schedule.dart';
import '../models/rental_agreement.dart';
import '../services/payment_storage.dart';

enum _PaymentFilter { all, reminders, unpaid, paid }

const _monthNames = [
  'January',
  'February',
  'March',
  'April',
  'May',
  'June',
  'July',
  'August',
  'September',
  'October',
  'November',
  'December',
];

const _weekdayLabels = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

class PaymentCalendarScreen extends StatefulWidget {
  const PaymentCalendarScreen({
    super.key,
    this.storage = const PaymentStorage(),
    this.clock,
  });

  final PaymentStorage storage;
  final DateTime Function()? clock;

  @override
  State<PaymentCalendarScreen> createState() => _PaymentCalendarScreenState();
}

class _PaymentCalendarScreenState extends State<PaymentCalendarScreen> {
  List<PaymentEntry> _payments = [];
  bool _loading = true;
  late DateTime _focusedMonth;
  DateTime? _selectedDate;
  _PaymentFilter _filter = _PaymentFilter.all;

  DateTime get _today => PaymentEntry.dateOnly((widget.clock ?? DateTime.now)());

  @override
  void initState() {
    super.initState();
    final today = _today;
    _focusedMonth = DateTime(today.year, today.month, 1);
    _load();
  }

  Future<void> _load() async {
    final loaded = await widget.storage.loadPayments();
    if (!mounted) return;
    setState(() {
      _payments = _sorted(loaded);
      _loading = false;
    });
  }

  List<PaymentEntry> _sorted(List<PaymentEntry> items) {
    final copy = List<PaymentEntry>.from(items);
    copy.sort((a, b) => a.dueDate.compareTo(b.dueDate));
    return copy;
  }

  Future<void> _persist(List<PaymentEntry> next) async {
    final sorted = _sorted(next);
    setState(() => _payments = sorted);
    await widget.storage.savePayments(sorted);
  }

  Future<void> _addPayment() async {
    final initialDate = _selectedDate ?? _today;
    final created = await showDialog<PaymentEntry>(
      context: context,
      builder: (_) => _AddPaymentDialog(initialDate: initialDate),
    );
    if (created == null) return;
    await _persist([..._payments, created]);
  }

  Future<void> _togglePaid(PaymentEntry entry) async {
    final nextPaid = !entry.isPaid;
    final updated = entry.copyWith(
      isPaid: nextPaid,
      paidAt: nextPaid ? _today : null,
      clearPaidAt: !nextPaid,
    );
    final next = _payments
        .map((item) => item.id == entry.id ? updated : item)
        .toList();
    await _persist(next);
  }

  Future<void> _deletePayment(PaymentEntry entry) async {
    final next = _payments.where((item) => item.id != entry.id).toList();
    await _persist(next);
  }

  void _changeMonth(int delta) {
    setState(() {
      _focusedMonth = DateTime(
        _focusedMonth.year,
        _focusedMonth.month + delta,
        1,
      );
      _selectedDate = null;
    });
  }

  void _toggleSelectedDate(DateTime date) {
    final normalized = PaymentEntry.dateOnly(date);
    setState(() {
      if (_selectedDate == normalized) {
        _selectedDate = null;
      } else {
        _selectedDate = normalized;
      }
    });
  }

  List<PaymentEntry> _monthPayments() {
    return _payments
        .where(
          (p) =>
              p.dueDate.year == _focusedMonth.year &&
              p.dueDate.month == _focusedMonth.month,
        )
        .toList();
  }

  List<PaymentEntry> _visiblePayments() {
    final now = _today;
    final base = _selectedDate != null
        ? _payments
            .where(
              (p) => PaymentEntry.dateOnly(p.dueDate) == _selectedDate,
            )
            .toList()
        : _monthPayments();

    switch (_filter) {
      case _PaymentFilter.all:
        return base;
      case _PaymentFilter.reminders:
        return base.where((p) => p.needsReminder(from: now)).toList();
      case _PaymentFilter.unpaid:
        return base.where((p) => !p.isPaid).toList();
      case _PaymentFilter.paid:
        return base.where((p) => p.isPaid).toList();
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final now = _today;

    final overdueCount = _payments
        .where((p) => p.status(from: now) == PaymentStatus.overdue)
        .length;
    final dueSoonCount = _payments
        .where((p) => p.status(from: now) == PaymentStatus.dueSoon)
        .length;
    final reminderCount = overdueCount + dueSoonCount;

    final monthItems = _monthPayments();
    final monthTotal = monthItems.fold(0.0, (sum, p) => sum + p.amount);
    final monthUnpaid = monthItems
        .where((p) => !p.isPaid)
        .fold(0.0, (sum, p) => sum + p.amount);
    final visible = _visiblePayments();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Payment Calendar'),
      ),
      floatingActionButton: FloatingActionButton.extended(
        key: const Key('add_payment_fab'),
        onPressed: _addPayment,
        icon: const Icon(Icons.add),
        label: const Text('Add Payment'),
      ),
      body: SafeArea(
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : ListView(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 96),
                children: [
                  if (reminderCount > 0) ...[
                    _DueRemindersBanner(
                      overdueCount: overdueCount,
                      dueSoonCount: dueSoonCount,
                    ),
                    const SizedBox(height: 12),
                  ],
                  _PaymentSummaryCard(
                    monthTotal: monthTotal,
                    monthUnpaid: monthUnpaid,
                    reminderCount: reminderCount,
                  ),
                  const SizedBox(height: 16),
                  _MonthCalendarCard(
                    focusedMonth: _focusedMonth,
                    today: now,
                    selectedDate: _selectedDate,
                    payments: monthItems,
                    onPreviousMonth: () => _changeMonth(-1),
                    onNextMonth: () => _changeMonth(1),
                    onSelectDate: _toggleSelectedDate,
                  ),
                  const SizedBox(height: 16),
                  if (_selectedDate != null) ...[
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Payments on ${formatIsoDate(_selectedDate!)}',
                          style: textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        TextButton(
                          key: const Key('clear_selected_date_button'),
                          onPressed: () => setState(() => _selectedDate = null),
                          child: const Text('Show full month'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                  ],
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        FilterChip(
                          key: const Key('payment_filter_all'),
                          label: Text('All (${monthItems.length})'),
                          selected: _filter == _PaymentFilter.all,
                          onSelected: (_) =>
                              setState(() => _filter = _PaymentFilter.all),
                        ),
                        const SizedBox(width: 8),
                        FilterChip(
                          key: const Key('payment_filter_reminders'),
                          label: Text('Reminders ($reminderCount)'),
                          selected: _filter == _PaymentFilter.reminders,
                          onSelected: (_) => setState(
                            () => _filter = _PaymentFilter.reminders,
                          ),
                        ),
                        const SizedBox(width: 8),
                        FilterChip(
                          key: const Key('payment_filter_unpaid'),
                          label: const Text('Unpaid'),
                          selected: _filter == _PaymentFilter.unpaid,
                          onSelected: (_) =>
                              setState(() => _filter = _PaymentFilter.unpaid),
                        ),
                        const SizedBox(width: 8),
                        FilterChip(
                          key: const Key('payment_filter_paid'),
                          label: const Text('Paid'),
                          selected: _filter == _PaymentFilter.paid,
                          onSelected: (_) =>
                              setState(() => _filter = _PaymentFilter.paid),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  if (visible.isEmpty)
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          children: [
                            Icon(
                              Icons.calendar_month_outlined,
                              size: 40,
                              color: colors.primary,
                            ),
                            const SizedBox(height: 12),
                            Text(
                              _selectedDate != null
                                  ? 'No payments due on ${formatIsoDate(_selectedDate!)}'
                                  : 'No scheduled payments for ${_monthNames[_focusedMonth.month - 1]}',
                              style: textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'Tap "Add Payment" to schedule rent or utility due dates with reminders.',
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
                    for (final entry in visible) ...[
                      _PaymentEntryCard(
                        entry: entry,
                        today: now,
                        onTogglePaid: () => _togglePaid(entry),
                        onDelete: () => _deletePayment(entry),
                      ),
                      const SizedBox(height: 12),
                    ],
                ],
              ),
      ),
    );
  }
}

class _DueRemindersBanner extends StatelessWidget {
  const _DueRemindersBanner({
    required this.overdueCount,
    required this.dueSoonCount,
  });

  final int overdueCount;
  final int dueSoonCount;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final hasOverdue = overdueCount > 0;
    final bgColor =
        hasOverdue ? colors.errorContainer : colors.tertiaryContainer;
    final fgColor =
        hasOverdue ? colors.onErrorContainer : colors.onTertiaryContainer;

    final parts = <String>[
      if (overdueCount > 0) '$overdueCount overdue',
      if (dueSoonCount > 0) '$dueSoonCount due soon',
    ];
    final total = overdueCount + dueSoonCount;

    return Card(
      key: const Key('payment_reminders_banner'),
      color: bgColor,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Icon(
              hasOverdue
                  ? Icons.warning_amber_rounded
                  : Icons.notifications_active_outlined,
              color: fgColor,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    total == 1
                        ? '1 due-date reminder'
                        : '$total due-date reminders',
                    style: textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: fgColor,
                    ),
                  ),
                  Text(
                    parts.join(' · '),
                    style: textTheme.bodyMedium?.copyWith(color: fgColor),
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

class _PaymentSummaryCard extends StatelessWidget {
  const _PaymentSummaryCard({
    required this.monthTotal,
    required this.monthUnpaid,
    required this.reminderCount,
  });

  final double monthTotal;
  final double monthUnpaid;
  final int reminderCount;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Card(
      key: const Key('payment_summary_card'),
      color: colors.primaryContainer,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
        child: Row(
          children: [
            Expanded(
              child: _SummaryMetric(
                label: 'Month Total',
                value: '₹${monthTotal.toStringAsFixed(0)}',
                color: colors.onPrimaryContainer,
                textTheme: textTheme,
              ),
            ),
            Expanded(
              child: _SummaryMetric(
                label: 'Unpaid',
                value: '₹${monthUnpaid.toStringAsFixed(0)}',
                color: colors.onPrimaryContainer,
                textTheme: textTheme,
              ),
            ),
            Expanded(
              child: _SummaryMetric(
                label: 'Reminders',
                value: '$reminderCount',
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
        Text(label, style: textTheme.labelMedium?.copyWith(color: color)),
      ],
    );
  }
}

class _MonthCalendarCard extends StatelessWidget {
  const _MonthCalendarCard({
    required this.focusedMonth,
    required this.today,
    required this.selectedDate,
    required this.payments,
    required this.onPreviousMonth,
    required this.onNextMonth,
    required this.onSelectDate,
  });

  final DateTime focusedMonth;
  final DateTime today;
  final DateTime? selectedDate;
  final List<PaymentEntry> payments;
  final VoidCallback onPreviousMonth;
  final VoidCallback onNextMonth;
  final ValueChanged<DateTime> onSelectDate;

  Color? _dotColorForDay(DateTime day, ColorScheme colors) {
    final dayPayments = payments
        .where((p) => PaymentEntry.dateOnly(p.dueDate) == day)
        .toList();
    if (dayPayments.isEmpty) return null;
    if (dayPayments.any((p) => p.status(from: today) == PaymentStatus.overdue)) {
      return colors.error;
    }
    if (dayPayments.any((p) => p.status(from: today) == PaymentStatus.dueSoon)) {
      return colors.tertiary;
    }
    if (dayPayments.any((p) => !p.isPaid)) {
      return colors.primary;
    }
    return colors.secondary;
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    final firstOfMonth = DateTime(focusedMonth.year, focusedMonth.month, 1);
    final daysInMonth =
        DateTime(focusedMonth.year, focusedMonth.month + 1, 0).day;
    final leadingBlanks = firstOfMonth.weekday - 1;
    final totalCells = ((leadingBlanks + daysInMonth + 6) ~/ 7) * 7;

    return Card(
      key: const Key('payment_month_calendar'),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                IconButton(
                  key: const Key('calendar_prev_month'),
                  onPressed: onPreviousMonth,
                  tooltip: 'Previous month',
                  icon: const Icon(Icons.chevron_left),
                ),
                Text(
                  '${_monthNames[focusedMonth.month - 1]} ${focusedMonth.year}',
                  key: const Key('calendar_month_title'),
                  style: textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                IconButton(
                  key: const Key('calendar_next_month'),
                  onPressed: onNextMonth,
                  tooltip: 'Next month',
                  icon: const Icon(Icons.chevron_right),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                for (final label in _weekdayLabels)
                  Expanded(
                    child: Center(
                      child: Text(
                        label,
                        style: textTheme.labelSmall?.copyWith(
                          color: colors.onSurfaceVariant,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 6),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: totalCells,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 7,
                mainAxisSpacing: 4,
                crossAxisSpacing: 4,
                childAspectRatio: 1.6,
              ),
              itemBuilder: (context, index) {
                final dayNum = index - leadingBlanks + 1;
                if (dayNum < 1 || dayNum > daysInMonth) {
                  return const SizedBox.shrink();
                }
                final date = DateTime(
                  focusedMonth.year,
                  focusedMonth.month,
                  dayNum,
                );
                final isSelected = selectedDate == date;
                final isToday = today == date;
                final dotColor = _dotColorForDay(date, colors);

                return InkWell(
                  key: Key('calendar_day_${formatIsoDate(date)}'),
                  borderRadius: BorderRadius.circular(10),
                  onTap: () => onSelectDate(date),
                  child: Container(
                    decoration: BoxDecoration(
                      color: isSelected
                          ? colors.primaryContainer
                          : isToday
                              ? colors.surfaceContainerHighest
                              : null,
                      borderRadius: BorderRadius.circular(10),
                      border: isToday && !isSelected
                          ? Border.all(color: colors.primary, width: 1.2)
                          : null,
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          '$dayNum',
                          style: textTheme.bodySmall?.copyWith(
                            fontWeight: isSelected || isToday
                                ? FontWeight.w800
                                : FontWeight.w500,
                            color: isSelected
                                ? colors.onPrimaryContainer
                                : colors.onSurface,
                          ),
                        ),
                        const SizedBox(height: 2),
                        if (dotColor != null)
                          Container(
                            width: 6,
                            height: 6,
                            decoration: BoxDecoration(
                              color: dotColor,
                              shape: BoxShape.circle,
                            ),
                          )
                        else
                          const SizedBox(height: 6),
                      ],
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _PaymentEntryCard extends StatelessWidget {
  const _PaymentEntryCard({
    required this.entry,
    required this.today,
    required this.onTogglePaid,
    required this.onDelete,
  });

  final PaymentEntry entry;
  final DateTime today;
  final VoidCallback onTogglePaid;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final status = entry.status(from: today);

    final (statusBg, statusFg) = switch (status) {
      PaymentStatus.overdue => (
          colors.errorContainer,
          colors.onErrorContainer,
        ),
      PaymentStatus.dueSoon => (
          colors.tertiaryContainer,
          colors.onTertiaryContainer,
        ),
      PaymentStatus.upcoming => (
          colors.primaryContainer,
          colors.onPrimaryContainer,
        ),
      PaymentStatus.paid => (
          colors.secondaryContainer,
          colors.onSecondaryContainer,
        ),
    };

    return Card(
      key: Key('payment_card_${entry.id}'),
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
                        entry.title,
                        style: textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${entry.category.label} · Due ${formatIsoDate(entry.dueDate)}',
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
                      '₹${entry.amount.toStringAsFixed(2)}',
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
                        color: statusBg,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        status.label,
                        style: textTheme.labelSmall?.copyWith(
                          color: statusFg,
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
              entry.reminderLabel(from: today),
              style: textTheme.bodySmall?.copyWith(
                color: status == PaymentStatus.overdue
                    ? colors.error
                    : statusFg,
                fontWeight: FontWeight.w700,
              ),
            ),
            if (entry.notes.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                entry.notes,
                style: textTheme.bodySmall?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
            ],
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton.icon(
                  key: Key('delete_payment_${entry.id}'),
                  onPressed: onDelete,
                  icon: const Icon(Icons.delete_outline, size: 18),
                  label: const Text('Delete'),
                ),
                const SizedBox(width: 8),
                FilledButton.tonalIcon(
                  key: Key('toggle_paid_payment_${entry.id}'),
                  onPressed: onTogglePaid,
                  icon: Icon(
                    entry.isPaid ? Icons.undo : Icons.check_circle_outline,
                    size: 18,
                  ),
                  label: Text(entry.isPaid ? 'Reopen' : 'Mark Paid'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _AddPaymentDialog extends StatefulWidget {
  const _AddPaymentDialog({required this.initialDate});

  final DateTime initialDate;

  @override
  State<_AddPaymentDialog> createState() => _AddPaymentDialogState();
}

class _AddPaymentDialogState extends State<_AddPaymentDialog> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _amountController = TextEditingController();
  final _reminderDaysController = TextEditingController(text: '3');
  final _notesController = TextEditingController();

  PaymentCategory _category = PaymentCategory.rent;
  late DateTime _dueDate;

  @override
  void initState() {
    super.initState();
    _dueDate = PaymentEntry.dateOnly(widget.initialDate);
  }

  @override
  void dispose() {
    _titleController.dispose();
    _amountController.dispose();
    _reminderDaysController.dispose();
    _notesController.dispose();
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
    setState(() => _dueDate = PaymentEntry.dateOnly(picked));
  }

  void _save() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final entry = PaymentEntry(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      title: _titleController.text.trim(),
      category: _category,
      amount: double.parse(_amountController.text.trim()),
      dueDate: _dueDate,
      reminderDaysBefore: int.parse(_reminderDaysController.text.trim()),
      notes: _notesController.text.trim(),
    );
    Navigator.of(context).pop(entry);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Schedule Payment'),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                key: const Key('payment_title_field'),
                controller: _titleController,
                decoration: const InputDecoration(
                  labelText: 'Payment title',
                  hintText: 'e.g. Monthly Rent',
                  border: OutlineInputBorder(),
                ),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Enter title' : null,
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<PaymentCategory>(
                key: const Key('payment_category_field'),
                initialValue: _category,
                decoration: const InputDecoration(
                  labelText: 'Category',
                  border: OutlineInputBorder(),
                ),
                items: [
                  for (final c in PaymentCategory.values)
                    DropdownMenuItem(value: c, child: Text(c.label)),
                ],
                onChanged: (value) {
                  if (value != null) setState(() => _category = value);
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                key: const Key('payment_amount_field'),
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
                key: const Key('payment_due_date_button'),
                onPressed: _pickDueDate,
                icon: const Icon(Icons.event_outlined, size: 18),
                label: Text('Due date: ${formatIsoDate(_dueDate)}'),
              ),
              const SizedBox(height: 12),
              TextFormField(
                key: const Key('payment_reminder_days_field'),
                controller: _reminderDaysController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Remind days before due',
                  border: OutlineInputBorder(),
                ),
                validator: (v) {
                  final parsed = int.tryParse((v ?? '').trim());
                  if (parsed == null || parsed < 0) {
                    return 'Enter 0 or more days';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                key: const Key('payment_notes_field'),
                controller: _notesController,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Notes (optional)',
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
          key: const Key('save_payment_button'),
          onPressed: _save,
          child: const Text('Save'),
        ),
      ],
    );
  }
}
