import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:table_calendar/table_calendar.dart';

import '../localizations.dart';
import '../utils/app_theme.dart';
import '../utils/date_formats.dart';
import 'app_card.dart';
import 'fitted_text.dart';

/// The calendar on top of Morning Ritual and Evening Ritual: one week, or a
/// month to find a day in. Picking the day closes the month again, because the
/// page below needs the space.
///
/// The header is drawn here, because `table_calendar` draws its own buttons
/// with the Material library inside Flutter: on Android they need an ancestor
/// of that library, and the app's widgets come from `material_ui`.
class DayCalendar extends StatefulWidget {
  const DayCalendar({
    super.key,
    required this.availableHeight,
    required this.focusedDay,
    required this.selectedDay,
    required this.hasEntry,
    required this.onDaySelected,
    required this.onPageChanged,
  });

  /// The height of the page the calendar is on.
  final double availableHeight;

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

  /// What the person chose. See [_shown] for what fits.
  CalendarFormat _format = CalendarFormat.week;

  /// As large as the person has set the text, until a day has no room for its
  /// number: seven of them share the width of the screen.
  TextScaler get _textScaler =>
      MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.5);

  double get _weekdaysHeight => _textScaler.scale(14) * 1.5;

  /// The month needs this much and the weekdays; a phone on its side, or with
  /// its keyboard open, has room for the week only.
  static const double _monthHeight = 324;
  bool get _monthFits =>
      widget.availableHeight >= _monthHeight + _weekdaysHeight;
  CalendarFormat get _shown => _monthFits ? _format : CalendarFormat.week;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.fromLTRB(pageEdge, 2, pageEdge, 0),
      child: MediaQuery(
        data: MediaQuery.of(context).copyWith(textScaler: _textScaler),
        child: AppCard(
          padding: EdgeInsets.zero,
          child: TableCalendar<bool>(
            // A new calendar and not an animation: the page is already too low.
            key: ValueKey(_monthFits),
            firstDay: DateTime.utc(2020, 1, 1),
            lastDay: DateTime.utc(2030, 12, 31),
            focusedDay: widget.focusedDay,
            selectedDayPredicate: (day) => isSameDay(widget.selectedDay, day),
            locale: Localizations.localeOf(context).languageCode,
            calendarFormat: _shown,
            // A month has up to six rows, and small phones are 568 high.
            daysOfWeekHeight: _weekdaysHeight,
            rowHeight: _shown == CalendarFormat.week ? 52 : 38,
            eventLoader: (day) =>
                widget.hasEntry(day) ? const [true] : const [],
            onDaySelected: (selectedDay, focusedDay) {
              setState(() => _format = CalendarFormat.week);
              widget.onDaySelected(selectedDay, focusedDay);
            },
            onPageChanged: widget.onPageChanged,
            onCalendarCreated: (controller) => _pages = controller,
            pageAnimationDuration: _pageDuration,
            pageAnimationCurve: _pageCurve,
            headerStyle: const HeaderStyle(
              formatButtonVisible: false,
              leftChevronVisible: false,
              rightChevronVisible: false,
            ),
            calendarBuilders: CalendarBuilders(
              headerTitleBuilder: _header,
              dowBuilder: _weekday,
            ),
            calendarStyle: CalendarStyle(
              // The mark of a day is under its circle, not on it.
              cellMargin: const EdgeInsets.fromLTRB(6, 2, 6, 8),
              markerSize: 6,
              markersAutoAligned: false,
              markersOffset: const PositionedOffset(bottom: 0),
              todayTextStyle: TextStyle(color: colors.primary, fontSize: 16),
              todayDecoration: BoxDecoration(
                border: Border.all(color: colors.primary),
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
        ),
      ),
    );
  }

  Widget _weekday(BuildContext context, DateTime day) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 2),
    child: FittedText(
      formatWeekdayAbbrev(context, day),
      alignment: Alignment.center,
      style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant),
    ),
  );

  CalendarFormat get _otherFormat => _format == CalendarFormat.week
      ? CalendarFormat.month
      : CalendarFormat.week;

  Widget _header(BuildContext context, DateTime month) {
    return Row(
      children: [
        _arrow(
          Icons.chevron_left,
          () =>
              _pages?.previousPage(duration: _pageDuration, curve: _pageCurve),
        ),
        Expanded(
          child: FittedText(
            formatMonthAndYear(context, month),
            style: const TextStyle(fontSize: 17),
          ),
        ),
        const SizedBox(width: 8),
        // Names what a tap shows, not what is on the screen.
        if (_monthFits)
          _button(
            radius: 12,
            onTap: () => setState(() => _format = _otherFormat),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                border: Border.all(),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                t(
                  context,
                  _otherFormat == CalendarFormat.month
                      ? 'calendar_month'
                      : 'calendar_week',
                ),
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

  Widget _arrow(IconData icon, VoidCallback onTap) => _button(
    radius: 100,
    onTap: onTap,
    padding: const EdgeInsets.all(12),
    child: Icon(icon),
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
