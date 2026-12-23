import 'package:material_ui/material_ui.dart';
import '../services/morning_ritual_service.dart';
import '../../shared/localizations.dart';
import '../../shared/widgets/app_bar_actions.dart';
import '../../shared/models/app_entry.dart';
import '../../shared/utils/selected_day_rollover.dart';
import '../../shared/widgets/day_calendar.dart';
import 'morning_ritual_today_tab.dart';
import 'morning_ritual_history_tab.dart';
import 'morning_ritual_settings_tab.dart';

class MorningRitualHome extends StatefulWidget {
  const MorningRitualHome({super.key, this.now = DateTime.now});

  /// The clock, which a test replaces.
  final DateTime Function() now;

  @override
  State<MorningRitualHome> createState() => _MorningRitualHomeState();
}

class _MorningRitualHomeState extends State<MorningRitualHome>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final TabController _tabController;
  late DateTime _selectedDay;
  late DateTime _focusedDay;

  /// The day the selection was last set automatically (initial build or a
  /// rollover). While `_selectedDay` still equals it the user has not picked
  /// a day by hand, so a resume on a new day may move the selection to today.
  late DateTime _autoSelectedDay;
  final GlobalKey<MorningRitualSettingsTabState> _settingsKey = GlobalKey();
  final GlobalKey<MorningRitualTodayTabState> _todayKey = GlobalKey();
  bool _ritualInProgress = false;

  /// When the app was left. A look at the notifications does not leave it.
  DateTime? _leftAt;

  @override
  void initState() {
    super.initState();
    _selectedDay = _focusedDay = _autoSelectedDay = widget.now();
    _tabController = TabController(length: 3, vsync: this);
    _tabController.addListener(_onTabChanged);
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);
    if (state == AppLifecycleState.hidden) _leftAt ??= widget.now();
    if (state != AppLifecycleState.resumed) return;
    final leftAt = _leftAt;
    _leftAt = null;
    if (leftAt != null) {
      _todayKey.currentState?.dropRitualOfEarlierDay(leftAt: leftAt);
    }
    _rollOverSelectedDay();
  }

  /// Follow the clock onto a new calendar day when the page was left open or
  /// backgrounded overnight. See [rolledOverSelectedDay] for the rule.
  void _rollOverSelectedDay() {
    final today = rolledOverSelectedDay(
      selected: _selectedDay,
      autoSelected: _autoSelectedDay,
      now: widget.now(),
      inProgress: _ritualInProgress,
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

  void _onTabChanged() {
    setState(() {}); // Rebuild to show/hide FAB
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _tabController.removeListener(_onTabChanged);
    _tabController.dispose();
    super.dispose();
  }

  void _onDateSelected(DateTime date) {
    _selectDay(date, date);
    _tabController.animateTo(0); // Go to Today tab
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          t(context, 'morning_ritual_title'),
          style: const TextStyle(fontSize: 18),
        ),
        actions: appBarActions(
          context,
          appId: AvailableApps.morningRitual,
          onDataManagementClosed: () => setState(() {}),
        ),
        bottom: TabBar(
          controller: _tabController,
          tabs: [
            Tab(text: t(context, 'morning_ritual_today_tab')),
            Tab(text: t(context, 'morning_ritual_history_tab')),
            Tab(text: t(context, 'settings_title')),
          ],
        ),
      ),
      body: SafeArea(
        top: false,
        child: TabBarView(
          controller: _tabController,
          children: [
            // Today Tab with Calendar at top (hidden during ritual)
            LayoutBuilder(
              builder: (context, size) => Column(
                children: [
                  // Hide calendar when ritual is in progress
                  if (!_ritualInProgress)
                    DayCalendar(
                      availableHeight: size.maxHeight,
                      focusedDay: _focusedDay,
                      selectedDay: _selectedDay,
                      hasEntry: MorningRitualService.hasEntryForDate,
                      onDaySelected: _selectDay,
                      onPageChanged: (focusedDay) {
                        setState(() {
                          _focusedDay = focusedDay;
                        });
                      },
                    ),
                  Expanded(
                    child: MorningRitualTodayTab(
                      key: _todayKey,
                      selectedDate: _selectedDay,
                      now: widget.now,
                      onRitualStartedChanged: (started) {
                        // The ritual can end after this page was closed
                        if (!mounted || started == _ritualInProgress) return;
                        setState(() {
                          _ritualInProgress = started;
                        });
                      },
                      onDayOver: _rollOverSelectedDay,
                    ),
                  ),
                ],
              ),
            ),
            // History Tab
            MorningRitualHistoryTab(onDateSelected: _onDateSelected),
            // Settings Tab
            MorningRitualSettingsTab(key: _settingsKey),
          ],
        ),
      ),
      floatingActionButton: _tabController.index == 2
          ? FloatingActionButton(
              onPressed: () => _settingsKey.currentState?.showItemDialog(),
              child: const Icon(Icons.add),
            )
          : null,
    );
  }
}
