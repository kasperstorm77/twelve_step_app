import 'package:hive_flutter/hive_flutter.dart';
import 'package:material_ui/material_ui.dart';

import '../../fourth_step/models/inventory_entry.dart';
import '../localizations.dart';
import '../services/all_apps_drive_service.dart';

/// How the sync with Drive stands, and a button to try again.
///
/// It reads what [AllAppsDriveService] saves in the settings box, and listens
/// to it and to whether uploads are blocked: a sync in the background or a
/// fetch that worked has to show at once, not when the page is opened again.
class SyncStatus extends StatelessWidget {
  const SyncStatus({
    super.key,
    required this.syncEnabled,
    required this.entries,
    required this.onRefresh,
  });

  final bool syncEnabled;
  final Box<InventoryEntry> entries;
  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context) {
    if (!Hive.isBoxOpen('settings')) return const SizedBox.shrink();
    final settingsBox = Hive.box('settings');

    return StreamBuilder<bool>(
      stream: AllAppsDriveService.instance.onUploadsBlockedChanged,
      builder: (context, _) => ValueListenableBuilder<Box>(
        valueListenable: settingsBox.listenable(
          keys: const ['lastSyncError', 'lastSyncSuccessAt'],
        ),
        builder: (context, box, _) {
          final lastSyncError = box.get('lastSyncError') as String?;
          final lastSyncSuccessAt = box.get('lastSyncSuccessAt') as String?;
          final blocked = AllAppsDriveService.instance.uploadsBlocked;

          late final IconData icon;
          late final Color color;
          late final String message;

          if (!syncEnabled) {
            icon = Icons.cloud_off;
            color = Colors.grey;
            message = t(context, 'sync_google_drive'); // sync is off
          } else if (blocked) {
            icon = Icons.pause_circle_filled;
            color = Colors.orange.shade800;
            message = t(context, 'newer_data_available');
          } else if (lastSyncError != null && lastSyncError.isNotEmpty) {
            icon = Icons.error_outline;
            color = Colors.red;
            message = '${t(context, 'sync_failed')}: $lastSyncError';
          } else if (lastSyncSuccessAt != null) {
            icon = Icons.cloud_done;
            color = Colors.green.shade700;
            final ts = DateTime.tryParse(lastSyncSuccessAt)?.toLocal();
            final shown = ts != null
                ? '${ts.year}-${ts.month.toString().padLeft(2, '0')}-${ts.day.toString().padLeft(2, '0')} '
                      '${ts.hour.toString().padLeft(2, '0')}:${ts.minute.toString().padLeft(2, '0')}'
                : lastSyncSuccessAt;
            message =
                '${t(context, 'drive_upload_success').replaceFirst('%s', entries.length.toString())} ($shown)';
          } else {
            icon = Icons.cloud_queue;
            color = Colors.grey;
            message = t(context, 'sync_google_drive');
          }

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
      ),
    );
  }
}
