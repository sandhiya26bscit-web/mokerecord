import 'dart:convert';
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import '../models/rental_agreement.dart';
import '../models/vault_document.dart';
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
  List<VaultDocument> _documents = [];
  bool _loading = true;
  VaultCategory? _selectedCategory;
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

  Future<void> _deleteDocument(VaultDocument document) async {
    final updated =
        _documents.where((item) => item.id != document.id).toList();
    await _persist(updated);
  }

  void _openDocumentDetails(VaultDocument document) {
    showDialog<void>(
      context: context,
      builder: (_) => _VaultDocumentDetailDialog(document: document),
    );
  }

  int _countFor(VaultCategory category) =>
      _documents.where((doc) => doc.category == category).length;

  List<VaultDocument> _visibleDocuments() {
    return _documents.where((doc) {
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
    final visible = _visibleDocuments();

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
                          selected: _selectedCategory == null,
                          onSelected: (_) =>
                              setState(() => _selectedCategory = null),
                        ),
                        const SizedBox(width: 8),
                        for (final category in VaultCategory.values) ...[
                          FilterChip(
                            key: Key('vault_filter_${category.name}'),
                            label: Text(
                              '${category.pluralLabel} (${_countFor(category)})',
                            ),
                            selected: _selectedCategory == category,
                            onSelected: (_) =>
                                setState(() => _selectedCategory = category),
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
                        onTap: () => _openDocumentDetails(doc),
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
    required this.onTap,
    required this.onDelete,
  });

  final VaultDocument document;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Card(
      key: Key('vault_doc_card_${document.id}'),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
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
                      'Added ${formatIsoDate(document.addedAt)}',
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

  VaultCategory _category = VaultCategory.agreement;

  @override
  void dispose() {
    _titleController.dispose();
    _fileNameController.dispose();
    _filePathController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  void _save() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final document = VaultDocument(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      title: _titleController.text.trim(),
      category: _category,
      fileName: _fileNameController.text.trim(),
      filePath: _filePathController.text.trim(),
      notes: _notesController.text.trim(),
      addedAt: widget.now,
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

class _VaultDocumentDetailDialog extends StatelessWidget {
  const _VaultDocumentDetailDialog({required this.document});

  final VaultDocument document;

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
