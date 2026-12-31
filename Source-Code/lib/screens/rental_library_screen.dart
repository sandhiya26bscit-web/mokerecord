import 'package:material_ui/material_ui.dart';

import '../models/reading_history_entry.dart';
import '../models/rental_library_entry.dart';
import '../services/reading_history_storage.dart';
import '../services/rental_library_storage.dart';
import '../widgets/library_entry_detail_dialog.dart';
import 'learning_recommendations_screen.dart';
import 'reading_history_screen.dart';

enum _LibraryFilter { all, faq, guide, bookmarked }

class RentalLibraryScreen extends StatefulWidget {
  const RentalLibraryScreen({
    super.key,
    this.storage = const RentalLibraryStorage(),
    this.readingHistoryStorage = const ReadingHistoryStorage(),
  });

  final RentalLibraryStorage storage;
  final ReadingHistoryStorage readingHistoryStorage;

  @override
  State<RentalLibraryScreen> createState() => _RentalLibraryScreenState();
}

class _RentalLibraryScreenState extends State<RentalLibraryScreen> {
  final _searchController = TextEditingController();
  List<RentalLibraryEntry> _customEntries = [];
  List<ReadingHistoryEntry> _readingHistory = [];
  Set<String> _bookmarks = {};
  bool _loading = true;
  _LibraryFilter _filter = _LibraryFilter.all;
  LibraryTopic? _selectedTopic;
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
    final custom = await widget.storage.loadCustomEntries();
    final bookmarks = await widget.storage.loadBookmarks();
    final history = await widget.readingHistoryStorage.loadHistory();
    if (!mounted) return;
    setState(() {
      _customEntries = custom;
      _bookmarks = bookmarks;
      _readingHistory = history;
      _loading = false;
    });
  }

  List<RentalLibraryEntry> get _allEntries => [
        ..._customEntries,
        ...RentalLibraryEntry.builtInEntries,
      ];

  Future<void> _toggleBookmark(String id) async {
    final next = Set<String>.from(_bookmarks);
    if (next.contains(id)) {
      next.remove(id);
    } else {
      next.add(id);
    }
    setState(() => _bookmarks = next);
    await widget.storage.saveBookmarks(next);
  }

  Future<void> _addCustomEntry() async {
    final created = await showDialog<RentalLibraryEntry>(
      context: context,
      builder: (_) => const _AddLibraryEntryDialog(),
    );
    if (created == null) return;
    final next = [created, ..._customEntries];
    setState(() => _customEntries = next);
    await widget.storage.saveCustomEntries(next);
  }

  Future<void> _deleteCustomEntry(RentalLibraryEntry entry) async {
    final nextCustom =
        _customEntries.where((item) => item.id != entry.id).toList();
    final nextBookmarks = Set<String>.from(_bookmarks)..remove(entry.id);
    setState(() {
      _customEntries = nextCustom;
      _bookmarks = nextBookmarks;
    });
    await widget.storage.saveCustomEntries(nextCustom);
    await widget.storage.saveBookmarks(nextBookmarks);
  }

  Future<void> _openEntry(RentalLibraryEntry entry) async {
    final updated = await widget.readingHistoryStorage.recordView(entry);
    if (mounted) {
      setState(() => _readingHistory = updated);
      await showDialog<void>(
        context: context,
        builder: (_) => LibraryEntryDetailDialog(entry: entry),
      );
    }
  }

  Future<void> _openReadingHistory() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ReadingHistoryScreen(
          storage: widget.readingHistoryStorage,
          libraryStorage: widget.storage,
        ),
      ),
    );
    await _load();
  }

  Future<void> _openRecommendations() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const LearningRecommendationsScreen(),
      ),
    );
    await _load();
  }

  List<RentalLibraryEntry> _visibleEntries() {
    return _allEntries.where((entry) {
      switch (_filter) {
        case _LibraryFilter.all:
          break;
        case _LibraryFilter.faq:
          if (entry.kind != LibraryEntryKind.faq) return false;
        case _LibraryFilter.guide:
          if (entry.kind != LibraryEntryKind.guide) return false;
        case _LibraryFilter.bookmarked:
          if (!_bookmarks.contains(entry.id)) return false;
      }
      if (_selectedTopic != null && entry.topic != _selectedTopic) {
        return false;
      }
      return entry.matchesQuery(_query);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final all = _allEntries;
    final visible = _visibleEntries();

    final faqCount =
        all.where((e) => e.kind == LibraryEntryKind.faq).length;
    final guideCount =
        all.where((e) => e.kind == LibraryEntryKind.guide).length;
    final savedCount =
        all.where((e) => _bookmarks.contains(e.id)).length;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Rental Library'),
        actions: [
          IconButton(
            key: const Key('library_open_recommendations_button'),
            tooltip: 'Personalized Learning Picks',
            onPressed: _openRecommendations,
            icon: const Icon(Icons.auto_awesome_outlined),
          ),
          IconButton(
            key: const Key('library_open_history_button'),
            tooltip: 'Reading History',
            onPressed: _openReadingHistory,
            icon: const Icon(Icons.history_edu_outlined),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        key: const Key('add_library_entry_fab'),
        onPressed: _addCustomEntry,
        icon: const Icon(Icons.add),
        label: const Text('Add FAQ / Guide'),
      ),
      body: SafeArea(
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : ListView(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 96),
                children: [
                  _LibrarySummaryCard(
                    faqCount: faqCount,
                    guideCount: guideCount,
                    savedCount: savedCount,
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    key: const Key('library_search_field'),
                    controller: _searchController,
                    onChanged: (value) => setState(() => _query = value),
                    decoration: InputDecoration(
                      hintText: 'Search FAQs, guides, deposits, notice...',
                      prefixIcon: const Icon(Icons.search),
                      suffixIcon: _query.isNotEmpty
                          ? IconButton(
                              key: const Key('library_clear_search'),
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
                          key: const Key('library_filter_all'),
                          label: Text('All (${all.length})'),
                          selected: _filter == _LibraryFilter.all,
                          onSelected: (_) =>
                              setState(() => _filter = _LibraryFilter.all),
                        ),
                        const SizedBox(width: 8),
                        FilterChip(
                          key: const Key('library_filter_faq'),
                          label: Text('FAQs ($faqCount)'),
                          selected: _filter == _LibraryFilter.faq,
                          onSelected: (_) =>
                              setState(() => _filter = _LibraryFilter.faq),
                        ),
                        const SizedBox(width: 8),
                        FilterChip(
                          key: const Key('library_filter_guide'),
                          label: Text('Guides ($guideCount)'),
                          selected: _filter == _LibraryFilter.guide,
                          onSelected: (_) =>
                              setState(() => _filter = _LibraryFilter.guide),
                        ),
                        const SizedBox(width: 8),
                        FilterChip(
                          key: const Key('library_filter_bookmarked'),
                          label: Text('Saved ($savedCount)'),
                          selected: _filter == _LibraryFilter.bookmarked,
                          onSelected: (_) => setState(
                            () => _filter = _LibraryFilter.bookmarked,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        ChoiceChip(
                          key: const Key('library_topic_all'),
                          label: const Text('All Topics'),
                          selected: _selectedTopic == null,
                          onSelected: (_) =>
                              setState(() => _selectedTopic = null),
                        ),
                        const SizedBox(width: 8),
                        for (final topic in LibraryTopic.values) ...[
                          ChoiceChip(
                            key: Key('library_topic_${topic.name}'),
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
                  if (_readingHistory.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    _RecentlyViewedTopicsCard(
                      history: _readingHistory,
                      selectedTopic: _selectedTopic,
                      onSelectTopic: (topic) => setState(
                        () => _selectedTopic =
                            _selectedTopic == topic ? null : topic,
                      ),
                      onOpenAllHistory: _openReadingHistory,
                    ),
                  ],
                  const SizedBox(height: 16),
                  if (visible.isEmpty)
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          children: [
                            Icon(
                              Icons.menu_book_outlined,
                              size: 40,
                              color: colors.primary,
                            ),
                            const SizedBox(height: 12),
                            Text(
                              'No matching FAQs or guides',
                              style: textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'Try another search term or clear your active filters.',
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
                      _LibraryEntryCard(
                        entry: entry,
                        isBookmarked: _bookmarks.contains(entry.id),
                        onTap: () => _openEntry(entry),
                        onToggleBookmark: () => _toggleBookmark(entry.id),
                        onDelete: entry.isCustom
                            ? () => _deleteCustomEntry(entry)
                            : null,
                      ),
                      const SizedBox(height: 12),
                    ],
                ],
              ),
      ),
    );
  }
}

class _LibrarySummaryCard extends StatelessWidget {
  const _LibrarySummaryCard({
    required this.faqCount,
    required this.guideCount,
    required this.savedCount,
  });

  final int faqCount;
  final int guideCount;
  final int savedCount;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Card(
      key: const Key('library_summary_card'),
      color: colors.primaryContainer,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
        child: Row(
          children: [
            Expanded(
              child: _LibraryStatColumn(
                label: 'FAQs',
                value: '$faqCount',
                color: colors.onPrimaryContainer,
                textTheme: textTheme,
              ),
            ),
            Expanded(
              child: _LibraryStatColumn(
                label: 'Guides',
                value: '$guideCount',
                color: colors.onPrimaryContainer,
                textTheme: textTheme,
              ),
            ),
            Expanded(
              child: _LibraryStatColumn(
                label: 'Saved',
                value: '$savedCount',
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

class _LibraryStatColumn extends StatelessWidget {
  const _LibraryStatColumn({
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

class _LibraryEntryCard extends StatelessWidget {
  const _LibraryEntryCard({
    required this.entry,
    required this.isBookmarked,
    required this.onTap,
    required this.onToggleBookmark,
    this.onDelete,
  });

  final RentalLibraryEntry entry;
  final bool isBookmarked;
  final VoidCallback onTap;
  final VoidCallback onToggleBookmark;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final isGuide = entry.kind == LibraryEntryKind.guide;

    return Card(
      key: Key('library_entry_card_${entry.id}'),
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
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: isGuide
                          ? colors.tertiaryContainer
                          : colors.secondaryContainer,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      entry.kind.label,
                      style: textTheme.labelSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: isGuide
                            ? colors.onTertiaryContainer
                            : colors.onSecondaryContainer,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      entry.topic.label,
                      style: textTheme.labelMedium?.copyWith(
                        color: colors.onSurfaceVariant,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  IconButton(
                    key: Key('bookmark_library_entry_${entry.id}'),
                    onPressed: onToggleBookmark,
                    tooltip: isBookmarked ? 'Remove bookmark' : 'Bookmark',
                    icon: Icon(
                      isBookmarked ? Icons.bookmark : Icons.bookmark_border,
                      color: isBookmarked ? colors.primary : null,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                entry.title,
                style: textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                entry.summary,
                style: textTheme.bodySmall?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
              if (onDelete != null) ...[
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton.icon(
                    key: Key('delete_library_entry_${entry.id}'),
                    onPressed: onDelete,
                    icon: const Icon(Icons.delete_outline, size: 18),
                    label: const Text('Delete'),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _RecentlyViewedTopicsCard extends StatelessWidget {
  const _RecentlyViewedTopicsCard({
    required this.history,
    required this.selectedTopic,
    required this.onSelectTopic,
    required this.onOpenAllHistory,
  });

  final List<ReadingHistoryEntry> history;
  final LibraryTopic? selectedTopic;
  final ValueChanged<LibraryTopic> onSelectTopic;
  final VoidCallback onOpenAllHistory;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final topics = ReadingHistoryStorage.extractRecentTopics(history);
    final latest = history.first;

    return Card(
      key: const Key('library_recently_viewed_section'),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Recently Viewed Topics',
                    style: textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                TextButton(
                  key: const Key('library_view_full_history_button'),
                  onPressed: onOpenAllHistory,
                  child: Text('History (${history.length})'),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                for (final topic in topics)
                  ChoiceChip(
                    key: Key('recent_topic_chip_${topic.name}'),
                    label: Text(topic.label),
                    selected: selectedTopic == topic,
                    onSelected: (_) => onSelectTopic(topic),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              'Last read: ${latest.title}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}

class _AddLibraryEntryDialog extends StatefulWidget {
  const _AddLibraryEntryDialog();

  @override
  State<_AddLibraryEntryDialog> createState() => _AddLibraryEntryDialogState();
}

class _AddLibraryEntryDialogState extends State<_AddLibraryEntryDialog> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _summaryController = TextEditingController();
  final _contentController = TextEditingController();
  final _tagsController = TextEditingController();

  LibraryEntryKind _kind = LibraryEntryKind.faq;
  LibraryTopic _topic = LibraryTopic.agreements;

  @override
  void dispose() {
    _titleController.dispose();
    _summaryController.dispose();
    _contentController.dispose();
    _tagsController.dispose();
    super.dispose();
  }

  void _save() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final tags = _tagsController.text
        .split(',')
        .map((t) => t.trim())
        .where((t) => t.isNotEmpty)
        .toList();
    Navigator.of(context).pop(
      RentalLibraryEntry(
        id: 'custom_${DateTime.now().microsecondsSinceEpoch}',
        title: _titleController.text.trim(),
        kind: _kind,
        topic: _topic,
        summary: _summaryController.text.trim(),
        content: _contentController.text.trim(),
        tags: tags,
        isCustom: true,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Add FAQ or Guide'),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              DropdownButtonFormField<LibraryEntryKind>(
                key: const Key('library_entry_kind_field'),
                initialValue: _kind,
                decoration: const InputDecoration(
                  labelText: 'Type',
                  border: OutlineInputBorder(),
                ),
                items: [
                  for (final k in LibraryEntryKind.values)
                    DropdownMenuItem(value: k, child: Text(k.label)),
                ],
                onChanged: (value) {
                  if (value != null) setState(() => _kind = value);
                },
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<LibraryTopic>(
                key: const Key('library_entry_topic_field'),
                initialValue: _topic,
                decoration: const InputDecoration(
                  labelText: 'Topic',
                  border: OutlineInputBorder(),
                ),
                items: [
                  for (final t in LibraryTopic.values)
                    DropdownMenuItem(value: t, child: Text(t.label)),
                ],
                onChanged: (value) {
                  if (value != null) setState(() => _topic = value);
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                key: const Key('library_entry_title_field'),
                controller: _titleController,
                decoration: const InputDecoration(
                  labelText: 'Question / Title',
                  border: OutlineInputBorder(),
                ),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Enter title' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                key: const Key('library_entry_summary_field'),
                controller: _summaryController,
                decoration: const InputDecoration(
                  labelText: 'Short summary',
                  border: OutlineInputBorder(),
                ),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Enter summary' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                key: const Key('library_entry_content_field'),
                controller: _contentController,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Answer / Steps',
                  border: OutlineInputBorder(),
                ),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Enter content' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                key: const Key('library_entry_tags_field'),
                controller: _tagsController,
                decoration: const InputDecoration(
                  labelText: 'Tags (comma-separated, optional)',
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
          key: const Key('save_library_entry_button'),
          onPressed: _save,
          child: const Text('Save'),
        ),
      ],
    );
  }
}
