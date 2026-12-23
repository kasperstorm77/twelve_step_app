import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:hive_flutter/hive_flutter.dart';
import '../models/i_am_definition.dart';
import '../models/inventory_entry.dart';
import '../../shared/models/app_entry.dart';
import 'form_tab.dart';
import 'list_tab.dart';
import 'settings_tab.dart';
import '../../shared/localizations.dart';
import '../../shared/utils/unsaved_drafts.dart';
import '../../shared/widgets/app_bar_actions.dart';
import '../services/i_am_service.dart';
import '../services/inventory_service.dart';

class ModularInventoryHome extends StatefulWidget {
  const ModularInventoryHome({super.key});

  @override
  State<ModularInventoryHome> createState() => _ModularInventoryHomeState();
}

/// What the form holds. [entryId] is the entry being edited, null for a new
/// one. An id and not Hive's number, which a restore gives to another entry.
class _FormContent {
  const _FormContent({
    this.entryId,
    this.texts = const ['', '', '', '', ''],
    this.iAmIds = const [],
    this.category = InventoryCategory.resentment,
  });

  _FormContent.of(InventoryEntry entry)
    : this(
        entryId: entry.id,
        texts: [
          entry.safeResentment,
          entry.safeReason,
          entry.safeAffect,
          entry.safePart,
          entry.safeDefect,
        ],
        iAmIds: entry.effectiveIAmIds,
        category: entry.effectiveCategory,
      );

  final String? entryId;
  final List<String> texts;
  final List<String> iAmIds;
  final InventoryCategory category;

  bool saysTheSameAs(_FormContent other) =>
      listEquals(texts, other.texts) &&
      listEquals(iAmIds, other.iAmIds) &&
      category == other.category;
}

