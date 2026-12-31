import 'package:material_ui/material_ui.dart';

import '../models/property_option.dart';
import '../services/privacy_security_service.dart';
import '../services/property_comparison_storage.dart';
import '../utils/formatters.dart' show formatCurrency;

enum _ComparisonSort { lowestCost, mostFacilities, lowestMoveIn }

class PropertyComparisonScreen extends StatefulWidget {
  const PropertyComparisonScreen({
    super.key,
    this.storage = const PropertyComparisonStorage(),
    this.clock,
  });

  final PropertyComparisonStorage storage;
  final DateTime Function()? clock;

  @override
  State<PropertyComparisonScreen> createState() =>
      _PropertyComparisonScreenState();
}

class _PropertyComparisonScreenState extends State<PropertyComparisonScreen> {
  List<PropertyOption> _properties = [];
  bool _loading = true;
  _ComparisonSort _sort = _ComparisonSort.lowestCost;
  PropertyFacility? _requiredFacility;

  DateTime get _now => (widget.clock ?? DateTime.now)();

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final loaded = await widget.storage.loadProperties();
    if (!mounted) return;
    setState(() {
      _properties = loaded;
      _loading = false;
    });
  }

  Future<void> _persist(List<PropertyOption> next) async {
    setState(() => _properties = next);
    await widget.storage.saveProperties(next);
  }

  Future<void> _addProperty() async {
    final created = await showDialog<PropertyOption>(
      context: context,
      builder: (_) => _PropertyFormDialog(now: _now),
    );
    if (created == null) return;
    await _persist([..._properties, created]);
  }

  Future<void> _editProperty(PropertyOption property) async {
    final updated = await showDialog<PropertyOption>(
      context: context,
      builder: (_) => _PropertyFormDialog(now: _now, initial: property),
    );
    if (updated == null) return;
    final next = _properties
        .map((item) => item.id == property.id ? updated : item)
        .toList();
    await _persist(next);
  }

  Future<void> _deleteProperty(PropertyOption property) async {
    final next = _properties.where((item) => item.id != property.id).toList();
    await _persist(next);
  }

  List<PropertyOption> _visibleProperties() {
    final filtered = _requiredFacility == null
        ? List<PropertyOption>.from(_properties)
        : _properties
            .where((p) => p.facilities.contains(_requiredFacility))
            .toList();

    filtered.sort((a, b) {
      switch (_sort) {
        case _ComparisonSort.lowestCost:
          return a.monthlyTotal.compareTo(b.monthlyTotal);
        case _ComparisonSort.mostFacilities:
          final countCompare = b.facilityCount.compareTo(a.facilityCount);
          return countCompare != 0
              ? countCompare
              : a.monthlyTotal.compareTo(b.monthlyTotal);
        case _ComparisonSort.lowestMoveIn:
          return a.moveInCost.compareTo(b.moveInCost);
      }
    });

    return filtered;
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final visible = _visibleProperties();

    final cheapest = PropertyOption.cheapestMonthly(visible);
    final richest = PropertyOption.mostFacilities(visible);
    final bestValue = PropertyOption.bestValue(visible);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Property Comparison'),
      ),
      floatingActionButton: FloatingActionButton.extended(
        key: const Key('add_property_fab'),
        onPressed: _addProperty,
        icon: const Icon(Icons.add),
        label: const Text('Add Property'),
      ),
      body: SafeArea(
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : ListView(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 96),
                children: [
                  if (visible.length >= 2 &&
                      cheapest != null &&
                      richest != null &&
                      bestValue != null) ...[
                    _ComparisonHighlightsCard(
                      cheapest: cheapest,
                      richest: richest,
                      bestValue: bestValue,
                    ),
                    const SizedBox(height: 16),
                  ],
                  if (_properties.isNotEmpty) ...[
                    Text(
                      'Sort by',
                      style: textTheme.labelMedium?.copyWith(
                        color: colors.onSurfaceVariant,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 6),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          ChoiceChip(
                            key: const Key('compare_sort_cost'),
                            label: const Text('Lowest Cost'),
                            selected: _sort == _ComparisonSort.lowestCost,
                            onSelected: (_) => setState(
                              () => _sort = _ComparisonSort.lowestCost,
                            ),
                          ),
                          const SizedBox(width: 8),
                          ChoiceChip(
                            key: const Key('compare_sort_facilities'),
                            label: const Text('Most Facilities'),
                            selected: _sort == _ComparisonSort.mostFacilities,
                            onSelected: (_) => setState(
                              () => _sort = _ComparisonSort.mostFacilities,
                            ),
                          ),
                          const SizedBox(width: 8),
                          ChoiceChip(
                            key: const Key('compare_sort_movein'),
                            label: const Text('Lowest Move-In'),
                            selected: _sort == _ComparisonSort.lowestMoveIn,
                            onSelected: (_) => setState(
                              () => _sort = _ComparisonSort.lowestMoveIn,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'Must have facility',
                      style: textTheme.labelMedium?.copyWith(
                        color: colors.onSurfaceVariant,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 6),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          FilterChip(
                            key: const Key('compare_facility_all'),
                            label: const Text('Any'),
                            selected: _requiredFacility == null,
                            onSelected: (_) =>
                                setState(() => _requiredFacility = null),
                          ),
                          const SizedBox(width: 8),
                          for (final facility in PropertyFacility.values) ...[
                            FilterChip(
                              key: Key('compare_facility_${facility.name}'),
                              label: Text(facility.label),
                              selected: _requiredFacility == facility,
                              onSelected: (_) => setState(
                                () => _requiredFacility =
                                    _requiredFacility == facility
                                        ? null
                                        : facility,
                              ),
                            ),
                            const SizedBox(width: 8),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],
                  if (visible.length >= 2) ...[
                    _SideBySideMatrixCard(properties: visible),
                    const SizedBox(height: 16),
                  ],
                  if (visible.isEmpty)
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          children: [
                            Icon(
                              Icons.compare_arrows_outlined,
                              size: 40,
                              color: colors.primary,
                            ),
                            const SizedBox(height: 12),
                            Text(
                              _properties.isEmpty
                                  ? 'No properties added yet'
                                  : 'No properties match this facility filter',
                              style: textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 6),
                            Text(
                              _properties.isEmpty
                                  ? 'Add two or more rental options to compare monthly cost, move-in deposit, and facilities side-by-side.'
                                  : 'Clear the facility filter to compare all saved properties.',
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
                    for (final property in visible) ...[
                      _PropertyOptionCard(
                        property: property,
                        isCheapest:
                            visible.length >= 2 && cheapest?.id == property.id,
                        isBestValue:
                            visible.length >= 2 && bestValue?.id == property.id,
                        onEdit: () => _editProperty(property),
                        onDelete: () => _deleteProperty(property),
                      ),
                      const SizedBox(height: 12),
                    ],
                ],
              ),
      ),
    );
  }
}

class _ComparisonHighlightsCard extends StatelessWidget {
  const _ComparisonHighlightsCard({
    required this.cheapest,
    required this.richest,
    required this.bestValue,
  });

  final PropertyOption cheapest;
  final PropertyOption richest;
  final PropertyOption bestValue;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final hideBalances =
        PrivacyScope.maybeOf(context)?.settings.hideSensitiveBalances ?? false;

    return Card(
      key: const Key('comparison_highlights_card'),
      color: colors.primaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Comparison Highlights',
              style: textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
                color: colors.onPrimaryContainer,
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: _HighlightColumn(
                    label: 'Lowest Cost',
                    title: cheapest.name,
                    detail:
                        '${formatCurrency(cheapest.monthlyTotal, mask: hideBalances, decimals: 0)}/mo',
                    color: colors.onPrimaryContainer,
                    textTheme: textTheme,
                  ),
                ),
                Expanded(
                  child: _HighlightColumn(
                    label: 'Most Facilities',
                    title: richest.name,
                    detail: '${richest.facilityCount} amenities',
                    color: colors.onPrimaryContainer,
                    textTheme: textTheme,
                  ),
                ),
                Expanded(
                  child: _HighlightColumn(
                    label: 'Best Value',
                    title: bestValue.name,
                    detail:
                        '${bestValue.facilityCount} @ ${formatCurrency(bestValue.monthlyTotal, mask: hideBalances, decimals: 0)}',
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

class _HighlightColumn extends StatelessWidget {
  const _HighlightColumn({
    required this.label,
    required this.title,
    required this.detail,
    required this.color,
    required this.textTheme,
  });

  final String label;
  final String title;
  final String detail;
  final Color color;
  final TextTheme textTheme;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: textTheme.labelSmall?.copyWith(
              color: color,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: textTheme.titleSmall?.copyWith(
              color: color,
              fontWeight: FontWeight.w800,
            ),
          ),
          Text(
            detail,
            style: textTheme.labelSmall?.copyWith(color: color),
          ),
        ],
      ),
    );
  }
}

class _SideBySideMatrixCard extends StatelessWidget {
  const _SideBySideMatrixCard({required this.properties});

  final List<PropertyOption> properties;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final hideBalances =
        PrivacyScope.maybeOf(context)?.settings.hideSensitiveBalances ?? false;

    return Card(
      key: const Key('comparison_matrix_card'),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Side-by-Side Comparison',
              style: textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: DataTable(
                columnSpacing: 20,
                columns: [
                  const DataColumn(label: Text('Feature')),
                  for (final p in properties)
                    DataColumn(
                      label: Text(
                        p.name,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                ],
                rows: [
                  DataRow(
                    cells: [
                      const DataCell(Text('Monthly Rent')),
                      for (final p in properties)
                        DataCell(
                          Text(
                            formatCurrency(
                              p.monthlyRent,
                              mask: hideBalances,
                              decimals: 0,
                            ),
                          ),
                        ),
                    ],
                  ),
                  DataRow(
                    cells: [
                      const DataCell(Text('Maintenance')),
                      for (final p in properties)
                        DataCell(
                          Text(
                            formatCurrency(
                              p.maintenanceFee,
                              mask: hideBalances,
                              decimals: 0,
                            ),
                          ),
                        ),
                    ],
                  ),
                  DataRow(
                    cells: [
                      const DataCell(
                        Text(
                          'Monthly Total',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                      for (final p in properties)
                        DataCell(
                          Text(
                            formatCurrency(
                              p.monthlyTotal,
                              mask: hideBalances,
                              decimals: 0,
                            ),
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                    ],
                  ),
                  DataRow(
                    cells: [
                      const DataCell(Text('Deposit')),
                      for (final p in properties)
                        DataCell(
                          Text(
                            formatCurrency(
                              p.deposit,
                              mask: hideBalances,
                              decimals: 0,
                            ),
                          ),
                        ),
                    ],
                  ),
                  DataRow(
                    cells: [
                      const DataCell(Text('Move-In Cost')),
                      for (final p in properties)
                        DataCell(
                          Text(
                            formatCurrency(
                              p.moveInCost,
                              mask: hideBalances,
                              decimals: 0,
                            ),
                          ),
                        ),
                    ],
                  ),
                  DataRow(
                    cells: [
                      const DataCell(Text('Facilities')),
                      for (final p in properties)
                        DataCell(Text('${p.facilityCount}')),
                    ],
                  ),
                  for (final facility in PropertyFacility.values)
                    DataRow(
                      cells: [
                        DataCell(Text(facility.label)),
                        for (final p in properties)
                          DataCell(
                            Text(p.facilities.contains(facility) ? 'Yes' : '—'),
                          ),
                      ],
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

class _PropertyOptionCard extends StatelessWidget {
  const _PropertyOptionCard({
    required this.property,
    required this.isCheapest,
    required this.isBestValue,
    required this.onEdit,
    required this.onDelete,
  });

  final PropertyOption property;
  final bool isCheapest;
  final bool isBestValue;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final perSqFt = property.costPerSqFt;

    return Card(
      key: Key('property_card_${property.id}'),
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
                        property.name,
                        style: textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      if (property.location.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          property.location,
                          style: textTheme.bodySmall?.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      '${formatCurrency(property.monthlyTotal, mask: PrivacyScope.maybeOf(context)?.settings.hideSensitiveBalances ?? false, decimals: 0)} / mo',
                      style: textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: colors.primary,
                      ),
                    ),
                    if (isBestValue || isCheapest) ...[
                      const SizedBox(height: 4),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: colors.secondaryContainer,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          isBestValue ? 'Best Value' : 'Lowest Cost',
                          style: textTheme.labelSmall?.copyWith(
                            color: colors.onSecondaryContainer,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              [
                'Rent ${formatCurrency(property.monthlyRent, mask: PrivacyScope.maybeOf(context)?.settings.hideSensitiveBalances ?? false, decimals: 0)}',
                'Maint ${formatCurrency(property.maintenanceFee, mask: PrivacyScope.maybeOf(context)?.settings.hideSensitiveBalances ?? false, decimals: 0)}',
                'Deposit ${formatCurrency(property.deposit, mask: PrivacyScope.maybeOf(context)?.settings.hideSensitiveBalances ?? false, decimals: 0)}',
                'Move-in ${formatCurrency(property.moveInCost, mask: PrivacyScope.maybeOf(context)?.settings.hideSensitiveBalances ?? false, decimals: 0)}',
                if (perSqFt != null)
                  '${formatCurrency(perSqFt, mask: PrivacyScope.maybeOf(context)?.settings.hideSensitiveBalances ?? false, decimals: 1)}/sq ft',
              ].join(' · '),
              style: textTheme.bodySmall?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
            if (property.facilities.isNotEmpty) ...[
              const SizedBox(height: 10),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final facility in property.facilities)
                    Chip(
                      label: Text(facility.label),
                      visualDensity: VisualDensity.compact,
                    ),
                ],
              ),
            ],
            if (property.notes.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(property.notes, style: textTheme.bodySmall),
            ],
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton.icon(
                  key: Key('delete_property_${property.id}'),
                  onPressed: onDelete,
                  icon: const Icon(Icons.delete_outline, size: 18),
                  label: const Text('Delete'),
                ),
                const SizedBox(width: 8),
                FilledButton.tonalIcon(
                  key: Key('edit_property_${property.id}'),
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

class _PropertyFormDialog extends StatefulWidget {
  const _PropertyFormDialog({required this.now, this.initial});

  final DateTime now;
  final PropertyOption? initial;

  @override
  State<_PropertyFormDialog> createState() => _PropertyFormDialogState();
}

class _PropertyFormDialogState extends State<_PropertyFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _locationController;
  late final TextEditingController _rentController;
  late final TextEditingController _maintenanceController;
  late final TextEditingController _depositController;
  late final TextEditingController _areaController;
  late final TextEditingController _notesController;
  late Set<PropertyFacility> _facilities;

  @override
  void initState() {
    super.initState();
    final initial = widget.initial;
    _nameController = TextEditingController(text: initial?.name ?? '');
    _locationController = TextEditingController(text: initial?.location ?? '');
    _rentController = TextEditingController(
      text: initial != null ? initial.monthlyRent.toStringAsFixed(0) : '',
    );
    _maintenanceController = TextEditingController(
      text: initial != null && initial.maintenanceFee > 0
          ? initial.maintenanceFee.toStringAsFixed(0)
          : '',
    );
    _depositController = TextEditingController(
      text: initial != null && initial.deposit > 0
          ? initial.deposit.toStringAsFixed(0)
          : '',
    );
    _areaController = TextEditingController(
      text: initial != null && initial.areaSqFt > 0
          ? initial.areaSqFt.toStringAsFixed(0)
          : '',
    );
    _notesController = TextEditingController(text: initial?.notes ?? '');
    _facilities = Set<PropertyFacility>.from(initial?.facilities ?? const {});
  }

  @override
  void dispose() {
    _nameController.dispose();
    _locationController.dispose();
    _rentController.dispose();
    _maintenanceController.dispose();
    _depositController.dispose();
    _areaController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  String? _validateOptionalAmount(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) return null;
    final parsed = double.tryParse(trimmed);
    if (parsed == null || parsed < 0) {
      return 'Enter a non-negative number';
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
    final option = PropertyOption(
      id: existing?.id ?? DateTime.now().microsecondsSinceEpoch.toString(),
      name: _nameController.text.trim(),
      location: _locationController.text.trim(),
      monthlyRent: double.parse(_rentController.text.trim()),
      maintenanceFee: _parseOptional(_maintenanceController),
      deposit: _parseOptional(_depositController),
      areaSqFt: _parseOptional(_areaController),
      facilities: _facilities,
      notes: _notesController.text.trim(),
      updatedAt: widget.now,
    );
    Navigator.of(context).pop(option);
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.initial != null;
    return AlertDialog(
      title: Text(isEdit ? 'Edit Property' : 'Add Property to Compare'),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                key: const Key('property_name_field'),
                controller: _nameController,
                decoration: const InputDecoration(
                  labelText: 'Property name',
                  hintText: 'e.g. Oakwood 2BHK',
                  border: OutlineInputBorder(),
                ),
                validator: (v) => (v == null || v.trim().isEmpty)
                    ? 'Enter property name'
                    : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                key: const Key('property_location_field'),
                controller: _locationController,
                decoration: const InputDecoration(
                  labelText: 'Location / neighborhood (optional)',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                key: const Key('property_rent_field'),
                controller: _rentController,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(
                  labelText: 'Monthly rent',
                  prefixText: '₹ ',
                  border: OutlineInputBorder(),
                ),
                validator: (v) {
                  final parsed = double.tryParse((v ?? '').trim());
                  if (parsed == null || parsed <= 0) {
                    return 'Enter rent greater than 0';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                key: const Key('property_maintenance_field'),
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
                key: const Key('property_deposit_field'),
                controller: _depositController,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(
                  labelText: 'Security deposit (optional)',
                  prefixText: '₹ ',
                  border: OutlineInputBorder(),
                ),
                validator: _validateOptionalAmount,
              ),
              const SizedBox(height: 12),
              TextFormField(
                key: const Key('property_area_field'),
                controller: _areaController,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(
                  labelText: 'Area in sq ft (optional)',
                  border: OutlineInputBorder(),
                ),
                validator: _validateOptionalAmount,
              ),
              const SizedBox(height: 12),
              Text(
                'Facilities',
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final facility in PropertyFacility.values)
                    FilterChip(
                      key: Key('property_facility_pick_${facility.name}'),
                      label: Text(facility.label),
                      selected: _facilities.contains(facility),
                      onSelected: (selected) {
                        setState(() {
                          if (selected) {
                            _facilities.add(facility);
                          } else {
                            _facilities.remove(facility);
                          }
                        });
                      },
                    ),
                ],
              ),
              const SizedBox(height: 12),
              TextFormField(
                key: const Key('property_notes_field'),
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
          key: const Key('save_property_button'),
          onPressed: _save,
          child: const Text('Save'),
        ),
      ],
    );
  }
}
