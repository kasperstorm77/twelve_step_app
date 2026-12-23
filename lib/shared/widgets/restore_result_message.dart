import 'package:material_ui/material_ui.dart';

import '../localizations.dart';
import '../services/backup_restore_service.dart';

/// Tells the person how a restore, a fetch or an import went: what came in,
/// what could not be read, or that it failed. [failedKey] names what failed.
void showRestoreResult(
  ScaffoldMessengerState messenger,
  RestoreResult result, {
  String failedKey = 'fetch_failed',
}) {
  if (!messenger.mounted) return;
  final context = messenger.context;
  void show(String text, int seconds) => messenger.showSnackBar(
    SnackBar(
      content: Text(text),
      duration: Duration(seconds: seconds),
    ),
  );

  // The one outcome that may leave old and new data mixed.
  if (result.rollbackFailed) {
    show(t(context, 'fetch_incomplete'), 10);
    return;
  }
  if (!result.success) {
    show('${t(context, failedKey)}: ${result.error}', 6);
    return;
  }

  final counts = result.counts;
  var text = t(context, 'fetch_success_count');
  for (final (name, count) in [
    ('entries', counts.entries),
    ('iams', counts.iAmDefinitions),
    ('people', counts.people),
    ('reflections', counts.reflections),
    ('gratitude', counts.gratitude),
    ('agnosticism', counts.agnosticism),
    ('ritualItems', counts.morningRitualItems),
    ('ritualEntries', counts.morningRitualEntries),
    ('notifications', counts.notifications),
  ]) {
    text = text.replaceFirst('%$name%', '$count');
  }
  show(text, 4);
  if (counts.skippedRecords > 0) {
    show(
      t(
        context,
        'import_skipped_records',
      ).replaceFirst('%count%', '${counts.skippedRecords}'),
      5,
    );
  }
}
