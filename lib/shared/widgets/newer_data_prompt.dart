import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../localizations.dart';
import '../services/all_apps_drive_service_impl.dart';
import '../services/backup_restore_service.dart';

/// Asks whether to fetch the newer data found on Drive, and does it.
///
/// Uploads are blocked while this is open. They are released when the person
/// keeps the local data or when the newer data is in place. After a fetch that
/// failed they stay blocked: the device still holds the older data, and an
/// upload would make it the newest backup. The next start asks again.
///
/// Returns true when the data on the device was replaced.
Future<bool> showNewerDataPrompt(
  BuildContext context, {
  Future<String?> Function() downloadNewest = _downloadNewestBackup,
}) async {
  // Everything that needs the context is read before the first wait.
  final messenger = ScaffoldMessenger.of(context);
  final fetchingText = t(context, 'fetching_data');
  final fetchFailedText = t(context, 'fetch_failed');
  final fetchIncompleteText = t(context, 'fetch_incomplete');
  final fetchSuccessText = t(context, 'fetch_success');

  final shouldFetch = await showDialog<bool>(
    context: context,
    barrierDismissible: false, // User must make a choice
    builder: (dialogContext) => AlertDialog(
      title: Text(t(dialogContext, 'newer_data_available')),
      content: Text(t(dialogContext, 'newer_data_prompt')),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(false),
          child: Text(t(dialogContext, 'keep_local')),
        ),
        ElevatedButton(
          onPressed: () => Navigator.of(dialogContext).pop(true),
          child: Text(t(dialogContext, 'fetch')),
        ),
      ],
    ),
  );

  if (shouldFetch != true) {
    AllAppsDriveService.instance.unblockUploads();
    return false;
  }

  void show(String text, {Duration duration = const Duration(seconds: 4)}) =>
      messenger.showSnackBar(SnackBar(content: Text(text), duration: duration));

  show(fetchingText, duration: const Duration(seconds: 2));

  try {
    final content = await downloadNewest();
    if (content == null) {
      show(fetchFailedText);
      return false;
    }

    final result = await BackupRestoreService.restoreFromJsonString(content);
    if (result.rollbackFailed) {
      show(fetchIncompleteText, duration: const Duration(seconds: 10));
      return false;
    }
    if (!result.success) {
      show('$fetchFailedText: ${result.error}');
      return false;
    }

    AllAppsDriveService.instance.unblockUploads();
    show(fetchSuccessText);
    return true;
  } catch (e) {
    if (kDebugMode) print('showNewerDataPrompt: fetch failed: $e');
    show('$fetchFailedText: $e');
    return false;
  }
}

/// Whether an upload the person asked for may go ahead.
///
/// While uploads are blocked the older data on this device would become the
/// newest backup, so the question is asked again first. After a fetch there is
/// nothing to upload.
Future<bool> mayUploadNow(
  BuildContext context, {
  Future<String?> Function() downloadNewest = _downloadNewestBackup,
}) async {
  final drive = AllAppsDriveService.instance;
  if (!drive.uploadsBlocked) return true;
  final replaced = await showNewerDataPrompt(
    context,
    downloadNewest: downloadNewest,
  );
  return !replaced && !drive.uploadsBlocked;
}

/// The newest backup on Drive, or null when none could be read. The prompt is
/// only shown when Drive has one, so nothing found is a failure too.
Future<String?> _downloadNewestBackup() async {
  final drive = AllAppsDriveService.instance;
  final backups = await drive.listAvailableBackups();
  if (backups.isEmpty) return null;
  return drive.downloadBackupContent(backups.first['fileName'] as String);
}
