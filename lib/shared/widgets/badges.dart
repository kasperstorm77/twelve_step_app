import 'package:material_ui/material_ui.dart';

import '../utils/date_formats.dart';
import 'fitted_text.dart';

/// The day a card in a history is about: month, day and one more line.
class DateBadge extends StatelessWidget {
  const DateBadge({
    super.key,
    required this.date,
    required this.lastLine,
    this.isHighlighted = false,
  });

  final DateTime date;

  /// What the rest of the card does not say: the year or the weekday.
  final String lastLine;

  /// For today.
  final bool isHighlighted;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final color = isHighlighted ? colors.onPrimary : colors.onPrimaryContainer;
    final small = theme.textTheme.bodySmall?.copyWith(color: color);
    return Container(
      width: 60,
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
      decoration: BoxDecoration(
        color: isHighlighted ? colors.primary : colors.primaryContainer,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        children: [
          FittedText(
            formatMonthAbbrev(context, date),
            style: small?.copyWith(fontWeight: FontWeight.bold),
          ),
          FittedText(
            formatDayOfMonth(context, date),
            style: theme.textTheme.titleLarge?.copyWith(
              color: color,
              fontWeight: FontWeight.bold,
            ),
          ),
          FittedText(lastLine, style: small),
        ],
      ),
    );
  }
}

/// How many there are, beside a heading.
class CountBadge extends StatelessWidget {
  const CountBadge(this.count, {super.key});

  final int count;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
      decoration: BoxDecoration(
        color: theme.colorScheme.secondaryContainer,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        '$count',
        style: theme.textTheme.bodySmall?.copyWith(
          color: theme.colorScheme.onSecondaryContainer,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}
