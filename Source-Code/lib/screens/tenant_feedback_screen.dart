import 'package:material_ui/material_ui.dart';

import '../models/rental_agreement.dart';
import '../models/tenant_feedback.dart';
import '../services/tenant_feedback_storage.dart';

enum _FeedbackFilter { all, withSuggestions, topRated, pendingReview }

class TenantFeedbackScreen extends StatefulWidget {
  const TenantFeedbackScreen({
    super.key,
    this.storage = const TenantFeedbackStorage(),
    this.clock,
  });

  final TenantFeedbackStorage storage;
  final DateTime Function()? clock;

  @override
  State<TenantFeedbackScreen> createState() => _TenantFeedbackScreenState();
}

class _TenantFeedbackScreenState extends State<TenantFeedbackScreen> {
  final _searchController = TextEditingController();
  List<TenantFeedback> _feedbacks = [];
  bool _loading = true;
  _FeedbackFilter _filter = _FeedbackFilter.all;
  FeedbackCategory? _selectedCategory;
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
    final loaded = await widget.storage.loadFeedbacks();
    if (!mounted) return;
    setState(() {
      _feedbacks = _sorted(loaded);
      _loading = false;
    });
  }

  List<TenantFeedback> _sorted(List<TenantFeedback> items) {
    final copy = List<TenantFeedback>.from(items);
    copy.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return copy;
  }

  Future<void> _persist(List<TenantFeedback> next) async {
    final sorted = _sorted(next);
    setState(() => _feedbacks = sorted);
    await widget.storage.saveFeedbacks(sorted);
  }

  Future<void> _addFeedback() async {
    final created = await showDialog<TenantFeedback>(
      context: context,
      builder: (_) => _AddFeedbackDialog(now: _now),
    );
    if (created == null) return;
    await _persist([..._feedbacks, created]);
  }

  Future<void> _updateStatus(TenantFeedback item) async {
    final updated = await showDialog<TenantFeedback>(
      context: context,
      builder: (_) => _ReviewFeedbackDialog(item: item),
    );
    if (updated == null) return;
    final next = _feedbacks
        .map((existing) => existing.id == item.id ? updated : existing)
        .toList();
    await _persist(next);
  }

  Future<void> _deleteFeedback(TenantFeedback item) async {
    final next =
        _feedbacks.where((existing) => existing.id != item.id).toList();
    await _persist(next);
  }

  List<TenantFeedback> _visibleFeedbacks() {
    return _feedbacks.where((item) {
      switch (_filter) {
        case _FeedbackFilter.all:
          break;
        case _FeedbackFilter.withSuggestions:
          if (!item.hasSuggestion) return false;
        case _FeedbackFilter.topRated:
          if (item.rating < 4) return false;
        case _FeedbackFilter.pendingReview:
          if (item.status != FeedbackStatus.submitted) return false;
      }
      if (_selectedCategory != null && item.category != _selectedCategory) {
        return false;
      }
      return item.matchesQuery(_query);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final visible = _visibleFeedbacks();

    final avgRating = TenantFeedback.averageRating(_feedbacks);
    final recommendPct = TenantFeedback.recommendPercent(_feedbacks);
    final suggestionsCount = TenantFeedback.suggestionCount(_feedbacks);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Ratings & Feedback'),
      ),
      floatingActionButton: FloatingActionButton.extended(
        key: const Key('add_feedback_fab'),
        onPressed: _addFeedback,
        icon: const Icon(Icons.rate_review_outlined),
        label: const Text('Add Feedback'),
      ),
      body: SafeArea(
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : ListView(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 96),
                children: [
                  _FeedbackSummaryCard(
                    totalCount: _feedbacks.length,
                    avgRating: avgRating,
                    recommendPct: recommendPct,
                    suggestionsCount: suggestionsCount,
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    key: const Key('feedback_search_field'),
                    controller: _searchController,
                    onChanged: (value) => setState(() => _query = value),
                    decoration: InputDecoration(
                      hintText: 'Search ratings, feedback, or suggestions',
                      prefixIcon: const Icon(Icons.search),
                      suffixIcon: _query.isNotEmpty
                          ? IconButton(
                              key: const Key('feedback_clear_search'),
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
                          key: const Key('feedback_filter_all'),
                          label: Text('All (${_feedbacks.length})'),
                          selected: _filter == _FeedbackFilter.all,
                          onSelected: (_) =>
                              setState(() => _filter = _FeedbackFilter.all),
                        ),
                        const SizedBox(width: 8),
                        FilterChip(
                          key: const Key('feedback_filter_suggestions'),
                          label: Text('Suggestions ($suggestionsCount)'),
                          selected: _filter == _FeedbackFilter.withSuggestions,
                          onSelected: (_) => setState(
                            () => _filter = _FeedbackFilter.withSuggestions,
                          ),
                        ),
                        const SizedBox(width: 8),
                        FilterChip(
                          key: const Key('feedback_filter_top_rated'),
                          label: const Text('4★ & Up'),
                          selected: _filter == _FeedbackFilter.topRated,
                          onSelected: (_) => setState(
                            () => _filter = _FeedbackFilter.topRated,
                          ),
                        ),
                        const SizedBox(width: 8),
                        FilterChip(
                          key: const Key('feedback_filter_pending'),
                          label: const Text('Needs Review'),
                          selected: _filter == _FeedbackFilter.pendingReview,
                          onSelected: (_) => setState(
                            () => _filter = _FeedbackFilter.pendingReview,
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
                          key: const Key('feedback_category_all'),
                          label: const Text('All Topics'),
                          selected: _selectedCategory == null,
                          onSelected: (_) =>
                              setState(() => _selectedCategory = null),
                        ),
                        const SizedBox(width: 8),
                        for (final category in FeedbackCategory.values) ...[
                          ChoiceChip(
                            key: Key('feedback_category_${category.name}'),
                            label: Text(category.label),
                            selected: _selectedCategory == category,
                            onSelected: (_) => setState(
                              () => _selectedCategory =
                                  _selectedCategory == category
                                      ? null
                                      : category,
                            ),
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
                              Icons.star_rate_outlined,
                              size: 40,
                              color: colors.primary,
                            ),
                            const SizedBox(height: 12),
                            Text(
                              _feedbacks.isEmpty
                                  ? 'No ratings or feedback yet'
                                  : 'No feedback matches this filter',
                              style: textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 6),
                            Text(
                              _feedbacks.isEmpty
                                  ? 'Rate your rental experience, share feedback, and log improvement suggestions.'
                                  : 'Try clearing the search or choosing another filter.',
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
                    for (final item in visible) ...[
                      _FeedbackCard(
                        item: item,
                        onReview: () => _updateStatus(item),
                        onDelete: () => _deleteFeedback(item),
                      ),
                      const SizedBox(height: 12),
                    ],
                ],
              ),
      ),
    );
  }
}

class _FeedbackSummaryCard extends StatelessWidget {
  const _FeedbackSummaryCard({
    required this.totalCount,
    required this.avgRating,
    required this.recommendPct,
    required this.suggestionsCount,
  });

  final int totalCount;
  final double avgRating;
  final double recommendPct;
  final int suggestionsCount;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Card(
      key: const Key('feedback_summary_card'),
      color: colors.primaryContainer,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
        child: Row(
          children: [
            Expanded(
              child: _FeedbackStatColumn(
                label: 'Avg Rating',
                value: totalCount == 0
                    ? '—'
                    : '${avgRating.toStringAsFixed(1)} ★',
                color: colors.onPrimaryContainer,
                textTheme: textTheme,
              ),
            ),
            Expanded(
              child: _FeedbackStatColumn(
                label: 'Recommend',
                value: totalCount == 0
                    ? '—'
                    : '${recommendPct.toStringAsFixed(0)}%',
                color: colors.onPrimaryContainer,
                textTheme: textTheme,
              ),
            ),
            Expanded(
              child: _FeedbackStatColumn(
                label: 'Suggestions',
                value: '$suggestionsCount',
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

class _FeedbackStatColumn extends StatelessWidget {
  const _FeedbackStatColumn({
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

class _FeedbackCard extends StatelessWidget {
  const _FeedbackCard({
    required this.item,
    required this.onReview,
    required this.onDelete,
  });

  final TenantFeedback item;
  final VoidCallback onReview;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    final (statusBg, statusFg) = switch (item.status) {
      FeedbackStatus.submitted => (
          colors.tertiaryContainer,
          colors.onTertiaryContainer,
        ),
      FeedbackStatus.reviewed => (
          colors.primaryContainer,
          colors.onPrimaryContainer,
        ),
      FeedbackStatus.implemented => (
          colors.secondaryContainer,
          colors.onSecondaryContainer,
        ),
    };

    return Card(
      key: Key('feedback_card_${item.id}'),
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
                        item.subject,
                        style: textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${item.category.label} · ${formatIsoDate(item.createdAt)} · ${item.wouldRecommend ? 'Recommends' : 'Needs improvement'}',
                        style: textTheme.bodySmall?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: statusBg,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    item.status.label,
                    style: textTheme.labelSmall?.copyWith(
                      color: statusFg,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                for (var star = 1; star <= 5; star++)
                  Icon(
                    star <= item.rating ? Icons.star : Icons.star_border,
                    size: 18,
                    color: star <= item.rating
                        ? colors.primary
                        : colors.outlineVariant,
                  ),
                const SizedBox(width: 6),
                Text(
                  '${item.rating}/5',
                  style: textTheme.labelMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            if (item.feedbackText.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(item.feedbackText, style: textTheme.bodyMedium),
            ],
            if (item.hasSuggestion) ...[
              const SizedBox(height: 8),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: colors.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  'Suggestion: ${item.suggestionText}',
                  style: textTheme.bodySmall?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
            if (item.responseNote.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(
                'Response: ${item.responseNote}',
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
                  key: Key('delete_feedback_${item.id}'),
                  onPressed: onDelete,
                  icon: const Icon(Icons.delete_outline, size: 18),
                  label: const Text('Delete'),
                ),
                const SizedBox(width: 8),
                FilledButton.tonalIcon(
                  key: Key('review_feedback_${item.id}'),
                  onPressed: onReview,
                  icon: const Icon(Icons.fact_check_outlined, size: 18),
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

class _AddFeedbackDialog extends StatefulWidget {
  const _AddFeedbackDialog({required this.now});

  final DateTime now;

  @override
  State<_AddFeedbackDialog> createState() => _AddFeedbackDialogState();
}

class _AddFeedbackDialogState extends State<_AddFeedbackDialog> {
  final _formKey = GlobalKey<FormState>();
  final _subjectController = TextEditingController();
  final _feedbackController = TextEditingController();
  final _suggestionController = TextEditingController();

  FeedbackCategory _category = FeedbackCategory.property;
  int _rating = 5;
  bool _wouldRecommend = true;

  @override
  void dispose() {
    _subjectController.dispose();
    _feedbackController.dispose();
    _suggestionController.dispose();
    super.dispose();
  }

  void _save() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    Navigator.of(context).pop(
      TenantFeedback(
        id: DateTime.now().microsecondsSinceEpoch.toString(),
        subject: _subjectController.text.trim(),
        category: _category,
        rating: _rating,
        feedbackText: _feedbackController.text.trim(),
        suggestionText: _suggestionController.text.trim(),
        wouldRecommend: _wouldRecommend,
        createdAt: widget.now,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return AlertDialog(
      title: const Text('Rate & Share Feedback'),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                key: const Key('feedback_subject_field'),
                controller: _subjectController,
                decoration: const InputDecoration(
                  labelText: 'Property / Topic',
                  hintText: 'e.g. Oakwood 2BHK or Plumbing service',
                  border: OutlineInputBorder(),
                ),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Enter a subject' : null,
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<FeedbackCategory>(
                key: const Key('feedback_category_field'),
                initialValue: _category,
                decoration: const InputDecoration(
                  labelText: 'Category',
                  border: OutlineInputBorder(),
                ),
                items: [
                  for (final c in FeedbackCategory.values)
                    DropdownMenuItem(value: c, child: Text(c.label)),
                ],
                onChanged: (value) {
                  if (value != null) setState(() => _category = value);
                },
              ),
              const SizedBox(height: 12),
              Text(
                'Rating ($_rating/5)',
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
              ),
              const SizedBox(height: 4),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (var star = 1; star <= 5; star++)
                    IconButton(
                      key: Key('rating_star_$star'),
                      onPressed: () => setState(() => _rating = star),
                      icon: Icon(
                        star <= _rating ? Icons.star : Icons.star_border,
                        color: star <= _rating
                            ? colors.primary
                            : colors.outlineVariant,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              TextFormField(
                key: const Key('feedback_text_field'),
                controller: _feedbackController,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Feedback',
                  hintText: 'Share your experience...',
                  border: OutlineInputBorder(),
                ),
                validator: (v) => (v == null || v.trim().isEmpty)
                    ? 'Enter feedback'
                    : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                key: const Key('feedback_suggestion_field'),
                controller: _suggestionController,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Suggestion (optional)',
                  hintText: 'What could be improved?',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 6),
              CheckboxListTile(
                key: const Key('feedback_recommend_checkbox'),
                value: _wouldRecommend,
                contentPadding: EdgeInsets.zero,
                title: const Text('Would recommend to other tenants'),
                onChanged: (value) {
                  if (value != null) setState(() => _wouldRecommend = value);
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
          key: const Key('save_feedback_button'),
          onPressed: _save,
          child: const Text('Submit'),
        ),
      ],
    );
  }
}

class _ReviewFeedbackDialog extends StatefulWidget {
  const _ReviewFeedbackDialog({required this.item});

  final TenantFeedback item;

  @override
  State<_ReviewFeedbackDialog> createState() => _ReviewFeedbackDialogState();
}

class _ReviewFeedbackDialogState extends State<_ReviewFeedbackDialog> {
  late FeedbackStatus _status;
  late final TextEditingController _responseController;

  @override
  void initState() {
    super.initState();
    _status = widget.item.status == FeedbackStatus.submitted
        ? FeedbackStatus.reviewed
        : widget.item.status;
    _responseController = TextEditingController(text: widget.item.responseNote);
  }

  @override
  void dispose() {
    _responseController.dispose();
    super.dispose();
  }

  void _confirm() {
    Navigator.of(context).pop(
      widget.item.copyWith(
        status: _status,
        responseNote: _responseController.text.trim(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Update Feedback Status'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          DropdownButtonFormField<FeedbackStatus>(
            key: const Key('feedback_status_dropdown'),
            initialValue: _status,
            decoration: const InputDecoration(
              labelText: 'Status',
              border: OutlineInputBorder(),
            ),
            items: [
              for (final s in FeedbackStatus.values)
                DropdownMenuItem(value: s, child: Text(s.label)),
            ],
            onChanged: (value) {
              if (value != null) setState(() => _status = value);
            },
          ),
          const SizedBox(height: 12),
          TextFormField(
            key: const Key('feedback_response_field'),
            controller: _responseController,
            maxLines: 2,
            decoration: const InputDecoration(
              labelText: 'Response / action note (optional)',
              border: OutlineInputBorder(),
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          key: const Key('confirm_feedback_status_button'),
          onPressed: _confirm,
          child: const Text('Update'),
        ),
      ],
    );
  }
}
