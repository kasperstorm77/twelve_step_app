import 'package:material_ui/material_ui.dart';

import '../../shared/utils/date_formats.dart';
import '../../shared/widgets/labelled_text.dart';
import '../../shared/widgets/row_buttons.dart';
import '../models/gratitude_entry.dart';

/// One gratitude, the same today and in the history. Without [onDelete] it has
/// no bin.
class GratitudeEntryRow extends StatelessWidget {
  const GratitudeEntryRow({super.key, required this.entry, this.onDelete});

  final GratitudeEntry entry;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final onDelete = this.onDelete;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Icon(Icons.favorite, color: Colors.pink, size: 20),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              LabelledText(
                label: entry.gratitudeTowards,
                text: entry.gratefulFor,
              ),
              const SizedBox(height: 4),
              Text(
                formatTimeOfDay(context, entry.createdAt),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
        if (onDelete != null) DeleteButton(onPressed: onDelete),
      ],
    );
  }
}
