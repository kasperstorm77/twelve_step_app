import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../localizations.dart';
import '../services/all_apps_drive_service.dart';
import '../services/backup_file.dart';
import '../services/backup_restore_service.dart';
import '../services/local_backup_service.dart';
import '../services/sync_payload_builder.dart';
import '../utils/file_dialogs.dart';
import '../widgets/drive_error_text.dart';
import '../widgets/newer_data_prompt.dart';
import '../widgets/privacy_policy_link.dart';
import '../widgets/restore_result_message.dart';
import '../widgets/sync_status.dart';
import 'foreign_import_dialog.dart';

/// Sign-in, sync, export, import, restore and "Clear all", on phones and on
/// computers. The list of backups is Drive's when signed in, else the local.
class DataManagementTab extends StatefulWidget {
  const DataManagementTab({super.key});

  @override
  State<DataManagementTab> createState() => _DataManagementTabState();
}

class _DataManagementTabState extends State<DataManagementTab> {
  final _drive = AllAppsDriveService.instance;
  late bool _signedIn = _drive.isAuthenticated;

  List<BackupFile> _backups = [];
  BackupFile? _selected;
  bool _loadingBackups = false;

  /// Counts the loads, so a slow one does not replace the list of a later one.
  int _loads = 0;

  /// What the page is busy with. Its buttons wait until that is done.
  String? _busyWith;

  @override
  void initState() {
    super.initState();
    _drive.addListener(_onDriveChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadBackups());
  }

  @override
  void dispose() {
    _drive.removeListener(_onDriveChanged);
    super.dispose();
  }

  void _onDriveChanged() {
    final changed = _signedIn != _drive.isAuthenticated;
    setState(() => _signedIn = _drive.isAuthenticated);
    if (changed) _loadBackups();
  }

