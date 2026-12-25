import 'package:material_ui/material_ui.dart';

import '../../shared/localizations.dart';
import '../models/i_am_definition.dart';
import '../services/i_am_service.dart';
import '../../shared/widgets/app_dialogs.dart';
import '../../shared/widgets/app_fields.dart';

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

  bool _isNameMissing = false;

  void _save() {
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      setState(() => _isNameMissing = true);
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
    return EditDialog(
      title: t(context, widget.definition == null ? 'add_i_am' : 'edit_i_am'),
      onSave: _save,
      children: [
        AppTextField(
          controller: _nameController,
          label: t(context, 'i_am_name'),
          error: _isNameMissing ? t(context, 'i_am_name_required') : null,
          onChanged: (_) => setState(() => _isNameMissing = false),
          autofocus: true,
        ),
        const SizedBox(height: 16),
        AppTextField(
          controller: _reasonController,
          label: t(context, 'reason_to_exist_optional'),
          maxLines: null,
        ),
      ],
    );
  }
}
