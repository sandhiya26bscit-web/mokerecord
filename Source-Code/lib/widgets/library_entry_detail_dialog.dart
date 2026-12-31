import 'package:material_ui/material_ui.dart';

import '../models/rental_library_entry.dart';

class LibraryEntryDetailDialog extends StatelessWidget {
  const LibraryEntryDetailDialog({super.key, required this.entry});

  final RentalLibraryEntry entry;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return AlertDialog(
      key: const Key('library_detail_dialog'),
      title: Text(entry.title),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 8,
              children: [
                Chip(
                  label: Text(entry.kind.label),
                  visualDensity: VisualDensity.compact,
                ),
                Chip(
                  label: Text(entry.topic.label),
                  visualDensity: VisualDensity.compact,
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(entry.content, style: textTheme.bodyMedium),
            if (entry.tags.isNotEmpty) ...[
              const SizedBox(height: 14),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final tag in entry.tags)
                    Chip(
                      label: Text('#$tag'),
                      visualDensity: VisualDensity.compact,
                    ),
                ],
              ),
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
