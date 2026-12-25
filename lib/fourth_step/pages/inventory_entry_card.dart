import 'package:material_ui/material_ui.dart';

import '../../shared/localizations.dart';
import '../../shared/widgets/app_card.dart';
import '../../shared/widgets/labelled_text.dart';
import '../../shared/widgets/row_buttons.dart';
import '../../shared/widgets/show_more_link.dart';
import '../models/inventory_entry.dart';
import 'inventory_category_texts.dart';

/// An entry in the list. The compact view shows one line of the first two
/// fields until the person opens it.
class InventoryEntryCard extends StatelessWidget {
  const InventoryEntryCard({
    super.key,
    required this.entry,
    required this.index,
    required this.iAmNames,
    required this.isCompact,
    required this.isExpanded,
    required this.onToggleExpanded,
    required this.onEdit,
    required this.onDelete,
  });

  final InventoryEntry entry;

  /// Its place in the list, for the drag handle.
  final int index;
  final List<String> iAmNames;
  final bool isCompact;
  final bool isExpanded;
  final VoidCallback onToggleExpanded;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final category = entry.effectiveCategory;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(category.icon, size: 20, color: theme.colorScheme.primary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  t(context, category.nameKey),
                  style: theme.textTheme.labelLarge,
                ),
              ),
              DragHandle(index: index),
            ],
          ),
          if (isCompact && !isExpanded)
            for (final (heading, text) in [
              (category.compactField1Key, entry.safeResentment),
              (category.compactField2Key, entry.safeReason),
            ])
              _line(context, heading, text)
          else
            for (final (heading, text) in [
              (category.field1Key, entry.safeResentment),
              if (iAmNames.isNotEmpty) ('i_am', iAmNames.join(', ')),
              (category.field2Key, entry.safeReason),
              ('affects_my', entry.safeAffect),
              ('my_part', entry.safePart),
              ('shortcoming_field', entry.safeDefect),
            ])
              Padding(
                padding: EdgeInsets.only(top: text.isEmpty ? 0 : 4),
                child: LabelledText(label: t(context, heading), text: text),
              ),
          Row(
            children: [
              if (isCompact)
                ShowMoreLink(isExpanded: isExpanded, onTap: onToggleExpanded),
              const Spacer(),
              EditButton(onPressed: onEdit),
              DeleteButton(onPressed: onDelete),
            ],
          ),
        ],
      ),
    );
  }

  Widget _line(BuildContext context, String heading, String text) {
    if (text.trim().isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Row(
        children: [
          FieldLabel(t(context, heading).trim()),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              text.trim(),
              style: Theme.of(context).textTheme.bodyMedium,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}
