import 'package:hive_flutter/hive_flutter.dart';
import 'package:material_ui/material_ui.dart';

import '../localizations.dart';
import '../services/all_apps_drive_service.dart';
import 'drive_error_text.dart';
import '../utils/app_theme.dart';
import 'status_box.dart';

/// How the sync with Drive stands, and a button to try again.
///
/// It reads what [AllAppsDriveService] saves in the settings box, and listens
/// to it and to the service: a sync in the background or a fetch that worked
/// has to show at once, not when the page is opened again.
class SyncStatus extends StatelessWidget {
  const SyncStatus({super.key, required this.onRefresh});

  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context) {
    final settings = Hive.box<dynamic>('settings');
    final drive = AllAppsDriveService.instance;
    final neutral = Theme.of(context).colorScheme.onSurfaceVariant;

    return ListenableBuilder(
      listenable: Listenable.merge([
        drive,
        settings.listenable(keys: const ['lastSyncError', 'lastSyncSuccessAt']),
      ]),
      builder: (context, _) {
        final error = settings.get('lastSyncError') as String?;
        final success = DateTime.tryParse(
          settings.get('lastSyncSuccessAt') as String? ?? '',
        )?.toLocal();

        final (IconData icon, Color color, String message) = switch (null) {
          _ when !drive.syncEnabled => (
            Icons.cloud_off,
            neutral,
            t(context, 'sync_off'),
          ),
          _ when drive.uploadsBlocked => (
            Icons.pause_circle_filled,
            warnColor,
            t(context, 'newer_data_available'),
          ),
          _ when error != null && error.isNotEmpty => (
            Icons.error_outline,
            badColor,
            '${t(context, 'sync_failed')}: ${driveErrorText(context, error)}',
          ),
          _ when success != null => (
            Icons.cloud_done,
            goodColor,
            '${t(context, 'drive_upload_success')} (${_format(success)})',
          ),
          _ => (Icons.cloud_queue, neutral, t(context, 'sync_google_drive')),
        };

        return StatusBox(
          icon: icon,
          color: color,
          text: message,
          trailing: IconButton(
            icon: const Icon(Icons.refresh, size: 20),
            visualDensity: VisualDensity.compact,
            tooltip: t(context, 'refresh_backups'),
            onPressed: onRefresh,
          ),
        );
      },
    );
  }

  static String _format(DateTime time) {
    String two(int number) => number.toString().padLeft(2, '0');
    return '${time.year}-${two(time.month)}-${two(time.day)} '
        '${two(time.hour)}:${two(time.minute)}';
  }
}
