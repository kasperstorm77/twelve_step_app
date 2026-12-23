import 'package:material_ui/material_ui.dart';
import 'package:hive_flutter/hive_flutter.dart';
import '../models/reflection_entry.dart';
import '../services/reflection_service.dart';
import '../../shared/localizations.dart';
import '../../shared/models/app_entry.dart';
import '../../shared/utils/date_formats.dart';
import '../../shared/utils/selected_day_rollover.dart';
import '../../shared/utils/unsaved_drafts.dart';

class EveningRitualFormTab extends StatefulWidget {
  final DateTime selectedDate;

  /// Whether the form is open on [selectedDate]. Told whenever that may have
  /// changed, and when the page still shows a day that is over.
  final ValueChanged<bool>? onEditingChanged;

  /// Unsaved text of an earlier day was taken back, which that day shows.
  final ValueChanged<DateTime>? onDraftOfEarlierDay;

  const EveningRitualFormTab({
    super.key,
    required this.selectedDate,
    this.now = DateTime.now,
    this.onEditingChanged,
    this.onDraftOfEarlierDay,
  });

  /// The clock, which a test replaces.
  final DateTime Function() now;

  @override
  State<EveningRitualFormTab> createState() => _EveningRitualFormTabState();
}

/// An entry that is being written, or one that is being changed.
class _Draft {
  _Draft(this.day, this.type, {this.entryId, this.text = ''})
    : _savedText = text;

  /// The day it was begun, and is saved on.
  final DateTime day;
  final ReflectionType type;

  /// The saved entry that is being changed.
  final String? entryId;
  final String _savedText;
  String text;

  /// An edit without a change is nothing to keep: a restore may have brought
  /// newer text, which it would undo.
  bool get isUnsaved => entryId == null || text != _savedText;
}

