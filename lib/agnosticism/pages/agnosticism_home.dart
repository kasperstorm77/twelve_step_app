import 'package:material_ui/material_ui.dart';
import '../../shared/localizations.dart';
import '../../shared/widgets/tool_page.dart';
import '../../shared/models/app_entry.dart';
import 'paper_tab.dart';
import 'archive_tab.dart';

class AgnosticismHome extends StatefulWidget {
  const AgnosticismHome({super.key});

  @override
  State<AgnosticismHome> createState() => _AgnosticismHomeState();
}

class _AgnosticismHomeState extends State<AgnosticismHome>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  final _forceShowBack = ValueNotifier<bool>(false);

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    _forceShowBack.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ToolPage(
      title: t(context, 'agnosticism_title'),
      appId: AvailableApps.agnosticism,
      onDataManagementClosed: () => setState(() {}),
      tabController: _tabController,
      tabs: [
        t(context, 'agnosticism_paper_tab'),
        t(context, 'agnosticism_archive_tab'),
      ],
      body: TabBarView(
        controller: _tabController,
        physics: const NeverScrollableScrollPhysics(),
        children: [
          PaperTab(
            onNavigateToArchive: () => _tabController.animateTo(1),
            forceShowBack: _forceShowBack,
          ),
          ArchiveTab(
            onSwipeToBack: () {
              _forceShowBack.value = true;
              _tabController.animateTo(0);
            },
          ),
        ],
      ),
    );
  }
}
