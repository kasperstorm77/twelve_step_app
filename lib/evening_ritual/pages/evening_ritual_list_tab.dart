import 'package:material_ui/material_ui.dart';
import 'package:hive_flutter/hive_flutter.dart';
import '../models/reflection_entry.dart';
import '../services/reflection_service.dart';
import '../../shared/localizations.dart';
import '../../shared/utils/date_formats.dart';
import '../../shared/widgets/app_dialogs.dart';
import '../../shared/widgets/badges.dart';
import '../../shared/widgets/empty_state.dart';
import '../../shared/widgets/labelled_text.dart';
import '../../shared/widgets/show_more_link.dart';
import '../../shared/widgets/day_card.dart';
import '../../shared/widgets/notice.dart';
import '../../shared/utils/app_theme.dart';

class EveningRitualListTab extends StatefulWidget {
  final Function(DateTime) onDateSelected;

  const EveningRitualListTab({super.key, required this.onDateSelected});

  @override
  State<EveningRitualListTab> createState() => _EveningRitualListTabState();
}

class _EveningRitualListTabState extends State<EveningRitualListTab> {
  final Set<DateTime> _expandedDates = {};

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder(
      valueListenable: ReflectionService.getBox().listenable(),
      builder: (context, Box<ReflectionEntry> box, _) {
        final allEntries = ReflectionService.getAllReflections();

        if (allEntries.isEmpty) {
          return EmptyState(
            icon: Icons.calendar_today,
            text: t(context, 'no_reflections'),
            hint: t(context, 'no_reflections_hint'),
          );
        }

        // Group by date
        final Map<DateTime, List<ReflectionEntry>> groupedByDate = {};
        for (final entry in allEntries) {
          final dateOnly = DateTime(
            entry.date.year,
            entry.date.month,
            entry.date.day,
          );
          groupedByDate.putIfAbsent(dateOnly, () => []).add(entry);
        }

        final sortedDates = groupedByDate.keys.toList()
          ..sort((a, b) => b.compareTo(a));

        return ListView.builder(
          padding: pagePadding(context),
          itemCount: sortedDates.length,
          itemBuilder: (context, index) {
            final date = sortedDates[index];
            final entriesForDate = groupedByDate[date]!;
            final isExpanded = _expandedDates.contains(date);
            return _buildDateCard(context, date, entriesForDate, isExpanded);
          },
        );
      },
    );
  }

  Widget _buildDateCard(
    BuildContext context,
    DateTime date,
    List<ReflectionEntry> entries,
    bool isExpanded,
  ) {
    final regularEntries = entries
        .where((e) => e.thinkingFocus == null)
        .toList();
    final thinkingEntry = entries
        .where((e) => e.thinkingFocus != null)
        .firstOrNull;

    return DayCard(
      date: date,
      badge: CountBadge(regularEntries.length),
      onTap: () => widget.onDateSelected(date),
      onDelete: () => _deleteDay(context, date, entries),
      children: [
        if (thinkingEntry != null)
          LabelledText(
            label: t(context, 'thinking_focus_question'),
            text: t(
              context,
              thinkingFocusLabelKey(thinkingEntry.thinkingFocus!),
            ),
          ),
        // Closed, it shows one line of the first entry.
        for (final entry
            in isExpanded ? regularEntries : regularEntries.take(1))
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: LabelledText(
              label: t(context, entry.type.labelKey()),
              text: entry.detail,
              maxLines: isExpanded ? null : 1,
            ),
          ),
        if (regularEntries.isNotEmpty)
          ShowMoreLink(
            isExpanded: isExpanded,
            onTap: () => setState(() {
              if (!_expandedDates.remove(date)) _expandedDates.add(date);
            }),
          ),
      ],
    );
  }

  Future<void> _deleteDay(
    BuildContext context,
    DateTime date,
    List<ReflectionEntry> entries,
  ) async {
    // The slider's answer is no reflection, as on the day's badge.
    final count = entries.where((e) => e.thinkingFocus == null).length;
    // The card and its context can be gone once the day is deleted.
    final messenger = ScaffoldMessenger.of(context);
    final confirmed = await askToConfirm(
      context,
      title: t(context, 'delete_day'),
      content: Text(
        t(
              context,
              count == 0
                  ? 'confirm_delete_day_slider_only'
                  : 'confirm_delete_day',
            )
            .replaceAll('{date}', formatLongDate(context, date))
            .replaceAll('{count}', '$count'),
      ),
      action: t(context, 'delete'),
      style: ConfirmStyle.delete,
    );
    if (confirmed != true) return;

    for (final entry in entries) {
      await ReflectionService.deleteReflection(entry.internalId);
    }
    showNotice(messenger, (context) => t(context, 'day_deleted'), seconds: 2);
  }
}
