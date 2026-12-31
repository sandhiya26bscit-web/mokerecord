import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rainwater_calculator/widgets/summary_cards.dart';

void main() {
  testWidgets('SummaryMetricsCard renders all metrics cleanly', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: SummaryMetricsCard(
            metrics: [
              MetricStatItem(label: 'Active', value: '4'),
              MetricStatItem(label: 'Alerts', value: '2'),
            ],
          ),
        ),
      ),
    );

    expect(find.text('Active'), findsOneWidget);
    expect(find.text('4'), findsOneWidget);
    expect(find.text('Alerts'), findsOneWidget);
    expect(find.text('2'), findsOneWidget);
  });

  testWidgets('EmptyStateCard renders optional reset CTA and triggers callback',
      (tester) async {
    var tapped = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: EmptyStateCard(
            icon: Icons.filter_alt_off_outlined,
            title: 'No matching items',
            subtitle: 'Clear filters to view all entries.',
            actionLabel: 'Clear Filters',
            actionKey: const Key('empty_clear_btn'),
            onAction: () => tapped = true,
          ),
        ),
      ),
    );

    expect(find.text('No matching items'), findsOneWidget);
    await tester.tap(find.byKey(const Key('empty_clear_btn')));
    expect(tapped, isTrue);
  });
}
