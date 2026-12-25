import 'package:material_ui/material_ui.dart';

/// Boxes side by side that are each on or off, as wide as the page: the days of
/// a reminder, or the kinds of entries in a list.
class ToggleBoxes<T> extends StatelessWidget {
  const ToggleBoxes({
    super.key,
    required this.values,
    required this.selected,
    required this.nameOf,
    this.iconOf,
    required this.onToggle,
  });

  final List<T> values;
  final Set<T> selected;

  /// Shown in the box, or on a long press when it has an icon.
  final String Function(T value) nameOf;
  final IconData Function(T value)? iconOf;
  final ValueChanged<T> onToggle;

  @override
  Widget build(BuildContext context) => Row(
    spacing: 4,
    children: [
      for (final value in values) Expanded(child: _box(context, value)),
    ],
  );

  Widget _box(BuildContext context, T value) {
    final colors = Theme.of(context).colorScheme;
    final isOn = selected.contains(value);
    final icon = iconOf?.call(value);
    final color = isOn ? colors.onPrimary : colors.onSurfaceVariant;
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(8),
      side: BorderSide(color: isOn ? colors.primary : colors.outline),
    );
    final box = Semantics(
      button: true,
      selected: isOn,
      child: Material(
        color: isOn ? colors.primary : colors.surfaceContainerHighest,
        shape: shape,
        child: InkWell(
          customBorder: shape,
          onTap: () => onToggle(value),
          child: Container(
            height: 40,
            padding: const EdgeInsets.symmetric(horizontal: 2),
            alignment: Alignment.center,
            child: icon != null
                ? Icon(icon, size: 20, color: color)
                : FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      nameOf(value),
                      style: Theme.of(
                        context,
                      ).textTheme.labelMedium?.copyWith(color: color),
                    ),
                  ),
          ),
        ),
      ),
    );
    return icon == null ? box : Tooltip(message: nameOf(value), child: box);
  }
}
