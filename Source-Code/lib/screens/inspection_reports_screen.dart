import 'dart:convert';
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import '../models/inspection_report.dart';
import '../models/rental_agreement.dart';
import '../services/inspection_storage.dart';
import 'pdf_export_screen.dart';

enum _InspectionFilter { all, damaged, moveIn, moveOut }

class InspectionReportsScreen extends StatefulWidget {
  const InspectionReportsScreen({
    super.key,
    this.storage = const InspectionStorage(),
    this.clock,
  });

  final InspectionStorage storage;
  final DateTime Function()? clock;

  @override
  State<InspectionReportsScreen> createState() =>
      _InspectionReportsScreenState();
}

class _InspectionReportsScreenState extends State<InspectionReportsScreen> {
  List<InspectionReport> _reports = [];
  bool _loading = true;
  _InspectionFilter _filter = _InspectionFilter.all;

  DateTime get _now => (widget.clock ?? DateTime.now)();

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final loaded = await widget.storage.loadReports();
    if (!mounted) return;
    setState(() {
      _reports = _sorted(loaded);
      _loading = false;
    });
  }

  List<InspectionReport> _sorted(List<InspectionReport> items) {
    final copy = List<InspectionReport>.from(items);
    copy.sort((a, b) => b.inspectedAt.compareTo(a.inspectedAt));
    return copy;
  }

  Future<void> _persist(List<InspectionReport> next) async {
    final sorted = _sorted(next);
    setState(() => _reports = sorted);
    await widget.storage.saveReports(sorted);
  }

  Future<void> _createReport() async {
    final created = await showDialog<InspectionReport>(
      context: context,
      builder: (_) => _CreateInspectionDialog(now: _now),
    );
    if (created == null) return;
    await _persist([..._reports, created]);
  }

  Future<void> _updateReport(InspectionReport updated) async {
    final next = _reports
        .map((report) => report.id == updated.id ? updated : report)
        .toList();
    await _persist(next);
  }

  Future<void> _deleteReport(InspectionReport report) async {
    final next = _reports.where((r) => r.id != report.id).toList();
    await _persist(next);
  }

  void _openReport(InspectionReport report) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => InspectionDetailScreen(
          report: report,
          onReportChanged: _updateReport,
        ),
      ),
    );
  }

  List<InspectionReport> _visibleReports() {
    switch (_filter) {
      case _InspectionFilter.all:
        return _reports;
      case _InspectionFilter.damaged:
        return _reports.where((r) => r.damageCount > 0).toList();
      case _InspectionFilter.moveIn:
        return _reports
            .where((r) => r.type == InspectionType.moveIn)
            .toList();
      case _InspectionFilter.moveOut:
        return _reports
            .where((r) => r.type == InspectionType.moveOut)
            .toList();
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final visible = _visibleReports();

    final totalDamages =
        _reports.fold(0, (sum, report) => sum + report.damageCount);
    final totalPhotos =
        _reports.fold(0, (sum, report) => sum + report.photoCount);

    return Scaffold(
      appBar: AppBar(
        title: const Text('House Inspections'),
        actions: [
          IconButton(
            key: const Key('inspections_export_pdf_button'),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const PdfExportScreen(),
              ),
            ),
            tooltip: 'Export PDF',
            icon: const Icon(Icons.picture_as_pdf_outlined),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        key: const Key('add_inspection_fab'),
        onPressed: _createReport,
        icon: const Icon(Icons.add),
        label: const Text('New Report'),
      ),
      body: SafeArea(
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : ListView(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 96),
                children: [
                  _InspectionSummaryCard(
                    reportCount: _reports.length,
                    damageCount: totalDamages,
                    photoCount: totalPhotos,
                  ),
                  const SizedBox(height: 16),
                  if (_reports.isNotEmpty) ...[
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          FilterChip(
                            key: const Key('inspection_filter_all'),
                            label: Text('All (${_reports.length})'),
                            selected: _filter == _InspectionFilter.all,
                            onSelected: (_) =>
                                setState(() => _filter = _InspectionFilter.all),
                          ),
                          const SizedBox(width: 8),
                          FilterChip(
                            key: const Key('inspection_filter_damaged'),
                            label: Text(
                              'With Damage (${_reports.where((r) => r.damageCount > 0).length})',
                            ),
                            selected: _filter == _InspectionFilter.damaged,
                            onSelected: (_) => setState(
                              () => _filter = _InspectionFilter.damaged,
                            ),
                          ),
                          const SizedBox(width: 8),
                          FilterChip(
                            key: const Key('inspection_filter_moveIn'),
                            label: const Text('Move-In'),
                            selected: _filter == _InspectionFilter.moveIn,
                            onSelected: (_) => setState(
                              () => _filter = _InspectionFilter.moveIn,
                            ),
                          ),
                          const SizedBox(width: 8),
                          FilterChip(
                            key: const Key('inspection_filter_moveOut'),
                            label: const Text('Move-Out'),
                            selected: _filter == _InspectionFilter.moveOut,
                            onSelected: (_) => setState(
                              () => _filter = _InspectionFilter.moveOut,
                            ),
                          ),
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
                              Icons.fact_check_outlined,
                              size: 40,
                              color: colors.primary,
                            ),
                            const SizedBox(height: 12),
                            Text(
                              _reports.isEmpty
                                  ? 'No inspection reports yet'
                                  : 'No reports match this filter',
                              style: textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 6),
                            Text(
                              _reports.isEmpty
                                  ? 'Create a move-in, move-out, or routine report with room photos and damage notes.'
                                  : 'Try selecting another filter to view reports.',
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
                    for (final report in visible) ...[
                      _InspectionReportCard(
                        report: report,
                        onTap: () => _openReport(report),
                        onDelete: () => _deleteReport(report),
                      ),
                      const SizedBox(height: 12),
                    ],
                ],
              ),
      ),
    );
  }
}

