import 'package:material_ui/material_ui.dart';

import '../localizations.dart';

/// Opens and closes the rest of a card.
class ShowMoreLink extends StatelessWidget {
  const ShowMoreLink({
    super.key,
    required this.isExpanded,
    required this.onTap,
  });

  final bool isExpanded;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return GestureDetector(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.only(top: 4),
        child: Text(
          t(context, isExpanded ? 'show_less' : 'show_more'),
          style: theme.textTheme.bodySmall?.copyWith(
            fontStyle: FontStyle.italic,
            color: theme.colorScheme.primary,
          ),
        ),
      ),
    );
  }
}
