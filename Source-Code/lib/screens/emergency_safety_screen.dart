import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../models/emergency_contact.dart';
import '../services/emergency_safety_storage.dart';

enum _SafetySection { contacts, guidance }

class EmergencySafetyScreen extends StatefulWidget {
  const EmergencySafetyScreen({
    super.key,
    this.storage = const EmergencySafetyStorage(),
  });

  final EmergencySafetyStorage storage;

  @override
  State<EmergencySafetyScreen> createState() => _EmergencySafetyScreenState();
}

class _EmergencySafetyScreenState extends State<EmergencySafetyScreen> {
  final _searchController = TextEditingController();
  List<EmergencyContact> _contacts = [];
  Set<String> _checkedTipIds = {};
  bool _loading = true;
  _SafetySection _section = _SafetySection.contacts;
  ContactRole? _selectedRole;
  SafetyTopic? _selectedTopic;
  String _query = '';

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
    final contacts = await widget.storage.loadContacts();
    final checkedTips = await widget.storage.loadCheckedTipIds();
    if (!mounted) return;
    setState(() {
      _contacts = _sortedContacts(contacts);
      _checkedTipIds = checkedTips;
      _loading = false;
    });
  }

  List<EmergencyContact> _sortedContacts(List<EmergencyContact> items) {
    final copy = List<EmergencyContact>.from(items);
    copy.sort((a, b) {
      if (a.isPinned != b.isPinned) return a.isPinned ? -1 : 1;
      return a.name.toLowerCase().compareTo(b.name.toLowerCase());
    });
    return copy;
  }

  Future<void> _persistContacts(List<EmergencyContact> next) async {
    final sorted = _sortedContacts(next);
    setState(() => _contacts = sorted);
    await widget.storage.saveContacts(sorted);
  }

  Future<void> _addContact() async {
    final created = await showDialog<EmergencyContact>(
      context: context,
      builder: (_) => const _ContactFormDialog(),
    );
    if (created == null) return;
    await _persistContacts([..._contacts, created]);
  }

  Future<void> _editContact(EmergencyContact contact) async {
    final updated = await showDialog<EmergencyContact>(
      context: context,
      builder: (_) => _ContactFormDialog(initial: contact),
    );
    if (updated == null) return;
    final next = _contacts
        .map((item) => item.id == contact.id ? updated : item)
        .toList();
    await _persistContacts(next);
  }

  Future<void> _togglePin(EmergencyContact contact) async {
    final next = _contacts
        .map(
          (item) => item.id == contact.id
              ? item.copyWith(isPinned: !item.isPinned)
              : item,
        )
        .toList();
    await _persistContacts(next);
  }

  Future<void> _deleteContact(EmergencyContact contact) async {
    final next = _contacts.where((item) => item.id != contact.id).toList();
    await _persistContacts(next);
  }

  void _copyPhone(EmergencyContact contact) {
    Clipboard.setData(ClipboardData(text: contact.phone)).catchError((_) {});
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Copied ${contact.name}: ${contact.phone}')),
    );
  }

  Future<void> _toggleTipChecked(String tipId) async {
    final next = Set<String>.from(_checkedTipIds);
    if (next.contains(tipId)) {
      next.remove(tipId);
    } else {
      next.add(tipId);
    }
    setState(() => _checkedTipIds = next);
    await widget.storage.saveCheckedTipIds(next);
  }

  List<EmergencyContact> _visibleContacts() {
    return _contacts.where((c) {
      if (_selectedRole != null && c.role != _selectedRole) return false;
      return c.matchesQuery(_query);
    }).toList();
  }

  List<SafetyGuideline> _visibleGuidelines() {
    if (_selectedTopic == null) return SafetyGuideline.standardGuidelines;
    return SafetyGuideline.standardGuidelines
        .where((g) => g.topic == _selectedTopic)
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final visibleContacts = _visibleContacts();
    final visibleGuidelines = _visibleGuidelines();
    final totalTips = SafetyGuideline.standardGuidelines.length;
    final completedTips = _checkedTipIds
        .where(
          (id) => SafetyGuideline.standardGuidelines.any((g) => g.id == id),
        )
        .length;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Emergency & Safety'),
      ),
      floatingActionButton: _section == _SafetySection.contacts
          ? FloatingActionButton.extended(
              key: const Key('add_emergency_contact_fab'),
              onPressed: _addContact,
              icon: const Icon(Icons.person_add_outlined),
              label: const Text('Add Contact'),
            )
          : null,
      body: SafeArea(
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : ListView(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 96),
                children: [
                  SegmentedButton<_SafetySection>(
                    key: const Key('safety_section_switcher'),
                    segments: [
                      ButtonSegment(
                        value: _SafetySection.contacts,
                        icon: const Icon(Icons.contact_phone_outlined),
                        label: Text('Contacts (${_contacts.length})'),
                      ),
                      ButtonSegment(
                        value: _SafetySection.guidance,
                        icon: const Icon(Icons.shield_outlined),
                        label: Text('Safety Guide ($completedTips/$totalTips)'),
                      ),
                    ],
                    selected: {_section},
                    onSelectionChanged: (selection) {
                      setState(() => _section = selection.first);
                    },
                  ),
                  const SizedBox(height: 16),
                  if (_section == _SafetySection.contacts) ...[
                    _QuickHelplinesCard(onCopyHelpline: _copyPhone),
                    const SizedBox(height: 16),
                    TextField(
                      key: const Key('contact_search_field'),
                      controller: _searchController,
                      onChanged: (value) => setState(() => _query = value),
                      decoration: InputDecoration(
                        hintText: 'Search contacts, phone, or role',
                        prefixIcon: const Icon(Icons.search),
                        suffixIcon: _query.isNotEmpty
                            ? IconButton(
                                key: const Key('contact_clear_search'),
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
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          FilterChip(
                            key: const Key('contact_filter_all'),
                            label: Text('All (${_contacts.length})'),
                            selected: _selectedRole == null,
                            onSelected: (_) =>
                                setState(() => _selectedRole = null),
                          ),
                          const SizedBox(width: 8),
                          for (final role in ContactRole.values) ...[
                            FilterChip(
                              key: Key('contact_filter_${role.name}'),
                              label: Text(role.label),
                              selected: _selectedRole == role,
                              onSelected: (_) => setState(
                                () => _selectedRole =
                                    _selectedRole == role ? null : role,
                              ),
                            ),
                            const SizedBox(width: 8),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    if (visibleContacts.isEmpty)
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            children: [
                              Icon(
                                Icons.contact_phone_outlined,
                                size: 40,
                                color: colors.primary,
                              ),
                              const SizedBox(height: 12),
                              Text(
                                _contacts.isEmpty
                                    ? 'No personal contacts saved yet'
                                    : 'No contacts match this filter',
                                style: textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                                textAlign: TextAlign.center,
                              ),
                              const SizedBox(height: 6),
                              Text(
                                _contacts.isEmpty
                                    ? 'Save your landlord, plumber, electrician, building security, and trusted neighbor numbers.'
                                    : 'Try clearing the search or choosing another role.',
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
                      for (final contact in visibleContacts) ...[
                        _EmergencyContactCard(
                          contact: contact,
                          onCopy: () => _copyPhone(contact),
                          onTogglePin: () => _togglePin(contact),
                          onEdit: () => _editContact(contact),
                          onDelete: () => _deleteContact(contact),
                        ),
                        const SizedBox(height: 12),
                      ],
                  ] else ...[
                    _SafetyProgressCard(
                      completed: completedTips,
                      total: totalTips,
                    ),
                    const SizedBox(height: 14),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          FilterChip(
                            key: const Key('safety_topic_all'),
                            label: Text('All ($totalTips)'),
                            selected: _selectedTopic == null,
                            onSelected: (_) =>
                                setState(() => _selectedTopic = null),
                          ),
                          const SizedBox(width: 8),
                          for (final topic in SafetyTopic.values) ...[
                            FilterChip(
                              key: Key('safety_topic_${topic.name}'),
                              label: Text(topic.label),
                              selected: _selectedTopic == topic,
                              onSelected: (_) => setState(
                                () => _selectedTopic =
                                    _selectedTopic == topic ? null : topic,
                              ),
                            ),
                            const SizedBox(width: 8),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    for (final guideline in visibleGuidelines) ...[
                      _SafetyGuidelineCard(
                        guideline: guideline,
                        isChecked: _checkedTipIds.contains(guideline.id),
                        onToggle: () => _toggleTipChecked(guideline.id),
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

class _QuickHelplinesCard extends StatelessWidget {
  const _QuickHelplinesCard({required this.onCopyHelpline});

  final ValueChanged<EmergencyContact> onCopyHelpline;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Card(
      key: const Key('quick_helplines_card'),
      color: colors.errorContainer,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.emergency_outlined, color: colors.onErrorContainer),
                const SizedBox(width: 8),
                Text(
                  'Quick Emergency Helplines',
                  style: textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: colors.onErrorContainer,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final helpline in EmergencyContact.quickHelplines)
                  ActionChip(
                    key: Key('helpline_chip_${helpline.phone}'),
                    avatar: Icon(
                      Icons.phone_in_talk_outlined,
                      size: 16,
                      color: colors.onErrorContainer,
                    ),
                    label: Text('${helpline.name}: ${helpline.phone}'),
                    onPressed: () => onCopyHelpline(helpline),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _EmergencyContactCard extends StatelessWidget {
  const _EmergencyContactCard({
    required this.contact,
    required this.onCopy,
    required this.onTogglePin,
    required this.onEdit,
    required this.onDelete,
  });

  final EmergencyContact contact;
  final VoidCallback onCopy;
  final VoidCallback onTogglePin;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Card(
      key: Key('emergency_contact_card_${contact.id}'),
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
                      Row(
                        children: [
                          if (contact.isPinned) ...[
                            Icon(
                              Icons.push_pin,
                              size: 16,
                              color: colors.primary,
                            ),
                            const SizedBox(width: 4),
                          ],
                          Expanded(
                            child: Text(
                              contact.name,
                              style: textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${contact.role.label} · ${contact.phone}',
                        style: textTheme.bodyMedium?.copyWith(
                          color: colors.primary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  key: Key('pin_contact_${contact.id}'),
                  onPressed: onTogglePin,
                  tooltip: contact.isPinned ? 'Unpin' : 'Pin',
                  icon: Icon(
                    contact.isPinned
                        ? Icons.push_pin
                        : Icons.push_pin_outlined,
                  ),
                ),
              ],
            ),
            if (contact.notes.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(
                contact.notes,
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
                  key: Key('delete_contact_${contact.id}'),
                  onPressed: onDelete,
                  icon: const Icon(Icons.delete_outline, size: 18),
                  label: const Text('Delete'),
                ),
                const SizedBox(width: 4),
                TextButton.icon(
                  key: Key('edit_contact_${contact.id}'),
                  onPressed: onEdit,
                  icon: const Icon(Icons.edit_outlined, size: 18),
                  label: const Text('Edit'),
                ),
                const SizedBox(width: 4),
                FilledButton.tonalIcon(
                  key: Key('copy_contact_${contact.id}'),
                  onPressed: onCopy,
                  icon: const Icon(Icons.copy_outlined, size: 18),
                  label: const Text('Copy'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _SafetyProgressCard extends StatelessWidget {
  const _SafetyProgressCard({required this.completed, required this.total});

  final int completed;
  final int total;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final progress = total == 0 ? 0.0 : completed / total;

    return Card(
      key: const Key('safety_progress_card'),
      color: colors.primaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Rental Safety Readiness',
              style: textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
                color: colors.onPrimaryContainer,
              ),
            ),
            const SizedBox(height: 8),
            LinearProgressIndicator(
              value: progress,
              minHeight: 8,
              borderRadius: BorderRadius.circular(4),
            ),
            const SizedBox(height: 8),
            Text(
              '$completed of $total safety checks completed',
              style: textTheme.bodySmall?.copyWith(
                color: colors.onPrimaryContainer,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SafetyGuidelineCard extends StatelessWidget {
  const _SafetyGuidelineCard({
    required this.guideline,
    required this.isChecked,
    required this.onToggle,
  });

  final SafetyGuideline guideline;
  final bool isChecked;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Card(
      key: Key('safety_guideline_${guideline.id}'),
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
                      Chip(
                        label: Text(guideline.topic.label),
                        visualDensity: VisualDensity.compact,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        guideline.title,
                        style: textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
                Checkbox(
                  key: Key('safety_check_${guideline.id}'),
                  value: isChecked,
                  onChanged: (_) => onToggle(),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(guideline.summary, style: textTheme.bodyMedium),
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: colors.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                'Action: ${guideline.actionTip}',
                style: textTheme.bodySmall?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ContactFormDialog extends StatefulWidget {
  const _ContactFormDialog({this.initial});

  final EmergencyContact? initial;

  @override
  State<_ContactFormDialog> createState() => _ContactFormDialogState();
}

class _ContactFormDialogState extends State<_ContactFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _phoneController;
  late final TextEditingController _notesController;
  late ContactRole _role;
  late bool _isPinned;

  @override
  void initState() {
    super.initState();
    final initial = widget.initial;
    _nameController = TextEditingController(text: initial?.name ?? '');
    _phoneController = TextEditingController(text: initial?.phone ?? '');
    _notesController = TextEditingController(text: initial?.notes ?? '');
    _role = initial?.role ?? ContactRole.landlord;
    _isPinned = initial?.isPinned ?? false;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  void _save() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final existing = widget.initial;
    Navigator.of(context).pop(
      EmergencyContact(
        id: existing?.id ?? DateTime.now().microsecondsSinceEpoch.toString(),
        name: _nameController.text.trim(),
        role: _role,
        phone: _phoneController.text.trim(),
        notes: _notesController.text.trim(),
        isPinned: _isPinned,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.initial != null;
    return AlertDialog(
      title: Text(isEdit ? 'Edit Contact' : 'Add Emergency Contact'),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                key: const Key('contact_name_field'),
                controller: _nameController,
                decoration: const InputDecoration(
                  labelText: 'Contact name',
                  hintText: 'e.g. Ramesh (Plumber)',
                  border: OutlineInputBorder(),
                ),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Enter name' : null,
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<ContactRole>(
                key: const Key('contact_role_field'),
                initialValue: _role,
                decoration: const InputDecoration(
                  labelText: 'Role',
                  border: OutlineInputBorder(),
                ),
                items: [
                  for (final role in ContactRole.values)
                    DropdownMenuItem(value: role, child: Text(role.label)),
                ],
                onChanged: (value) {
                  if (value != null) setState(() => _role = value);
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                key: const Key('contact_phone_field'),
                controller: _phoneController,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(
                  labelText: 'Phone number',
                  hintText: 'e.g. +91 98765 43210',
                  border: OutlineInputBorder(),
                ),
                validator: (v) => (v == null || v.trim().isEmpty)
                    ? 'Enter phone number'
                    : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                key: const Key('contact_notes_field'),
                controller: _notesController,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Notes (optional)',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 8),
              CheckboxListTile(
                key: const Key('contact_pin_checkbox'),
                value: _isPinned,
                contentPadding: EdgeInsets.zero,
                title: const Text('Pin to top for quick access'),
                onChanged: (value) {
                  if (value != null) setState(() => _isPinned = value);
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
          key: const Key('save_contact_button'),
          onPressed: _save,
          child: const Text('Save'),
        ),
      ],
    );
  }
}
