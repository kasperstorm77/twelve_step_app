import 'package:material_ui/material_ui.dart';

import 'fitted_text.dart';

enum _Look { main, outlined, text }

/// A button with words on it. The one component for it.
///
/// [AppButton] is what a page is for, [AppButton.outlined] something else one can
/// do there, and [AppButton.text] the way out or a link.
class AppButton extends StatelessWidget {
  const AppButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.color,
    this.isOneLine = false,
  }) : _look = _Look.main;

  const AppButton.outlined({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.color,
    this.isOneLine = false,
  }) : _look = _Look.outlined;

  const AppButton.text({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.color,
    this.isOneLine = false,
  }) : _look = _Look.text;

  final String label;

  /// The button is grey when null.
  final VoidCallback? onPressed;
  final IconData? icon;

  /// Only where it means something: good, warning or bad. It fills the main
  /// button, and colours the words of the other two.
  final Color? color;

  /// Makes the words smaller instead of taking a second line, for buttons side
  /// by side.
  final bool isOneLine;

  final _Look _look;

  @override
  Widget build(BuildContext context) {
    final words = isOneLine
        ? FittedText(label, alignment: Alignment.center)
        : Text(label, textAlign: TextAlign.center);
    final icon = this.icon == null ? null : Icon(this.icon);
    final color = this.color;
    return switch (_look) {
      _Look.main => ElevatedButton.icon(
        onPressed: onPressed,
        icon: icon,
        label: words,
        style: color == null
            ? null
            : ElevatedButton.styleFrom(
                backgroundColor: color,
                foregroundColor: Colors.white,
              ),
      ),
      _Look.outlined => OutlinedButton.icon(
        onPressed: onPressed,
        icon: icon,
        label: words,
        style: OutlinedButton.styleFrom(foregroundColor: color),
      ),
      _Look.text => TextButton.icon(
        onPressed: onPressed,
        icon: icon,
        label: words,
        style: TextButton.styleFrom(foregroundColor: color),
      ),
    };
  }
}

/// The round + in the corner of a page with a list. The page keeps
/// `belowAddButton` free under its last card.
class AddButton extends StatelessWidget {
  const AddButton({super.key, required this.name, required this.onPressed});

  /// What it adds, for a long press and a screen reader.
  final String name;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => FloatingActionButton(
    onPressed: onPressed,
    tooltip: name,
    child: const Icon(Icons.add),
  );
}

/// The small one beside a field: adds or saves what is written in it. It has
/// the colours of [AddButton].
class RoundButton extends StatelessWidget {
  const RoundButton({
    super.key,
    required this.icon,
    required this.name,
    required this.onPressed,
  });

  final IconData icon;

  /// What it does, for a long press and a screen reader.
  final String name;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return IconButton.filled(
      onPressed: onPressed,
      icon: Icon(icon),
      tooltip: name,
      style: IconButton.styleFrom(
        backgroundColor: colors.primaryContainer,
        foregroundColor: colors.onPrimaryContainer,
      ),
    );
  }
}
