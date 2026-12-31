import 'dart:convert';
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import '../models/rental_agreement.dart';
import '../models/vault_document.dart';
import '../services/privacy_security_service.dart';
import '../services/vault_storage.dart';

class DocumentVaultScreen extends StatefulWidget {
  const DocumentVaultScreen({
    super.key,
    this.storage = const VaultStorage(),
    this.clock,
  });

  final VaultStorage storage;
  final DateTime Function()? clock;

  @override
  State<DocumentVaultScreen> createState() => _DocumentVaultScreenState();
}

class _DocumentVaultScreenState extends State<DocumentVaultScreen> {
  final _searchController = TextEditingController();
  final _vaultPinController = TextEditingController();
  List<VaultDocument> _documents = [];
  bool _loading = true;
  bool _vaultUnlocked = false;
  String? _vaultError;
  VaultCategory? _selectedCategory;
  bool _onlyRenewalAlerts = false;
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
    _vaultPinController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final loaded = await widget.storage.loadDocuments();
    if (!mounted) return;
    setState(() {
      _documents = _sorted(loaded);
      _loading = false;
    });
  }

  List<VaultDocument> _sorted(List<VaultDocument> items) {
    final copy = List<VaultDocument>.from(items);
    copy.sort((a, b) => b.addedAt.compareTo(a.addedAt));
    return copy;
  }

  Future<void> _persist(List<VaultDocument> next) async {
    final sorted = _sorted(next);
    setState(() => _documents = sorted);
    await widget.storage.saveDocuments(sorted);
  }

  Future<void> _addDocument() async {
    final created = await showDialog<VaultDocument>(
      context: context,
      builder: (_) => _AddVaultDocumentDialog(now: _now),
    );
    if (created == null) return;
    await _persist([..._documents, created]);
  }

  Future<void> _renewDocument(VaultDocument document) async {
    final renewed = await showDialog<VaultDocument>(
      context: context,
      builder: (_) => _RenewDocumentDialog(document: document, now: _now),
    );
    if (renewed == null) return;
    final next = _documents
        .map((item) => item.id == document.id ? renewed : item)
        .toList();
    await _persist(next);
  }

  Future<void> _deleteDocument(VaultDocument document) async {
    final updated =
        _documents.where((item) => item.id != document.id).toList();
    await _persist(updated);
  }

  void _openDocumentDetails(VaultDocument document) {
    showDialog<void>(
      context: context,
      builder: (_) => _VaultDocumentDetailDialog(
        document: document,
        today: _now,
      ),
    );
  }

  int _countFor(VaultCategory category) =>
      _documents.where((doc) => doc.category == category).length;

  List<VaultDocument> _visibleDocuments() {
    final now = _now;
    return _documents.where((doc) {
      if (_onlyRenewalAlerts && !doc.needsRenewalNotification(from: now)) {
        return false;
      }
      if (_selectedCategory != null && doc.category != _selectedCategory) {
        return false;
      }
      return doc.matchesQuery(_query);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final now = _now;
    final visible = _visibleDocuments();

    final expiredCount = _documents
        .where((d) => d.expiryStatus(from: now) == DocumentExpiryStatus.expired)
        .length;
    final expiringSoonCount = _documents
        .where(
          (d) =>
              d.expiryStatus(from: now) == DocumentExpiryStatus.expiringSoon,
        )
        .length;
    final renewalAlertCount = expiredCount + expiringSoonCount;

    final privacyController = PrivacyScope.maybeOf(context);
    final requiresVaultUnlock = !_vaultUnlocked &&
        privacyController != null &&
        privacyController.settings.lockVaultSeparately &&
        (privacyController.settings.hasPinConfigured ||
            privacyController.biometricsAvailable);

    if (requiresVaultUnlock) {
      return Scaffold(
        appBar: AppBar(title: const Text('Document Vault')),
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Card(
                key: const Key('vault_lock_gate'),
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Icon(Icons.folder_shared_outlined,
                          size: 44, color: colors.primary),
                      const SizedBox(height: 12),
                      Text(
                        'Vault Protected',
                        style: textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Verify your identity to access stored agreements and receipts.',
                        style: textTheme.bodyMedium?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      if (privacyController.biometricsAvailable) ...[
                        const SizedBox(height: 16),
                        FilledButton.icon(
                          key: const Key('vault_unlock_biometric_button'),
                          onPressed: () async {
                            final ok = await privacyController.authenticator
                                .authenticate(
                              reason: 'Unlock your Document Vault',
                            );
                            if (!mounted) return;
                            setState(() {
                              if (ok) {
                                _vaultUnlocked = true;
                                _vaultError = null;
                              } else {
                                _vaultError = 'Biometric check failed';
                              }
                            });
                          },
                          icon: const Icon(Icons.fingerprint),
                          label: const Text('Unlock Vault with Biometrics'),
                        ),
                      ],
                      if (privacyController.settings.hasPinConfigured) ...[
                        const SizedBox(height: 14),
                        TextField(
                          key: const Key('vault_unlock_pin_field'),
                          controller: _vaultPinController,
                          keyboardType: TextInputType.number,
                          obscureText: true,
                          maxLength: 4,
                          decoration: const InputDecoration(
                            labelText: '4-digit PIN',
                            border: OutlineInputBorder(),
                            counterText: '',
                          ),
                        ),
                        const SizedBox(height: 10),
                        OutlinedButton.icon(
                          key: const Key('vault_unlock_pin_button'),
                          onPressed: () {
                            final valid = privacyController.settings
                                .verifyPin(_vaultPinController.text);
                            setState(() {
                              if (valid) {
                                _vaultUnlocked = true;
                                _vaultError = null;
                              } else {
                                _vaultError = 'Incorrect 4-digit PIN';
                              }
                            });
                          },
                          icon: const Icon(Icons.pin_outlined),
                          label: const Text('Unlock Vault with PIN'),
                        ),
                      ],
                      if (_vaultError != null) ...[
                        const SizedBox(height: 10),
                        Text(
                          _vaultError!,
                          style: TextStyle(color: colors.error),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Document Vault'),
      ),
      floatingActionButton: FloatingActionButton.extended(
        key: const Key('add_vault_doc_fab'),
        onPressed: _addDocument,
        icon: const Icon(Icons.add),
        label: const Text('Add Document'),
      ),
      body: SafeArea(
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : ListView(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 96),
                children: [
                  if (renewalAlertCount > 0) ...[
                    _DocumentRenewalNotificationBanner(
                      expiredCount: expiredCount,
                      expiringSoonCount: expiringSoonCount,
                      onViewAlerts: () => setState(() {
                        _onlyRenewalAlerts = true;
                        _selectedCategory = null;
                      }),
                    ),
                    const SizedBox(height: 12),
                  ],
                  _VaultSummaryCard(
                    agreements: _countFor(VaultCategory.agreement),
                    receipts: _countFor(VaultCategory.receipt),
                    photos: _countFor(VaultCategory.photo),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    key: const Key('vault_search_field'),
                    controller: _searchController,
                    onChanged: (value) => setState(() => _query = value),
                    decoration: InputDecoration(
                      hintText: 'Search agreements, receipts, or photos',
                      prefixIcon: const Icon(Icons.search),
                      suffixIcon: _query.isNotEmpty
                          ? IconButton(
                              key: const Key('vault_clear_search'),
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
                          key: const Key('vault_filter_all'),
                          label: Text('All (${_documents.length})'),
                          selected:
                              !_onlyRenewalAlerts && _selectedCategory == null,
                          onSelected: (_) => setState(() {
                            _onlyRenewalAlerts = false;
                            _selectedCategory = null;
                          }),
                        ),
                        const SizedBox(width: 8),
                        if (renewalAlertCount > 0) ...[
                          FilterChip(
                            key: const Key('vault_filter_expiring'),
                            label: Text('Renewal Alerts ($renewalAlertCount)'),
                            selected: _onlyRenewalAlerts,
                            onSelected: (_) => setState(() {
                              _onlyRenewalAlerts = !_onlyRenewalAlerts;
                              if (_onlyRenewalAlerts) {
                                _selectedCategory = null;
                              }
                            }),
                          ),
                          const SizedBox(width: 8),
                        ],
                        for (final category in VaultCategory.values) ...[
                          FilterChip(
                            key: Key('vault_filter_${category.name}'),
                            label: Text(
                              '${category.pluralLabel} (${_countFor(category)})',
                            ),
                            selected: !_onlyRenewalAlerts &&
                                _selectedCategory == category,
                            onSelected: (_) => setState(() {
                              _onlyRenewalAlerts = false;
                              _selectedCategory = category;
                            }),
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
                              Icons.folder_open_outlined,
                              size: 40,
                              color: colors.primary,
                            ),
                            const SizedBox(height: 12),
                            Text(
                              _documents.isEmpty
                                  ? 'No documents stored yet'
                                  : 'No matching documents',
                              style: textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 6),
                            Text(
                              _documents.isEmpty
                                  ? 'Save rental agreements, rent receipts, and property photos in one place.'
                                  : 'Try clearing the search or choosing another category.',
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
                    for (final doc in visible) ...[
                      _VaultDocumentCard(
                        document: doc,
                        today: now,
                        onTap: () => _openDocumentDetails(doc),
                        onRenew: doc.expiresAt != null
                            ? () => _renewDocument(doc)
                            : null,
                        onDelete: () => _deleteDocument(doc),
                      ),
                      const SizedBox(height: 12),
                    ],
                ],
              ),
      ),
    );
  }
}

class _DocumentRenewalNotificationBanner extends StatelessWidget {
  const _DocumentRenewalNotificationBanner({
    required this.expiredCount,
    required this.expiringSoonCount,
    required this.onViewAlerts,
  });

  final int expiredCount;
  final int expiringSoonCount;
  final VoidCallback onViewAlerts;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final hasExpired = expiredCount > 0;
    final bgColor =
        hasExpired ? colors.errorContainer : colors.tertiaryContainer;
    final fgColor =
        hasExpired ? colors.onErrorContainer : colors.onTertiaryContainer;

    final total = expiredCount + expiringSoonCount;
    final parts = <String>[
      if (expiredCount > 0) '$expiredCount expired',
      if (expiringSoonCount > 0) '$expiringSoonCount expiring soon',
    ];

    return Card(
      key: const Key('vault_renewal_notifications_banner'),
      color: bgColor,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            Icon(
              hasExpired
                  ? Icons.notification_important_outlined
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
                        ? '1 document renewal notification'
                        : '$total document renewal notifications',
                    style: textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: fgColor,
                    ),
                  ),
                  Text(
                    parts.join(' · '),
                    style: textTheme.bodySmall?.copyWith(color: fgColor),
                  ),
                ],
              ),
            ),
            TextButton(
              key: const Key('vault_banner_view_alerts'),
              onPressed: onViewAlerts,
              style: TextButton.styleFrom(foregroundColor: fgColor),
              child: const Text('Review'),
            ),
          ],
        ),
      ),
    );
  }
}

