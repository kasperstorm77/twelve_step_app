import 'package:material_ui/material_ui.dart';

import '../localizations.dart';
import '../utils/app_theme.dart';

/// How the button that says yes looks.
enum ConfirmStyle {
  /// Nothing is lost.
  plain,

  /// One thing is deleted.
  delete,

  /// Something begins again or is replaced.
  replace,

  /// Much is lost.
  danger,
}

/// Asks a question with two answers. The one component for it.
///
/// True for [action], false for [cancel] (the word "Cancel" when null), and null
/// when the person closed it without an answer, which [mustAnswer] prevents.
/// The page that asked can be gone by then: look before you use its context.
Future<bool?> askToConfirm(
  BuildContext context, {
  required String title,
  required Widget content,
  required String action,
  String? cancel,
  ConfirmStyle style = ConfirmStyle.plain,
  bool mustAnswer = false,
}) => showDialog<bool>(
  context: context,
  barrierDismissible: !mustAnswer,
  builder: (dialogContext) {
    void answer(bool yes) => Navigator.of(dialogContext).pop(yes);

    return PopScope(
      canPop: !mustAnswer, // The back button is no answer
      child: AlertDialog(
        title: Text(title),
        content: SingleChildScrollView(child: content),
        actions: [
          TextButton(
            onPressed: () => answer(false),
            child: Text(cancel ?? t(dialogContext, 'cancel')),
          ),
          if (style == ConfirmStyle.delete)
            TextButton(
              onPressed: () => answer(true),
              style: TextButton.styleFrom(
                foregroundColor: Theme.of(dialogContext).colorScheme.error,
              ),
              child: Text(action),
            )
          else
            ElevatedButton(
              onPressed: () => answer(true),
              style: switch (style) {
                ConfirmStyle.replace => filledWith(warnColor),
                ConfirmStyle.danger => filledWith(badColor),
                _ => null,
              },
              child: Text(action),
            ),
        ],
      ),
    );
  },
);

/// Tells something that needs no answer. The one component for it.
Future<void> showMessage(
  BuildContext context, {
  required String title,
  IconData? icon,
  required Widget content,
}) => showDialog<void>(
  context: context,
  builder: (_) => CloseDialog(
    title: title,
    icon: icon,
    content: SingleChildScrollView(child: content),
  ),
);

/// A window with nothing to save, only to close: a message, or a list to pick
/// from.
class CloseDialog extends StatelessWidget {
  const CloseDialog({
    super.key,
    required this.title,
    this.icon,
    required this.content,
  });

  final String title;
  final IconData? icon;
  final Widget content;

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: icon == null
        ? Text(title)
        : Row(
            children: [
              Icon(
                icon,
                size: 20,
                color: Theme.of(context).colorScheme.primary,
              ),
              const SizedBox(width: 8),
              Expanded(child: Text(title)),
            ],
          ),
    content: SizedBox(width: double.maxFinite, child: content),
    actions: [
      TextButton(
        onPressed: () => Navigator.of(context).pop(),
        child: Text(t(context, 'close')),
      ),
    ],
  );
}

/// The window in which one thing is added or changed. The one component for it.
class EditDialog extends StatelessWidget {
  const EditDialog({
    super.key,
    required this.title,
    required this.children,
    required this.onSave,
    this.onDelete,
  });

  final String title;

  /// The fields, each over the full width.
  final List<Widget> children;

  /// Saves and closes. The button is grey when null.
  final VoidCallback? onSave;

  /// Asks first. There is no such button when null.
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(title),
    content: SizedBox(
      width: double.maxFinite,
      child: SingleChildScrollView(
        // The name of the first field sits on its frame.
        padding: const EdgeInsets.only(top: 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: children,
        ),
      ),
    ),
    actions: [
      if (onDelete != null)
        TextButton(
          onPressed: onDelete,
          style: TextButton.styleFrom(
            foregroundColor: Theme.of(context).colorScheme.error,
          ),
          child: Text(t(context, 'delete')),
        ),
      TextButton(
        onPressed: () => Navigator.of(context).pop(),
        child: Text(t(context, 'cancel')),
      ),
      ElevatedButton(onPressed: onSave, child: Text(t(context, 'save'))),
    ],
  );
}