class InspectionDetailScreen extends StatefulWidget {
  const InspectionDetailScreen({
    super.key,
    required this.report,
    required this.onReportChanged,
  });

  final InspectionReport report;
  final Future<void> Function(InspectionReport updated) onReportChanged;

  @override
  State<InspectionDetailScreen> createState() => _InspectionDetailScreenState();
}

class _InspectionDetailScreenState extends State<InspectionDetailScreen> {
  late InspectionReport _report;

  @override
  void initState() {
    super.initState();
    _report = widget.report;
  }

  Future<void> _saveReport(InspectionReport next) async {
    setState(() => _report = next);
    await widget.onReportChanged(next);
  }

  Future<void> _addRoomItem() async {
    final created = await showDialog<InspectionItem>(
      context: context,
      builder: (_) => const _AddRoomItemDialog(),
    );
    if (created == null) return;
    await _saveReport(
      _report.copyWith(items: [..._report.items, created]),
    );
  }

  Future<void> _addPhotoToItem(InspectionItem item) async {
    final photo = await showDialog<InspectionPhoto>(
      context: context,
      builder: (_) => _AddPhotoDialog(roomName: item.room),
    );
    if (photo == null) return;
    final nextItems = _report.items
        .map(
          (existing) => existing.id == item.id
              ? existing.copyWith(photos: [...existing.photos, photo])
              : existing,
        )
        .toList();
    await _saveReport(_report.copyWith(items: nextItems));
  }

