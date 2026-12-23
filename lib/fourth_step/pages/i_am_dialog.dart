import 'package:material_ui/material_ui.dart';

import '../../shared/localizations.dart';
import '../models/i_am_definition.dart';
import '../services/i_am_service.dart';

/// Asks for a new "I Am", or for changes to [definition]. Returns what to save,
/// or null when the person cancels.
Future<IAmDefinition?> showIAmDialog(
  BuildContext context, {
  IAmDefinition? definition,
}) => showDialog<IAmDefinition>(
  context: context,
  // A tap beside the dialog would throw the typed text away.
  barrierDismissible: false,
  builder: (_) => _IAmDialog(definition: definition),
);

class _IAmDialog extends StatefulWidget {
  const _IAmDialog({this.definition});

  final IAmDefinition? definition;

  @override
  State<_IAmDialog> createState() => _IAmDialogState();
}

class _IAmDialogState extends State<_IAmDialog> {
  late final _nameController = TextEditingController(
    text: widget.definition?.name,
  );
  late final _reasonController = TextEditingController(
    text: widget.definition?.reasonToExist,
  );

  @override
  void dispose() {
    _nameController.dispose();
    _reasonController.dispose();
    super.dispose();
  }

  void _save() {
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(t(context, 'i_am_name_required'))));
      return;
    }
    final reason = _reasonController.text.trim();
    Navigator.of(context).pop(
      IAmDefinition(
        id: widget.definition?.id ?? IAmService().generateId(),
        name: name,
        reasonToExist: reason.isEmpty ? null : reason,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(
        t(context, widget.definition == null ? 'add_i_am' : 'edit_i_am'),
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _nameController,
              decoration: InputDecoration(
                labelText: t(context, 'i_am_name'),
                border: const OutlineInputBorder(),
              ),
              autofocus: true,
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _reasonController,
              decoration: InputDecoration(
                labelText: t(context, 'reason_to_exist_optional'),
                border: const OutlineInputBorder(),
              ),
              minLines: 1,
              maxLines: null,
              keyboardType: TextInputType.multiline,
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(t(context, 'cancel')),
        ),
        ElevatedButton(
          onPressed: _save,
          child: Text(t(context, 'save_changes')),
        ),
      ],
    );
  }
}
