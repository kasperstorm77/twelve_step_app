import 'package:material_ui/material_ui.dart';
import '../services/reflection_service.dart';
import '../../shared/localizations.dart';
import '../../shared/widgets/app_bar_actions.dart';
import '../../shared/models/app_entry.dart';
import '../../shared/utils/selected_day_rollover.dart';
import '../../shared/widgets/day_calendar.dart';
import 'evening_ritual_form_tab.dart';
import 'evening_ritual_list_tab.dart';

class EveningRitualHome extends StatefulWidget {
  const EveningRitualHome({super.key, this.now = DateTime.now});

  /// The clock, which a test replaces to pass midnight.
  final DateTime Function() now;

  @override
  State<EveningRitualHome> createState() => _EveningRitualHomeState();
}

class _EveningRitualHomeState extends State<EveningRitualHome>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final TabController _tabController;
  late DateTime _selectedDay;
  late DateTime _focusedDay;

  /// The day the page selected by itself. While `_selectedDay` still equals it
  /// the person has not picked a day, so a resume on a new day may move on.
  late DateTime _autoSelectedDay;
  bool _isEditing = false;

  @override
  void initState() {
    super.initState();
    _selectedDay = _focusedDay = _autoSelectedDay = widget.now();
    _tabController = TabController(length: 2, vsync: this);
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);
    if (state != AppLifecycleState.resumed) return;
    // Where an open form keeps yesterday, the rest of that day is locked now.
    setState(() {});
    _rollOverSelectedDay();
  }

  /// Follow the clock onto a new day. See [rolledOverSelectedDay] for the rule.
  void _rollOverSelectedDay() {
    final today = rolledOverSelectedDay(
      selected: _selectedDay,
      autoSelected: _autoSelectedDay,
      now: widget.now(),
      inProgress: _isEditing,
    );
    if (today != null && mounted) _selectDay(today, today);
  }

  void _selectDay(DateTime day, DateTime focusedDay) {
    setState(() {
      _selectedDay = day;
      _focusedDay = focusedDay;
      // Picking today is no wish to stay on this date tomorrow.
      if (sameDay(day, widget.now())) _autoSelectedDay = day;
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _tabController.dispose();
    super.dispose();
  }

  void _onDateSelected(DateTime date) {
    _selectDay(date, date);
    _tabController.animateTo(0); // Go to form tab
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          t(context, 'evening_ritual_title'),
          style: const TextStyle(fontSize: 18),
        ),
        actions: appBarActions(
          context,
          appId: AvailableApps.eveningRitual,
          onDataManagementClosed: () => setState(() {}),
        ),
        bottom: TabBar(
          controller: _tabController,
          tabs: [
            Tab(text: t(context, 'evening_ritual_form_tab')),
            Tab(text: t(context, 'evening_ritual_list_tab')),
          ],
        ),
      ),
      body: SafeArea(
        top: false,
        child: TabBarView(
          controller: _tabController,
          children: [
            // Form Tab with Calendar at top (hidden during editing)
            LayoutBuilder(
              builder: (context, size) => Column(
                children: [
                  // Hide calendar when editing for more screen space
                  if (!_isEditing)
                    DayCalendar(
                      availableHeight: size.maxHeight,
                      focusedDay: _focusedDay,
                      selectedDay: _selectedDay,
                      hasEntry: ReflectionService.hasReflectionsForDate,
                      onDaySelected: _selectDay,
                      onPageChanged: (focusedDay) {
                        setState(() {
                          _focusedDay = focusedDay;
                        });
                      },
                    ),
                  Expanded(
                    child: EveningRitualFormTab(
                      selectedDate: _selectedDay,
                      now: widget.now,
                      onEditingChanged: (isEditing) {
                        setState(() => _isEditing = isEditing);
                        // An entry begun yesterday held the page on that day.
                        _rollOverSelectedDay();
                      },
                      // Selected by the page: it moves on when that is done.
                      onDraftOfEarlierDay: (day) => setState(() {
                        _selectedDay = _focusedDay = _autoSelectedDay = day;
                      }),
                    ),
                  ),
                ],
              ),
            ),
            // List Tab
            EveningRitualListTab(onDateSelected: _onDateSelected),
          ],
        ),
      ),
    );
  }
}
