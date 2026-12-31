import 'package:material_ui/material_ui.dart';

import '../models/agreement_checklist.dart';
import '../models/rental_agreement.dart';
import '../services/checklist_storage.dart';

enum _ChecklistFilter { all, pending, signed }

class AgreementChecklistScreen extends StatefulWidget {
  const AgreementChecklistScreen({
    super.key,
    this.storage = const ChecklistStorage(),
    this.clock,
  });

  final ChecklistStorage storage;
  final DateTime Function()? clock;

  @override
  State<AgreementChecklistScreen> createState() =>
      _AgreementChecklistScreenState();
}

class _AgreementChecklistScreenState extends State<AgreementChecklistScreen> {
  List<AgreementChecklist> _checklists = [];
  bool _loading = true;
  _ChecklistFilter _filter = _ChecklistFilter.all;

  DateTime get _now => (widget.clock ?? DateTime.now)();

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final loaded = await widget.storage.loadChecklists();
    if (!mounted) return;
    setState(() {
      _checklists = _sorted(loaded);
      _loading = false;
    });
  }

  List<AgreementChecklist> _sorted(List<AgreementChecklist> items) {
    final copy = List<AgreementChecklist>.from(items);
    copy.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    return copy;
  }

  Future<void> _persist(List<AgreementChecklist> next) async {
    final sorted = _sorted(next);
    setState(() => _checklists = sorted);
    await widget.storage.saveChecklists(sorted);
  }

  Future<void> _createChecklist() async {
    final created = await showDialog<AgreementChecklist>(
      context: context,
      builder: (_) => _CreateChecklistDialog(now: _now),
    );
    if (created == null) return;
    await _persist([..._checklists, created]);
  }

  Future<void> _updateChecklist(AgreementChecklist updated) async {
    final next = _checklists
        .map((item) => item.id == updated.id ? updated : item)
        .toList();
    await _persist(next);
  }

  Future<void> _deleteChecklist(AgreementChecklist checklist) async {
    final next = _checklists.where((c) => c.id != checklist.id).toList();
    await _persist(next);
  }

  void _openChecklist(AgreementChecklist checklist) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => AgreementChecklistDetailScreen(
          checklist: checklist,
          clock: widget.clock,
          onChecklistChanged: _updateChecklist,
        ),
      ),
    );
  }

  List<AgreementChecklist> _visibleChecklists() {
    switch (_filter) {
      case _ChecklistFilter.all:
        return _checklists;
      case _ChecklistFilter.pending:
        return _checklists.where((c) => !c.isVerifiedAndSigned).toList();
      case _ChecklistFilter.signed:
        return _checklists.where((c) => c.isVerifiedAndSigned).toList();
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final visible = _visibleChecklists();

    final signedCount =
        _checklists.where((c) => c.isVerifiedAndSigned).length;
    final pendingCount = _checklists.length - signedCount;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Agreement Checklists'),
      ),
      floatingActionButton: FloatingActionButton.extended(
        key: const Key('add_checklist_fab'),
        onPressed: _createChecklist,
        icon: const Icon(Icons.add),
        label: const Text('New Checklist'),
      ),
      body: SafeArea(
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : ListView(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 96),
                children: [
                  _ChecklistSummaryCard(
                    totalCount: _checklists.length,
                    signedCount: signedCount,
                    pendingCount: pendingCount,
                  ),
                  const SizedBox(height: 16),
                  if (_checklists.isNotEmpty) ...[
                    Wrap(
                      spacing: 8,
                      children: [
                        FilterChip(
                          key: const Key('checklist_filter_all'),
                          label: Text('All (${_checklists.length})'),
                          selected: _filter == _ChecklistFilter.all,
                          onSelected: (_) =>
                              setState(() => _filter = _ChecklistFilter.all),
                        ),
                        FilterChip(
                          key: const Key('checklist_filter_pending'),
                          label: Text('Pending ($pendingCount)'),
                          selected: _filter == _ChecklistFilter.pending,
                          onSelected: (_) => setState(
                            () => _filter = _ChecklistFilter.pending,
                          ),
                        ),
                        FilterChip(
                          key: const Key('checklist_filter_signed'),
                          label: Text('Signed ($signedCount)'),
                          selected: _filter == _ChecklistFilter.signed,
                          onSelected: (_) =>
                              setState(() => _filter = _ChecklistFilter.signed),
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
                              Icons.checklist_rtl_outlined,
                              size: 40,
                              color: colors.primary,
                            ),
                            const SizedBox(height: 12),
                            Text(
                              _checklists.isEmpty
                                  ? 'No agreement checklists yet'
                                  : 'No checklists match this filter',
                              style: textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 6),
                            Text(
                              _checklists.isEmpty
                                  ? 'Verify rental terms item-by-item and capture a signature before signing.'
                                  : 'Switch filters to inspect other checklists.',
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
                    for (final checklist in visible) ...[
                      _ChecklistCard(
                        checklist: checklist,
                        onTap: () => _openChecklist(checklist),
                        onDelete: () => _deleteChecklist(checklist),
                      ),
                      const SizedBox(height: 12),
                    ],
                ],
              ),
      ),
    );
  }
}

class AgreementChecklistDetailScreen extends StatefulWidget {
  const AgreementChecklistDetailScreen({
    super.key,
    required this.checklist,
    required this.onChecklistChanged,
    this.clock,
  });

  final AgreementChecklist checklist;
  final Future<void> Function(AgreementChecklist updated) onChecklistChanged;
  final DateTime Function()? clock;

  @override
  State<AgreementChecklistDetailScreen> createState() =>
      _AgreementChecklistDetailScreenState();
}

class _AgreementChecklistDetailScreenState
    extends State<AgreementChecklistDetailScreen> {
  late AgreementChecklist _checklist;
  late final TextEditingController _signerController;
  late SignerRole _role;
  late List<List<SignaturePoint>> _strokes;
  String? _validationError;

  DateTime get _now => (widget.clock ?? DateTime.now)();

  @override
  void initState() {
    super.initState();
    _checklist = widget.checklist;
    _signerController = TextEditingController(text: _checklist.signerName);
    _role = _checklist.signerRole;
    _strokes = _checklist.signatureStrokes
        .map((stroke) => List<SignaturePoint>.from(stroke))
        .toList();
  }

  @override
  void dispose() {
    _signerController.dispose();
    super.dispose();
  }

  Future<void> _save(AgreementChecklist next) async {
    setState(() {
      _checklist = next;
      _validationError = null;
    });
    await widget.onChecklistChanged(next);
  }

  Future<void> _toggleItem(ChecklistItem item) async {
    final now = _now;
    final nextVerified = !item.isVerified;
    final verifier = _signerController.text.trim();
    final updatedItems = _checklist.items.map((existing) {
      if (existing.id != item.id) return existing;
      return existing.copyWith(
        isVerified: nextVerified,
        verifiedBy: nextVerified ? verifier : '',
        verifiedAt: nextVerified ? now : null,
        clearVerifiedAt: !nextVerified,
      );
    }).toList();

    await _save(
      _checklist.copyWith(
        items: updatedItems,
        clearSignedAt: !nextVerified,
        updatedAt: now,
      ),
    );
  }

  Future<void> _addItem() async {
    final created = await showDialog<ChecklistItem>(
      context: context,
      builder: (_) => const _AddChecklistItemDialog(),
    );
    if (created == null) return;
    await _save(
      _checklist.copyWith(
        items: [..._checklist.items, created],
        clearSignedAt: true,
        updatedAt: _now,
      ),
    );
  }

  Future<void> _deleteItem(ChecklistItem item) async {
    final nextItems =
        _checklist.items.where((existing) => existing.id != item.id).toList();
    await _save(
      _checklist.copyWith(
        items: nextItems,
        clearSignedAt: true,
        updatedAt: _now,
      ),
    );
  }

  void _startStroke(Offset position) {
    if (_checklist.isVerifiedAndSigned) return;
    setState(() {
      _strokes = [
        ..._strokes,
        [SignaturePoint(position.dx, position.dy)],
      ];
      _validationError = null;
    });
  }

  void _appendStroke(Offset position) {
    if (_checklist.isVerifiedAndSigned || _strokes.isEmpty) return;
    setState(() {
      _strokes.last.add(SignaturePoint(position.dx, position.dy));
    });
  }

  void _clearSignature() {
    if (_checklist.isVerifiedAndSigned) return;
    setState(() {
      _strokes = [];
      _validationError = null;
    });
  }

  Future<void> _verifyAndSign() async {
    final signer = _signerController.text.trim();
    if (!_checklist.allItemsVerified) {
      setState(() {
        _validationError =
            'Verify all checklist items before signing the agreement.';
      });
      return;
    }
    if (signer.isEmpty) {
      setState(() {
        _validationError = 'Enter signer full name.';
      });
      return;
    }
    if (!_strokes.any((stroke) => stroke.isNotEmpty)) {
      setState(() {
        _validationError = 'Draw a signature in the box above.';
      });
      return;
    }

    final now = _now;
    await _save(
      _checklist.copyWith(
        signerName: signer,
        signerRole: _role,
        signatureStrokes: _strokes
            .map((stroke) => List<SignaturePoint>.from(stroke))
            .toList(),
        signedAt: now,
        updatedAt: now,
      ),
    );
  }

  Future<void> _unlockSignature() async {
    await _save(
      _checklist.copyWith(
        clearSignedAt: true,
        updatedAt: _now,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final signed = _checklist.isVerifiedAndSigned;

    return Scaffold(
      appBar: AppBar(
        title: Text(_checklist.agreementName),
      ),
      floatingActionButton: FloatingActionButton.extended(
        key: const Key('add_checklist_item_fab'),
        onPressed: _addItem,
        icon: const Icon(Icons.add),
        label: const Text('Add Item'),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 96),
          children: [
            Card(
              key: const Key('checklist_progress_card'),
              color: colors.primaryContainer,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Verification Progress',
                          style: textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: colors.onPrimaryContainer,
                          ),
                        ),
                        _ChecklistStatusBadge(checklist: _checklist),
                      ],
                    ),
                    const SizedBox(height: 8),
                    LinearProgressIndicator(
                      value: _checklist.progress,
                      minHeight: 8,
                      borderRadius: BorderRadius.circular(4),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '${_checklist.verifiedCount} of ${_checklist.totalCount} items verified',
                      style: textTheme.bodySmall?.copyWith(
                        color: colors.onPrimaryContainer,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            if (_checklist.items.isEmpty)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Text(
                    'No checklist items yet. Tap "Add Item" to add verification clauses.',
                    style: textTheme.bodyMedium?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ),
              )
            else
              for (final item in _checklist.items) ...[
                Card(
                  key: Key('checklist_item_${item.id}'),
                  child: CheckboxListTile(
                    key: Key('checklist_checkbox_${item.id}'),
                    value: item.isVerified,
                    onChanged: (_) => _toggleItem(item),
                    controlAffinity: ListTileControlAffinity.leading,
                    title: Text(
                      item.title,
                      style: textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        decoration: item.isVerified
                            ? TextDecoration.lineThrough
                            : null,
                      ),
                    ),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (item.notes.isNotEmpty) Text(item.notes),
                        if (item.isVerified && item.verifiedAt != null) ...[
                          const SizedBox(height: 2),
                          Text(
                            item.verifiedBy.isNotEmpty
                                ? 'Verified by ${item.verifiedBy} · ${formatIsoDate(item.verifiedAt!)}'
                                : 'Verified on ${formatIsoDate(item.verifiedAt!)}',
                            style: textTheme.labelSmall?.copyWith(
                              color: colors.primary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ],
                    ),
                    secondary: IconButton(
                      key: Key('delete_checklist_item_${item.id}'),
                      onPressed: () => _deleteItem(item),
                      tooltip: 'Remove item',
                      icon: const Icon(Icons.delete_outline, size: 20),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
              ],
            const SizedBox(height: 12),
            Card(
              key: const Key('signature_section_card'),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Verification & Signature',
                          style: textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        if (!signed)
                          TextButton.icon(
                            key: const Key('clear_signature_button'),
                            onPressed: _clearSignature,
                            icon: const Icon(Icons.cleaning_services_outlined,
                                size: 18),
                            label: const Text('Clear'),
                          ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      key: const Key('checklist_signer_field'),
                      controller: _signerController,
                      enabled: !signed,
                      decoration: const InputDecoration(
                        labelText: 'Signer full name',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<SignerRole>(
                      key: const Key('checklist_role_field'),
                      initialValue: _role,
                      decoration: const InputDecoration(
                        labelText: 'Signer role',
                        border: OutlineInputBorder(),
                      ),
                      items: [
                        for (final role in SignerRole.values)
                          DropdownMenuItem(
                            value: role,
                            child: Text(role.label),
                          ),
                      ],
                      onChanged: signed
                          ? null
                          : (value) {
                              if (value != null) setState(() => _role = value);
                            },
                    ),
                    const SizedBox(height: 12),
                    Text(
                      signed ? 'Captured Signature' : 'Sign inside box below',
                      style: textTheme.labelMedium?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Container(
                      key: const Key('signature_pad_area'),
                      height: 140,
                      decoration: BoxDecoration(
                        color: colors.surfaceContainerLowest,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: colors.outlineVariant),
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(14),
                        child: GestureDetector(
                          onPanStart: (details) =>
                              _startStroke(details.localPosition),
                          onPanUpdate: (details) =>
                              _appendStroke(details.localPosition),
                          child: CustomPaint(
                            painter: _SignaturePainter(
                              strokes: _strokes,
                              strokeColor: colors.primary,
                            ),
                            child: const SizedBox.expand(),
                          ),
                        ),
                      ),
                    ),
                    if (_validationError != null) ...[
                      const SizedBox(height: 10),
                      Text(
                        _validationError!,
                        key: const Key('checklist_validation_error'),
                        style: TextStyle(
                          color: colors.error,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                    const SizedBox(height: 14),
                    if (signed) ...[
                      Container(
                        key: const Key('signed_confirmation_banner'),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: colors.secondaryContainer,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.verified_outlined,
                              color: colors.onSecondaryContainer,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                'Signed by ${_checklist.signerName} (${_checklist.signerRole.label}) on ${formatIsoDate(_checklist.signedAt!)}',
                                style: textTheme.bodySmall?.copyWith(
                                  color: colors.onSecondaryContainer,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 10),
                      OutlinedButton.icon(
                        key: const Key('unlock_signature_button'),
                        onPressed: _unlockSignature,
                        icon: const Icon(Icons.edit_outlined),
                        label: const Text('Unlock / Re-sign'),
                      ),
                    ] else
                      FilledButton.icon(
                        key: const Key('sign_checklist_button'),
                        onPressed: _verifyAndSign,
                        icon: const Icon(Icons.draw_outlined),
                        label: const Text('Verify & Sign Agreement'),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SignaturePainter extends CustomPainter {
  const _SignaturePainter({
    required this.strokes,
    required this.strokeColor,
  });

  final List<List<SignaturePoint>> strokes;
  final Color strokeColor;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = strokeColor
      ..strokeWidth = 2.6
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    for (final stroke in strokes) {
      if (stroke.isEmpty) continue;
      if (stroke.length == 1) {
        canvas.drawCircle(
          Offset(stroke.first.dx, stroke.first.dy),
          1.3,
          paint..style = PaintingStyle.fill,
        );
        paint.style = PaintingStyle.stroke;
        continue;
      }
      final path = Path()..moveTo(stroke.first.dx, stroke.first.dy);
      for (var i = 1; i < stroke.length; i++) {
        path.lineTo(stroke[i].dx, stroke[i].dy);
      }
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _SignaturePainter oldDelegate) => true;
}

class _ChecklistSummaryCard extends StatelessWidget {
  const _ChecklistSummaryCard({
    required this.totalCount,
    required this.signedCount,
    required this.pendingCount,
  });

  final int totalCount;
  final int signedCount;
  final int pendingCount;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Card(
      key: const Key('checklist_summary_card'),
      color: colors.primaryContainer,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
        child: Row(
          children: [
            Expanded(
              child: _SummaryStat(
                label: 'Total',
                value: '$totalCount',
                color: colors.onPrimaryContainer,
                textTheme: textTheme,
              ),
            ),
            Expanded(
              child: _SummaryStat(
                label: 'Pending',
                value: '$pendingCount',
                color: colors.onPrimaryContainer,
                textTheme: textTheme,
              ),
            ),
            Expanded(
              child: _SummaryStat(
                label: 'Signed',
                value: '$signedCount',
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

class _SummaryStat extends StatelessWidget {
  const _SummaryStat({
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

class _ChecklistStatusBadge extends StatelessWidget {
  const _ChecklistStatusBadge({required this.checklist});

  final AgreementChecklist checklist;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    final (label, bg, fg) = checklist.isVerifiedAndSigned
        ? (
            'Verified & Signed',
            colors.secondaryContainer,
            colors.onSecondaryContainer,
          )
        : checklist.allItemsVerified
            ? (
                'Ready to Sign',
                colors.tertiaryContainer,
                colors.onTertiaryContainer,
              )
            : (
                'In Progress',
                colors.surfaceContainerHighest,
                colors.onSurfaceVariant,
              );

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        label,
        style: textTheme.labelSmall?.copyWith(
          color: fg,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _ChecklistCard extends StatelessWidget {
  const _ChecklistCard({
    required this.checklist,
    required this.onTap,
    required this.onDelete,
  });

  final AgreementChecklist checklist;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Card(
      key: Key('checklist_card_${checklist.id}'),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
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
                          checklist.agreementName,
                          style: textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${checklist.verifiedCount}/${checklist.totalCount} verified · Updated ${formatIsoDate(checklist.updatedAt)}',
                          style: textTheme.bodySmall?.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  _ChecklistStatusBadge(checklist: checklist),
                ],
              ),
              if (checklist.isVerifiedAndSigned) ...[
                const SizedBox(height: 8),
                Text(
                  'Signed by ${checklist.signerName} (${checklist.signerRole.label})',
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
                    key: Key('delete_checklist_${checklist.id}'),
                    onPressed: onDelete,
                    icon: const Icon(Icons.delete_outline, size: 18),
                    label: const Text('Delete'),
                  ),
                  const SizedBox(width: 8),
                  FilledButton.tonal(
                    onPressed: onTap,
                    child: const Text('Open Checklist'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CreateChecklistDialog extends StatefulWidget {
  const _CreateChecklistDialog({required this.now});

  final DateTime now;

  @override
  State<_CreateChecklistDialog> createState() => _CreateChecklistDialogState();
}

class _CreateChecklistDialogState extends State<_CreateChecklistDialog> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  bool _includeDefaultItems = true;

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  void _save() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final checklist = AgreementChecklist(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      agreementName: _nameController.text.trim(),
      items: _includeDefaultItems
          ? AgreementChecklist.defaultItems()
          : const [],
      updatedAt: widget.now,
    );
    Navigator.of(context).pop(checklist);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('New Agreement Checklist'),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                key: const Key('checklist_name_field'),
                controller: _nameController,
                decoration: const InputDecoration(
                  labelText: 'Agreement / Property name',
                  hintText: 'e.g. Maple Residency Lease 2026',
                  border: OutlineInputBorder(),
                ),
                validator: (v) => (v == null || v.trim().isEmpty)
                    ? 'Enter agreement name'
                    : null,
              ),
              const SizedBox(height: 8),
              CheckboxListTile(
                key: const Key('checklist_include_defaults_checkbox'),
                value: _includeDefaultItems,
                contentPadding: EdgeInsets.zero,
                title: const Text('Include standard rental clauses'),
                onChanged: (value) {
                  if (value != null) {
                    setState(() => _includeDefaultItems = value);
                  }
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
          key: const Key('save_checklist_button'),
          onPressed: _save,
          child: const Text('Create'),
        ),
      ],
    );
  }
}

class _AddChecklistItemDialog extends StatefulWidget {
  const _AddChecklistItemDialog();

  @override
  State<_AddChecklistItemDialog> createState() =>
      _AddChecklistItemDialogState();
}

class _AddChecklistItemDialogState extends State<_AddChecklistItemDialog> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _notesController = TextEditingController();

  @override
  void dispose() {
    _titleController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  void _save() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    Navigator.of(context).pop(
      ChecklistItem(
        id: DateTime.now().microsecondsSinceEpoch.toString(),
        title: _titleController.text.trim(),
        notes: _notesController.text.trim(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Add Verification Item'),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextFormField(
              key: const Key('checklist_item_title_field'),
              controller: _titleController,
              decoration: const InputDecoration(
                labelText: 'Clause / Check title',
                border: OutlineInputBorder(),
              ),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Enter item title' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              key: const Key('checklist_item_notes_field'),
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
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          key: const Key('save_checklist_item_button'),
          onPressed: _save,
          child: const Text('Add'),
        ),
      ],
    );
  }
}
