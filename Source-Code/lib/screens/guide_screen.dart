import 'package:material_ui/material_ui.dart';

import 'emergency_safety_screen.dart';
import 'rental_library_screen.dart';
import 'tenant_feedback_screen.dart';

class GuideScreen extends StatelessWidget {
  const GuideScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Water & Safety Guide')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Card(
            child: ListTile(
              leading: Icon(Icons.water_drop_outlined),
              title: Text('Harvesting tips'),
              subtitle: Text('Keep roof gutters clean and inspect first-flush filters regularly.'),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: ListTile(
              key: const Key('guide_safety_tile'),
              leading: Icon(Icons.shield_outlined, color: colors.primary),
              title: const Text('Emergency contacts & rental safety'),
              subtitle: const Text('Quick helplines, landlord/plumber contacts, and safety checklist'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const EmergencySafetyScreen(),
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: ListTile(
              key: const Key('guide_library_tile'),
              leading: Icon(Icons.menu_book_outlined, color: colors.primary),
              title: const Text('Searchable rental library'),
              subtitle: const Text('Browse FAQs, move-in guides, and tenant rights'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const RentalLibraryScreen(),
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: ListTile(
              key: const Key('guide_feedback_tile'),
              leading: Icon(Icons.star_rate_outlined, color: colors.primary),
              title: const Text('Tenant ratings & feedback'),
              subtitle: const Text('Share ratings, feedback, and improvement suggestions'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const TenantFeedbackScreen(),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
