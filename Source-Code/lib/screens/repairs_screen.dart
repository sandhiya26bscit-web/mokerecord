import 'package:material_ui/material_ui.dart';

import '../models/rental_agreement.dart';
import '../models/repair_record.dart';
import '../services/repair_storage.dart';

class RepairsScreen extends StatefulWidget {
  const RepairsScreen({
    super.key,
    this.storage = const RepairStorage(),
    this.clock,
  });

  final RepairStorage storage;
  final DateTime Function()? clock;

  @override
  State<RepairsScreen> createState() => _RepairsScreenState();
}

class _RepairsScreenState extends State<RepairsScreen> {
  List<RepairRecord> _repairs = [];
  bool _loading = true;
  RepairStatus? _selectedStatus;

  DateTime get _now => (widget.clock ?? DateTime.now)();

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final loaded = await widget.storage.loadRepairs();
    if (!mounted) return;
    setState(() {
      _repairs = _sorted(loaded);
      _loading = false;
    });
  }

  List<RepairRecord> _sorted(List<RepairRecord> items) {
    final copy = List<RepairRecord>.from(items);
    copy.sort((a, b) {
      if (a.isPending != b.isPending) {
        return a.isPending ? -1 : 1;
      }
      return b.recordedAt.compareTo(a.recordedAt);
    });
    return copy;
  }

  Future<void> _persist(List<RepairRecord> next) async {
    final sorted = _sorted(next);
    setState(() => _repairs = sorted);
    await widget.storage.saveRepairs(sorted);
  }

  Future<void> _addRepair() async {
    final created = await showDialog<RepairRecord>(
      context: context,
      builder: (_) => _AddRepairDialog(now: _now),
    );
    if (created == null) return;
    await _persist([..._repairs, created]);
  }

  Future<void> _toggleStatus(RepairRecord record) async {
    if (record.isPending) {
      final completed = await showDialog<RepairRecord>(
        context: context,
        builder: (_) => _CompleteRepairDialog(record: record, now: _now),
      );
      if (completed == null) return;
      final next = _repairs
          .map((item) => item.id == record.id ? completed : item)
          .toList();
      await _persist(next);
      return;
    }

    final reopened = record.copyWith(
      status: RepairStatus.pending,
      clearCompletedAt: true,
    );
    final next = _repairs
        .map((item) => item.id == record.id ? reopened : item)
        .toList();
    await _persist(next);
  }

  Future<void> _deleteRepair(RepairRecord record) async {
    final next = _repairs.where((item) => item.id != record.id).toList();
    await _persist(next);
  }

  List<RepairRecord> _visibleRepairs() {
    if (_selectedStatus == null) return _repairs;
    return _repairs.where((r) => r.status == _selectedStatus).toList();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final visible = _visibleRepairs();

    final pendingCount = RepairRecord.pendingCount(_repairs);
    final completedCount = RepairRecord.completedCount(_repairs);
    final completedCost = RepairRecord.totalCompletedCost(_repairs);
    final pendingEstimate = RepairRecord.totalPendingEstimate(_repairs);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Repairs & Tasks'),
      ),
      floatingActionButton: FloatingActionButton.extended(
        key: const Key('add_repair_fab'),
        onPressed: _addRepair,
        icon: const Icon(Icons.add),
        label: const Text('Add Repair'),
      ),
      body: SafeArea(
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : ListView(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 96),
                children: [
                  _RepairsSummaryCard(
                    pendingCount: pendingCount,
                    completedCost: completedCost,
                    pendingEstimate: pendingEstimate,
                  ),
                  const SizedBox(height: 16),
                  if (_repairs.isNotEmpty) ...[
                    Wrap(
                      spacing: 8,
                      children: [
                        FilterChip(
                          key: const Key('repair_filter_all'),
                          label: Text('All (${_repairs.length})'),
                          selected: _selectedStatus == null,
                          onSelected: (_) =>
                              setState(() => _selectedStatus = null),
                        ),
                        FilterChip(
                          key: const Key('repair_filter_pending'),
                          label: Text('Pending ($pendingCount)'),
                          selected: _selectedStatus == RepairStatus.pending,
                          onSelected: (_) => setState(
                            () => _selectedStatus = RepairStatus.pending,
                          ),
                        ),
                        FilterChip(
                          key: const Key('repair_filter_completed'),
                          label: Text('Completed ($completedCount)'),
                          selected: _selectedStatus == RepairStatus.completed,
                          onSelected: (_) => setState(
                            () => _selectedStatus = RepairStatus.completed,
                          ),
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
                              Icons.build_outlined,
                              size: 40,
                              color: colors.primary,
                            ),
                            const SizedBox(height: 12),
                            Text(
                              _repairs.isEmpty
                                  ? 'No repairs logged yet'
                                  : 'No repairs with this status',
                              style: textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 6),
                            Text(
                              _repairs.isEmpty
                                  ? 'Log pending repair tasks and completed repair costs in one place.'
                                  : 'Switch filters to inspect other repair tasks.',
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
                    for (final record in visible) ...[
                      _RepairRecordCard(
                        record: record,
                        onToggleStatus: () => _toggleStatus(record),
                        onDelete: () => _deleteRepair(record),
                      ),
                      const SizedBox(height: 12),
                    ],
                ],
              ),
      ),
    );
  }
}

