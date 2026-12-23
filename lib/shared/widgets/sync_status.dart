import 'package:hive_flutter/hive_flutter.dart';
import 'package:material_ui/material_ui.dart';

import '../localizations.dart';
import '../services/all_apps_drive_service.dart';
import 'drive_error_text.dart';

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
            Colors.grey.shade700,
            t(context, 'sync_off'),
          ),
          _ when drive.uploadsBlocked => (
            Icons.pause_circle_filled,
            Colors.orange.shade800,
            t(context, 'newer_data_available'),
          ),
          _ when error != null && error.isNotEmpty => (
            Icons.error_outline,
            Colors.red,
            '${t(context, 'sync_failed')}: ${driveErrorText(context, error)}',
          ),
          _ when success != null => (
            Icons.cloud_done,
            Colors.green.shade700,
            '${t(context, 'drive_upload_success')} (${_format(success)})',
          ),
          _ => (
            Icons.cloud_queue,
            Colors.grey.shade700,
            t(context, 'sync_google_drive'),
          ),
        };

        return Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: color.withValues(alpha: 0.4)),
          ),
          child: Row(
            children: [
              Icon(icon, color: color, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  message,
                  style: TextStyle(color: color, fontSize: 12),
                ),
              ),
              IconButton(
                icon: const Icon(Icons.refresh, size: 18),
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
                tooltip: t(context, 'refresh_backups'),
                onPressed: onRefresh,
              ),
            ],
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
