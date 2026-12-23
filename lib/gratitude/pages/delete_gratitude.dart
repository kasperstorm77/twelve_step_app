import 'package:material_ui/material_ui.dart';
import 'package:hive_flutter/hive_flutter.dart';

import '../../shared/localizations.dart';
import '../models/gratitude_entry.dart';
import '../services/gratitude_service.dart';

/// Deletes [entry] when the person says yes.
Future<void> confirmAndDeleteGratitude(
  BuildContext context,
  GratitudeEntry entry,
) async {
  if (!entry.canDelete) return;

  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(
        t(context, 'gratitude_delete_title'),
        style: Theme.of(
          context,
        ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
      ),
      content: Text(t(context, 'gratitude_delete_confirm')),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(t(context, 'cancel')),
        ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(true),
          style: TextButton.styleFrom(foregroundColor: Colors.red),
          child: Text(t(context, 'delete')),
        ),
      ],
    ),
  );
  if (confirmed != true) return;

  final box = Hive.box<GratitudeEntry>('gratitude_box');
  final index = box.values.toList().indexOf(entry);
  if (index >= 0) await GratitudeService().deleteEntry(box, index);
}
