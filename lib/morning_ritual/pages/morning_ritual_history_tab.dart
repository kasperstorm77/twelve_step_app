import 'package:material_ui/material_ui.dart';
import 'package:hive_flutter/hive_flutter.dart';
import '../models/morning_ritual_entry.dart';
import '../services/morning_ritual_service.dart';
import '../../shared/localizations.dart';
import '../../shared/utils/date_formats.dart';
import '../../shared/widgets/app_dialogs.dart';
import '../../shared/widgets/empty_state.dart';
import '../../shared/widgets/day_card.dart';
import '../../shared/widgets/notice.dart';
import '../../shared/utils/app_theme.dart';
import 'ritual_status.dart';

class MorningRitualHistoryTab extends StatelessWidget {
  final Function(DateTime)? onDateSelected;

  const MorningRitualHistoryTab({super.key, this.onDateSelected});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder(
      valueListenable: MorningRitualService.entriesBox.listenable(),
      builder: (context, Box<MorningRitualEntry> box, _) {
        final allEntries = MorningRitualService.getAllEntries();

        if (allEntries.isEmpty) {
          return EmptyState(
            icon: Icons.calendar_today,
            text: t(context, 'morning_ritual_no_history'),
            hint: t(context, 'morning_ritual_no_history_hint'),
          );
        }

        return ListView.builder(
          padding: pagePadding(context),
          itemCount: allEntries.length,
          itemBuilder: (context, index) {
            final entry = allEntries[index];
            return _buildDateCard(context, entry);
          },
        );
      },
    );
  }

  Widget _buildDateCard(BuildContext context, MorningRitualEntry entry) {
    final small = Theme.of(context).textTheme.bodySmall;
    final hidden = entry.items.length - 2;
    return DayCard(
      date: entry.date,
      badge: RitualDayBadge(entry),
      onTap: () => onDateSelected?.call(entry.date),
      onDelete: () => _deleteEntry(context, entry),
      children: [
        for (final record in entry.items.take(2))
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Row(
              spacing: 4,
              children: [
                RitualStatusIcon(record.status, size: 16),
                Expanded(
                  child: Text(
                    record.nameAndDuration,
                    style: small,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
        if (hidden > 0)
          Text(
            '+$hidden ${t(context, 'more')}',
            style: small?.copyWith(
              fontStyle: FontStyle.italic,
              color: Theme.of(context).colorScheme.primary,
            ),
          ),
      ],
    );
  }

  Future<void> _deleteEntry(
    BuildContext context,
    MorningRitualEntry entry,
  ) async {
    // The card and its context can be gone once it is deleted.
    final messenger = ScaffoldMessenger.of(context);
    final confirmed = await askToConfirm(
      context,
      title: t(context, 'morning_ritual_delete_entry'),
      content: Text(
        t(
          context,
          'morning_ritual_delete_entry_confirm',
        ).replaceAll('{date}', formatLongDate(context, entry.date)),
      ),
      action: t(context, 'delete'),
      style: ConfirmStyle.delete,
    );
    if (confirmed != true) return;

    await MorningRitualService.deleteEntry(entry.id);
    showNotice(
      messenger,
      (context) => t(context, 'morning_ritual_entry_deleted'),
      seconds: 2,
    );
  }
}
