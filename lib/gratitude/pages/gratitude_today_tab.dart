import 'package:material_ui/material_ui.dart';
import 'package:hive_flutter/hive_flutter.dart';
import '../models/gratitude_entry.dart';
import '../services/gratitude_service.dart';
import '../../shared/localizations.dart';
import '../../shared/models/app_entry.dart';
import '../../shared/utils/unsaved_drafts.dart';
import 'delete_gratitude.dart';
import 'gratitude_entry_row.dart';
import '../../shared/widgets/empty_state.dart';
import '../../shared/widgets/labelled_text.dart';
import '../../shared/widgets/app_card.dart';
import '../../shared/widgets/app_fields.dart';
import '../../shared/widgets/day_header.dart';
import '../../shared/utils/app_theme.dart';

/// Text that was not saved. [createdAt] is that of the entry being edited, null
/// for a new one: an entry has no id, and Hive's numbers change in a restore.
typedef _Draft = ({DateTime? createdAt, String towards, String gratefulFor});

class GratitudeTodayTab extends StatefulWidget {
  const GratitudeTodayTab({super.key, required this.today});

  final DateTime today;

  @override
  State<GratitudeTodayTab> createState() => _GratitudeTodayTabState();
}

class _GratitudeTodayTabState extends State<GratitudeTodayTab>
    with AutomaticKeepAliveClientMixin {
  final int _draftGeneration = UnsavedDrafts.generation;
  final GratitudeService _service = GratitudeService();
  final TextEditingController _towardsController = TextEditingController();
  final TextEditingController _forController = TextEditingController();
  final FocusNode _towardsFocus = FocusNode();
  final FocusNode _forFocus = FocusNode();
  GratitudeEntry? _editingEntry;
  bool _isFormExpanded = false;

  /// A look at the history leaves the form as it is.
  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    GratitudeService.deletions.addListener(_dropDeleted);
    final draft = UnsavedDrafts.take(AvailableApps.gratitude);
    if (draft is! _Draft) return;
    // The text of an entry that is gone, or of an earlier day, becomes a new one.
    final entry = _service.getEntryCreatedAt(
      Hive.box<GratitudeEntry>('gratitude_box'),
      draft.createdAt,
    );
    if (entry?.canEdit ?? false) _editingEntry = entry;
    _towardsController.text = draft.towards;
    _forController.text = draft.gratefulFor;
    _isFormExpanded = true;
  }

  bool get _isChanged =>
      _towardsController.text != (_editingEntry?.gratitudeTowards ?? '') ||
      _forController.text != (_editingEntry?.gratefulFor ?? '');

  /// The entry in the form was deleted under the History tab. What was changed
  /// in it is kept, as a new entry.
  void _dropDeleted() {
    final box = Hive.box<GratitudeEntry>('gratitude_box');
    if (_editingEntry == null || box.values.contains(_editingEntry)) return;
    if (_isChanged) {
      setState(() => _editingEntry = null);
    } else {
      _closeForm();
    }
  }

  /// Not in `dispose`: after a restore the page that takes the draft opens
  /// before this one is disposed.
  @override
  void deactivate() {
    if (_isChanged) {
      final _Draft draft = (
        createdAt: _editingEntry?.createdAt,
        towards: _towardsController.text,
        gratefulFor: _forController.text,
      );
      UnsavedDrafts.keep(
        AvailableApps.gratitude,
        draft,
        generation: _draftGeneration,
      );
    }
    super.deactivate();
  }

  void _expandFormAndFocus(FocusNode focusNode) {
    if (!_isFormExpanded) {
      setState(() {
        _isFormExpanded = true;
      });
    }
    // Request focus after the frame to ensure the widget tree is stable
    WidgetsBinding.instance.addPostFrameCallback((_) {
      focusNode.requestFocus();
    });
  }

  @override
  void dispose() {
    GratitudeService.deletions.removeListener(_dropDeleted);
    _towardsFocus.dispose();
    _forFocus.dispose();
    _towardsController.dispose();
    _forController.dispose();
    super.dispose();
  }

  bool get _canSave =>
      _towardsController.text.trim().isNotEmpty &&
      _forController.text.trim().isNotEmpty;

  Future<void> _saveEntry() async {
    if (!_canSave) return; // The keyboard's own button also comes here

    final box = Hive.box<GratitudeEntry>('gratitude_box');
    // After midnight the entry belongs to an earlier day, which stays as it is.
    final editing = (_editingEntry?.canEdit ?? false) ? _editingEntry : null;
    final now = DateTime.now();
    final entry = GratitudeEntry(
      date: editing?.date ?? now,
      gratitudeTowards: _towardsController.text.trim(),
      createdAt: editing?.createdAt ?? now,
      gratefulFor: _forController.text.trim(),
    );
    // The entry may be gone after a restore: the text is then saved as a new one.
    final index = editing == null ? -1 : box.values.toList().indexOf(editing);
    if (index >= 0) {
      await _service.updateEntry(box, index, entry);
    } else {
      await _service.addEntry(box, entry);
    }

    if (mounted) _closeForm();
  }

  void _editEntry(GratitudeEntry entry) {
    if (!entry.canEdit) return;

    setState(() {
      _editingEntry = entry;
      _isFormExpanded = true;
      _towardsController.text = entry.gratitudeTowards;
      _forController.text = entry.gratefulFor;
    });
  }

  void _closeForm() {
    _towardsFocus.unfocus();
    _forFocus.unfocus();
    setState(() {
      _isFormExpanded = false;
      _editingEntry = null;
      _towardsController.clear();
      _forController.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final isEditingExisting = _editingEntry != null;
    final hideExtras = _isFormExpanded;

    return ValueListenableBuilder(
      valueListenable: Hive.box<GratitudeEntry>('gratitude_box').listenable(),
      builder: (context, Box<GratitudeEntry> box, _) {
        final entries = _service.getEntriesForDate(box, widget.today);

        // One list, so that everything can be reached on a phone on its side.
        return ListView(
          padding: pagePadding(context),
          children: [
            // Date header - hide when form is focused to make room
            if (!hideExtras)
              DayHeader(
                widget.today,
                text: t(context, 'gratitude_today_subtitle'),
              ),

            // Input form
            AppCard(
              key: const ValueKey('form'),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (isEditingExisting)
                    SectionTitle(t(context, 'gratitude_edit_entry')),
                  const SizedBox(height: 8),
                  _field(
                    controller: _towardsController,
                    focusNode: _towardsFocus,
                    label: 'gratitude_towards_label',
                    hint: 'gratitude_towards_hint',
                  ),
                  const SizedBox(height: 12),
                  _field(
                    controller: _forController,
                    focusNode: _forFocus,
                    label: 'gratitude_for_label',
                    hint: 'gratitude_for_hint',
                    onSubmitted: (_) => _saveEntry(),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    alignment: WrapAlignment.end,
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      if (_isFormExpanded)
                        TextButton(
                          onPressed: _closeForm,
                          child: Text(t(context, 'cancel')),
                        ),
                      ListenableBuilder(
                        listenable: Listenable.merge([
                          _towardsController,
                          _forController,
                        ]),
                        builder: (context, _) => ElevatedButton(
                          onPressed: _canSave ? _saveEntry : null,
                          child: Text(
                            t(context, isEditingExisting ? 'update' : 'add'),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            // Today's entries - hide when form is focused to make room
            if (!hideExtras) ...[
              if (entries.isEmpty)
                EmptyState(
                  icon: Icons.favorite_border,
                  text: t(context, 'gratitude_no_entries_today'),
                ),
              for (final entry in entries)
                AppCard(
                  onTap: () => _editEntry(entry),
                  child: GratitudeEntryRow(
                    entry: entry,
                    onDelete: () => confirmAndDeleteGratitude(context, entry),
                  ),
                ),
            ],
          ],
        );
      },
    );
  }

  /// A field that first makes room for the keyboard when it is tapped.
  Widget _field({
    required TextEditingController controller,
    required FocusNode focusNode,
    required String label,
    required String hint,
    ValueChanged<String>? onSubmitted,
  }) => MouseRegion(
    cursor: SystemMouseCursors.text,
    child: GestureDetector(
      onTap: () => _expandFormAndFocus(focusNode),
      child: AbsorbPointer(
        absorbing: !_isFormExpanded,
        child: AppTextField(
          controller: controller,
          focusNode: focusNode,
          label: t(context, label),
          hint: t(context, hint),
          startsWithCapital: true,
          onSubmitted: onSubmitted,
        ),
      ),
    ),
  );
}