  void _say(String text, {int seconds = 4}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(text),
        duration: Duration(seconds: seconds),
      ),
    );
  }

  /// Runs [action] while the page waits, and tells the person when it fails.
  Future<void> _run(
    String what,
    Future<void> Function() action, {
    required String failedKey,
  }) async {
    setState(() => _busyWith = what);
    try {
      await action();
    } catch (e) {
      if (kDebugMode) print('DataManagementTab: $failedKey: $e');
      if (mounted) {
        _say(
          '${t(context, failedKey)}: ${driveErrorText(context, e)}',
          seconds: 6,
        );
      }
    } finally {
      if (mounted) setState(() => _busyWith = null);
    }
  }

  Future<bool> _confirm({
    required String title,
    required String text,
    required String action,
  }) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(
          t(context, title),
          style: Theme.of(
            context,
          ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
        ),
        content: SingleChildScrollView(child: Text(t(context, text))),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(t(context, 'cancel')),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child: Text(t(context, action)),
          ),
        ],
      ),
    );
    return confirmed == true;
  }

  // ---------------------------------------------------------------------------
  // Drive
  // ---------------------------------------------------------------------------

  Future<void> _signIn() async {
    var signedIn = false;
    await _run(t(context, 'signing_in'), () async {
      signedIn = await _drive.signIn();
      if (!signedIn && mounted) _say(t(context, 'sign_in_cancelled'));
    }, failedKey: 'sign_in_failed');
    if (signedIn) await _catchUp();
  }

  /// Sends what Drive lacks, and asks first when it holds data this device has
  /// not seen.
  Future<void> _catchUp() async {
    if (!mounted) return;
    await _run(t(context, 'checking_backups'), () async {
      if (await mayUploadNow(context)) await _drive.sendUnsentChanges();
    }, failedKey: 'sync_failed');
    await _loadBackups();
  }

  Future<void> _signOut() => _run('', _drive.signOut, failedKey: 'sync_failed');

  Future<void> _toggleSync(bool enabled) async {
    await _drive.setSyncEnabled(enabled);
    if (enabled) await _catchUp();
  }

  Future<void> _uploadNow() async {
    await _run('', () async {
      if (await mayUploadNow(context) && await _drive.uploadNow()) {
        if (mounted) _say(t(context, 'drive_upload_success'));
      }
    }, failedKey: 'sync_failed');
    await _loadBackups();
  }

  Future<void> _deleteAllBackups() async {
    if (!await _confirm(
      title: 'delete_all_backups',
      text: 'confirm_delete_all_backups',
      action: 'delete',
    )) {
      return;
    }
    if (!mounted) return;
    await _run('', _drive.deleteAllBackups, failedKey: 'sync_failed');
    await _loadBackups();
  }

  // ---------------------------------------------------------------------------
  // Backups
  // ---------------------------------------------------------------------------

  Future<void> _loadBackups() async {
    if (!mounted) return;
    final load = ++_loads;
    setState(() => _loadingBackups = true);
    var backups = <BackupFile>[];
    try {
      backups = _signedIn
          ? await _drive.listAvailableBackups()
          : await LocalBackupService.instance.listAvailableBackups();
    } catch (e) {
      if (mounted && load == _loads) {
        _say(
          '${t(context, 'failed_load_backups')}: ${driveErrorText(context, e)}',
        );
      }
    }
    if (!mounted || load != _loads) return;
    setState(() {
      _loadingBackups = false;
      // The latest stays the latest; only one that was picked is kept.
      final selected = _selected == _backups.firstOrNull ? null : _selected;
      _backups = backups;
      _selected = backups.isEmpty
          ? null
          : backups.firstWhere(
              (backup) =>
                  backup.name == selected?.name && backup.id == selected?.id,
              orElse: () => backups.first,
            );
    });
  }

  Future<void> _createLocalBackup() async {
    await _run('', () async {
      await LocalBackupService.instance.createBackupNow();
      if (mounted) _say(t(context, 'backup_created'));
    }, failedKey: 'backup_failed');
    await _loadBackups();
  }

  Future<void> _restore() async {
    final backup = _selected;
    if (backup == null) return;
    if (!await _confirm(
      title: 'warning',
      text: 'import_warning',
      action: 'continue',
    )) {
      return;
    }
    if (!mounted) return;
    final fromDrive = _signedIn;
    final newest = backup == _backups.first;
    final messenger = ScaffoldMessenger.of(context);
    await _run(fromDrive ? t(context, 'fetching_data') : '', () async {
      final content = fromDrive
          ? await _drive.downloadBackup(backup)
          : await LocalBackupService.instance.read(backup);
      if (content == null) {
        if (mounted) _say(t(context, 'no_backup_found'));
        return;
      }
      final result = await BackupRestoreService.restoreFromJsonString(
        content,
        from: !fromDrive
            ? RestoredFrom.device
            : newest
            ? RestoredFrom.newestInDrive
            : RestoredFrom.olderInDrive,
      );
      if (result.success && !fromDrive) _drive.scheduleUploadFromBox();
      showRestoreResult(messenger, result);
    }, failedKey: 'fetch_failed');
    // The safety backup came in, and the clean-up may have taken others out.
    await _loadBackups();
  }

  // ---------------------------------------------------------------------------
  // Files
  // ---------------------------------------------------------------------------

  Future<void> _exportJson() => _run('', () async {
    final json = const JsonEncoder.withIndent(
      '  ',
    ).convert(SyncPayloadBuilder.buildPayload());
    final place = await saveFileWithDialog(
      dialogTitle: t(context, 'save_json_export'),
      fileName: BackupFile.nameFor(DateTime.now()),
      bytes: utf8.encode(json),
    );
    if (place != null && mounted) {
      _say('${t(context, 'json_saved')}: $place');
    }
  }, failedKey: 'export_failed');

  Future<void> _importJson() async {
    if (!await _confirm(
      title: 'import_json',
      text: 'import_warning',
      action: 'import',
    )) {
      return;
    }
    if (!mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    await _run('', () async {
      final file = await pickJsonFile();
      if (file == null || !mounted) return;
      final payload = BackupRestoreService.parseJson(file);
      if (payload == null) {
        _say(t(context, 'import_failed'));
        return;
      }

      // Classify before touching any box. A file from the Emotional Sobriety
      // app is accepted only here, after the person has seen what it replaces.
      final origin = BackupRestoreService.originOf(payload);
      final foreign = origin == BackupOrigin.emotionalSobriety;
      final summary = foreign
          ? BackupRestoreService.describeForeignPayload(payload)
          : null;
      if (origin == BackupOrigin.unsupported || (foreign && summary == null)) {
        _say(t(context, 'import_foreign_unsupported'));
        return;
      }
      if (summary != null && !await confirmForeignImport(context, summary)) {
        return;
      }

      final result = await BackupRestoreService.restoreFromPayload(
        payload,
        intent: RestoreIntent.manualJsonImport,
        scheduleCanonicalBackup: _drive.scheduleUploadFromBox,
      );
      // The restore asks for the backup itself after a file from that app.
      if (result.success && !foreign) _drive.scheduleUploadFromBox();
      showRestoreResult(messenger, result, failedKey: 'import_failed');
    }, failedKey: 'import_failed');
    if (!_signedIn) await _loadBackups();
  }

  Future<void> _clearAll() async {
    if (!await _confirm(
      title: 'confirm_clear',
      text: 'clear_warning',
      action: 'clear_all',
    )) {
      return;
    }
    if (!mounted) return;
    await _run('', () async {
      await BackupRestoreService.clearAllData();
      if (mounted) _say(t(context, 'all_cleared'));
    }, failedKey: 'clear_failed');
    if (!_signedIn) await _loadBackups();
  }

  // ---------------------------------------------------------------------------
  // Page
  // ---------------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final busyWith = _busyWith;
    final name = _drive.accountName;
    const gap = SizedBox(height: 16);

    return Stack(
      children: [
        SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            16,
            16,
            16,
            MediaQuery.of(context).padding.bottom + 16,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ElevatedButton.icon(
                onPressed: _signedIn ? _signOut : _signIn,
                icon: Icon(_signedIn ? Icons.logout : Icons.login),
                label: Text(
                  !_signedIn
                      ? t(context, 'sign_in_google')
                      : name == null
                      ? t(context, 'sign_out_google')
                      : '${t(context, 'sign_out_google')} ($name)',
                ),
              ),
              gap,
              Row(
                children: [
                  Expanded(child: Text(t(context, 'sync_google_drive'))),
                  Tooltip(
                    message: _signedIn
                        ? ''
                        : t(context, 'sign_in_to_enable_sync'),
                    child: Switch(
                      value: _drive.syncEnabled,
                      onChanged: _signedIn ? _toggleSync : null,
                    ),
                  ),
                ],
              ),
              gap,
              // Also when the sign-in was lost while sync is on.
              if (_signedIn || _drive.syncEnabled) ...[
                SyncStatus(
                  // An empty app would become the newest backup.
                  onRefresh: () =>
                      _drive.syncEnabled && SyncPayloadBuilder.hasData
                      ? _uploadNow()
                      : _loadBackups(),
                ),
                gap,
              ],
              ElevatedButton(
                onPressed: _exportJson,
                child: Text(t(context, 'export_json')),
              ),
              gap,
              ElevatedButton(
                onPressed: _importJson,
                child: Text(t(context, 'import_json')),
              ),
              gap,
              _restoreCard(context),
              gap,
              if (_signedIn) ...[
                ElevatedButton.icon(
                  onPressed: _uploadNow,
                  icon: const Icon(Icons.cloud_upload),
                  label: Text(t(context, 'upload_to_drive_manual')),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green.shade700,
                    foregroundColor: Colors.white,
                  ),
                ),
                gap,
              ],
              if (kDebugMode && _signedIn) ...[
                OutlinedButton.icon(
                  onPressed: _deleteAllBackups,
                  icon: const Icon(Icons.delete_forever),
                  label: Text(t(context, 'delete_all_backups')),
                ),
                gap,
              ],
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.red,
                  foregroundColor: Colors.white,
                ),
                onPressed: _clearAll,
                child: Text(t(context, 'clear_all')),
              ),
              gap,
              const PrivacyPolicyLink(),
            ],
          ),
        ),
        if (busyWith != null) ...[
          const ModalBarrier(dismissible: false, color: Colors.black26),
          Center(
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const CircularProgressIndicator(),
                    if (busyWith.isNotEmpty) ...[
                      const SizedBox(height: 16),
                      Text(busyWith, textAlign: TextAlign.center),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _restoreCard(BuildContext context) {
    final theme = Theme.of(context);
    final small = theme.textTheme.bodySmall?.copyWith(
      color: Colors.grey.shade700,
    );
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(
                  _signedIn ? Icons.cloud : Icons.folder,
                  color: theme.colorScheme.primary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    t(
                      context,
                      _signedIn
                          ? 'select_restore_point_drive'
                          : 'select_restore_point_local',
                    ),
                    style: TextStyle(
                      color: theme.colorScheme.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                if (_loadingBackups)
                  const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                else
                  IconButton(
                    icon: const Icon(Icons.refresh),
                    onPressed: _loadBackups,
                    tooltip: t(context, 'refresh_backups'),
                  ),
              ],
            ),
            if (!_signedIn) ...[
              const SizedBox(height: 4),
              Text(
                t(context, 'local_backup_note'),
                style: small?.copyWith(fontStyle: FontStyle.italic),
              ),
            ],
            const SizedBox(height: 8),
            if (_backups.isEmpty)
              Text(
                _loadingBackups ? '' : t(context, 'no_backups_available'),
                style: small,
              )
            else
              DropdownButtonFormField<BackupFile>(
                key: ObjectKey(_backups),
                isExpanded: true,
                initialValue: _selected,
                decoration: const InputDecoration(
                  border: OutlineInputBorder(),
                  contentPadding: EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                ),
                items: [
                  for (final backup in _backups)
                    DropdownMenuItem(
                      value: backup,
                      child: Text(
                        backup == _backups.first
                            ? '${backup.label} '
                                  '(${t(context, 'restore_point_latest')})'
                            : backup.label,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                ],
                onChanged: (backup) => setState(() => _selected = backup),
              ),
            const SizedBox(height: 12),
            ElevatedButton.icon(
              onPressed: _selected == null ? null : _restore,
              icon: const Icon(Icons.download),
              label: Text(t(context, 'restore_from_backup')),
              style: ElevatedButton.styleFrom(
                backgroundColor: theme.colorScheme.primary,
                foregroundColor: theme.colorScheme.onPrimary,
              ),
            ),
            if (!_signedIn) ...[
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: _createLocalBackup,
                icon: const Icon(Icons.save),
                label: Text(t(context, 'create_local_backup')),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
