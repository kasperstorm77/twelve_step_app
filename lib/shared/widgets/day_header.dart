import 'package:material_ui/material_ui.dart';

import '../utils/date_formats.dart';
import 'app_card.dart';

/// The day a page is about, on top of it.
class DayHeader extends StatelessWidget {
  const DayHeader(this.date, {super.key, this.text, this.isLocked = false});

  final DateTime date;

  /// What to do on this page.
  final String? text;

  /// For a day that can only be read.
  final bool isLocked;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = theme.colorScheme.onPrimaryContainer;
    final text = this.text;
    return AppCard(
      color: theme.colorScheme.primaryContainer,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            spacing: 8,
            children: [
              Flexible(
                child: Text(
                  formatLongDate(context, date),
                  textAlign: TextAlign.center,
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: color,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              if (isLocked) Icon(Icons.lock, size: 16, color: color),
            ],
          ),
          if (text != null)
            Text(
              text,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(color: color),
            ),
        ],
      ),
    );
  }
}
