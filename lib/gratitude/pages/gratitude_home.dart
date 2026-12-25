import 'package:material_ui/material_ui.dart';
import '../../shared/localizations.dart';
import '../../shared/widgets/tool_page.dart';
import '../../shared/models/app_entry.dart';
import 'gratitude_today_tab.dart';
import 'gratitude_list_tab.dart';

class GratitudeHome extends StatefulWidget {
  const GratitudeHome({super.key, this.now = DateTime.now});

  /// The clock, which a test replaces to pass midnight.
  final DateTime Function() now;

  @override
  State<GratitudeHome> createState() => _GratitudeHomeState();
}

class _GratitudeHomeState extends State<GratitudeHome>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    WidgetsBinding.instance.addObserver(this);
  }

  /// The app may come back on a new day.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) setState(() {});
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final today = widget.now();
    return ToolPage(
      title: t(context, 'gratitude_title'),
      appId: AvailableApps.gratitude,
      onDataManagementClosed: () => setState(() {}),
      tabController: _tabController,
      tabs: [
        t(context, 'gratitude_today_tab'),
        t(context, 'gratitude_view_tab'),
      ],
      body: TabBarView(
        controller: _tabController,
        children: [
          GratitudeTodayTab(today: today),
          GratitudeListTab(today: today),
        ],
      ),
    );
  }
}
