import 'package:material_ui/material_ui.dart';
import 'package:hive_flutter/hive_flutter.dart';

import '../../shared/localizations.dart';
import '../models/gratitude_entry.dart';
import '../services/gratitude_service.dart';
import '../../shared/widgets/app_dialogs.dart';

/// Deletes [entry] when the person says yes.
Future<void> confirmAndDeleteGratitude(
  BuildContext context,
  GratitudeEntry entry,
) async {
  if (!entry.canDelete) return;

  final confirmed = await askToConfirm(
    context,
    title: t(context, 'gratitude_delete_title'),
    content: Text(t(context, 'gratitude_delete_confirm')),
    action: t(context, 'delete'),
    style: ConfirmStyle.delete,
  );
  if (confirmed != true) return;

  final box = Hive.box<GratitudeEntry>('gratitude_box');
  final index = box.values.toList().indexOf(entry);
  if (index >= 0) await GratitudeService().deleteEntry(box, index);
}
