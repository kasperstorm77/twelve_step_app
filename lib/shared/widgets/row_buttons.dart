import 'package:material_ui/material_ui.dart';

import '../localizations.dart';

/// The pencil on a card. It is disabled when [onPressed] is null.
class EditButton extends StatelessWidget {
  const EditButton({super.key, required this.onPressed});

  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => IconButton(
    icon: const Icon(Icons.edit, size: 20),
    tooltip: t(context, 'edit'),
    onPressed: onPressed,
    visualDensity: VisualDensity.compact,
  );
}

/// The bin on a card.
class DeleteButton extends StatelessWidget {
  const DeleteButton({super.key, required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => IconButton(
    icon: Icon(Icons.delete, size: 20),
    color: Theme.of(context).colorScheme.error,
    tooltip: t(context, 'delete'),
    onPressed: onPressed,
    visualDensity: VisualDensity.compact,
  );
}

/// What a row in a list that can be reordered is dragged by.
class DragHandle extends StatelessWidget {
  const DragHandle({super.key, required this.index});

  final int index;

  @override
  Widget build(BuildContext context) => ReorderableDragStartListener(
    index: index,
    child: Padding(
      padding: const EdgeInsets.all(8),
      child: Icon(
        Icons.drag_handle,
        color: Theme.of(context).colorScheme.outline,
      ),
    ),
  );
}
