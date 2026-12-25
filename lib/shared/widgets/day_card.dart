import 'package:material_ui/material_ui.dart';

import '../utils/date_formats.dart';
import 'app_card.dart';
import 'badges.dart';
import 'row_buttons.dart';

/// A day in a history: a tap opens it, the bin deletes it.
class DayCard extends StatelessWidget {
  const DayCard({
    super.key,
    required this.date,
    required this.badge,
    required this.children,
    required this.onTap,
    required this.onDelete,
  });

  final DateTime date;

  /// Beside the name of the day: how many there are, or how it went.
  final Widget badge;

  /// What was written that day, in short.
  final List<Widget> children;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AppCard(
      onTap: onTap,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          DateBadge(date: date, lastLine: formatYear(context, date)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      formatWeekdayFull(context, date),
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    badge,
                  ],
                ),
                const SizedBox(height: 4),
                ...children,
              ],
            ),
          ),
          Column(
            children: [
              DeleteButton(onPressed: onDelete),
              Icon(
                Icons.chevron_right,
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
