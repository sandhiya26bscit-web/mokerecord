import 'package:material_ui/material_ui.dart';

import '../l10n/app_localizations.dart';
import '../models/learning_recommendation.dart';
import '../models/rental_library_entry.dart';
import '../services/learning_recommendation_service.dart';
import '../widgets/library_entry_detail_dialog.dart';
import 'reading_history_screen.dart';

enum _RecommendationFilter { all, unread, guides }

class LearningRecommendationsScreen extends StatefulWidget {
  const LearningRecommendationsScreen({
    super.key,
    this.service = const LearningRecommendationService(),
  });

  final LearningRecommendationService service;

  @override
  State<LearningRecommendationsScreen> createState() =>
      _LearningRecommendationsScreenState();
}

class _LearningRecommendationsScreenState
    extends State<LearningRecommendationsScreen> {
  LearningRecommendationsResult? _data;
  _RecommendationFilter _filter = _RecommendationFilter.all;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final result = await widget.service.loadRecommendations();
    if (!mounted) return;
    setState(() {
      _data = result;
      _loading = false;
    });
  }

  Future<void> _toggleTopic(LibraryTopic topic) async {
    await widget.service.toggleFocusTopic(topic);
    await _load();
  }

  Future<void> _openRecommendation(LearningRecommendation rec) async {
    await widget.service.historyStorage.recordView(rec.entry);
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      builder: (_) => LibraryEntryDetailDialog(entry: rec.entry),
    );
    await _load();
  }

  Future<void> _toggleBookmark(LearningRecommendation rec) async {
    final next = await widget.service.libraryStorage.loadBookmarks();
    if (next.contains(rec.entry.id)) {
      next.remove(rec.entry.id);
    } else {
      next.add(rec.entry.id);
    }
    await widget.service.libraryStorage.saveBookmarks(next);
    await _load();
  }

  Future<void> _dismiss(LearningRecommendation rec) async {
    await widget.service.dismissRecommendation(rec.entry.id);
    await _load();
  }

  Future<void> _resetDismissed() async {
    await widget.service.clearDismissed();
    await _load();
  }

  Future<void> _openReadingHistory() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ReadingHistoryScreen(
          storage: widget.service.historyStorage,
          libraryStorage: widget.service.libraryStorage,
        ),
      ),
    );
    await _load();
  }

  List<LearningRecommendation> _visible(List<LearningRecommendation> all) {
    return all.where((rec) {
      switch (_filter) {
        case _RecommendationFilter.all:
          return true;
        case _RecommendationFilter.unread:
          return !rec.isRead;
        case _RecommendationFilter.guides:
          return rec.entry.kind == LibraryEntryKind.guide;
      }
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final strings = AppStrings.of(context);
    final data = _data;

    return Scaffold(
      appBar: AppBar(
        title: Text(strings.recommendationsTitle),
        actions: [
          IconButton(
            key: const Key('rec_open_history_button'),
            tooltip: strings.readingHistoryTitle,
            onPressed: _openReadingHistory,
            icon: const Icon(Icons.auto_stories_outlined),
          ),
          if (data != null && data.dismissedIds.isNotEmpty)
            IconButton(
              key: const Key('reset_dismissed_recommendations_button'),
              tooltip: 'Restore dismissed picks',
              onPressed: _resetDismissed,
              icon: const Icon(Icons.restore),
            ),
        ],
      ),
      body: SafeArea(
        child: _loading || data == null
            ? const Center(child: CircularProgressIndicator())
            : _buildBody(context, data, colors, textTheme),
      ),
    );
  }

  Widget _buildBody(
    BuildContext context,
    LearningRecommendationsResult data,
    ColorScheme colors,
    TextTheme textTheme,
  ) {
    final profile = data.profile;
    final allRecs = data.recommendations;
    final visible = _visible(allRecs);
    final progressPercent = (profile.completionRate * 100).round();

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
      children: [
        Card(
          key: const Key('learning_progress_card'),
          color: colors.primaryContainer,
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.auto_awesome,
                      color: colors.onPrimaryContainer,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Your Learning Path · $progressPercent% complete',
                        style: textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: colors.onPrimaryContainer,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                LinearProgressIndicator(
                  value: profile.completionRate,
                  backgroundColor:
                      colors.onPrimaryContainer.withValues(alpha: 0.15),
                ),
                const SizedBox(height: 10),
                Text(
                  '${profile.totalEntriesRead} of ${profile.totalEntriesAvailable} topics completed · ${profile.savedBookmarksCount} saved',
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
        Text(
          'Select Focus Topics',
          style: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 8),
        Card(
          key: const Key('learning_focus_topics_section'),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final topic in LibraryTopic.values)
                  FilterChip(
                    key: Key('focus_topic_chip_${topic.name}'),
                    label: Text(topic.label),
                    selected: data.focusTopics.contains(topic),
                    onSelected: (_) => _toggleTopic(topic),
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
                key: const Key('rec_filter_all'),
                label: Text('All Picks (${allRecs.length})'),
                selected: _filter == _RecommendationFilter.all,
                onSelected: (_) =>
                    setState(() => _filter = _RecommendationFilter.all),
              ),
              const SizedBox(width: 8),
              FilterChip(
                key: const Key('rec_filter_unread'),
                label: Text(
                  'Unread Next (${allRecs.where((r) => !r.isRead).length})',
                ),
                selected: _filter == _RecommendationFilter.unread,
                onSelected: (_) =>
                    setState(() => _filter = _RecommendationFilter.unread),
              ),
              const SizedBox(width: 8),
              FilterChip(
                key: const Key('rec_filter_guides'),
                label: Text(
                  'Guides (${allRecs.where((r) => r.entry.kind == LibraryEntryKind.guide).length})',
                ),
                selected: _filter == _RecommendationFilter.guides,
                onSelected: (_) =>
                    setState(() => _filter = _RecommendationFilter.guides),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        if (visible.isEmpty)
          Card(
            key: const Key('recommendations_empty_card'),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  Icon(Icons.done_all, size: 40, color: colors.primary),
                  const SizedBox(height: 10),
                  Text(
                    'All caught up for this filter!',
                    style: textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  if (data.dismissedIds.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    FilledButton.icon(
                      key: const Key('restore_dismissed_cta'),
                      onPressed: _resetDismissed,
                      icon: const Icon(Icons.restore),
                      label: const Text('Restore dismissed recommendations'),
                    ),
                  ],
                ],
              ),
            ),
          )
        else
          for (final rec in visible) ...[
            Card(
              key: Key('recommendation_card_${rec.entry.id}'),
              child: InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: () => _openRecommendation(rec),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: colors.secondaryContainer,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              '${rec.matchPercent}% match · ${rec.reason.label}',
                              style: textTheme.labelSmall?.copyWith(
                                color: colors.onSecondaryContainer,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          const Spacer(),
                          IconButton(
                            key: Key('rec_bookmark_${rec.entry.id}'),
                            visualDensity: VisualDensity.compact,
                            onPressed: () => _toggleBookmark(rec),
                            icon: Icon(
                              rec.isBookmarked
                                  ? Icons.bookmark
                                  : Icons.bookmark_border,
                              color:
                                  rec.isBookmarked ? colors.primary : null,
                            ),
                          ),
                          IconButton(
                            key: Key('rec_dismiss_${rec.entry.id}'),
                            visualDensity: VisualDensity.compact,
                            tooltip: 'Dismiss',
                            onPressed: () => _dismiss(rec),
                            icon: const Icon(Icons.close, size: 18),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        rec.entry.title,
                        style: textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        rec.explanation,
                        style: textTheme.bodySmall?.copyWith(
                          color: colors.primary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        rec.entry.summary,
                        style: textTheme.bodyMedium?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        children: [
                          Chip(
                            label: Text(rec.entry.topic.label),
                            visualDensity: VisualDensity.compact,
                          ),
                          Chip(
                            label: Text(rec.entry.kind.label),
                            visualDensity: VisualDensity.compact,
                          ),
                          if (rec.isRead)
                            const Chip(
                              label: Text('Read'),
                              visualDensity: VisualDensity.compact,
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
          ],
      ],
    );
  }
}
