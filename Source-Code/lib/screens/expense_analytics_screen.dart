import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../models/expense_analytics.dart';
import '../services/analytics_service.dart';

class ExpenseAnalyticsScreen extends StatefulWidget {
  const ExpenseAnalyticsScreen({
    super.key,
    this.service = const ExpenseAnalyticsService(),
    this.clock,
  });

  final ExpenseAnalyticsService service;
  final DateTime Function()? clock;

  @override
  State<ExpenseAnalyticsScreen> createState() => _ExpenseAnalyticsScreenState();
}

class _ExpenseAnalyticsScreenState extends State<ExpenseAnalyticsScreen> {
  ExpenseAnalyticsReport? _report;
  bool _loading = true;
  int _monthCount = 6;
  String? _selectedMonthKey;

  DateTime get _now => (widget.clock ?? DateTime.now)();

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final report = await widget.service.loadReport(
      referenceDate: _now,
      monthCount: _monthCount,
    );
    if (!mounted) return;
    setState(() {
      _report = report;
      _loading = false;
      if (report.months.isNotEmpty) {
        final stillValid = report.months.any(
          (m) => m.monthKey == _selectedMonthKey,
        );
        if (!stillValid) {
          _selectedMonthKey =
              (report.highestMonth ?? report.months.last).monthKey;
        }
      } else {
        _selectedMonthKey = null;
      }
    });
  }

  Future<void> _changeRange(int months) async {
    if (_monthCount == months) return;
    _monthCount = months;
    await _load();
  }

  Color _categoryColor(
    ExpenseAnalyticsCategory category,
    ColorScheme colors,
  ) =>
      switch (category) {
        ExpenseAnalyticsCategory.rent => colors.primary,
        ExpenseAnalyticsCategory.utilities => colors.tertiary,
        ExpenseAnalyticsCategory.shared => colors.secondary,
        ExpenseAnalyticsCategory.repairs => colors.error,
      };

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final report = _report;

    final selectedMonth = report == null || report.months.isEmpty
        ? null
        : report.months.firstWhere(
            (m) => m.monthKey == _selectedMonthKey,
            orElse: () => report.months.last,
          );

    return Scaffold(
      appBar: AppBar(
        title: const Text('Expense Analytics'),
        actions: [
          IconButton(
            key: const Key('analytics_refresh_button'),
            onPressed: _load,
            tooltip: 'Refresh analytics',
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: SafeArea(
        child: _loading || report == null
            ? const Center(child: CircularProgressIndicator())
            : ListView(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
                children: [
                  SegmentedButton<int>(
                    key: const Key('analytics_range_switcher'),
                    segments: const [
                      ButtonSegment(value: 3, label: Text('3 Months')),
                      ButtonSegment(value: 6, label: Text('6 Months')),
                      ButtonSegment(value: 12, label: Text('12 Months')),
                    ],
                    selected: {_monthCount},
                    onSelectionChanged: (selection) =>
                        _changeRange(selection.first),
                  ),
                  const SizedBox(height: 16),
                  _AnalyticsSummaryCard(report: report),
                  const SizedBox(height: 16),
                  if (report.totalSpend <= 0)
                    Card(
                      key: const Key('analytics_empty_card'),
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          children: [
                            Icon(
                              Icons.bar_chart_outlined,
                              size: 42,
                              color: colors.primary,
                            ),
                            const SizedBox(height: 12),
                            Text(
                              'No expense data for this period',
                              style: textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'Mark rent payments as paid, record utility bills, log shared bills, or complete repairs to populate monthly charts.',
                              style: textTheme.bodyMedium?.copyWith(
                                color: colors.onSurfaceVariant,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ),
                      ),
                    )
                  else ...[
                    _MonthlyChartCard(
                      report: report,
                      selectedMonthKey: selectedMonth?.monthKey,
                      colorForCategory: (cat) => _categoryColor(cat, colors),
                      onSelectMonth: (key) =>
                          setState(() => _selectedMonthKey = key),
                    ),
                    if (selectedMonth != null) ...[
                      const SizedBox(height: 12),
                      _SelectedMonthCard(
                        summary: selectedMonth,
                        colorForCategory: (cat) => _categoryColor(cat, colors),
                      ),
                    ],
                    const SizedBox(height: 16),
                    _CategoryBreakdownCard(
                      report: report,
                      colorForCategory: (cat) => _categoryColor(cat, colors),
                    ),
                  ],
                ],
              ),
      ),
    );
  }
}

class _AnalyticsSummaryCard extends StatelessWidget {
  const _AnalyticsSummaryCard({required this.report});

  final ExpenseAnalyticsReport report;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final peak = report.highestMonth;

    return Card(
      key: const Key('analytics_summary_card'),
      color: colors.primaryContainer,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
        child: Row(
          children: [
            Expanded(
              child: _AnalyticsStat(
                label: 'Total Spend',
                value: '₹${report.totalSpend.toStringAsFixed(0)}',
                color: colors.onPrimaryContainer,
                textTheme: textTheme,
              ),
            ),
            Expanded(
              child: _AnalyticsStat(
                label: 'Monthly Avg',
                value: '₹${report.averageMonthlySpend.toStringAsFixed(0)}',
                color: colors.onPrimaryContainer,
                textTheme: textTheme,
              ),
            ),
            Expanded(
              child: _AnalyticsStat(
                label: 'Peak Month',
                value: peak == null ? '—' : peak.shortLabel,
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

class _AnalyticsStat extends StatelessWidget {
  const _AnalyticsStat({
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
          style: textTheme.titleMedium?.copyWith(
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

class _MonthlyChartCard extends StatelessWidget {
  const _MonthlyChartCard({
    required this.report,
    required this.selectedMonthKey,
    required this.colorForCategory,
    required this.onSelectMonth,
  });

  final ExpenseAnalyticsReport report;
  final String? selectedMonthKey;
  final Color Function(ExpenseAnalyticsCategory) colorForCategory;
  final ValueChanged<String> onSelectMonth;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Card(
      key: const Key('analytics_monthly_chart_card'),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Monthly Spending Trend',
              style: textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Tap a month below to inspect its category breakdown',
              style: textTheme.bodySmall?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: 170,
              width: double.infinity,
              child: CustomPaint(
                key: const Key('analytics_bar_chart_canvas'),
                painter: _MonthlyBarChartPainter(
                  months: report.months,
                  maxTotal: report.maxMonthlyTotal,
                  selectedMonthKey: selectedMonthKey,
                  gridColor: colors.outlineVariant.withValues(alpha: 0.4),
                  highlightColor: colors.surfaceContainerHighest,
                  colorForCategory: colorForCategory,
                ),
              ),
            ),
            const SizedBox(height: 10),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (final m in report.months) ...[
                    ChoiceChip(
                      key: Key('analytics_month_chip_${m.monthKey}'),
                      label: Text(
                        '${m.shortLabel} (₹${m.total.toStringAsFixed(0)})',
                      ),
                      selected: m.monthKey == selectedMonthKey,
                      onSelected: (_) => onSelectMonth(m.monthKey),
                    ),
                    const SizedBox(width: 8),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MonthlyBarChartPainter extends CustomPainter {
  const _MonthlyBarChartPainter({
    required this.months,
    required this.maxTotal,
    required this.selectedMonthKey,
    required this.gridColor,
    required this.highlightColor,
    required this.colorForCategory,
  });

  final List<MonthlyExpenseSummary> months;
  final double maxTotal;
  final String? selectedMonthKey;
  final Color gridColor;
  final Color highlightColor;
  final Color Function(ExpenseAnalyticsCategory) colorForCategory;

  @override
  void paint(Canvas canvas, Size size) {
    if (months.isEmpty || maxTotal <= 0) return;

    final gridPaint = Paint()
      ..color = gridColor
      ..strokeWidth = 1;

    for (var i = 0; i <= 3; i++) {
      final y = size.height * (i / 3);
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    final slotWidth = size.width / months.length;
    final barWidth = math.min(28.0, slotWidth * 0.52);

    for (var i = 0; i < months.length; i++) {
      final summary = months[i];
      final centerX = slotWidth * i + slotWidth / 2;
      final left = centerX - barWidth / 2;

      if (summary.monthKey == selectedMonthKey) {
        final highlightRect = RRect.fromRectAndRadius(
          Rect.fromLTWH(
            left - 4,
            0,
            barWidth + 8,
            size.height,
          ),
          const Radius.circular(8),
        );
        canvas.drawRRect(
          highlightRect,
          Paint()..color = highlightColor,
        );
      }

      var currentBottom = size.height;
      for (final category in ExpenseAnalyticsCategory.values) {
        final amount = summary.amountFor(category);
        if (amount <= 0) continue;
        final segmentHeight = (amount / maxTotal) * (size.height - 8);
        final rect = Rect.fromLTWH(
          left,
          currentBottom - segmentHeight,
          barWidth,
          segmentHeight,
        );
        canvas.drawRect(
          rect,
          Paint()..color = colorForCategory(category),
        );
        currentBottom -= segmentHeight;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _MonthlyBarChartPainter oldDelegate) => true;
}

class _SelectedMonthCard extends StatelessWidget {
  const _SelectedMonthCard({
    required this.summary,
    required this.colorForCategory,
  });

  final MonthlyExpenseSummary summary;
  final Color Function(ExpenseAnalyticsCategory) colorForCategory;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Card(
      key: const Key('analytics_selected_month_card'),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '${summary.shortLabel} ${summary.month.year} Breakdown',
                  style: textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  '₹${summary.total.toStringAsFixed(2)}',
                  style: textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 10,
              runSpacing: 6,
              children: [
                for (final category in ExpenseAnalyticsCategory.values)
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 10,
                        height: 10,
                        decoration: BoxDecoration(
                          color: colorForCategory(category),
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        '${category.label}: ₹${summary.amountFor(category).toStringAsFixed(0)}',
                        style: textTheme.bodySmall,
                      ),
                    ],
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _CategoryBreakdownCard extends StatelessWidget {
  const _CategoryBreakdownCard({
    required this.report,
    required this.colorForCategory,
  });

  final ExpenseAnalyticsReport report;
  final Color Function(ExpenseAnalyticsCategory) colorForCategory;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final totals = report.categoryTotals;
    final percentages = report.categoryPercentages;

    return Card(
      key: const Key('analytics_category_chart_card'),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Category Distribution',
              style: textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                SizedBox(
                  width: 108,
                  height: 108,
                  child: CustomPaint(
                    key: const Key('analytics_donut_chart_canvas'),
                    painter: _CategoryDonutPainter(
                      totals: totals,
                      totalSpend: report.totalSpend,
                      trackColor: colors.surfaceContainerHighest,
                      colorForCategory: colorForCategory,
                    ),
                  ),
                ),
                const SizedBox(width: 18),
                Expanded(
                  child: Column(
                    children: [
                      for (final category
                          in ExpenseAnalyticsCategory.values) ...[
                        Row(
                          children: [
                            Container(
                              width: 10,
                              height: 10,
                              decoration: BoxDecoration(
                                color: colorForCategory(category),
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                category.label,
                                style: textTheme.bodySmall?.copyWith(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            Text(
                              '₹${totals[category]!.toStringAsFixed(0)} (${percentages[category]!.toStringAsFixed(0)}%)',
                              style: textTheme.bodySmall?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                      ],
                    ],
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

class _CategoryDonutPainter extends CustomPainter {
  const _CategoryDonutPainter({
    required this.totals,
    required this.totalSpend,
    required this.trackColor,
    required this.colorForCategory,
  });

  final Map<ExpenseAnalyticsCategory, double> totals;
  final double totalSpend;
  final Color trackColor;
  final Color Function(ExpenseAnalyticsCategory) colorForCategory;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = math.min(size.width, size.height) / 2 - 10;
    const strokeWidth = 16.0;

    if (totalSpend <= 0) {
      canvas.drawCircle(
        center,
        radius,
        Paint()
          ..color = trackColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = strokeWidth,
      );
      return;
    }

    var startAngle = -math.pi / 2;
    final rect = Rect.fromCircle(center: center, radius: radius);

    for (final category in ExpenseAnalyticsCategory.values) {
      final value = totals[category] ?? 0.0;
      if (value <= 0) continue;
      final sweepAngle = (value / totalSpend) * 2 * math.pi;
      canvas.drawArc(
        rect,
        startAngle,
        sweepAngle,
        false,
        Paint()
          ..color = colorForCategory(category)
          ..style = PaintingStyle.stroke
          ..strokeWidth = strokeWidth,
      );
      startAngle += sweepAngle;
    }
  }

  @override
  bool shouldRepaint(covariant _CategoryDonutPainter oldDelegate) => true;
}
