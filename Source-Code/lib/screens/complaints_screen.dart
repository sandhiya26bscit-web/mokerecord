import 'package:material_ui/material_ui.dart';

import '../models/complaint_ticket.dart';
import '../models/rental_agreement.dart';
import '../services/complaint_storage.dart';

class ComplaintsScreen extends StatefulWidget {
  const ComplaintsScreen({
    super.key,
    this.storage = const ComplaintStorage(),
    this.clock,
  });

  final ComplaintStorage storage;
  final DateTime Function()? clock;

  @override
  State<ComplaintsScreen> createState() => _ComplaintsScreenState();
}

class _ComplaintsScreenState extends State<ComplaintsScreen> {
  List<ComplaintTicket> _complaints = [];
  bool _loading = true;
  ComplaintStatus? _selectedStatus;

  DateTime get _now => (widget.clock ?? DateTime.now)();

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final loaded = await widget.storage.loadComplaints();
    if (!mounted) return;
    setState(() {
      _complaints = _sorted(loaded);
      _loading = false;
    });
  }

  List<ComplaintTicket> _sorted(List<ComplaintTicket> items) {
    final copy = List<ComplaintTicket>.from(items);
    copy.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    return copy;
  }

  Future<void> _persist(List<ComplaintTicket> next) async {
    final sorted = _sorted(next);
    setState(() => _complaints = sorted);
    await widget.storage.saveComplaints(sorted);
  }

  Future<void> _submitComplaint() async {
    final created = await showDialog<ComplaintTicket>(
      context: context,
      builder: (_) => _SubmitComplaintDialog(now: _now),
    );
    if (created == null) return;
    await _persist([..._complaints, created]);
  }

  Future<void> _updateStatus(ComplaintTicket ticket) async {
    final updated = await showDialog<ComplaintTicket>(
      context: context,
      builder: (_) => _UpdateStatusDialog(ticket: ticket, now: _now),
    );
    if (updated == null) return;
    final next = _complaints
        .map((item) => item.id == ticket.id ? updated : item)
        .toList();
    await _persist(next);
  }

  Future<void> _deleteComplaint(ComplaintTicket ticket) async {
    final next = _complaints.where((item) => item.id != ticket.id).toList();
    await _persist(next);
  }

  int _countFor(ComplaintStatus status) =>
      _complaints.where((c) => c.status == status).length;

  List<ComplaintTicket> _visibleComplaints() {
    if (_selectedStatus == null) return _complaints;
    return _complaints.where((c) => c.status == _selectedStatus).toList();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final visible = _visibleComplaints();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Complaints & Tracking'),
      ),
      floatingActionButton: FloatingActionButton.extended(
        key: const Key('add_complaint_fab'),
        onPressed: _submitComplaint,
        icon: const Icon(Icons.add),
        label: const Text('Submit Complaint'),
      ),
      body: SafeArea(
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : ListView(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 96),
                children: [
                  _ComplaintsSummaryCard(
                    submitted: _countFor(ComplaintStatus.submitted),
                    inProgress: _countFor(ComplaintStatus.inProgress),
                    resolved: _countFor(ComplaintStatus.resolved),
                  ),
                  const SizedBox(height: 16),
                  if (_complaints.isNotEmpty) ...[
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          FilterChip(
                            key: const Key('complaint_filter_all'),
                            label: Text('All (${_complaints.length})'),
                            selected: _selectedStatus == null,
                            onSelected: (_) =>
                                setState(() => _selectedStatus = null),
                          ),
                          const SizedBox(width: 8),
                          for (final status in ComplaintStatus.values) ...[
                            FilterChip(
                              key: Key('complaint_filter_${status.name}'),
                              label: Text(
                                '${status.label} (${_countFor(status)})',
                              ),
                              selected: _selectedStatus == status,
                              onSelected: (_) =>
                                  setState(() => _selectedStatus = status),
                            ),
                            const SizedBox(width: 8),
                          ],
                        ],
                      ),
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
                              Icons.support_agent_outlined,
                              size: 40,
                              color: colors.primary,
                            ),
                            const SizedBox(height: 12),
                            Text(
                              _complaints.isEmpty
                                  ? 'No complaints submitted yet'
                                  : 'No complaints with this status',
                              style: textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 6),
                            Text(
                              _complaints.isEmpty
                                  ? 'Submit maintenance, plumbing, electrical, or noise issues and track their progress.'
                                  : 'Switch status filters to view other complaints.',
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
                    for (final ticket in visible) ...[
                      _ComplaintCard(
                        ticket: ticket,
                        onUpdateStatus: () => _updateStatus(ticket),
                        onDelete: () => _deleteComplaint(ticket),
                      ),
                      const SizedBox(height: 12),
                    ],
                ],
              ),
      ),
    );
  }
}

