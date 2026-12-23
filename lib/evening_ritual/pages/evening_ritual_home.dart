import 'package:material_ui/material_ui.dart';
import 'package:flutter_modular/flutter_modular.dart';
import '../services/reflection_service.dart';
import '../../shared/localizations.dart';
import '../../shared/services/app_switcher_service.dart';
import '../../shared/services/app_help_service.dart';
import '../../shared/models/app_entry.dart';
import '../../shared/pages/data_management_page.dart';
import '../../shared/services/locale_provider.dart';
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
    if (state == AppLifecycleState.resumed) _rollOverSelectedDay();
  }

  /// Follow the clock onto a new day. See [rolledOverSelectedDay] for the rule.
  void _rollOverSelectedDay() {
    final today = rolledOverSelectedDay(
      selected: _selectedDay,
      autoSelected: _autoSelectedDay,
      now: widget.now(),
      inProgress: _isEditing,
    );
    if (today == null || !mounted) return;
    setState(() {
      _selectedDay = today;
      _focusedDay = today;
      _autoSelectedDay = today;
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _tabController.dispose();
    super.dispose();
  }

  void _onDateSelected(DateTime date) {
    setState(() {
      _selectedDay = date;
      _focusedDay = date;
    });
    _tabController.animateTo(0); // Go to form tab
  }

  void _changeLanguage(String langCode) {
    final localeProvider = Modular.get<LocaleProvider>();
    localeProvider.changeLocale(Locale(langCode));
  }

  void _openDataManagement() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const DataManagementPage()),
    );
    // Force rebuild after returning from Data Management
    // to ensure restored data is displayed
    if (mounted) {
      setState(() {});
    }
  }

  Future<void> _showAppSwitcher() async {
    final apps = AvailableApps.getAll(context);
    final currentAppId = AppSwitcherService.getSelectedAppId();

    await showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(
          t(context, 'select_app'),
          style: Theme.of(
            context,
          ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: apps.map((app) {
              final isSelected = app.id == currentAppId;
              return InkWell(
                onTap: () async {
                  if (app.id != currentAppId) {
                    await AppSwitcherService.setSelectedAppId(app.id);
                    if (!mounted) return;
                  }
                  if (!dialogContext.mounted) return;
                  Navigator.of(dialogContext).pop();
                },
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  child: Row(
                    children: [
                      Icon(
                        isSelected
                            ? Icons.radio_button_checked
                            : Icons.radio_button_unchecked,
                        color: isSelected
                            ? Theme.of(context).colorScheme.primary
                            : null,
                        size: 20,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          app.name,
                          style: Theme.of(context).textTheme.bodyMedium
                              ?.copyWith(
                                fontWeight: isSelected ? FontWeight.w600 : null,
                                color: isSelected
                                    ? Theme.of(context).colorScheme.primary
                                    : null,
                              ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(t(context, 'cancel')),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          t(context, 'evening_ritual_title'),
          style: const TextStyle(fontSize: 18),
        ),
        actions: [
          // App Switcher Icon
          IconButton(
            icon: const Icon(Icons.apps),
            tooltip: t(context, 'switch_app'),
            onPressed: _showAppSwitcher,
            visualDensity: VisualDensity.compact,
          ),
          // Help Icon
          IconButton(
            icon: const Icon(Icons.help_outline),
            tooltip: t(context, 'help'),
            onPressed: () {
              AppHelpService.showHelpDialog(
                context,
                AvailableApps.eveningRitual,
              );
            },
            visualDensity: VisualDensity.compact,
          ),
          // Settings Icon
          IconButton(
            icon: const Icon(Icons.settings),
            onPressed: () {
              _openDataManagement();
            },
            visualDensity: VisualDensity.compact,
          ),
          // Language Selector
          PopupMenuButton<String>(
            onSelected: _changeLanguage,
            itemBuilder: (context) => [
              PopupMenuItem(
                value: 'en',
                child: Text(t(context, 'lang_english')),
              ),
              PopupMenuItem(
                value: 'da',
                child: Text(t(context, 'lang_danish')),
              ),
            ],
            icon: const Icon(Icons.language),
            padding: EdgeInsets.zero,
          ),
        ],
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
                      onDaySelected: (selectedDay, focusedDay) {
                        setState(() {
                          _selectedDay = selectedDay;
                          _focusedDay = focusedDay;
                        });
                      },
                      onPageChanged: (focusedDay) {
                        setState(() {
                          _focusedDay = focusedDay;
                        });
                      },
                    ),
                  Expanded(
                    child: EveningRitualFormTab(
                      selectedDate: _selectedDay,
                      onEditingChanged: (isEditing) {
                        setState(() {
                          _isEditing = isEditing;
                        });
                      },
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