class _VaultSummaryCard extends StatelessWidget {
  const _VaultSummaryCard({
    required this.agreements,
    required this.receipts,
    required this.photos,
  });

  final int agreements;
  final int receipts;
  final int photos;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Card(
      key: const Key('vault_summary_card'),
      color: colors.primaryContainer,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
        child: Row(
          children: [
            Expanded(
              child: _CountTile(
                icon: Icons.description_outlined,
                label: 'Agreements',
                count: agreements,
                color: colors.onPrimaryContainer,
              ),
            ),
            Expanded(
              child: _CountTile(
                icon: Icons.receipt_long_outlined,
                label: 'Receipts',
                count: receipts,
                color: colors.onPrimaryContainer,
              ),
            ),
            Expanded(
              child: _CountTile(
                icon: Icons.photo_library_outlined,
                label: 'Photos',
                count: photos,
                color: colors.onPrimaryContainer,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CountTile extends StatelessWidget {
  const _CountTile({
    required this.icon,
    required this.label,
    required this.count,
    required this.color,
  });

  final IconData icon;
  final String label;
  final int count;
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
          '$count',
          style: textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w800,
            color: color,
          ),
        ),
        Text(
          label,
          style: textTheme.labelMedium?.copyWith(color: color),
        ),
      ],
    );
  }
}

IconData _categoryIcon(VaultCategory category) => switch (category) {
      VaultCategory.agreement => Icons.description_outlined,
      VaultCategory.receipt => Icons.receipt_long_outlined,
      VaultCategory.photo => Icons.photo_outlined,
    };

class _VaultDocumentCard extends StatelessWidget {
  const _VaultDocumentCard({
    required this.document,
    required this.today,
    required this.onTap,
    this.onRenew,
    required this.onDelete,
  });

