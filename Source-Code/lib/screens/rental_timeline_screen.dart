import 'package:material_ui/material_ui.dart';

import '../models/rental_agreement.dart';
import '../models/timeline_event.dart';
import '../services/timeline_storage.dart';

enum _TimelineTypeFilter { all, payments, activities }

class RentalTimelineScreen extends StatefulWidget {
  const RentalTimelineScreen({
    super.key,
    this.storage = const TimelineStorage(),
    this.clock,
  });

  final TimelineStorage storage;
  final DateTime Function()? clock;

  @override
  State<RentalTimelineScreen> createState() => _RentalTimelineScreenState();
}

class _RentalTimelineScreenState extends State<RentalTimelineScreen> {
  final _searchController = TextEditingController();
  List<TimelineEvent> _events = [];
  List<TimelineEvent> _customEvents = [];
  bool _loading = true;
  _TimelineTypeFilter _typeFilter = _TimelineTypeFilter.all;
  TimelineCategory? _selectedCategory;
  String _query = '';

  DateTime get _now => (widget.clock ?? DateTime.now)();

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final custom = await widget.storage.loadCustomEvents();
    final all = await widget.storage.loadAllEvents(clock: _now);
    if (!mounted) return;
    setState(() {
      _customEvents = custom;
      _events = all;
      _loading = false;
    });
  }

  Future<void> _addCustomEvent() async {
    final created = await showDialog<TimelineEvent>(
      context: context,
      builder: (_) => _AddTimelineEventDialog(now: _now),
    );
    if (created == null) return;
    final nextCustom = [created, ..._customEvents];
    await widget.storage.saveCustomEvents(nextCustom);
    await _load();
  }

  Future<void> _deleteCustomEvent(TimelineEvent event) async {
    final nextCustom =
        _customEvents.where((item) => item.id != event.id).toList();
    await widget.storage.saveCustomEvents(nextCustom);
    await _load();
  }

  List<TimelineEvent> _visibleEvents() {
    return _events.where((event) {
      switch (_typeFilter) {
        case _TimelineTypeFilter.all:
          break;
        case _TimelineTypeFilter.payments:
          if (!event.isPayment) return false;
        case _TimelineTypeFilter.activities:
          if (event.isPayment) return false;
      }
      if (_selectedCategory != null && event.category != _selectedCategory) {
        return false;
      }
      return event.matchesQuery(_query);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final visible = _visibleEvents();

    final paymentCount = _events.where((e) => e.isPayment).length;
    final activityCount = _events.length - paymentCount;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Rental Timeline'),
        actions: [
          IconButton(
            key: const Key('timeline_refresh_button'),
            onPressed: _load,
            tooltip: 'Refresh timeline',
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        key: const Key('add_timeline_event_fab'),
        onPressed: _addCustomEvent,
        icon: const Icon(Icons.add),
        label: const Text('Log Event'),
      ),
      body: SafeArea(
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : ListView(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 96),
                children: [
                  _TimelineSummaryCard(
                    totalCount: _events.length,
                    paymentCount: paymentCount,
                    activityCount: activityCount,
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    key: const Key('timeline_search_field'),
                    controller: _searchController,
                    onChanged: (value) => setState(() => _query = value),
                    decoration: InputDecoration(
                      hintText: 'Search payments, repairs, agreements...',
                      prefixIcon: const Icon(Icons.search),
                      suffixIcon: _query.isNotEmpty
                          ? IconButton(
                              key: const Key('timeline_clear_search'),
                              onPressed: () {
                                _searchController.clear();
                                setState(() => _query = '');
                              },
                              icon: const Icon(Icons.clear),
                            )
                          : null,
                      border: const OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    children: [
                      FilterChip(
                        key: const Key('timeline_filter_all'),
                        label: Text('All (${_events.length})'),
                        selected: _typeFilter == _TimelineTypeFilter.all,
                        onSelected: (_) =>
                            setState(() => _typeFilter = _TimelineTypeFilter.all),
                      ),
                      FilterChip(
                        key: const Key('timeline_filter_payments'),
                        label: Text('Payments ($paymentCount)'),
                        selected: _typeFilter == _TimelineTypeFilter.payments,
                        onSelected: (_) => setState(
                          () => _typeFilter = _TimelineTypeFilter.payments,
                        ),
                      ),
                      FilterChip(
                        key: const Key('timeline_filter_activities'),
                        label: Text('Activities ($activityCount)'),
                        selected: _typeFilter == _TimelineTypeFilter.activities,
                        onSelected: (_) => setState(
                          () => _typeFilter = _TimelineTypeFilter.activities,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        ChoiceChip(
                          key: const Key('timeline_category_all'),
                          label: const Text('All Categories'),
                          selected: _selectedCategory == null,
                          onSelected: (_) =>
                              setState(() => _selectedCategory = null),
                        ),
                        const SizedBox(width: 8),
                        for (final category in TimelineCategory.values) ...[
                          ChoiceChip(
                            key: Key('timeline_category_${category.name}'),
                            label: Text(category.label),
                            selected: _selectedCategory == category,
                            onSelected: (_) => setState(
                              () => _selectedCategory =
                                  _selectedCategory == category
                                      ? null
                                      : category,
                            ),
                          ),
                          const SizedBox(width: 8),
                        ],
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
                              Icons.timeline_outlined,
                              size: 40,
                              color: colors.primary,
                            ),
                            const SizedBox(height: 12),
                            Text(
                              _events.isEmpty
                                  ? 'No timeline activity yet'
                                  : 'No events match this filter',
                              style: textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 6),
                            Text(
                              _events.isEmpty
                                  ? 'Payments, bills, agreements, inspections, and repairs appear here automatically, or tap "Log Event" to add a milestone.'
                                  : 'Try clearing search or changing filters.',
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
                    for (var i = 0; i < visible.length; i++)
                      _TimelineRow(
                        event: visible[i],
                        isLast: i == visible.length - 1,
                        onDelete: visible[i].isCustom
                            ? () => _deleteCustomEvent(visible[i])
                            : null,
                      ),
                ],
              ),
      ),
    );
  }
}

class _TimelineSummaryCard extends StatelessWidget {
  const _TimelineSummaryCard({
    required this.totalCount,
    required this.paymentCount,
    required this.activityCount,
  });

  final int totalCount;
  final int paymentCount;
  final int activityCount;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Card(
      key: const Key('timeline_summary_card'),
      color: colors.primaryContainer,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
        child: Row(
          children: [
            Expanded(
              child: _TimelineStat(
                label: 'Total Events',
                value: '$totalCount',
                color: colors.onPrimaryContainer,
                textTheme: textTheme,
              ),
            ),
            Expanded(
              child: _TimelineStat(
                label: 'Payments',
                value: '$paymentCount',
                color: colors.onPrimaryContainer,
                textTheme: textTheme,
              ),
            ),
            Expanded(
              child: _TimelineStat(
                label: 'Activities',
                value: '$activityCount',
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

class _TimelineStat extends StatelessWidget {
  const _TimelineStat({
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
          style: textTheme.titleLarge?.copyWith(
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

IconData _categoryIcon(TimelineCategory category) => switch (category) {
      TimelineCategory.payment => Icons.payments_outlined,
      TimelineCategory.agreement => Icons.description_outlined,
      TimelineCategory.inspection => Icons.fact_check_outlined,
      TimelineCategory.maintenance => Icons.build_outlined,
      TimelineCategory.document => Icons.folder_copy_outlined,
      TimelineCategory.milestone => Icons.flag_outlined,
    };

class _TimelineRow extends StatelessWidget {
  const _TimelineRow({
    required this.event,
    required this.isLast,
    this.onDelete,
  });

  final TimelineEvent event;
  final bool isLast;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 34,
            child: Column(
              children: [
                const SizedBox(height: 14),
                CircleAvatar(
                  radius: 14,
                  backgroundColor: event.isPayment
                      ? colors.primaryContainer
                      : colors.secondaryContainer,
                  foregroundColor: event.isPayment
                      ? colors.onPrimaryContainer
                      : colors.onSecondaryContainer,
                  child: Icon(_categoryIcon(event.category), size: 16),
                ),
                if (!isLast)
                  Expanded(
                    child: Container(
                      width: 2,
                      margin: const EdgeInsets.symmetric(vertical: 4),
                      color: colors.outlineVariant,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Card(
                key: Key('timeline_event_card_${event.id}'),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Text(
                              event.title,
                              style: textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          if (event.amount != null) ...[
                            const SizedBox(width: 8),
                            Text(
                              '₹${event.amount!.toStringAsFixed(0)}',
                              style: textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w800,
                                color: colors.primary,
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${formatIsoDate(event.occurredAt)} · ${event.category.label}${event.subtitle.isNotEmpty ? ' · ${event.subtitle}' : ''}',
                        style: textTheme.bodySmall?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                      if (event.statusLabel.isNotEmpty || onDelete != null) ...[
                        const SizedBox(height: 8),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            if (event.statusLabel.isNotEmpty)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: colors.surfaceContainerHighest,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Text(
                                  event.statusLabel,
                                  style: textTheme.labelSmall?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              )
                            else
                              const SizedBox.shrink(),
                            if (onDelete != null)
                              IconButton(
                                key: Key('delete_timeline_event_${event.id}'),
                                onPressed: onDelete,
                                tooltip: 'Delete event',
                                visualDensity: VisualDensity.compact,
                                icon: const Icon(Icons.delete_outline, size: 18),
                              ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AddTimelineEventDialog extends StatefulWidget {
  const _AddTimelineEventDialog({required this.now});

  final DateTime now;

  @override
  State<_AddTimelineEventDialog> createState() =>
      _AddTimelineEventDialogState();
}

class _AddTimelineEventDialogState extends State<_AddTimelineEventDialog> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _subtitleController = TextEditingController();
  final _amountController = TextEditingController();
  final _statusController = TextEditingController(text: 'Completed');

  TimelineCategory _category = TimelineCategory.milestone;
  bool _isPayment = false;
  late DateTime _occurredAt;

  @override
  void initState() {
    super.initState();
    _occurredAt = DateTime(widget.now.year, widget.now.month, widget.now.day);
  }

  @override
  void dispose() {
    _titleController.dispose();
    _subtitleController.dispose();
    _amountController.dispose();
    _statusController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _occurredAt,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked == null) return;
    setState(() {
      _occurredAt = DateTime(picked.year, picked.month, picked.day);
    });
  }

  void _save() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final amountText = _amountController.text.trim();
    final amount = amountText.isEmpty ? null : double.parse(amountText);

    Navigator.of(context).pop(
      TimelineEvent(
        id: 'custom_${DateTime.now().microsecondsSinceEpoch}',
        title: _titleController.text.trim(),
        subtitle: _subtitleController.text.trim(),
        category: _category,
        occurredAt: _occurredAt,
        amount: amount,
        statusLabel: _statusController.text.trim(),
        isPayment: _isPayment || _category == TimelineCategory.payment,
        isCustom: true,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Log Timeline Event'),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                key: const Key('timeline_title_field'),
                controller: _titleController,
                decoration: const InputDecoration(
                  labelText: 'Event title',
                  hintText: 'e.g. Keys handed over',
                  border: OutlineInputBorder(),
                ),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Enter title' : null,
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<TimelineCategory>(
                key: const Key('timeline_category_field'),
                initialValue: _category,
                decoration: const InputDecoration(
                  labelText: 'Category',
                  border: OutlineInputBorder(),
                ),
                items: [
                  for (final c in TimelineCategory.values)
                    DropdownMenuItem(value: c, child: Text(c.label)),
                ],
                onChanged: (value) {
                  if (value != null) {
                    setState(() {
                      _category = value;
                      if (value == TimelineCategory.payment) {
                        _isPayment = true;
                      }
                    });
                  }
                },
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                key: const Key('timeline_date_button'),
                onPressed: _pickDate,
                icon: const Icon(Icons.event_outlined, size: 18),
                label: Text('Date: ${formatIsoDate(_occurredAt)}'),
              ),
              const SizedBox(height: 12),
              TextFormField(
                key: const Key('timeline_amount_field'),
                controller: _amountController,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(
                  labelText: 'Amount (optional)',
                  prefixText: '₹ ',
                  border: OutlineInputBorder(),
                ),
                validator: (v) {
                  final trimmed = v?.trim() ?? '';
                  if (trimmed.isEmpty) return null;
                  final parsed = double.tryParse(trimmed);
                  if (parsed == null || parsed < 0) {
                    return 'Enter a non-negative amount';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                key: const Key('timeline_subtitle_field'),
                controller: _subtitleController,
                decoration: const InputDecoration(
                  labelText: 'Details (optional)',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                key: const Key('timeline_status_field'),
                controller: _statusController,
                decoration: const InputDecoration(
                  labelText: 'Status label (optional)',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 6),
              CheckboxListTile(
                key: const Key('timeline_is_payment_checkbox'),
                value: _isPayment,
                contentPadding: EdgeInsets.zero,
                title: const Text('Count as payment event'),
                onChanged: (value) {
                  if (value != null) setState(() => _isPayment = value);
                },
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
          key: const Key('save_timeline_event_button'),
          onPressed: _save,
          child: const Text('Save'),
        ),
      ],
    );
  }
}
