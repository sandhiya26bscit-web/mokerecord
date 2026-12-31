import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import '../models/reading_history_entry.dart';
import '../models/rental_library_entry.dart';
import '../services/reading_history_storage.dart';
import '../services/rental_library_storage.dart';
import '../widgets/library_entry_detail_dialog.dart';
import 'rental_library_screen.dart';

enum _HistoryKindFilter { all, faq, guide }

class ReadingHistoryScreen extends StatefulWidget {
  const ReadingHistoryScreen({
    super.key,
    this.storage = const ReadingHistoryStorage(),
    this.libraryStorage = const RentalLibraryStorage(),
  });

  final ReadingHistoryStorage storage;
  final RentalLibraryStorage libraryStorage;

  @override
  State<ReadingHistoryScreen> createState() => _ReadingHistoryScreenState();
}

class _ReadingHistoryScreenState extends State<ReadingHistoryScreen> {
  List<ReadingHistoryEntry> _history = [];
  List<RentalLibraryEntry> _allLibraryEntries = RentalLibraryEntry.builtInEntries;
  LibraryTopic? _selectedTopic;
  _HistoryKindFilter _kindFilter = _HistoryKindFilter.all;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final history = await widget.storage.loadHistory();
    final customEntries = await widget.libraryStorage.loadCustomEntries();
    if (!mounted) return;
    setState(() {
      _history = history;
      _allLibraryEntries = [
        ...customEntries,
        ...RentalLibraryEntry.builtInEntries,
      ];
      _loading = false;
    });
  }

  Future<void> _openLibrary() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => RentalLibraryScreen(
          storage: widget.libraryStorage,
          readingHistoryStorage: widget.storage,
        ),
      ),
    );
    await _load();
  }

  Future<void> _openHistoryItem(ReadingHistoryEntry item) async {
    final entry = _allLibraryEntries.cast<RentalLibraryEntry?>().firstWhere(
          (candidate) => candidate?.id == item.entryId,
          orElse: () => null,
        );
    final resolved = entry ??
        RentalLibraryEntry(
          id: item.entryId,
          title: item.title,
          kind: item.kind,
          topic: item.topic,
          summary: 'Previously viewed topic',
          content: 'Viewed ${item.viewCount} time(s) under ${item.topic.label}.',
        );

    final updated = await widget.storage.recordView(resolved);
    if (!mounted) return;
    setState(() => _history = updated);
    await showDialog<void>(
      context: context,
      builder: (_) => LibraryEntryDetailDialog(entry: resolved),
    );
  }

  Future<void> _removeItem(ReadingHistoryEntry item) async {
    final next = await widget.storage.removeEntry(item.entryId);
    if (!mounted) return;
    setState(() {
      _history = next;
      if (_selectedTopic != null &&
          !next.any((entry) => entry.topic == _selectedTopic)) {
        _selectedTopic = null;
      }
    });
  }

  Future<void> _clearAll() async {
    await widget.storage.clearHistory();
    if (!mounted) return;
    setState(() {
      _history = [];
      _selectedTopic = null;
      _kindFilter = _HistoryKindFilter.all;
    });
  }

  List<ReadingHistoryEntry> _visibleEntries() {
    return _history.where((item) {
      if (_selectedTopic != null && item.topic != _selectedTopic) {
        return false;
      }
      switch (_kindFilter) {
        case _HistoryKindFilter.all:
          return true;
        case _HistoryKindFilter.faq:
          return item.kind == LibraryEntryKind.faq;
        case _HistoryKindFilter.guide:
          return item.kind == LibraryEntryKind.guide;
      }
    }).toList();
  }

  String _formatDateTime(DateTime date) {
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    final hh = date.hour.toString().padLeft(2, '0');
    final mm = date.minute.toString().padLeft(2, '0');
    return '$y-$m-$d $hh:$mm';
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final strings = AppStrings.of(context);
    final recentTopics = ReadingHistoryStorage.extractRecentTopics(_history);
    final visible = _visibleEntries();
    final totalViews =
        _history.fold<int>(0, (sum, item) => sum + item.viewCount);

    return Scaffold(
      appBar: AppBar(
        title: Text(strings.readingHistoryTitle),
        actions: [
          if (_history.isNotEmpty)
            IconButton(
              key: const Key('clear_reading_history_button'),
              tooltip: 'Clear reading history',
              onPressed: _clearAll,
              icon: const Icon(Icons.delete_sweep_outlined),
            ),
        ],
      ),
      body: SafeArea(
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : _history.isEmpty
                ? ListView(
                    padding: const EdgeInsets.all(20),
                    children: [
                      Card(
                        key: const Key('reading_history_empty_state'),
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            children: [
                              Icon(
                                Icons.auto_stories_outlined,
                                size: 44,
                                color: colors.primary,
                              ),
                              const SizedBox(height: 12),
                              Text(
                                'No reading history yet',
                                style: textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                'Open any FAQ or guide in the Rental Library to see recently viewed topics and your reading log here.',
                                style: textTheme.bodyMedium?.copyWith(
                                  color: colors.onSurfaceVariant,
                                ),
                                textAlign: TextAlign.center,
                              ),
                              const SizedBox(height: 16),
                              FilledButton.icon(
                                key: const Key(
                                  'open_library_from_history_button',
                                ),
                                onPressed: _openLibrary,
                                icon: const Icon(Icons.menu_book_outlined),
                                label: const Text('Browse Rental Library'),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  )
                : ListView(
                    padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
                    children: [
                      Card(
                        key: const Key('reading_history_summary_card'),
                        color: colors.primaryContainer,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            vertical: 16,
                            horizontal: 12,
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: _HistoryStatColumn(
                                  label: 'Topics Viewed',
                                  value: '${recentTopics.length}',
                                  color: colors.onPrimaryContainer,
                                  textTheme: textTheme,
                                ),
                              ),
                              Expanded(
                                child: _HistoryStatColumn(
                                  label: 'Articles Read',
                                  value: '${_history.length}',
                                  color: colors.onPrimaryContainer,
                                  textTheme: textTheme,
                                ),
                              ),
                              Expanded(
                                child: _HistoryStatColumn(
                                  label: 'Total Opens',
                                  value: '$totalViews',
                                  color: colors.onPrimaryContainer,
                                  textTheme: textTheme,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'Recently Viewed Topics',
                        style: textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Card(
                        key: const Key('recently_viewed_topics_section'),
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              ChoiceChip(
                                key: const Key('history_topic_all'),
                                label: Text('All Topics (${recentTopics.length})'),
                                selected: _selectedTopic == null,
                                onSelected: (_) =>
                                    setState(() => _selectedTopic = null),
                              ),
                              for (final topic in recentTopics)
                                ChoiceChip(
                                  key: Key('history_topic_chip_${topic.name}'),
                                  label: Text(topic.label),
                                  selected: _selectedTopic == topic,
                                  onSelected: (_) => setState(
                                    () => _selectedTopic =
                                        _selectedTopic == topic ? null : topic,
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            FilterChip(
                              key: const Key('history_kind_all'),
                              label: Text('All (${_history.length})'),
                              selected: _kindFilter == _HistoryKindFilter.all,
                              onSelected: (_) => setState(
                                () => _kindFilter = _HistoryKindFilter.all,
                              ),
                            ),
                            const SizedBox(width: 8),
                            FilterChip(
                              key: const Key('history_kind_faq'),
                              label: Text(
                                'FAQs (${_history.where((e) => e.kind == LibraryEntryKind.faq).length})',
                              ),
                              selected: _kindFilter == _HistoryKindFilter.faq,
                              onSelected: (_) => setState(
                                () => _kindFilter = _HistoryKindFilter.faq,
                              ),
                            ),
                            const SizedBox(width: 8),
                            FilterChip(
                              key: const Key('history_kind_guide'),
                              label: Text(
                                'Guides (${_history.where((e) => e.kind == LibraryEntryKind.guide).length})',
                              ),
                              selected: _kindFilter == _HistoryKindFilter.guide,
                              onSelected: (_) => setState(
                                () => _kindFilter = _HistoryKindFilter.guide,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'Reading History',
                        style: textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 8),
                      for (final item in visible) ...[
                        Card(
                          key: Key('reading_history_item_${item.entryId}'),
                          child: ListTile(
                            leading: CircleAvatar(
                              backgroundColor: colors.secondaryContainer,
                              foregroundColor: colors.onSecondaryContainer,
                              child: Icon(
                                item.kind == LibraryEntryKind.faq
                                    ? Icons.quiz_outlined
                                    : Icons.article_outlined,
                              ),
                            ),
                            title: Text(
                              item.title,
                              style: const TextStyle(fontWeight: FontWeight.w600),
                            ),
                            subtitle: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const SizedBox(height: 4),
                                Text(
                                  '${item.topic.label} · ${item.kind.label}',
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'Read ${item.viewCount} time(s) · ${_formatDateTime(item.viewedAt)}',
                                  style: textTheme.bodySmall?.copyWith(
                                    color: colors.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                            trailing: IconButton(
                              key: Key(
                                'delete_reading_history_${item.entryId}',
                              ),
                              tooltip: 'Remove from history',
                              onPressed: () => _removeItem(item),
                              icon: const Icon(Icons.close),
                            ),
                            onTap: () => _openHistoryItem(item),
                          ),
                        ),
                        const SizedBox(height: 10),
                      ],
                    ],
                  ),
      ),
    );
  }
}

class _HistoryStatColumn extends StatelessWidget {
  const _HistoryStatColumn({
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
      children: [
        Text(
          value,
          style: textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.w800,
            color: color,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: textTheme.labelMedium?.copyWith(color: color),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}
