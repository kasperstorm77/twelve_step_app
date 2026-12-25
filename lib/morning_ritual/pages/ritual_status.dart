import 'package:material_ui/material_ui.dart';

import '../../shared/utils/app_theme.dart';
import '../models/morning_ritual_entry.dart';

/// How one step of a ritual went.
class RitualStatusIcon extends StatelessWidget {
  const RitualStatusIcon(this.status, {super.key, this.size = 24});

  final RitualItemStatus status;
  final double size;

  @override
  Widget build(BuildContext context) => switch (status) {
    RitualItemStatus.completed => Icon(
      Icons.check_circle,
      size: size,
      color: goodColor,
    ),
    RitualItemStatus.skipped => Icon(Icons.cancel, size: size, color: badColor),
    RitualItemStatus.missed => Icon(
      Icons.remove_circle,
      size: size,
      color: badColor,
    ),
  };
}

/// How the whole ritual of a day went: all of it done, some of it or nothing.
(IconData, Color) ritualDayStatus(MorningRitualEntry entry) =>
    entry.isFullyCompleted
    ? (Icons.check_circle, goodColor)
    : entry.completedCount > 0
    ? (Icons.info, warnColor)
    : (Icons.cancel, badColor);

/// The same in a history, with how many of the steps were done.
class RitualDayBadge extends StatelessWidget {
  const RitualDayBadge(this.entry, {super.key});

  final MorningRitualEntry entry;

  @override
  Widget build(BuildContext context) {
    final (icon, color) = ritualDayStatus(entry);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 4,
        children: [
          Icon(icon, size: 14, color: color),
          Text(
            '${entry.completedCount}/${entry.items.length}',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

extension RitualItemRecordText on RitualItemRecord {
  /// "Silence (10:00)", or the name alone when it was no timer.
  String get nameAndDuration => originalDurationSeconds == null
      ? ritualItemName
      : '$ritualItemName ($formattedDuration)';
}