class _ModularInventoryHomeState extends State<ModularInventoryHome>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  final _inventoryService = InventoryService();
  final _draftGeneration = UnsavedDrafts.generation;

  // Text controllers for form
  final _resentmentController = TextEditingController();
  final _reasonController = TextEditingController();
  final _affectController = TextEditingController();
  final _partController = TextEditingController();
  final _defectController = TextEditingController();

  // Filter controller for entries list (persistent across tab switches)
  final _filterController = TextEditingController();

  // Scroll controller for list tab to preserve scroll position
  final _listScrollController = ScrollController();
  double? _savedScrollPosition;

  List<String> selectedIAmIds = []; // Selected I Am definition IDs (multiple)
  InventoryCategory selectedCategory =
      InventoryCategory.resentment; // Selected category

  /// What is stored of the entry in the form; empty for a new one.
  _FormContent _saved = const _FormContent();
  bool get isEditing => _saved.entryId != null;

  List<TextEditingController> get _fields => [
    _resentmentController,
    _reasonController,
    _affectController,
    _partController,
    _defectController,
  ];

  _FormContent get _current => _FormContent(
    entryId: _saved.entryId,
    texts: [for (final field in _fields) field.text],
    iAmIds: selectedIAmIds,
    category: selectedCategory,
  );

  bool get _hasUnsavedText => !_current.saysTheSameAs(_saved);

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);

    final draft = UnsavedDrafts.take(AvailableApps.fourthStepInventory);
    if (draft is _FormContent) {
      final entry = _inventoryService.getEntryById(draft.entryId);
      // The text of an entry that is gone becomes a new one.
      if (entry != null) _saved = _FormContent.of(entry);
      _fill(draft);
    }
  }

  /// Not in `dispose`: after a restore the page that takes the draft opens
  /// before this one is disposed.
  @override
  void deactivate() {
    if (_hasUnsavedText) {
      UnsavedDrafts.keep(
        AvailableApps.fourthStepInventory,
        _current,
        generation: _draftGeneration,
      );
    }
    super.deactivate();
  }

  @override
  void dispose() {
    for (final field in _fields) {
      field.dispose();
    }
    _filterController.dispose();
    _tabController.dispose();
    _listScrollController.dispose();
    super.dispose();
  }

  void _fill(_FormContent content) {
    for (final (i, field) in _fields.indexed) {
      field.text = content.texts[i];
    }
    selectedIAmIds = content.iAmIds;
    selectedCategory = content.category;
  }

  /// Opens [content] in the form, in place of what is there.
  void _open(_FormContent content) => setState(() {
    _saved = content;
    _fill(content);
  });

  Future<void> _editEntry(InventoryEntry entry) async {
    if (entry.id != _saved.entryId) {
      if (_hasUnsavedText && !await _mayDiscard()) return;
      if (!mounted) return;
      _open(_FormContent.of(entry));
    }
    // Save scroll position before switching to form tab
    if (_listScrollController.hasClients) {
      _savedScrollPosition = _listScrollController.offset;
    }
    _tabController.animateTo(0); // Switch to form tab
  }

  Future<bool> _mayDiscard() async {
    final discard = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(t(dialogContext, 'unsaved_changes')),
        content: Text(t(dialogContext, 'discard_unsaved_entry')),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(t(dialogContext, 'cancel')),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(t(dialogContext, 'discard')),
          ),
        ],
      ),
    );
    return discard ?? false;
  }

  void _closeForm() {
    final savedPosition = _savedScrollPosition;
    _savedScrollPosition = null;
    _open(const _FormContent());
    _tabController.animateTo(1); // Switch to list tab

    // Restore scroll position after switching to list tab
    // Use Future.delayed to wait for tab animation and list rebuild
    if (savedPosition != null) {
      Future.delayed(const Duration(milliseconds: 350), () {
        if (mounted && _listScrollController.hasClients) {
          _listScrollController.animateTo(
            savedPosition,
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOut,
          );
        }
      });
    }
  }

  Future<void> _saveEntry() async {
    // Null when the entry was deleted or replaced: the text is then a new one.
    final existing = isEditing
        ? _inventoryService.getEntryById(_saved.entryId)
        : null;
    final iAmBox = Hive.box<IAmDefinition>('i_am_definitions');
    final iAmIds = [
      for (final id in selectedIAmIds)
        if (IAmService().findById(iAmBox, id) != null) id,
    ];

    final entry = InventoryEntry(
      _resentmentController.text,
      _reasonController.text,
      _affectController.text,
      _partController.text,
      _defectController.text,
      iAmIds: iAmIds.isNotEmpty ? iAmIds : null,
      category: selectedCategory,
      id: existing?.id, // Preserve ID when editing
      order: existing?.order, // Preserve order when editing
    );

    if (existing != null) {
      await _inventoryService.replaceEntry(existing, entry);
    } else {
      await _inventoryService.addEntry(entry);
    }

    if (mounted) _closeForm();
  }

  void _onDeleted(InventoryEntry entry) {
    if (entry.id != _saved.entryId) return;
    _savedScrollPosition = null;
    _open(const _FormContent());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          t(context, 'app_title'),
          style: const TextStyle(fontSize: 18),
        ),
        actions: appBarActions(
          context,
          appId: AvailableApps.fourthStepInventory,
          onDataManagementClosed: () => setState(() {}),
        ),
        bottom: TabBar(
          controller: _tabController,
          tabs: [
            Tab(text: t(context, 'form_title')),
            Tab(text: t(context, 'entries_title')),
            Tab(text: t(context, 'settings_title')),
          ],
        ),
      ),
      body: SafeArea(
        top: false,
        child: TabBarView(
          controller: _tabController,
          children: [
            FormTab(
              resentmentController: _resentmentController,
              reasonController: _reasonController,
              affectController: _affectController,
              partController: _partController,
              defectController: _defectController,
              isEditing: isEditing,
              selectedIAmIds: selectedIAmIds,
              selectedCategory: selectedCategory,
              onIAmIdsChanged: (List<String> ids) {
                setState(() {
                  selectedIAmIds = ids;
                });
              },
              onCategoryChanged: (InventoryCategory category) {
                setState(() {
                  selectedCategory = category;
                });
              },
              onSave: _saveEntry,
              onCancel: _closeForm,
            ),
            ListTab(
              box: Hive.box<InventoryEntry>('entries'),
              onEdit: _editEntry,
              onDeleted: _onDeleted,
              scrollController: _listScrollController,
              filterController: _filterController,
            ),
            SettingsTab(box: Hive.box<InventoryEntry>('entries')),
          ],
        ),
      ),
    );
  }
}
