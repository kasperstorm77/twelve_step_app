import 'package:material_ui/material_ui.dart';

import 'app_dialogs.dart';
import 'fitted_text.dart';

InputDecoration _decoration({
  String? label,
  String? hint,
  String? error,
  Widget? prefixIcon,
  Widget? suffixIcon,
  bool isDense = false,
  bool isOneLine = true,
}) => InputDecoration(
  label: label == null ? null : FittedText(label),
  // In a field of one line it gets smaller, elsewhere it takes more lines.
  hint: hint == null || !isOneLine ? null : FittedText(hint),
  hintText: isOneLine ? null : hint,
  hintMaxLines: 5,
  errorText: error,
  errorMaxLines: 3,
  prefixIcon: prefixIcon,
  suffixIcon: suffixIcon,
  isDense: isDense,
  alignLabelWithHint: !isOneLine,
  border: const OutlineInputBorder(),
);

/// A field to write in. The one component for it.
class AppTextField extends StatelessWidget {
  const AppTextField({
    super.key,
    this.label,
    this.hint,
    this.help,
    this.error,
    this.controller,
    this.initialValue,
    this.focusNode,
    this.minLines = 1,
    this.maxLines = 1,
    this.isNumber = false,
    this.startsWithCapital = false,
    this.autofocus = false,
    this.isDense = false,
    this.prefixIcon,
    this.suffixIcon,
    this.validator,
    this.onSaved,
    this.onChanged,
    this.onSubmitted,
  });

  final String? label;
  final String? hint;

  /// What a question mark in the field explains.
  final String? help;

  /// What is wrong with the text. [validator] says it too, in a [Form].
  final String? error;

  final TextEditingController? controller;
  final String? initialValue;
  final FocusNode? focusNode;

  /// The field grows from [minLines] to [maxLines], without end when null.
  final int minLines;
  final int? maxLines;

  final bool isNumber;
  final bool startsWithCapital;
  final bool autofocus;
  final bool isDense;
  final Widget? prefixIcon;
  final Widget? suffixIcon;
  final FormFieldValidator<String>? validator;
  final FormFieldSetter<String>? onSaved;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;

  @override
  Widget build(BuildContext context) {
    final help = this.help;
    return TextFormField(
      controller: controller,
      initialValue: initialValue,
      focusNode: focusNode,
      minLines: minLines,
      maxLines: maxLines,
      autofocus: autofocus,
      keyboardType: isNumber
          ? TextInputType.number
          : maxLines == 1
          ? null
          : TextInputType.multiline,
      textCapitalization: startsWithCapital
          ? TextCapitalization.sentences
          : TextCapitalization.none,
      decoration: _decoration(
        label: label,
        hint: hint,
        error: error,
        isDense: isDense,
        isOneLine: maxLines == 1,
        prefixIcon: prefixIcon,
        suffixIcon: help == null
            ? suffixIcon
            : IconButton(
                icon: const Icon(Icons.help_outline, size: 20),
                onPressed: () => showMessage(
                  context,
                  title: label ?? '',
                  content: Text(help),
                ),
              ),
      ),
      validator: validator,
      onSaved: onSaved,
      onChanged: onChanged,
      onFieldSubmitted: onSubmitted,
    );
  }
}

/// One of the answers in a [ChoiceField].
class Choice<T> {
  const Choice(this.value, this.label, {this.icon, this.isEnabled = true});

  final T? value;
  final String label;
  final IconData? icon;
  final bool isEnabled;
}

/// A field that opens a list to choose from. The one component for it.
class ChoiceField<T> extends StatelessWidget {
  const ChoiceField({
    super.key,
    this.label,
    this.value,
    required this.choices,
    required this.onChanged,
  });

  final String? label;
  final T? value;
  final List<Choice<T>> choices;
  final ValueChanged<T?> onChanged;

  @override
  Widget build(BuildContext context) {
    Widget row(Choice<T> choice, Widget text) => Row(
      children: [
        if (choice.icon != null) ...[
          Icon(
            choice.icon,
            size: 20,
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
          const SizedBox(width: 12),
        ],
        Expanded(child: text),
      ],
    );

    return DropdownButtonFormField<T>(
      initialValue: value,
      isExpanded: true,
      style: Theme.of(context).textTheme.bodyLarge,
      decoration: _decoration(label: label),
      // The field has one line; the open list shows the whole of each answer.
      selectedItemBuilder: (_) => [
        for (final choice in choices) row(choice, FittedText(choice.label)),
      ],
      items: [
        for (final choice in choices)
          DropdownMenuItem(
            value: choice.value,
            enabled: choice.isEnabled,
            child: row(choice, Text(choice.label)),
          ),
      ],
      onChanged: onChanged,
    );
  }
}

/// A setting that is on or off, over the full width of what it is in.
class SwitchRow extends StatelessWidget {
  const SwitchRow({
    super.key,
    required this.title,
    this.description,
    required this.value,
    required this.onChanged,
  });

  final String title;
  final String? description;
  final bool value;

  /// The switch cannot be moved when null.
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    final description = this.description;
    return SwitchListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(title),
      subtitle: description == null ? null : Text(description),
      value: value,
      onChanged: onChanged,
    );
  }
}