class _RepairsSummaryCard extends StatelessWidget {
  const _RepairsSummaryCard({
    required this.pendingCount,
    required this.completedCost,
    required this.pendingEstimate,
  });

  final int pendingCount;
  final double completedCost;
  final double pendingEstimate;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Card(
      key: const Key('repairs_summary_card'),
      color: colors.primaryContainer,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
        child: Row(
          children: [
            Expanded(
              child: _RepairStatColumn(
                label: 'Pending',
                value: '$pendingCount',
                color: colors.onPrimaryContainer,
                textTheme: textTheme,
              ),
            ),
            Expanded(
              child: _RepairStatColumn(
                label: 'Paid Total',
                value: '₹${completedCost.toStringAsFixed(0)}',
                color: colors.onPrimaryContainer,
                textTheme: textTheme,
              ),
            ),
            Expanded(
              child: _RepairStatColumn(
                label: 'Pending Est.',
                value: '₹${pendingEstimate.toStringAsFixed(0)}',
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

class _RepairStatColumn extends StatelessWidget {
  const _RepairStatColumn({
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

class _RepairRecordCard extends StatelessWidget {
  const _RepairRecordCard({
    required this.record,
    required this.onToggleStatus,
    required this.onDelete,
  });

  final RepairRecord record;
  final VoidCallback onToggleStatus;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    final statusBg = record.isPending
        ? colors.tertiaryContainer
        : colors.secondaryContainer;
    final statusFg = record.isPending
        ? colors.onTertiaryContainer
        : colors.onSecondaryContainer;

    final dateText = record.completedAt != null
        ? 'Completed ${formatIsoDate(record.completedAt!)}'
        : 'Logged ${formatIsoDate(record.recordedAt)}';

    final costLabel = record.isPending ? 'Est. cost' : 'Paid';

    return Card(
      key: Key('repair_card_${record.id}'),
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
                        record.title,
                        style: textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${record.category.label} · $dateText',
                        style: textTheme.bodySmall?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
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
                    record.status.label,
                    style: textTheme.labelSmall?.copyWith(
                      color: statusFg,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              '$costLabel: ₹${record.cost.toStringAsFixed(2)}',
              style: textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w800,
                color: colors.primary,
              ),
            ),
            if (record.vendorOrNotes.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                record.vendorOrNotes,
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
                  key: Key('delete_repair_${record.id}'),
                  onPressed: onDelete,
                  icon: const Icon(Icons.delete_outline, size: 18),
                  label: const Text('Delete'),
                ),
                const SizedBox(width: 8),
                FilledButton.tonalIcon(
                  key: Key('toggle_repair_status_${record.id}'),
                  onPressed: onToggleStatus,
                  icon: Icon(
                    record.isPending ? Icons.check_circle_outline : Icons.undo,
                    size: 18,
                  ),
                  label: Text(
                    record.isPending ? 'Mark Completed' : 'Reopen',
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

class _AddRepairDialog extends StatefulWidget {
  const _AddRepairDialog({required this.now});

  final DateTime now;

  @override
  State<_AddRepairDialog> createState() => _AddRepairDialogState();
}

class _AddRepairDialogState extends State<_AddRepairDialog> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _costController = TextEditingController();
  final _notesController = TextEditingController();

  RepairCategory _category = RepairCategory.plumbing;
  RepairStatus _status = RepairStatus.pending;

  @override
  void dispose() {
    _titleController.dispose();
    _costController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  void _save() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final costText = _costController.text.trim();
    final cost = costText.isEmpty ? 0.0 : double.parse(costText);
    final record = RepairRecord(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      title: _titleController.text.trim(),
      category: _category,
      status: _status,
      cost: cost,
      vendorOrNotes: _notesController.text.trim(),
      recordedAt: widget.now,
      completedAt: _status == RepairStatus.completed ? widget.now : null,
    );
    Navigator.of(context).pop(record);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Add Repair'),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                key: const Key('repair_title_field'),
                controller: _titleController,
                decoration: const InputDecoration(
                  labelText: 'Repair title',
                  hintText: 'e.g. Replace kitchen valve',
                  border: OutlineInputBorder(),
                ),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Enter repair title' : null,
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<RepairCategory>(
                key: const Key('repair_category_field'),
                initialValue: _category,
                decoration: const InputDecoration(
                  labelText: 'Category',
                  border: OutlineInputBorder(),
                ),
                items: [
                  for (final c in RepairCategory.values)
                    DropdownMenuItem(value: c, child: Text(c.label)),
                ],
                onChanged: (value) {
                  if (value != null) setState(() => _category = value);
                },
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<RepairStatus>(
                key: const Key('repair_status_field'),
                initialValue: _status,
                decoration: const InputDecoration(
                  labelText: 'Status',
                  border: OutlineInputBorder(),
                ),
                items: [
                  for (final s in RepairStatus.values)
                    DropdownMenuItem(value: s, child: Text(s.label)),
                ],
                onChanged: (value) {
                  if (value != null) setState(() => _status = value);
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                key: const Key('repair_cost_field'),
                controller: _costController,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(
                  labelText: 'Cost / estimate (optional)',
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
                key: const Key('repair_notes_field'),
                controller: _notesController,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Vendor / notes (optional)',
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
          key: const Key('save_repair_button'),
          onPressed: _save,
          child: const Text('Save'),
        ),
      ],
    );
  }
}

class _CompleteRepairDialog extends StatefulWidget {
  const _CompleteRepairDialog({required this.record, required this.now});

  final RepairRecord record;
  final DateTime now;

  @override
  State<_CompleteRepairDialog> createState() => _CompleteRepairDialogState();
}

class _CompleteRepairDialogState extends State<_CompleteRepairDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _costController;

  @override
  void initState() {
    super.initState();
    _costController = TextEditingController(
      text: widget.record.cost > 0
          ? widget.record.cost.toStringAsFixed(0)
          : '',
    );
  }

  @override
  void dispose() {
    _costController.dispose();
    super.dispose();
  }

  void _confirm() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final trimmed = _costController.text.trim();
    final finalCost = trimmed.isEmpty ? 0.0 : double.parse(trimmed);
    Navigator.of(context).pop(
      widget.record.copyWith(
        status: RepairStatus.completed,
        cost: finalCost,
        completedAt: widget.now,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('Complete ${widget.record.title}'),
      content: Form(
        key: _formKey,
        child: TextFormField(
          key: const Key('complete_repair_cost_field'),
          controller: _costController,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: const InputDecoration(
            labelText: 'Final cost',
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
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          key: const Key('confirm_complete_repair_button'),
          onPressed: _confirm,
          child: const Text('Complete'),
        ),
      ],
    );
  }
}
