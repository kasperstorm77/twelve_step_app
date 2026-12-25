import 'package:material_ui/material_ui.dart';
import 'package:hive_flutter/hive_flutter.dart';
import '../models/gratitude_entry.dart';
import '../services/gratitude_service.dart';
import '../../shared/localizations.dart';
import '../../shared/utils/date_formats.dart';
import 'delete_gratitude.dart';
import 'gratitude_entry_row.dart';
import '../../shared/widgets/badges.dart';
import '../../shared/widgets/empty_state.dart';
import '../../shared/widgets/app_card.dart';
import '../../shared/widgets/labelled_text.dart';
import '../../shared/utils/app_theme.dart';

class GratitudeListTab extends StatelessWidget {
  const GratitudeListTab({super.key, required this.today});

  final DateTime today;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder(
      valueListenable: Hive.box<GratitudeEntry>('gratitude_box').listenable(),
      builder: (context, Box<GratitudeEntry> box, _) {
        final service = GratitudeService();
        final allEntries = service.getAllEntries(box);

        if (allEntries.isEmpty) {
          return EmptyState(
            icon: Icons.favorite_border,
            text: t(context, 'gratitude_no_entries'),
            hint: t(context, 'gratitude_no_entries_hint'),
          );
        }

        // Group by date
        final groupedByDate = service.getEntriesGroupedByDate(box);
        final sortedDates = groupedByDate.keys.toList()
          ..sort((a, b) => b.compareTo(a));

        return ListView.builder(
          padding: pagePadding(context),
          itemCount: sortedDates.length,
          itemBuilder: (context, index) {
            final date = sortedDates[index];
            final entriesForDate = groupedByDate[date]!;
            return _buildDateCard(context, date, entriesForDate);
          },
        );
      },
    );
  }

  Widget _buildDateCard(
    BuildContext context,
    DateTime date,
    List<GratitudeEntry> entries,
  ) {
    final isToday = DateUtils.isSameDay(date, today);

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Date header
          Row(
            children: [
              DateBadge(
                date: date,
                lastLine: formatWeekdayAbbrev(context, date),
                isHighlighted: isToday,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SectionTitle(formatLongDate(context, date)),
                    const SizedBox(height: 4),
                    Text(
                      t(
                        context,
                        'gratitude_entries_count',
                      ).replaceAll('%d', entries.length.toString()),
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const Divider(height: 16),

          // Entries for this date
          ...entries.map(
            (entry) => Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: GratitudeEntryRow(
                entry: entry,
                onDelete: entry.canDelete
                    ? () => confirmAndDeleteGratitude(context, entry)
                    : null,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
