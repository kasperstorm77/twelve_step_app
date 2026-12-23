import 'package:material_ui/material_ui.dart';
import '../../shared/localizations.dart';
import '../../shared/widgets/app_bar_actions.dart';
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
    return Scaffold(
      appBar: AppBar(
        title: Text(
          t(context, 'gratitude_title'),
          style: const TextStyle(fontSize: 18),
        ),
        actions: appBarActions(
          context,
          appId: AvailableApps.gratitude,
          onDataManagementClosed: () => setState(() {}),
        ),
        bottom: TabBar(
          controller: _tabController,
          tabs: [
            Tab(text: t(context, 'gratitude_today_tab')),
            Tab(text: t(context, 'gratitude_view_tab')),
          ],
        ),
      ),
      body: SafeArea(
        top: false,
        child: TabBarView(
          controller: _tabController,
          children: [
            GratitudeTodayTab(today: today),
            GratitudeListTab(today: today),
          ],
        ),
      ),
    );
  }
}