class _ComplaintsSummaryCard extends StatelessWidget {
  const _ComplaintsSummaryCard({
    required this.submitted,
    required this.inProgress,
    required this.resolved,
  });

  final int submitted;
  final int inProgress;
  final int resolved;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Card(
      key: const Key('complaints_summary_card'),
      color: colors.primaryContainer,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
        child: Row(
          children: [
            Expanded(
              child: _StatusCountColumn(
                label: 'Submitted',
                count: submitted,
                color: colors.onPrimaryContainer,
                textTheme: textTheme,
              ),
            ),
            Expanded(
              child: _StatusCountColumn(
                label: 'In Progress',
                count: inProgress,
                color: colors.onPrimaryContainer,
                textTheme: textTheme,
              ),
            ),
            Expanded(
              child: _StatusCountColumn(
                label: 'Resolved',
                count: resolved,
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

class _StatusCountColumn extends StatelessWidget {
  const _StatusCountColumn({
    required this.label,
    required this.count,
    required this.color,
    required this.textTheme,
  });

  final String label;
  final int count;
  final Color color;
  final TextTheme textTheme;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          '$count',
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

class _ComplaintCard extends StatelessWidget {
  const _ComplaintCard({
    required this.ticket,
    required this.onUpdateStatus,
    required this.onDelete,
  });

  final ComplaintTicket ticket;
  final VoidCallback onUpdateStatus;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    final (statusBg, statusFg) = switch (ticket.status) {
      ComplaintStatus.submitted => (
          colors.errorContainer,
          colors.onErrorContainer,
        ),
      ComplaintStatus.inProgress => (
          colors.tertiaryContainer,
          colors.onTertiaryContainer,
        ),
      ComplaintStatus.resolved => (
          colors.secondaryContainer,
          colors.onSecondaryContainer,
        ),
    };

    return Card(
      key: Key('complaint_card_${ticket.id}'),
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
                        ticket.title,
                        style: textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${ticket.category.label} · ${ticket.priority.label} priority · Updated ${formatIsoDate(ticket.updatedAt)}',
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
                    ticket.status.label,
                    style: textTheme.labelSmall?.copyWith(
                      color: statusFg,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(ticket.description, style: textTheme.bodyMedium),
            if (ticket.resolutionNote.isNotEmpty) ...[
              const SizedBox(height: 8),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: colors.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  'Update note: ${ticket.resolutionNote}',
                  style: textTheme.bodySmall?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton.icon(
                  key: Key('delete_complaint_${ticket.id}'),
                  onPressed: onDelete,
                  icon: const Icon(Icons.delete_outline, size: 18),
                  label: const Text('Delete'),
                ),
                const SizedBox(width: 8),
                FilledButton.tonalIcon(
                  key: Key('update_complaint_status_${ticket.id}'),
                  onPressed: onUpdateStatus,
                  icon: const Icon(Icons.sync_outlined, size: 18),
                  label: const Text('Update Status'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _SubmitComplaintDialog extends StatefulWidget {
  const _SubmitComplaintDialog({required this.now});

  final DateTime now;

  @override
  State<_SubmitComplaintDialog> createState() =>
      _SubmitComplaintDialogState();
}

class _SubmitComplaintDialogState extends State<_SubmitComplaintDialog> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();

  ComplaintCategory _category = ComplaintCategory.plumbing;
  ComplaintPriority _priority = ComplaintPriority.medium;

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  void _save() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final ticket = ComplaintTicket(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      title: _titleController.text.trim(),
      description: _descriptionController.text.trim(),
      category: _category,
      priority: _priority,
      status: ComplaintStatus.submitted,
      createdAt: widget.now,
      updatedAt: widget.now,
    );
    Navigator.of(context).pop(ticket);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Submit Complaint'),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                key: const Key('complaint_title_field'),
                controller: _titleController,
                decoration: const InputDecoration(
                  labelText: 'Issue title',
                  hintText: 'e.g. Leaking bathroom tap',
                  border: OutlineInputBorder(),
                ),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Enter issue title' : null,
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<ComplaintCategory>(
                key: const Key('complaint_category_field'),
                initialValue: _category,
                decoration: const InputDecoration(
                  labelText: 'Category',
                  border: OutlineInputBorder(),
                ),
                items: [
                  for (final c in ComplaintCategory.values)
                    DropdownMenuItem(value: c, child: Text(c.label)),
                ],
                onChanged: (value) {
                  if (value != null) setState(() => _category = value);
                },
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<ComplaintPriority>(
                key: const Key('complaint_priority_field'),
                initialValue: _priority,
                decoration: const InputDecoration(
                  labelText: 'Priority',
                  border: OutlineInputBorder(),
                ),
                items: [
                  for (final p in ComplaintPriority.values)
                    DropdownMenuItem(value: p, child: Text(p.label)),
                ],
                onChanged: (value) {
                  if (value != null) setState(() => _priority = value);
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                key: const Key('complaint_description_field'),
                controller: _descriptionController,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Description',
                  hintText: 'Describe the issue and location',
                  border: OutlineInputBorder(),
                ),
                validator: (v) => (v == null || v.trim().isEmpty)
                    ? 'Enter issue description'
                    : null,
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
          key: const Key('save_complaint_button'),
          onPressed: _save,
          child: const Text('Submit'),
        ),
      ],
    );
  }
}

class _UpdateStatusDialog extends StatefulWidget {
  const _UpdateStatusDialog({required this.ticket, required this.now});

  final ComplaintTicket ticket;
  final DateTime now;

  @override
  State<_UpdateStatusDialog> createState() => _UpdateStatusDialogState();
}

class _UpdateStatusDialogState extends State<_UpdateStatusDialog> {
  late ComplaintStatus _status;
  late final TextEditingController _noteController;

  @override
  void initState() {
    super.initState();
    _status = widget.ticket.nextStatus ?? widget.ticket.status;
    _noteController = TextEditingController(
      text: widget.ticket.resolutionNote,
    );
  }

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  void _confirm() {
    Navigator.of(context).pop(
      widget.ticket.copyWith(
        status: _status,
        resolutionNote: _noteController.text.trim(),
        updatedAt: widget.now,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Update Complaint Status'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            DropdownButtonFormField<ComplaintStatus>(
              key: const Key('complaint_status_dropdown'),
              initialValue: _status,
              decoration: const InputDecoration(
                labelText: 'Status',
                border: OutlineInputBorder(),
              ),
              items: [
                for (final s in ComplaintStatus.values)
                  DropdownMenuItem(value: s, child: Text(s.label)),
              ],
              onChanged: (value) {
                if (value != null) setState(() => _status = value);
              },
            ),
            const SizedBox(height: 12),
            TextFormField(
              key: const Key('complaint_resolution_note_field'),
              controller: _noteController,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: 'Progress / resolution note (optional)',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          key: const Key('confirm_status_update_button'),
          onPressed: _confirm,
          child: const Text('Update'),
        ),
      ],
    );
  }
}
