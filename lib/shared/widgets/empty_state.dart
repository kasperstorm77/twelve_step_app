import 'package:material_ui/material_ui.dart';

import 'fitted_text.dart';

/// What a page or a list shows when it has nothing: an icon, what is missing,
/// and in [hint] how to change it. The one component for it.
class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.text,
    this.hint,
  });

  final IconData icon;
  final String text;
  final String? hint;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = theme.colorScheme.onSurfaceVariant;
    final hint = this.hint;
    return Center(
      // Scrolls where a calendar or a phone on its side leaves little height.
      child: SingleChildScrollView(
        primary: false,
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 64, color: color.withValues(alpha: 0.5)),
            const SizedBox(height: 16),
            WholeWordsText(
              text,
              style: theme.textTheme.bodyLarge?.copyWith(color: color),
              textAlign: TextAlign.center,
            ),
            if (hint != null) ...[
              const SizedBox(height: 8),
              WholeWordsText(
                hint,
                style: theme.textTheme.bodyMedium?.copyWith(color: color),
                textAlign: TextAlign.center,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
