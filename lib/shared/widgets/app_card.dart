import 'package:material_ui/material_ui.dart';

/// The frame around one thing on a page. It is as wide as the page lets it be,
/// so all cards of a page have the same edges.
class AppCard extends StatelessWidget {
  const AppCard({
    super.key,
    required this.child,
    this.onTap,
    this.color,
    this.padding = const EdgeInsets.all(12),
  });

  final Widget child;
  final VoidCallback? onTap;

  /// Laid over the theme's own colour, so a pale one stays pale over the shadow.
  final Color? color;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    final content = Padding(padding: padding, child: child);
    final theme = Theme.of(context);
    final color = this.color;
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 6),
      clipBehavior: Clip.antiAlias,
      color: color == null
          ? null
          : Color.alphaBlend(color, theme.colorScheme.surfaceContainerLow),
      child: onTap == null ? content : InkWell(onTap: onTap, child: content),
    );
  }
}