class _EveningRitualFormTabState extends State<EveningRitualFormTab>
    with AutomaticKeepAliveClientMixin {
  final _draftGeneration = UnsavedDrafts.generation;

  /// At most one for each day: a look at another day, or midnight, must not
  /// throw away what was typed.
  final _drafts = <_Draft>[];
  final _detailController = TextEditingController();
  final _detailFocusNode = FocusNode();

  /// Where the slider is held just now, 0 to 10.
  double? _draggedFocus;

  _Draft? _draftOf(DateTime day) =>
      _drafts.where((draft) => sameDay(draft.day, day)).firstOrNull;
  _Draft? get _draft => _draftOf(widget.selectedDate);

  /// The other tab closes this one, unless something is typed here.
  @override
  bool get wantKeepAlive => _drafts.isNotEmpty;

  @override
  void initState() {
    super.initState();
    final kept = UnsavedDrafts.take(AvailableApps.eveningRitual);
    if (kept is List<_Draft>) {
      // The person closes the form of an entry they delete, so an entry that is
      // missing now was not in the backup that was restored: keep it as new.
      _drafts.addAll([
        for (final draft in kept)
          _isLive(draft)
              ? draft
              : _Draft(draft.day, draft.type, text: draft.text),
      ]);
    }
    _showDay();
    if (_drafts.isNotEmpty && _draft == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) widget.onDraftOfEarlierDay?.call(_drafts.last.day);
      });
    }
    _detailController.addListener(_keepText);
    ReflectionService.deletions.addListener(_dropDeleted);
  }

  @override
  void didUpdateWidget(EveningRitualFormTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!sameDay(oldWidget.selectedDate, widget.selectedDate)) _showDay();
  }

  /// Not in `dispose`: after a restore the new page starts before that.
  @override
  void deactivate() {
    final unsaved = [..._drafts.where((draft) => draft.isUnsaved)];
    if (unsaved.isNotEmpty) {
      UnsavedDrafts.keep(
        AvailableApps.eveningRitual,
        unsaved,
        generation: _draftGeneration,
      );
    }
    super.deactivate();
  }

  @override
  void dispose() {
    ReflectionService.deletions.removeListener(_dropDeleted);
    _detailFocusNode.dispose();
    _detailController.dispose();
    super.dispose();
  }

  void _keepText() => _draft?.text = _detailController.text;

  /// False when the entry it changes was deleted.
  bool _isLive(_Draft draft) =>
      draft.entryId == null ||
      ReflectionService.getReflectionById(draft.entryId!) != null;

  /// The List tab can delete the entry that is being changed here.
  void _dropDeleted() {
    if (_drafts.every(_isLive)) return;
    _drafts.removeWhere((draft) => !_isLive(draft));
    _draftsChanged();
  }

  /// Shows the selected day, with its draft if it has one.
  void _showDay() {
    _detailController.text = _draft?.text ?? '';
    _draggedFocus = null;
    // Today always has a value for the slider, also when it is not touched.
    if (_isToday && _savedFocus == null) _saveThinkingFocus(5);
    // The page is being built and cannot be told before the frame is done.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.onEditingChanged?.call(_draft != null);
    });
  }

  void _draftsChanged() {
    setState(() => _detailController.text = _draft?.text ?? '');
    updateKeepAlive();
    widget.onEditingChanged?.call(_draft != null);
  }

  bool get _isToday => sameDay(widget.selectedDate, widget.now());

  /// Whether the day can still be changed. The page may have been left open
  /// over midnight; telling it that nothing is written moves it on to today.
  bool _stillToday() {
    if (_isToday) return true;
    setState(() => _draggedFocus = null);
    widget.onEditingChanged?.call(_draft != null);
    return false;
  }

  void _openForm(_Draft draft) {
    _drafts
      ..removeWhere((other) => sameDay(other.day, draft.day))
      ..add(draft);
    _draftsChanged();
  }

  void _editEntry(ReflectionEntry entry) {
    if (!_stillToday()) return;
    _openForm(
      _Draft(
        widget.selectedDate,
        entry.type,
        entryId: entry.internalId,
        text: entry.safeDetail,
      ),
    );
  }

  void _closeForm() {
    _drafts.remove(_draft);
    _draftsChanged();
  }

  Future<void> _saveEntry() async {
    final draft = _draft;
    if (draft == null) return;

    final detail = draft.text.isEmpty ? null : draft.text;
    final entry = draft.entryId == null
        ? null
        : ReflectionService.getReflectionById(draft.entryId!);
    final saving = entry == null
        ? ReflectionService.addReflection(
            ReflectionEntry(date: draft.day, type: draft.type, detail: detail),
          )
        : ReflectionService.updateReflection(entry..detail = detail);
    // Before the wait: a page closed meanwhile would keep it as unsaved.
    _closeForm();
    await saving;

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(t(context, 'reflection_saved')),
          duration: const Duration(seconds: 1),
        ),
      );
    }
  }

  Future<void> _deleteEntry(ReflectionEntry entry) async {
    if (!mounted) return; // The tool changed behind the question
    if (_stillToday()) {
      await ReflectionService.deleteReflection(entry.internalId);
    }
  }

  ReflectionEntry? get _savedFocus => ReflectionService.getReflectionsByDate(
    widget.selectedDate,
  ).where((e) => e.thinkingFocus != null).firstOrNull;

  Future<void> _saveThinkingFocus(int value) async {
    final saved = _savedFocus;
    if (saved == null) {
      await ReflectionService.addReflection(
        ReflectionEntry(
          date: widget.selectedDate,
          type: ReflectionType.godsForgiveness,
          thinkingFocus: value,
        ),
      );
    } else {
      await ReflectionService.updateReflection(saved..thinkingFocus = value);
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final isEditable = _isToday;
    final draft = _draft;

    // All of it scrolls: under an open month a small phone has room for little
    // more than the date.
    return SingleChildScrollView(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).padding.bottom + 32,
      ),
      child: Column(
        children: [
          Card(
            margin: const EdgeInsets.all(8),
            color: Theme.of(context).colorScheme.primaryContainer,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    formatLongDate(context, widget.selectedDate),
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: Theme.of(context).colorScheme.onPrimaryContainer,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  if (!isEditable && draft == null) ...[
                    const SizedBox(width: 8),
                    Icon(
                      Icons.lock,
                      size: 16,
                      color: Theme.of(context).colorScheme.onPrimaryContainer,
                    ),
                  ],
                ],
              ),
            ),
          ),

          if (!isEditable && draft == null)
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 8),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.info_outline,
                    size: 20,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      t(context, 'past_date_read_only'),
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ),
            ),

          ValueListenableBuilder(
            valueListenable: ReflectionService.getBox().listenable(),
            builder: (context, Box<ReflectionEntry> box, _) {
              final entries = ReflectionService.getReflectionsByDate(
                widget.selectedDate,
              );
              final regularEntries = entries
                  .where((e) => e.thinkingFocus == null)
                  .toList();

              return Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _buildThinkingSlider(context, isEditable),

                    const SizedBox(height: 16),

                    if (draft != null ? draft.entryId == null : isEditable)
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              if (draft == null)
                                DropdownButtonFormField<ReflectionType>(
                                  decoration: InputDecoration(
                                    labelText: t(
                                      context,
                                      'select_reflection_type',
                                    ),
                                    border: const OutlineInputBorder(),
                                    contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 16,
                                    ),
                                  ),
                                  style: Theme.of(context).textTheme.bodyMedium,
                                  isExpanded: true,
                                  selectedItemBuilder: (BuildContext context) {
                                    return ReflectionType.values.map((type) {
                                      return Container(
                                        alignment: Alignment.centerLeft,
                                        constraints: const BoxConstraints(
                                          maxWidth: 280,
                                        ),
                                        child: Text(
                                          t(context, type.labelKey()),
                                          style: Theme.of(
                                            context,
                                          ).textTheme.bodyMedium,
                                          overflow: TextOverflow.ellipsis,
                                          maxLines: 1,
                                        ),
                                      );
                                    }).toList();
                                  },
                                  items: ReflectionType.values.map((type) {
                                    return DropdownMenuItem(
                                      value: type,
                                      child: Text(
                                        t(context, type.labelKey()),
                                        style: Theme.of(
                                          context,
                                        ).textTheme.bodyMedium,
                                        overflow: TextOverflow.visible,
                                      ),
                                    );
                                  }).toList(),
                                  // On the day it is now: a page left open
                                  // over midnight then moves on to it.
                                  onChanged: (type) =>
                                      _openForm(_Draft(widget.now(), type!)),
                                )
                              else
                                _detailRow(
                                  label: draft.type.labelKey(),
                                  icon: Icons.add,
                                  tooltip: 'add_reflection',
                                ),
                            ],
                          ),
                        ),
                      ),

                    const SizedBox(height: 16),

                    if (regularEntries.isNotEmpty)
                      ...regularEntries.map((entry) {
                        if (draft?.entryId == entry.internalId) {
                          // Show inline editing mode
                          return Card(
                            margin: const EdgeInsets.only(bottom: 8),
                            child: Padding(
                              padding: const EdgeInsets.all(16),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Text(
                                    t(context, entry.type.labelKey()),
                                    style: TextStyle(
                                      color: Theme.of(
                                        context,
                                      ).colorScheme.primary,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  _detailRow(
                                    label: 'reflection_detail',
                                    icon: Icons.check,
                                    tooltip: 'save_changes',
                                  ),
                                ],
                              ),
                            ),
                          );
                        }

                        // Show normal view mode
                        return Card(
                          margin: const EdgeInsets.only(bottom: 8),
                          child: Padding(
                            padding: const EdgeInsets.all(12),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        t(context, entry.type.labelKey()),
                                        style: TextStyle(
                                          color: Theme.of(
                                            context,
                                          ).colorScheme.primary,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                      if (entry.detail != null &&
                                          entry.detail!.isNotEmpty) ...[
                                        const SizedBox(height: 4),
                                        Text(
                                          entry.detail!,
                                          style: Theme.of(
                                            context,
                                          ).textTheme.bodyMedium,
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                                if (isEditable)
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      IconButton(
                                        icon: const Icon(Icons.edit, size: 20),
                                        // Would replace what is typed now
                                        onPressed: draft == null
                                            ? () => _editEntry(entry)
                                            : null,
                                      ),
                                      IconButton(
                                        icon: const Icon(
                                          Icons.delete,
                                          size: 20,
                                          color: Colors.red,
                                        ),
                                        onPressed: () => _confirmDelete(entry),
                                      ),
                                    ],
                                  ),
                              ],
                            ),
                          ),
                        );
                      }),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  /// The text field of the open form, with its buttons to save and to cancel.
  Widget _detailRow({
    required String label,
    required IconData icon,
    required String tooltip,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: TextField(
            controller: _detailController,
            focusNode: _detailFocusNode,
            decoration: InputDecoration(
              labelText: t(context, label),
              border: const OutlineInputBorder(),
            ),
            maxLines: 3,
            minLines: 1,
            autofocus: true,
            textInputAction: TextInputAction.newline,
          ),
        ),
        const SizedBox(width: 8),
        Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton.filled(
              onPressed: _saveEntry,
              icon: Icon(icon),
              tooltip: t(context, tooltip),
            ),
            const SizedBox(height: 4),
            IconButton(
              onPressed: _closeForm,
              icon: const Icon(Icons.close),
              tooltip: t(context, 'cancel'),
              style: IconButton.styleFrom(
                foregroundColor: Theme.of(context).colorScheme.error,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildThinkingSlider(BuildContext context, bool isEditable) {
    final focus = _draggedFocus ?? _savedFocus?.thinkingFocus?.toDouble() ?? 5;
    final label = t(context, thinkingFocusLabelKey(focus.round()));
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              t(context, 'thinking_focus_question'),
              style: TextStyle(
                color: Theme.of(context).colorScheme.primary,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: Text(
                    t(context, 'thinking_self'),
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
                Expanded(
                  flex: 3,
                  child: Slider(
                    value: focus,
                    max: 10,
                    onChanged: isEditable
                        ? (value) => setState(() => _draggedFocus = value)
                        : null,
                    onChangeEnd: (value) {
                      if (!_stillToday()) return;
                      _saveThinkingFocus(value.round());
                      setState(() => _draggedFocus = null);
                    },
                    divisions: 10,
                    label: label,
                  ),
                ),
                Expanded(
                  child: Text(
                    t(context, 'thinking_others'),
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
              ],
            ),
            Center(
              child: Text(
                label,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Theme.of(context).colorScheme.primary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _confirmDelete(ReflectionEntry entry) {
    if (!_stillToday()) return;
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          t(context, 'delete_reflection'),
          style: Theme.of(
            context,
          ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
        ),
        content: Text(t(context, 'delete_reflection_confirm')),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(t(context, 'cancel')),
          ),
          TextButton(
            onPressed: () {
              Navigator.of(context).pop();
              _deleteEntry(entry);
            },
            child: Text(
              t(context, 'delete'),
              style: const TextStyle(color: Colors.red),
            ),
          ),
        ],
      ),
    );
  }
}
