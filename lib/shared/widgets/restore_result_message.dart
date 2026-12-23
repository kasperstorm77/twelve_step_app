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
  // The restore can change the language of the app, so each text is looked up
  // when it is drawn.
  void show(String Function(BuildContext) text, int seconds) =>
      messenger.showSnackBar(
        SnackBar(
          content: Builder(builder: (context) => Text(text(context))),
          duration: Duration(seconds: seconds),
        ),
      );

  // The one outcome that may leave old and new data mixed.
  if (result.rollbackFailed) {
    show((context) => t(context, 'fetch_incomplete'), 10);
    return;
  }
  if (!result.success) {
    show((context) => '${t(context, failedKey)}: ${result.error}', 6);
    return;
  }

  final counts = result.counts;
  show((context) {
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
    return text;
  }, 4);
  if (counts.skippedRecords > 0) {
    show(
      (context) => t(
        context,
        'import_skipped_records',
      ).replaceFirst('%count%', '${counts.skippedRecords}'),
      5,
    );
  }
}
