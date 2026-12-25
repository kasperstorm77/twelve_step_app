import 'package:material_ui/material_ui.dart';

import 'app_bar_actions.dart';
import 'fitted_text.dart';

/// The frame of every tool's home page: its title, the four actions, its tabs,
/// and a body that keeps clear of the gesture bar.
class ToolPage extends StatelessWidget {
  const ToolPage({
    super.key,
    required this.title,
    required this.appId,
    required this.onDataManagementClosed,
    required this.body,
    this.tabController,
    this.tabs = const [],
    this.floatingActionButton,
  });

  final String title;

  /// One of `AvailableApps`, for the help text.
  final String appId;

  /// Draws the page anew: a restore may have replaced what it shows.
  final VoidCallback onDataManagementClosed;
  final Widget body;

  final TabController? tabController;

  /// The names of the tabs; none for a tool with one page.
  final List<String> tabs;
  final Widget? floatingActionButton;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: FittedText(title),
      actions: appBarActions(
        context,
        appId: appId,
        onDataManagementClosed: onDataManagementClosed,
      ),
      bottom: tabs.isEmpty
          ? null
          : AppTabBar(controller: tabController, names: tabs),
    ),
    // Android 15 draws edge to edge, so the body keeps clear of the gesture bar
    // itself; the app bar does it at the top.
    body: SafeArea(top: false, child: body),
    floatingActionButton: floatingActionButton,
  );
}

/// The tabs under the name of a page.
class AppTabBar extends StatelessWidget implements PreferredSizeWidget {
  const AppTabBar({super.key, this.controller, required this.names});

  /// The [DefaultTabController] when null.
  final TabController? controller;
  final List<String> names;

  @override
  Size get preferredSize => const Size.fromHeight(48);

  @override
  Widget build(BuildContext context) => TabBar(
    controller: controller,
    labelPadding: const EdgeInsets.symmetric(horizontal: 8),
    tabs: [for (final name in names) Tab(child: FittedText(name))],
  );
}
