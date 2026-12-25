import 'package:material_ui/material_ui.dart';
import '../models/person.dart';
import '../../shared/localizations.dart';
import '../../shared/widgets/app_dialogs.dart';
import '../../shared/widgets/labelled_text.dart';
import '../../shared/widgets/app_fields.dart';

/// Add/edit dialog for a [Person] on the 8th Step board.
class PersonEditDialog extends StatefulWidget {
  final Person? person;
  final Function(
    String name,
    String? amends,
    ColumnType column,
    bool amendsDone,
  )
  onSave;
  final VoidCallback? onDelete;

  const PersonEditDialog({
    super.key,
    this.person,
    required this.onSave,
    this.onDelete,
  });

  @override
  State<PersonEditDialog> createState() => _PersonEditDialogState();
}

class _PersonEditDialogState extends State<PersonEditDialog> {
  final _formKey = GlobalKey<FormState>();
  late String _name;
  late String? _amends;
  late ColumnType _column;
  late bool _amendsDone;

  @override
  void initState() {
    super.initState();
    _name = widget.person?.name ?? '';
    _amends = widget.person?.amends ?? '';
    _column = widget.person?.column ?? ColumnType.yes;
    _amendsDone = widget.person?.amendsDone ?? false;
  }

  @override
  Widget build(BuildContext context) {
    final yes = t(context, 'eighth_step_yes');
    final no = t(context, 'eighth_step_no');
    return Form(
      key: _formKey,
      child: EditDialog(
        title: t(context, widget.person == null ? 'add_person' : 'edit_person'),
        onSave: _saveForm,
        onDelete: widget.person != null && widget.onDelete != null
            ? () {
                Navigator.of(context).pop();
                _askToDelete();
              }
            : null,
        children: [
          AppTextField(
            initialValue: _name,
            label: t(context, 'person_name'),
            validator: (value) => value == null || value.trim().isEmpty
                ? t(context, 'person_name_required')
                : null,
            onSaved: (value) => _name = value!.trim(),
          ),
          const SizedBox(height: 16),
          AppTextField(
            initialValue: _amends,
            label: t(context, 'amends_needed'),
            hint: t(context, 'optional'),
            onSaved: (value) => _amends = value,
            minLines: 3,
            maxLines: 3,
          ),
          const SizedBox(height: 16),
          ChoiceField(
            label: t(context, 'column'),
            value: _column,
            choices: [
              Choice(ColumnType.yes, yes),
              Choice(ColumnType.no, no),
              Choice(ColumnType.maybe, t(context, 'eighth_step_maybe')),
            ],
            onChanged: (value) => setState(() => _column = value!),
          ),
          const SizedBox(height: 16),
          FieldLabel(t(context, 'amends_done_question')),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: [
              for (final (label, isDone) in [(yes, true), (no, false)])
                ChoiceChip(
                  label: Text(label),
                  selected: _amendsDone == isDone,
                  onSelected: (_) => setState(() => _amendsDone = isDone),
                ),
            ],
          ),
        ],
      ),
    );
  }

  void _saveForm() {
    if (_formKey.currentState!.validate()) {
      _formKey.currentState!.save();
      widget.onSave(_name, _amends, _column, _amendsDone);
      Navigator.of(context).pop();
    }
  }

  Future<void> _askToDelete() async {
    // This dialog is gone when the question is answered.
    final onDelete = widget.onDelete;
    final confirmed = await askToConfirm(
      context,
      title: t(context, 'delete_person'),
      content: Text(t(context, 'confirm_delete_person')),
      action: t(context, 'delete'),
      style: ConfirmStyle.delete,
    );
    if (confirmed == true) onDelete?.call();
  }
}