  final VaultDocument document;
  final DateTime today;
  final VoidCallback onTap;
  final VoidCallback? onRenew;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final expiryStatus = document.expiryStatus(from: today);
    final expiryText = document.expiryLabel(from: today);

    final (expiryBg, expiryFg) = switch (expiryStatus) {
      DocumentExpiryStatus.expired => (
          colors.errorContainer,
          colors.onErrorContainer,
        ),
      DocumentExpiryStatus.expiringSoon => (
          colors.tertiaryContainer,
          colors.onTertiaryContainer,
        ),
      DocumentExpiryStatus.active => (
          colors.secondaryContainer,
          colors.onSecondaryContainer,
        ),
      DocumentExpiryStatus.noExpiry => (
          colors.surfaceContainerHighest,
          colors.onSurfaceVariant,
        ),
    };

    return Card(
      key: Key('vault_doc_card_${document.id}'),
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
                  CircleAvatar(
                    backgroundColor: colors.secondaryContainer,
                    foregroundColor: colors.onSecondaryContainer,
                    child: Icon(_categoryIcon(document.category)),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                document.title,
                                style: textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: colors.surfaceContainerHighest,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                document.category.singularLabel,
                                style: textTheme.labelSmall?.copyWith(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                        if (document.fileName.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Text(
                            document.fileName,
                            style: textTheme.bodySmall?.copyWith(
                              color: colors.primary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                        if (document.notes.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Text(
                            document.notes,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: textTheme.bodySmall?.copyWith(
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                        ],
                        const SizedBox(height: 6),
                        Text(
                          document.expiresAt != null
                              ? 'Added ${formatIsoDate(document.addedAt)} · Expires ${formatIsoDate(document.expiresAt!)}'
                              : 'Added ${formatIsoDate(document.addedAt)}',
                          style: textTheme.labelSmall?.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    key: Key('delete_vault_doc_${document.id}'),
                    onPressed: onDelete,
                    tooltip: 'Delete',
                    icon: const Icon(Icons.delete_outline),
                  ),
                ],
              ),
              if (expiryText.isNotEmpty) ...[
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: expiryBg,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        expiryText,
                        style: textTheme.labelSmall?.copyWith(
                          color: expiryFg,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    if (onRenew != null)
                      FilledButton.tonalIcon(
                        key: Key('vault_renew_doc_${document.id}'),
                        onPressed: onRenew,
                        icon: const Icon(Icons.autorenew, size: 16),
                        label: const Text('Renew'),
                      ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _AddVaultDocumentDialog extends StatefulWidget {
  const _AddVaultDocumentDialog({required this.now});

  final DateTime now;

  @override
  State<_AddVaultDocumentDialog> createState() =>
      _AddVaultDocumentDialogState();
}

class _AddVaultDocumentDialogState extends State<_AddVaultDocumentDialog> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _fileNameController = TextEditingController();
  final _filePathController = TextEditingController();
  final _notesController = TextEditingController();
  final _reminderDaysController = TextEditingController(text: '30');

  VaultCategory _category = VaultCategory.agreement;
  bool _trackExpiry = false;
  late DateTime _expiresAt;

  @override
  void initState() {
    super.initState();
    _expiresAt = DateTime(
      widget.now.year + 1,
      widget.now.month,
      widget.now.day,
    );
  }

  @override
  void dispose() {
    _titleController.dispose();
    _fileNameController.dispose();
    _filePathController.dispose();
    _notesController.dispose();
    _reminderDaysController.dispose();
    super.dispose();
  }

  Future<void> _pickExpiryDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _expiresAt,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked == null) return;
    setState(() => _expiresAt = VaultDocument.dateOnly(picked));
  }

  void _save() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final reminderDays = _trackExpiry
        ? int.parse(_reminderDaysController.text.trim())
        : 30;

    final document = VaultDocument(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      title: _titleController.text.trim(),
      category: _category,
      fileName: _fileNameController.text.trim(),
      filePath: _filePathController.text.trim(),
      notes: _notesController.text.trim(),
      addedAt: widget.now,
      expiresAt: _trackExpiry ? _expiresAt : null,
      renewReminderDays: reminderDays,
    );
    Navigator.of(context).pop(document);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Add Document'),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              DropdownButtonFormField<VaultCategory>(
                key: const Key('vault_category_field'),
                initialValue: _category,
                decoration: const InputDecoration(
                  labelText: 'Category',
                  border: OutlineInputBorder(),
                ),
                items: [
                  for (final category in VaultCategory.values)
                    DropdownMenuItem(
                      value: category,
                      child: Text(category.singularLabel),
                    ),
                ],
                onChanged: (value) {
                  if (value != null) setState(() => _category = value);
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                key: const Key('vault_title_field'),
                controller: _titleController,
                decoration: const InputDecoration(
                  labelText: 'Title',
                  border: OutlineInputBorder(),
                ),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Enter a title' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                key: const Key('vault_filename_field'),
                controller: _fileNameController,
                decoration: const InputDecoration(
                  labelText: 'File name (optional)',
                  hintText: 'e.g. lease_2026.pdf or kitchen_photo.jpg',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                key: const Key('vault_filepath_field'),
                controller: _filePathController,
                decoration: const InputDecoration(
                  labelText: 'File path / reference (optional)',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                key: const Key('vault_notes_field'),
                controller: _notesController,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Notes (optional)',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 8),
              CheckboxListTile(
                key: const Key('vault_track_expiry_checkbox'),
                value: _trackExpiry,
                contentPadding: EdgeInsets.zero,
                title: const Text('Track expiry & renewal reminder'),
                onChanged: (value) {
                  if (value != null) setState(() => _trackExpiry = value);
                },
              ),
              if (_trackExpiry) ...[
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  key: const Key('vault_expiry_date_button'),
                  onPressed: _pickExpiryDate,
                  icon: const Icon(Icons.event_outlined, size: 18),
                  label: Text('Expires: ${formatIsoDate(_expiresAt)}'),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  key: const Key('vault_reminder_days_field'),
                  controller: _reminderDaysController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Notify days before expiry',
                    border: OutlineInputBorder(),
                  ),
                  validator: (v) {
                    if (!_trackExpiry) return null;
                    final parsed = int.tryParse((v ?? '').trim());
                    if (parsed == null || parsed < 1) {
                      return 'Enter at least 1 day';
                    }
                    return null;
                  },
                ),
              ],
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
          key: const Key('save_vault_doc_button'),
          onPressed: _save,
          child: const Text('Save'),
        ),
      ],
    );
  }
}

class _RenewDocumentDialog extends StatefulWidget {
  const _RenewDocumentDialog({
    required this.document,
    required this.now,
  });

  final VaultDocument document;
  final DateTime now;

  @override
  State<_RenewDocumentDialog> createState() => _RenewDocumentDialogState();
}

class _RenewDocumentDialogState extends State<_RenewDocumentDialog> {
  final _formKey = GlobalKey<FormState>();
  late DateTime _newExpiry;
  late final TextEditingController _reminderDaysController;

  @override
  void initState() {
    super.initState();
    final current = widget.document.expiresAt;
    final base = current != null && current.isAfter(widget.now)
        ? VaultDocument.dateOnly(current)
        : VaultDocument.dateOnly(widget.now);
    _newExpiry = DateTime(base.year + 1, base.month, base.day);
    _reminderDaysController = TextEditingController(
      text: '${widget.document.renewReminderDays}',
    );
  }

  @override
  void dispose() {
    _reminderDaysController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _newExpiry,
      firstDate: VaultDocument.dateOnly(widget.now),
      lastDate: DateTime(2100),
    );
    if (picked == null) return;
    setState(() => _newExpiry = VaultDocument.dateOnly(picked));
  }

  void _confirm() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    Navigator.of(context).pop(
      widget.document.copyWith(
        expiresAt: _newExpiry,
        renewReminderDays: int.parse(_reminderDaysController.text.trim()),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('Renew ${widget.document.title}'),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            OutlinedButton.icon(
              key: const Key('vault_renew_date_button'),
              onPressed: _pickDate,
              icon: const Icon(Icons.event_available, size: 18),
              label: Text('New expiry: ${formatIsoDate(_newExpiry)}'),
            ),
            const SizedBox(height: 12),
            TextFormField(
              key: const Key('vault_renew_reminder_days_field'),
              controller: _reminderDaysController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Notify days before expiry',
                border: OutlineInputBorder(),
              ),
              validator: (v) {
                final parsed = int.tryParse((v ?? '').trim());
                if (parsed == null || parsed < 1) {
                  return 'Enter at least 1 day';
                }
                return null;
              },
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
          key: const Key('confirm_vault_renew_button'),
          onPressed: _confirm,
          child: const Text('Renew'),
        ),
      ],
    );
  }
}

class _VaultDocumentDetailDialog extends StatelessWidget {
  const _VaultDocumentDetailDialog({
    required this.document,
    required this.today,
  });