  Future<void> _deleteItem(InspectionItem item) async {
    final nextItems =
        _report.items.where((existing) => existing.id != item.id).toList();
    await _saveReport(_report.copyWith(items: nextItems));
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        title: Text(_report.propertyName),
      ),
      floatingActionButton: FloatingActionButton.extended(
        key: const Key('add_room_inspection_button'),
        onPressed: _addRoomItem,
        icon: const Icon(Icons.add_a_photo_outlined),
        label: const Text('Add Room Note'),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 96),
          children: [
            Card(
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
                          '${_report.type.label} Inspection',
                          style: textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: colors.onPrimaryContainer,
                          ),
                        ),
                        _SeverityBadge(severity: _report.highestSeverity),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Date: ${formatIsoDate(_report.inspectedAt)} · ${_report.damageCount} damaged · ${_report.photoCount} photos',
                      style: textTheme.bodySmall?.copyWith(
                        color: colors.onPrimaryContainer,
                      ),
                    ),
                    if (_report.generalNotes.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Text(
                        _report.generalNotes,
                        style: textTheme.bodyMedium?.copyWith(
                          color: colors.onPrimaryContainer,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            if (_report.items.isEmpty)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    children: [
                      Icon(
                        Icons.home_repair_service_outlined,
                        size: 38,
                        color: colors.primary,
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'No room notes yet',
                        style: textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Add room damage notes and inspection photos to build this report.',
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
              for (final item in _report.items) ...[
                _InspectionItemCard(
                  item: item,
                  onAddPhoto: () => _addPhotoToItem(item),
                  onDelete: () => _deleteItem(item),
                ),
                const SizedBox(height: 12),
              ],
          ],
        ),
      ),
    );
  }
}

class _InspectionSummaryCard extends StatelessWidget {
  const _InspectionSummaryCard({
    required this.reportCount,
    required this.damageCount,
    required this.photoCount,
  });

