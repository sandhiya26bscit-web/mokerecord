import 'package:material_ui/material_ui.dart';

import 'rental_timeline_screen.dart';

class HistoryScreen extends StatelessWidget {
  const HistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('History')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Card(
            child: ListTile(
              key: const Key('history_timeline_tile'),
              leading: Icon(Icons.timeline_outlined, color: colors.primary),
              title: const Text('Rental timeline'),
              subtitle: const Text('View payments, agreements, repairs, and milestones'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const RentalTimelineScreen(),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