  final VaultDocument document;
  final DateTime today;

  Uint8List? _tryDecodeImage() {
    final encoded = document.imageBase64;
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
    final imageBytes = _tryDecodeImage();
    final expiryText = document.expiryLabel(from: today);

    return AlertDialog(
      key: const Key('vault_detail_dialog'),
      title: Text(document.title),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Chip(
              avatar: Icon(_categoryIcon(document.category), size: 18),
              label: Text(document.category.singularLabel),
            ),
            const SizedBox(height: 10),
            if (imageBytes != null) ...[
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.memory(
                  imageBytes,
                  height: 160,
                  width: double.infinity,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => const SizedBox.shrink(),
                ),
              ),
              const SizedBox(height: 10),
            ],
            Text(
              'Added: ${formatIsoDate(document.addedAt)}',
              style: textTheme.bodySmall?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
            if (document.expiresAt != null) ...[
              const SizedBox(height: 6),
              Text(
                'Expires: ${formatIsoDate(document.expiresAt!)} ($expiryText)',
                style: textTheme.bodySmall?.copyWith(
                  color: document.needsRenewalNotification(from: today)
                      ? colors.error
                      : colors.primary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
            if (document.fileName.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text('File: ${document.fileName}', style: textTheme.bodyMedium),
            ],
            if (document.filePath.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text('Path: ${document.filePath}', style: textTheme.bodySmall),
            ],
            if (document.notes.isNotEmpty) ...[
              const SizedBox(height: 10),
              Text(document.notes, style: textTheme.bodyMedium),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Close'),
        ),
      ],
    );
  }
}
