import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:table_calendar/table_calendar.dart';

import '../localizations.dart';
import '../utils/date_formats.dart';

/// The week calendar on top of Morning Ritual and Evening Ritual.
///
/// The header is drawn here, because `table_calendar` draws its own buttons
/// with the Material library inside Flutter: on Android they need an ancestor
/// of that library, and the app's widgets come from `material_ui`.
class DayCalendar extends StatefulWidget {
  const DayCalendar({
    super.key,
    required this.focusedDay,
    required this.selectedDay,
    required this.hasEntry,
    required this.onDaySelected,
    required this.onPageChanged,
  });

  final DateTime focusedDay;
  final DateTime selectedDay;

  /// Whether the day gets a mark under its number.
  final bool Function(DateTime day) hasEntry;
  final void Function(DateTime selectedDay, DateTime focusedDay) onDaySelected;
  final void Function(DateTime focusedDay) onPageChanged;

  @override
  State<DayCalendar> createState() => _DayCalendarState();
}

class _DayCalendarState extends State<DayCalendar> {
  static const _pageDuration = Duration(milliseconds: 300);
  static const _pageCurve = Curves.easeOut;

  /// Owned and disposed by [TableCalendar].
  PageController? _pages;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Card(
      margin: const EdgeInsets.all(8.0),
      child: TableCalendar<bool>(
        firstDay: DateTime.utc(2020, 1, 1),
        lastDay: DateTime.utc(2030, 12, 31),
        focusedDay: widget.focusedDay,
        selectedDayPredicate: (day) => isSameDay(widget.selectedDay, day),
        locale: Localizations.localeOf(context).languageCode,
        calendarFormat: CalendarFormat.week,
        eventLoader: (day) => widget.hasEntry(day) ? const [true] : const [],
        onDaySelected: widget.onDaySelected,
        onPageChanged: widget.onPageChanged,
        onCalendarCreated: (controller) => _pages = controller,
        pageAnimationDuration: _pageDuration,
        pageAnimationCurve: _pageCurve,
        headerStyle: const HeaderStyle(
          formatButtonVisible: false,
          leftChevronVisible: false,
          rightChevronVisible: false,
        ),
        calendarBuilders: CalendarBuilders(headerTitleBuilder: _header),
        calendarStyle: CalendarStyle(
          todayDecoration: BoxDecoration(
            color: colors.primary.withValues(alpha: 0.5),
            shape: BoxShape.circle,
          ),
          selectedDecoration: BoxDecoration(
            color: colors.primary,
            shape: BoxShape.circle,
          ),
          markerDecoration: BoxDecoration(
            color: colors.secondary,
            shape: BoxShape.circle,
          ),
        ),
      ),
    );
  }

  Widget _header(BuildContext context, DateTime month) {
    return Row(
      children: [
        _arrow(
          Icons.chevron_left,
          () =>
              _pages?.previousPage(duration: _pageDuration, curve: _pageCurve),
        ),
        Expanded(
          child: Text(
            formatMonthAndYear(context, month),
            style: const TextStyle(fontSize: 17),
          ),
        ),
        const SizedBox(width: 8),
        // Does nothing yet: the calendar always shows one week. Whether it
        // should switch is the plan's task calendar-month-button.
        _button(
          radius: 12,
          onTap: () {},
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              border: Border.all(),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              t(context, 'calendar_month'),
              style: const TextStyle(fontSize: 14),
            ),
          ),
        ),
        _arrow(
          Icons.chevron_right,
          () => _pages?.nextPage(duration: _pageDuration, curve: _pageCurve),
        ),
      ],
    );
  }

  Widget _arrow(IconData icon, VoidCallback onTap) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 8),
    child: _button(
      radius: 100,
      onTap: onTap,
      padding: const EdgeInsets.all(12),
      child: Icon(icon),
    ),
  );

  /// The platform's own kind of button, as `table_calendar` has it.
  Widget _button({
    required Widget child,
    required VoidCallback onTap,
    required double radius,
    EdgeInsets padding = EdgeInsets.zero,
  }) {
    final platform = Theme.of(context).platform;
    if (platform == TargetPlatform.iOS || platform == TargetPlatform.macOS) {
      return CupertinoButton(onPressed: onTap, padding: padding, child: child);
    }
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(radius),
      child: Padding(padding: padding, child: child),
    );
  }
}
