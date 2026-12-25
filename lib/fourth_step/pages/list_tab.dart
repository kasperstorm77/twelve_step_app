import 'package:material_ui/material_ui.dart';
import 'package:hive_flutter/hive_flutter.dart';
import '../../fourth_step/models/inventory_entry.dart';
import '../../fourth_step/models/i_am_definition.dart';
import '../../fourth_step/services/i_am_service.dart';
import '../../fourth_step/services/inventory_service.dart';
import '../../shared/localizations.dart';
import '../../shared/services/app_settings_service.dart';
import 'inventory_category_texts.dart';
import 'inventory_entry_card.dart';
import '../../shared/widgets/app_dialogs.dart';
import '../../shared/widgets/empty_state.dart';
import '../../shared/widgets/app_fields.dart';
import '../../shared/widgets/notice.dart';
import '../../shared/widgets/toggle_box.dart';
import '../../shared/utils/app_theme.dart';

class ListTab extends StatefulWidget {
  final Box<InventoryEntry> box;
  final ValueChanged<InventoryEntry> onEdit;

  /// Called after the entry is deleted.
  final ValueChanged<InventoryEntry>? onDeleted;
  final ScrollController? scrollController;
  final TextEditingController?
  filterController; // Filter controller from parent (persistent)

  const ListTab({
    super.key,
    required this.box,
    required this.onEdit,
    this.onDeleted,
    this.scrollController,
    this.filterController,
  });

  @override
  State<ListTab> createState() => _ListTabState();
}

class _ListTabState extends State<ListTab> {
  late final Box<IAmDefinition> _iAmBox;
  final _iAmService = IAmService();
  final _inventoryService = InventoryService();
  String _filterText = '';

  final Set<String> _expandedEntryIds = {};

  // Category filter - all enabled by default
  final Set<InventoryCategory> _selectedCategories = {
    InventoryCategory.resentment,
    InventoryCategory.fear,
    InventoryCategory.harms,
    InventoryCategory.sexualHarms,
  };

  @override
  void initState() {
    super.initState();
    _iAmBox = Hive.box<IAmDefinition>('i_am_definitions');
    // Listen to filter changes from parent controller
    widget.filterController?.addListener(_onFilterChanged);
    _filterText = widget.filterController?.text ?? '';
  }

  @override
  void dispose() {
    widget.filterController?.removeListener(_onFilterChanged);
    super.dispose();
  }

  void _onFilterChanged() {
    if (mounted) {
      setState(() {
        _filterText = widget.filterController?.text ?? '';
      });
    }
  }

  /// Get all I Am names for display (for multiple I Ams)
  /// Returns list of names, filtering out any not found
  List<String> _getIAmNames(List<String> iAmIds) {
    return iAmIds
        .map((id) => _iAmService.getNameById(_iAmBox, id))
        .where((name) => name != null)
        .cast<String>()
        .toList();
  }

  Future<void> _deleteEntry(InventoryEntry entry) async {
    final confirmed = await askToConfirm(
      context,
      title: t(context, 'delete_entry'),
      content: Text(t(context, 'delete_confirm')),
      action: t(context, 'delete'),
      style: ConfirmStyle.delete,
    );
    if (confirmed != true) return;

    await _inventoryService.deleteEntry(entry);
    if (!mounted) return;
    widget.onDeleted?.call(entry);
    showNotice(
      ScaffoldMessenger.of(context),
      (context) => t(context, 'entry_deleted'),
    );
  }

  @override
  Widget build(BuildContext context) {
    final settingsBox = Hive.box('settings');

    return Column(
      children: [
        // Filter field (only shown on this tab, but text persists via parent controller)
        Padding(
          padding: const EdgeInsets.fromLTRB(pageEdge, 8, pageEdge, 8),
          child: AppTextField(
            controller: widget.filterController,
            hint: t(context, 'filter_entries'),
            isDense: true,
            prefixIcon: const Icon(Icons.search, size: 20),
            suffixIcon: _filterText.isNotEmpty
                ? IconButton(
                    onPressed: () => widget.filterController?.clear(),
                    icon: const Icon(Icons.clear, size: 20),
                  )
                : null,
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(pageEdge, 0, pageEdge, 4),
          child: ToggleBoxes(
            values: InventoryCategory.values,
            selected: _selectedCategories,
            nameOf: (category) => t(context, category.nameKey),
            iconOf: (category) => category.icon,
            onToggle: (category) => setState(() {
              if (!_selectedCategories.remove(category)) {
                _selectedCategories.add(category);
              }
            }),
          ),
        ),
        // List content
        Expanded(
          child: ValueListenableBuilder(
            valueListenable: settingsBox.listenable(),
            builder: (context, _, __) {
              final compactViewEnabled =
                  AppSettingsService.getFourthStepCompactViewEnabled();

              return ValueListenableBuilder(
                valueListenable: widget.box.listenable(),
                builder: (context, Box<InventoryEntry> box, _) {
                  // Also listen to I Am box changes for name lookups
                  return ValueListenableBuilder(
                    valueListenable: _iAmBox.listenable(),
                    builder: (context, Box<IAmDefinition> iAmBox, _) {
                      if (box.isEmpty) {
                        return EmptyState(
                          icon: Icons.list_alt,
                          text: t(context, 'no_entries'),
                        );
                      }

                      // Get entries sorted by order (highest first)
                      var entries = _inventoryService.getAllEntries();

                      // Apply category filter
                      entries = entries
                          .where(
                            (e) => _selectedCategories.contains(
                              e.effectiveCategory,
                            ),
                          )
                          .toList();

                      // Apply text filter if 2+ characters entered (wildcard on resentment field)
                      if (_filterText.length >= 2) {
                        final filterLower = _filterText.toLowerCase();
                        entries = entries
                            .where(
                              (e) => e.safeResentment.toLowerCase().contains(
                                filterLower,
                              ),
                            )
                            .toList();
                      }

                      if (entries.isEmpty) {
                        return EmptyState(
                          icon: Icons.search_off,
                          text: t(context, 'no_matching_entries'),
                        );
                      }

                      return ReorderableListView.builder(
                        key: const PageStorageKey<String>('fourth_step_list'),
                        scrollController: widget.scrollController,
                        buildDefaultDragHandles: false,
                        padding: pagePadding(context, top: 0),
                        itemCount: entries.length,
                        onReorderItem: (oldIndex, newIndex) async {
                          await _inventoryService.reorderEntries(
                            entries[oldIndex].id,
                            entries[newIndex].id,
                          );
                        },
                        proxyDecorator: (child, index, animation) {
                          return AnimatedBuilder(
                            animation: animation,
                            builder: (context, child) {
                              final elevation = Tween<double>(
                                begin: 0,
                                end: 6,
                              ).evaluate(animation);
                              return Material(
                                elevation: elevation,
                                borderRadius: BorderRadius.circular(12),
                                child: child,
                              );
                            },
                            child: child,
                          );
                        },
                        itemBuilder: (context, index) {
                          final e = entries[index];
                          return InventoryEntryCard(
                            key: ValueKey(e.id),
                            entry: e,
                            index: index,
                            iAmNames: _getIAmNames(e.effectiveIAmIds),
                            isCompact: compactViewEnabled,
                            isExpanded: _expandedEntryIds.contains(e.id),
                            onToggleExpanded: () => setState(() {
                              if (!_expandedEntryIds.remove(e.id)) {
                                _expandedEntryIds.add(e.id);
                              }
                            }),
                            onEdit: () => widget.onEdit(e),
                            onDelete: () => _deleteEntry(e),
                          );
                        },
                      );
                    },
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }
}
