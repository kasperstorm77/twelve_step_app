import 'package:material_ui/material_ui.dart';
import 'package:hive_flutter/hive_flutter.dart';
import '../models/person.dart';
import '../services/person_service.dart';
import '../../shared/localizations.dart';
import '../../shared/widgets/tool_page.dart';
import '../../shared/models/app_entry.dart';
import 'person_edit_dialog.dart';
import '../../shared/widgets/badges.dart';
import '../../shared/widgets/fitted_text.dart';
import '../../shared/utils/app_theme.dart';
import '../../shared/widgets/app_buttons.dart';

class EighthStepHome extends StatefulWidget {
  const EighthStepHome({super.key});

  @override
  State<EighthStepHome> createState() => _EighthStepHomeState();
}

class _EighthStepHomeState extends State<EighthStepHome> {
  void _showEditPersonDialog(String internalId) {
    final person = PersonService.getPersonById(internalId);
    if (person == null) return;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => PersonEditDialog(
        person: person,
        onSave: (name, amends, column, amendsDone) {
          final updatedPerson = person.copyWith(
            name: name,
            amends: amends,
            column: column,
            amendsDone: amendsDone,
          );
          PersonService.updatePerson(updatedPerson);
        },
        onDelete: () {
          PersonService.deletePerson(person.internalId);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ToolPage(
      title: t(context, 'eighth_step_title'),
      appId: AvailableApps.eighthStepAmends,
      onDataManagementClosed: () => setState(() {}),
      body: EighthStepMainTab(onViewPerson: _showEditPersonDialog),
      floatingActionButton: AddButton(
        name: t(context, 'add_person'),
        onPressed: () => _showAddPersonDialog(context),
      ),
    );
  }

  void _showAddPersonDialog(BuildContext context) {
    showDialog(
      context: context,
      // A tap beside the dialog would throw the typed text away.
      barrierDismissible: false,
      builder: (context) => PersonEditDialog(
        onSave: (name, amends, column, amendsDone) => PersonService.addPerson(
          Person(
            name: name,
            amends: amends,
            column: column,
            amendsDone: amendsDone,
          ),
        ),
      ),
    );
  }
}

class EighthStepMainTab extends StatelessWidget {
  final Function(String) onViewPerson;

  const EighthStepMainTab({super.key, required this.onViewPerson});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<Box<Person>>(
      valueListenable: Hive.box<Person>('people_box').listenable(),
      builder: (context, box, widget) {
        final yesPeople = PersonService.getPeopleByColumn(ColumnType.yes);
        final noPeople = PersonService.getPeopleByColumn(ColumnType.no);
        final maybePeople = PersonService.getPeopleByColumn(ColumnType.maybe);

        Widget buildColumnHeader(
          String label,
          int count, {
          bool isFirst = false,
        }) {
          return Expanded(
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surfaceContainerHighest,
                border: Border(
                  top: BorderSide(
                    color: Theme.of(
                      context,
                    ).colorScheme.outline.withValues(alpha: 0.3),
                  ),
                  bottom: BorderSide(
                    color: Theme.of(
                      context,
                    ).colorScheme.outline.withValues(alpha: 0.3),
                  ),
                  left: isFirst
                      ? BorderSide(
                          color: Theme.of(
                            context,
                          ).colorScheme.outline.withValues(alpha: 0.3),
                        )
                      : BorderSide.none,
                  right: BorderSide(
                    color: Theme.of(
                      context,
                    ).colorScheme.outline.withValues(alpha: 0.3),
                  ),
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Flexible(
                    child: FittedText(
                      label,
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  CountBadge(count),
                ],
              ),
            ),
          );
        }

        Widget buildColumnContent(List<Person> items, ColumnType columnType) {
          return Expanded(
            child: _DroppableColumn(
              items: items,
              columnType: columnType,
              onViewPerson: onViewPerson,
            ),
          );
        }

        return Column(
          children: [
            // Headers row - connected with straight corners, equally high
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  buildColumnHeader(
                    t(context, 'eighth_step_yes'),
                    yesPeople.length,
                    isFirst: true,
                  ),
                  buildColumnHeader(
                    t(context, 'eighth_step_no'),
                    noPeople.length,
                  ),
                  buildColumnHeader(
                    t(context, 'eighth_step_maybe'),
                    maybePeople.length,
                  ),
                ],
              ),
            ),
            // Content columns
            Expanded(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  buildColumnContent(yesPeople, ColumnType.yes),
                  buildColumnContent(noPeople, ColumnType.no),
                  buildColumnContent(maybePeople, ColumnType.maybe),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

/// A column that supports dropping items at specific positions
class _DroppableColumn extends StatefulWidget {
  final List<Person> items;
  final ColumnType columnType;
  final Function(String) onViewPerson;

  const _DroppableColumn({
    required this.items,
    required this.columnType,
    required this.onViewPerson,
  });

  @override
  State<_DroppableColumn> createState() => _DroppableColumnState();
}

class _DroppableColumnState extends State<_DroppableColumn> {
  int? _hoverIndex;
  final Map<int, GlobalKey> _itemKeys = {};
  final GlobalKey _listKey = GlobalKey();

  @override
  void didUpdateWidget(_DroppableColumn oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Clear keys when items change
    if (oldWidget.items.length != widget.items.length) {
      _itemKeys.clear();
    }
  }

  GlobalKey _getKeyForIndex(int index) {
    return _itemKeys.putIfAbsent(index, () => GlobalKey());
  }

  int _calculateDropIndex(Offset globalPosition) {
    final listRenderBox =
        _listKey.currentContext?.findRenderObject() as RenderBox?;
    if (listRenderBox == null) return widget.items.length;

    final localY = listRenderBox.globalToLocal(globalPosition).dy;

    // Find the item we're hovering over by checking actual rendered positions
    for (int i = 0; i < widget.items.length; i++) {
      final key = _itemKeys[i];
      if (key?.currentContext == null) continue;

      final itemRenderBox =
          key!.currentContext!.findRenderObject() as RenderBox?;
      if (itemRenderBox == null) continue;

      final itemPosition = itemRenderBox.localToGlobal(Offset.zero);
      final itemLocalY = listRenderBox.globalToLocal(itemPosition).dy;
      final itemHeight = itemRenderBox.size.height;
      final itemCenter = itemLocalY + itemHeight / 2;

      // If drag position is above the center of this item, insert before it
      if (localY < itemCenter) {
        return i;
      }
    }

    // If we're past all items, insert at the end
    return widget.items.length;
  }

  Future<void> _handleDrop(Person person, int insertIndex) async {
    // When dropping from a different column, the visual index maps directly
    // to the target column's items (since dragged item isn't in this column).
    // When dropping within the same column, we need to account for the fact
    // that the dragged item is still visually present but will be "moved".

    // For calculating sort order, we need the list WITHOUT the dragged person
    final columnPeopleWithoutDragged = widget.items
        .where((p) => p.internalId != person.internalId)
        .toList();

    // For same-column drags, we need to think in terms of the filtered list
    // The insertIndex is based on visual position including the dragged item
    int targetIndex = insertIndex;

    if (person.column == widget.columnType) {
      // Find original position in the visual list (which includes the dragged item)
      final originalIndex = widget.items.indexWhere(
        (p) => p.internalId == person.internalId,
      );

      // When dragging down (insertIndex > originalIndex), the visual indicator
      // is below where we'll actually insert in the filtered list
      // When dragging up (insertIndex < originalIndex), no adjustment needed
      if (originalIndex != -1 && insertIndex > originalIndex) {
        targetIndex = insertIndex - 1;
      }
    }

    // Clamp target index to valid range for the filtered list
    targetIndex = targetIndex.clamp(0, columnPeopleWithoutDragged.length);

    // Calculate new sort order based on position in filtered list
    int newSortOrder;

    if (columnPeopleWithoutDragged.isEmpty) {
      newSortOrder = 1000;
    } else if (targetIndex == 0) {
      // Insert at beginning - get sortOrder less than first item
      newSortOrder = columnPeopleWithoutDragged.first.sortOrder - 1000;
    } else if (targetIndex == columnPeopleWithoutDragged.length) {
      // Insert at end - get sortOrder greater than last item
      newSortOrder = columnPeopleWithoutDragged.last.sortOrder + 1000;
    } else {
      // Insert between two items - get sortOrder between them
      final before = columnPeopleWithoutDragged[targetIndex - 1].sortOrder;
      final after = columnPeopleWithoutDragged[targetIndex].sortOrder;
      final gap = after - before;

      if (gap <= 1) {
        await _renumberColumn(
          columnPeopleWithoutDragged..insert(targetIndex, person),
        );
        return;
      }
      newSortOrder = before + (gap ~/ 2);
    }

    await PersonService.updatePerson(
      person.copyWith(column: widget.columnType, sortOrder: newSortOrder),
    );
  }

  /// Gives [people], in this order, new numbers with room between them.
  Future<void> _renumberColumn(List<Person> people) async {
    for (final (i, person) in people.indexed) {
      final sortOrder = (i + 1) * 1000;
      if (person.sortOrder == sortOrder && person.column == widget.columnType) {
        continue;
      }
      await PersonService.updatePerson(
        person.copyWith(column: widget.columnType, sortOrder: sortOrder),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return DragTarget<Person>(
      onWillAcceptWithDetails: (details) => true,
      onLeave: (data) {
        setState(() => _hoverIndex = null);
      },
      onMove: (details) {
        final newIndex = _calculateDropIndex(details.offset);
        if (_hoverIndex != newIndex) {
          setState(() => _hoverIndex = newIndex);
        }
      },
      onAcceptWithDetails: (details) async {
        final insertIndex = _hoverIndex ?? widget.items.length;
        await _handleDrop(details.data, insertIndex);
        if (mounted) setState(() => _hoverIndex = null);
      },
      builder: (context, candidateData, rejectedData) {
        final isDraggingOver = candidateData.isNotEmpty;

        return Container(
          decoration: BoxDecoration(
            color: isDraggingOver
                ? Theme.of(context).colorScheme.primary.withValues(alpha: 0.04)
                : null,
          ),
          child: ListView(
            key: _listKey,
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
            children: [
              // Build items with drop indicators
              for (int i = 0; i <= widget.items.length; i++) ...[
                // Drop indicator before this position
                if (isDraggingOver && _hoverIndex == i) _DropIndicator(),
                // The actual item (if not past the end)
                if (i < widget.items.length)
                  Draggable<Person>(
                    data: widget.items[i],
                    feedback: Material(
                      elevation: 8,
                      borderRadius: BorderRadius.circular(4),
                      child: SizedBox(
                        width: MediaQuery.of(context).size.width / 3 - 24,
                        child: PersonCard(
                          person: widget.items[i],
                          onViewPerson: widget.onViewPerson,
                          isDragging: true,
                        ),
                      ),
                    ),
                    childWhenDragging: Opacity(
                      opacity: 0.3,
                      child: PersonCard(
                        key: _getKeyForIndex(i),
                        person: widget.items[i],
                        onViewPerson: widget.onViewPerson,
                      ),
                    ),
                    child: PersonCard(
                      key: _getKeyForIndex(i),
                      person: widget.items[i],
                      onViewPerson: widget.onViewPerson,
                    ),
                  ),
              ],
              SizedBox(
                height: MediaQuery.paddingOf(context).bottom + belowAddButton,
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Visual indicator showing where an item will be dropped
class _DropIndicator extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      height: 4,
      margin: const EdgeInsets.symmetric(vertical: 4, horizontal: 2),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.primary,
        borderRadius: BorderRadius.circular(2),
        boxShadow: [
          BoxShadow(
            color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.4),
            blurRadius: 4,
            spreadRadius: 1,
          ),
        ],
      ),
    );
  }
}

class PersonCard extends StatelessWidget {
  final Person person;
  final Function(String) onViewPerson;
  final bool isDragging;

  const PersonCard({
    super.key,
    required this.person,
    required this.onViewPerson,
    this.isDragging = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 3),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(4),
        border: Border.all(
          color: theme.colorScheme.outline.withValues(alpha: 0.3),
        ),
        boxShadow: isDragging
            ? [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.15),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ]
            : null,
      ),
      padding: const EdgeInsets.only(left: 8, top: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          // On its own line: a column is a third of the screen.
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: WholeWordsText(
              person.name,
              style: theme.textTheme.bodyMedium,
            ),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _button(
                context,
                name: 'edit',
                onTap: () => onViewPerson(person.internalId),
                alignment: Alignment.centerLeft,
                child: Icon(
                  Icons.visibility,
                  size: 20,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              _button(
                context,
                name: 'amends_done_question',
                isOn: person.amendsDone,
                onTap: () => PersonService.toggleAmendsDone(person.internalId),
                alignment: Alignment.center,
                child: Container(
                  padding: const EdgeInsets.all(2),
                  color: person.amendsDone ? goodColor : badColor,
                  child: Icon(
                    person.amendsDone ? Icons.check : Icons.remove,
                    color: Colors.white,
                    size: 16,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// Larger than what is seen of it, so that a finger hits it.
  Widget _button(
    BuildContext context, {
    required String name,
    bool? isOn,
    required VoidCallback onTap,
    required Alignment alignment,
    required Widget child,
  }) => Semantics(
    button: true,
    toggled: isOn,
    label: t(context, name),
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: SizedBox.square(
        dimension: 36,
        child: Align(alignment: alignment, child: child),
      ),
    ),
  );
}