  final int reportCount;
  final int damageCount;
  final int photoCount;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Card(
      key: const Key('inspection_summary_card'),
      color: colors.primaryContainer,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
        child: Row(
          children: [
            Expanded(
              child: _StatColumn(
                icon: Icons.fact_check_outlined,
                label: 'Reports',
                value: '$reportCount',
                color: colors.onPrimaryContainer,
              ),
            ),
            Expanded(
              child: _StatColumn(
                icon: Icons.report_problem_outlined,
                label: 'Damages',
                value: '$damageCount',
                color: colors.onPrimaryContainer,
              ),
            ),
            Expanded(
              child: _StatColumn(
                icon: Icons.photo_camera_outlined,
                label: 'Photos',
                value: '$photoCount',
                color: colors.onPrimaryContainer,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatColumn extends StatelessWidget {
  const _StatColumn({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, color: color),
        const SizedBox(height: 4),
        Text(
          value,
          style: textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w800,
            color: color,
          ),
        ),
        Text(label, style: textTheme.labelMedium?.copyWith(color: color)),
      ],
    );
  }
}

class _SeverityBadge extends StatelessWidget {
  const _SeverityBadge({required this.severity});

  final DamageSeverity severity;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    final (bg, fg) = switch (severity) {
      DamageSeverity.none => (
          colors.secondaryContainer,
          colors.onSecondaryContainer,
        ),
      DamageSeverity.minor => (
          colors.tertiaryContainer,
          colors.onTertiaryContainer,
        ),
      DamageSeverity.moderate => (
          colors.tertiaryContainer,
          colors.onTertiaryContainer,
        ),
      DamageSeverity.major => (
          colors.errorContainer,
          colors.onErrorContainer,
        ),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        severity.label,
        style: textTheme.labelSmall?.copyWith(
          color: fg,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _InspectionReportCard extends StatelessWidget {
  const _InspectionReportCard({
    required this.report,
    required this.onTap,
    required this.onDelete,
  });

  final InspectionReport report;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Card(
      key: Key('inspection_report_card_${report.id}'),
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
                          report.propertyName,
                          style: textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${report.type.label} · ${formatIsoDate(report.inspectedAt)}',
                          style: textTheme.bodySmall?.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  _SeverityBadge(severity: report.highestSeverity),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                '${report.items.length} rooms · ${report.damageCount} damage notes · ${report.photoCount} photos',
                style: textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              if (report.generalNotes.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(
                  report.generalNotes,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.bodySmall?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ],
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton.icon(
                    key: Key('delete_inspection_${report.id}'),
                    onPressed: onDelete,
                    icon: const Icon(Icons.delete_outline, size: 18),
                    label: const Text('Delete'),
                  ),
                  const SizedBox(width: 8),
                  FilledButton.tonal(
                    onPressed: onTap,
                    child: const Text('Open Report'),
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

class _InspectionItemCard extends StatelessWidget {
  const _InspectionItemCard({
    required this.item,
    required this.onAddPhoto,
    required this.onDelete,
  });

  final InspectionItem item;
  final VoidCallback onAddPhoto;
  final VoidCallback onDelete;

  Uint8List? _decode(String? encoded) {
    if (encoded == null || encoded.isEmpty) return null;
    try {
      return base64Decode(encoded);
    } on FormatException {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Card(
      key: Key('inspection_item_card_${item.id}'),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    item.room,
                    style: textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                _SeverityBadge(severity: item.severity),
              ],
            ),
            if (item.damageNotes.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(item.damageNotes, style: textTheme.bodyMedium),
            ],
            if (item.photos.isNotEmpty) ...[
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final photo in item.photos)
                    _PhotoChip(
                      photo: photo,
                      bytes: _decode(photo.imageBase64),
                      colors: colors,
                    ),
                ],
              ),
            ],
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton.icon(
                  key: Key('delete_room_item_${item.id}'),
                  onPressed: onDelete,
                  icon: const Icon(Icons.delete_outline, size: 18),
                  label: const Text('Remove'),
                ),
                const SizedBox(width: 8),
                OutlinedButton.icon(
                  key: Key('add_photo_to_item_${item.id}'),
                  onPressed: onAddPhoto,
                  icon: const Icon(Icons.add_a_photo_outlined, size: 18),
                  label: const Text('Add Photo'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _PhotoChip extends StatelessWidget {
  const _PhotoChip({
    required this.photo,
    required this.bytes,
    required this.colors,
  });

  final InspectionPhoto photo;
  final Uint8List? bytes;
  final ColorScheme colors;

  @override
  Widget build(BuildContext context) {
    final subtitle =
        photo.fileName.isNotEmpty ? ' (${photo.fileName})' : '';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: colors.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (bytes != null) ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: Image.memory(
                bytes!,
                width: 28,
                height: 28,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) =>
                    const Icon(Icons.photo_outlined, size: 18),
              ),
            ),
            const SizedBox(width: 6),
          ] else ...[
            const Icon(Icons.photo_outlined, size: 18),
            const SizedBox(width: 6),
          ],
          Text('${photo.label}$subtitle'),
        ],
      ),
    );
  }
}

class _CreateInspectionDialog extends StatefulWidget {
  const _CreateInspectionDialog({required this.now});

  final DateTime now;

  @override
  State<_CreateInspectionDialog> createState() =>
      _CreateInspectionDialogState();
}

class _CreateInspectionDialogState extends State<_CreateInspectionDialog> {
  final _formKey = GlobalKey<FormState>();
  final _propertyController = TextEditingController();
  final _notesController = TextEditingController();
  InspectionType _type = InspectionType.moveIn;

  @override
  void dispose() {
    _propertyController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  void _save() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final report = InspectionReport(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      propertyName: _propertyController.text.trim(),
      type: _type,
      inspectedAt: widget.now,
      generalNotes: _notesController.text.trim(),
    );
    Navigator.of(context).pop(report);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('New Inspection Report'),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                key: const Key('inspection_property_field'),
                controller: _propertyController,
                decoration: const InputDecoration(
                  labelText: 'Property name',
                  border: OutlineInputBorder(),
                ),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Enter property name' : null,
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<InspectionType>(
                key: const Key('inspection_type_field'),
                initialValue: _type,
                decoration: const InputDecoration(
                  labelText: 'Inspection type',
                  border: OutlineInputBorder(),
                ),
                items: [
                  for (final type in InspectionType.values)
                    DropdownMenuItem(value: type, child: Text(type.label)),
                ],
                onChanged: (value) {
                  if (value != null) setState(() => _type = value);
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                key: const Key('inspection_notes_field'),
                controller: _notesController,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'General notes (optional)',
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
          key: const Key('save_inspection_button'),
          onPressed: _save,
          child: const Text('Create'),
        ),
      ],
    );
  }
}

class _AddRoomItemDialog extends StatefulWidget {
  const _AddRoomItemDialog();

  @override
  State<_AddRoomItemDialog> createState() => _AddRoomItemDialogState();
}

class _AddRoomItemDialogState extends State<_AddRoomItemDialog> {
  final _formKey = GlobalKey<FormState>();
  final _roomController = TextEditingController();
  final _damageNotesController = TextEditingController();
  final _photoLabelController = TextEditingController();
  final _photoFileController = TextEditingController();
  DamageSeverity _severity = DamageSeverity.none;

  @override
  void dispose() {
    _roomController.dispose();
    _damageNotesController.dispose();
    _photoLabelController.dispose();
    _photoFileController.dispose();
    super.dispose();
  }

  void _save() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final photoLabel = _photoLabelController.text.trim();
    final photoFile = _photoFileController.text.trim();
    final photos = (photoLabel.isNotEmpty || photoFile.isNotEmpty)
        ? [
            InspectionPhoto(
              id: DateTime.now().microsecondsSinceEpoch.toString(),
              label: photoLabel.isNotEmpty ? photoLabel : 'Inspection photo',
              fileName: photoFile,
            ),
          ]
        : const <InspectionPhoto>[];

    final item = InspectionItem(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      room: _roomController.text.trim(),
      severity: _severity,
      damageNotes: _damageNotesController.text.trim(),
      photos: photos,
    );
    Navigator.of(context).pop(item);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Add Room Note'),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                key: const Key('room_name_field'),
                controller: _roomController,
                decoration: const InputDecoration(
                  labelText: 'Room / Area',
                  hintText: 'e.g. Kitchen, Living Room',
                  border: OutlineInputBorder(),
                ),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Enter room name' : null,
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<DamageSeverity>(
                key: const Key('room_severity_field'),
                initialValue: _severity,
                decoration: const InputDecoration(
                  labelText: 'Damage severity',
                  border: OutlineInputBorder(),
                ),
                items: [
                  for (final s in DamageSeverity.values)
                    DropdownMenuItem(value: s, child: Text(s.label)),
                ],
                onChanged: (value) {
                  if (value != null) setState(() => _severity = value);
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                key: const Key('room_damage_notes_field'),
                controller: _damageNotesController,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Damage notes',
                  hintText: 'Describe scratches, leaks, paint marks, etc.',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                key: const Key('room_photo_label_field'),
                controller: _photoLabelController,
                decoration: const InputDecoration(
                  labelText: 'Photo caption (optional)',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                key: const Key('room_photo_filename_field'),
                controller: _photoFileController,
                decoration: const InputDecoration(
                  labelText: 'Photo file name (optional)',
                  hintText: 'e.g. kitchen_sink.jpg',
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
          key: const Key('save_room_item_button'),
          onPressed: _save,
          child: const Text('Save'),
        ),
      ],
    );
  }
}

class _AddPhotoDialog extends StatefulWidget {
  const _AddPhotoDialog({required this.roomName});

  final String roomName;

  @override
  State<_AddPhotoDialog> createState() => _AddPhotoDialogState();
}

class _AddPhotoDialogState extends State<_AddPhotoDialog> {
  final _formKey = GlobalKey<FormState>();
  final _labelController = TextEditingController();
  final _fileController = TextEditingController();

  @override
  void dispose() {
    _labelController.dispose();
    _fileController.dispose();
    super.dispose();
  }

  void _save() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    Navigator.of(context).pop(
      InspectionPhoto(
        id: DateTime.now().microsecondsSinceEpoch.toString(),
        label: _labelController.text.trim(),
        fileName: _fileController.text.trim(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('Add Photo · ${widget.roomName}'),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextFormField(
              key: const Key('extra_photo_label_field'),
              controller: _labelController,
              decoration: const InputDecoration(
                labelText: 'Photo caption',
                border: OutlineInputBorder(),
              ),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Enter caption' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              key: const Key('extra_photo_filename_field'),
              controller: _fileController,
              decoration: const InputDecoration(
                labelText: 'Photo file name (optional)',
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
          key: const Key('save_extra_photo_button'),
          onPressed: _save,
          child: const Text('Add'),
        ),
      ],
    );
  }
}
