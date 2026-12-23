import 'package:material_ui/material_ui.dart';
import 'package:hive_flutter/hive_flutter.dart';
import '../models/reflection_entry.dart';
import '../services/reflection_service.dart';
import '../../shared/localizations.dart';
import '../../shared/utils/date_formats.dart';

class EveningRitualFormTab extends StatefulWidget {
  final DateTime selectedDate;
  final ValueChanged<bool>? onEditingChanged;

  const EveningRitualFormTab({
    super.key,
    required this.selectedDate,
    this.onEditingChanged,
  });

  @override
  State<EveningRitualFormTab> createState() => _EveningRitualFormTabState();
}

class _EveningRitualFormTabState extends State<EveningRitualFormTab> {
  ReflectionEntry? _editingEntry;
  final _detailController = TextEditingController();
  final _detailFocusNode = FocusNode();
  ReflectionType? _selectedType;
  double _thinkingFocusValue = 0.5;

  @override
  void initState() {
    super.initState();
    _loadThinkingFocus();
    _detailFocusNode.addListener(_onFocusChange);
  }

  void _onFocusChange() {
    // Notify parent when focus changes (editing started/stopped)
    widget.onEditingChanged?.call(
      _detailFocusNode.hasFocus || _selectedType != null,
    );
  }

  @override
  void didUpdateWidget(EveningRitualFormTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selectedDate != widget.selectedDate) {
      _loadThinkingFocus();
    }
  }

  void _loadThinkingFocus() {
    final entries = ReflectionService.getReflectionsByDate(widget.selectedDate);
    final thinkingEntry = entries
        .where((e) => e.thinkingFocus != null)
        .firstOrNull;

    if (thinkingEntry != null) {
      setState(() {
        _thinkingFocusValue = thinkingEntry.thinkingFocus! / 10.0;
      });
    } else {
      // Reset to default when no saved value exists
      setState(() {
        _thinkingFocusValue = 0.5;
      });
      // Auto-save the default value for today so it's always registered
      if (_isToday) {
        _saveThinkingFocus();
      }
    }
  }

  @override
  void dispose() {
    _detailFocusNode.removeListener(_onFocusChange);
    _detailFocusNode.dispose();
    _detailController.dispose();
    super.dispose();
  }

  bool get _isToday {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final selected = DateTime(
      widget.selectedDate.year,
      widget.selectedDate.month,
      widget.selectedDate.day,
    );
    return today == selected;
  }

  void _editEntry(ReflectionEntry entry) {
    if (!_isToday) return;
    setState(() {
      _editingEntry = entry;
      _selectedType = entry.type;
      _detailController.text = entry.safeDetail;
      // Don't modify slider value when editing regular reflection entries
    });
    // Notify parent that editing started
    widget.onEditingChanged?.call(true);
  }

  void _resetForm() {
    setState(() {
      _editingEntry = null;
      _selectedType = null;
      _detailController.clear();
      // Don't reset _thinkingFocusValue here - it's independent of reflection entries
    });
    // Notify parent that editing ended
    widget.onEditingChanged?.call(false);
  }

  Future<void> _saveEntry() async {
    if (_selectedType == null) return;

    if (_editingEntry != null) {
      // Update existing entry
      _editingEntry!.type = _selectedType!;
      _editingEntry!.detail = _detailController.text.isEmpty
          ? null
          : _detailController.text;
      await ReflectionService.updateReflection(_editingEntry!);
    } else {
      // Create new entry
      final entry = ReflectionEntry(
        date: widget.selectedDate,
        type: _selectedType!,
        detail: _detailController.text.isEmpty ? null : _detailController.text,
        thinkingFocus: null,
      );
      await ReflectionService.addReflection(entry);
    }

    _resetForm();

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
    if (!_isToday) return;
    await ReflectionService.deleteReflection(entry.internalId);
    if (_editingEntry?.internalId == entry.internalId) {
      _resetForm();
    }
  }

  Future<void> _saveThinkingFocus() async {
    final entries = ReflectionService.getReflectionsByDate(widget.selectedDate);
    var thinkingEntry = entries
        .where((e) => e.thinkingFocus != null)
        .firstOrNull;

    if (thinkingEntry == null) {
      thinkingEntry = ReflectionEntry(
        date: widget.selectedDate,
        type: ReflectionType.godsForgiveness,
        detail: null,
        thinkingFocus: (_thinkingFocusValue * 10).round(),
      );
      await ReflectionService.addReflection(thinkingEntry);
    } else {
      thinkingEntry.thinkingFocus = (_thinkingFocusValue * 10).round();
      await ReflectionService.updateReflection(thinkingEntry);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEditable = _isToday;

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
                  if (!isEditable) ...[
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

          if (!isEditable)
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

              // Slider value is managed separately in state and loaded via initState/didUpdateWidget
              // This prevents the slider from jumping back when the user is dragging it

              return Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _buildThinkingSlider(context, isEditable),

                    const SizedBox(height: 16),

                    if (isEditable && _editingEntry == null)
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              if (_selectedType == null)
                                DropdownButtonFormField<ReflectionType>(
                                  initialValue: _selectedType,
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
                                  onChanged: (value) {
                                    setState(() {
                                      _selectedType = value;
                                    });
                                    // Notify parent that editing started
                                    widget.onEditingChanged?.call(true);
                                  },
                                )
                              else
                                Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.end,
                                      children: [
                                        Expanded(
                                          child: TextField(
                                            controller: _detailController,
                                            focusNode: _detailFocusNode,
                                            decoration: InputDecoration(
                                              labelText: t(
                                                context,
                                                _selectedType!.labelKey(),
                                              ),
                                              border:
                                                  const OutlineInputBorder(),
                                            ),
                                            maxLines: 3,
                                            minLines: 1,
                                            autofocus: true,
                                            textInputAction:
                                                TextInputAction.newline,
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Column(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            IconButton.filled(
                                              onPressed: _saveEntry,
                                              icon: const Icon(Icons.add),
                                              tooltip: t(
                                                context,
                                                'add_reflection',
                                              ),
                                            ),
                                            const SizedBox(height: 4),
                                            IconButton(
                                              onPressed: _resetForm,
                                              icon: const Icon(Icons.close),
                                              tooltip: t(context, 'cancel'),
                                              style: IconButton.styleFrom(
                                                foregroundColor: Theme.of(
                                                  context,
                                                ).colorScheme.error,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                            ],
                          ),
                        ),
                      ),

                    const SizedBox(height: 16),

                    if (regularEntries.isNotEmpty)
                      ...regularEntries.map((entry) {
                        final isEditingThis =
                            _editingEntry?.internalId == entry.internalId;

                        if (isEditingThis) {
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
                                  Row(
                                    crossAxisAlignment: CrossAxisAlignment.end,
                                    children: [
                                      Expanded(
                                        child: TextField(
                                          controller: _detailController,
                                          focusNode: _detailFocusNode,
                                          decoration: InputDecoration(
                                            labelText: t(
                                              context,
                                              'reflection_detail',
                                            ),
                                            border: const OutlineInputBorder(),
                                          ),
                                          maxLines: 3,
                                          minLines: 1,
                                          autofocus: true,
                                          textInputAction:
                                              TextInputAction.newline,
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Column(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          IconButton.filled(
                                            onPressed: _saveEntry,
                                            icon: const Icon(Icons.check),
                                            tooltip: t(context, 'save_changes'),
                                          ),
                                          const SizedBox(height: 4),
                                          IconButton(
                                            onPressed: _resetForm,
                                            icon: const Icon(Icons.close),
                                            tooltip: t(context, 'cancel'),
                                            style: IconButton.styleFrom(
                                              foregroundColor: Theme.of(
                                                context,
                                              ).colorScheme.error,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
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
                                        onPressed: () => _editEntry(entry),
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

  Widget _buildThinkingSlider(BuildContext context, bool isEditable) {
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
                    value: _thinkingFocusValue,
                    onChanged: isEditable
                        ? (value) {
                            setState(() {
                              _thinkingFocusValue = value;
                            });
                          }
                        : null,
                    onChangeEnd: isEditable
                        ? (value) {
                            _saveThinkingFocus();
                          }
                        : null,
                    divisions: 10,
                    label: _getSliderLabel(_thinkingFocusValue),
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
                _getSliderLabel(_thinkingFocusValue),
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

  String _getSliderLabel(double value) {
    if (value == 0.0) return t(context, 'slider_completely_self');
    if (value <= 0.2) return t(context, 'slider_mostly_self');
    if (value < 0.5) return t(context, 'slider_leaning_self');
    if (value == 0.5) return t(context, 'slider_balanced');
    if (value < 0.8) return t(context, 'slider_leaning_others');
    if (value < 1.0) return t(context, 'slider_mostly_others');
    return t(context, 'slider_completely_others');
  }

  void _confirmDelete(ReflectionEntry entry) {
    if (!_isToday) return;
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
