import 'package:material_ui/material_ui.dart';

import '../localizations.dart';
import '../services/all_apps_drive_service.dart';
import '../services/backup_restore_service.dart';
import 'drive_error_text.dart';
import 'restore_result_message.dart';
import 'app_dialogs.dart';
import 'notice.dart';

Future<bool>? _open;

/// Asks whether to fetch the newer data found on Drive, and does it.
///
/// Uploads are blocked while this is open. They are released when the person
/// keeps the data on the device or when the newer data is in place. After a
/// fetch that failed they stay blocked: the device still holds the older data,
/// and an upload would make it the newest backup. The next start asks again.
///
/// Returns true when the data on the device was replaced. The question is on
/// the screen once, however many ask for it.
Future<bool> showNewerDataPrompt(
  BuildContext context, {
  Future<String?> Function() downloadNewest = _downloadNewestBackup,
}) => _open ??= _ask(context, downloadNewest).whenComplete(() => _open = null);

Future<bool> _ask(
  BuildContext context,
  Future<String?> Function() downloadNewest,
) async {
  final messenger = ScaffoldMessenger.of(context);
  final shouldFetch = await askToConfirm(
    context,
    title: t(context, 'newer_data_available'),
    content: Text(t(context, 'newer_data_prompt')),
    action: t(context, 'fetch'),
    cancel: t(context, 'keep_local'),
    mustAnswer: true,
  );

  final drive = AllAppsDriveService.instance;
  if (shouldFetch == false) await drive.keepLocalData();
  if (shouldFetch != true) return false;

  void show(String key, {int seconds = 4, Object? error}) =>
      showNotice(messenger, (context) {
        final why = error == null ? '' : ': ${driveErrorText(context, error)}';
        return '${t(context, key)}$why';
      }, seconds: seconds);

  show('fetching_data', seconds: 2);
  try {
    final content = await downloadNewest();
    if (content == null) {
      show('fetch_failed');
      return false;
    }
    final result = await BackupRestoreService.restoreFromJsonString(
      content,
      from: RestoredFrom.newestInDrive,
    );
    showRestoreResult(messenger, result);
    return result.success;
  } catch (e) {
    show('fetch_failed', error: e);
    return false;
  }
}

/// Whether an upload the person asked for may go ahead. Throws when Drive
/// could not be asked.
///
/// While Drive has newer data the older data on this device would become the
/// newest backup, so the question is asked first. After a fetch there is
/// nothing to upload.
Future<bool> mayUploadNow(
  BuildContext context, {
  Future<String?> Function() downloadNewest = _downloadNewestBackup,
}) async {
  final drive = AllAppsDriveService.instance;
  if (await drive.checkDrive()) return true;
  if (!context.mounted) return false;
  final replaced = await showNewerDataPrompt(
    context,
    downloadNewest: downloadNewest,
  );
  return !replaced && !drive.uploadsBlocked;
}

/// The newest backup on Drive, or null when it is gone. The prompt is only
/// shown when Drive has one, so nothing found is a failure too.
Future<String?> _downloadNewestBackup() async {
  final drive = AllAppsDriveService.instance;
  final backups = await drive.listAvailableBackups();
  return backups.isEmpty ? null : drive.downloadBackup(backups.first);
}
