import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import '../utils/platform_helper.dart';
import 'backup_file.dart';
import 'sync_payload_builder.dart';

/// Backups in a folder on this device, after every change, signed in or not.
/// The files are named as those in Drive, and only a week is kept.
class LocalBackupService {
  LocalBackupService._();
  static final LocalBackupService instance = LocalBackupService._();

  Timer? _timer;
  static const _delay = Duration(seconds: 1);

  /// Ends when the last backup that was asked for has ended, well or not.
  Future<void> _last = Future<void>.value();

  /// One-time guard for the legacy desktop-backup migration.
  bool _legacyMigrationDone = false;

  /// Base app directory the `backups/` folder lives under.
  ///
  /// On **desktop** (Linux/macOS/Windows) `getApplicationDocumentsDirectory()`
  /// resolves to the user's *real* Documents folder (XDG `DOCUMENTS`), so
  /// writing dated backups there floods the user's documents. Use the
  /// app-private support directory instead. On **mobile** the documents dir is
  /// already app-sandboxed, so keep it (existing backups live there).
  Future<Directory> _getAppBaseDirectory() async {
    if (PlatformHelper.isDesktop) {
      return getApplicationSupportDirectory();
    }
    return getApplicationDocumentsDirectory();
  }

  /// Get the local backup directory, creating it if needed.
  Future<Directory> _getBackupDirectory() async {
    final appDir = await _getAppBaseDirectory();
    final backupDir = Directory('${appDir.path}/backups');
    if (!await backupDir.exists()) {
      await backupDir.create(recursive: true);
    }
    await _migrateLegacyDesktopBackups(backupDir);
    return backupDir;
  }

  /// Best-effort, one-time relocation of backups an older build wrote into the
  /// user's real Documents folder on desktop. Moves only our own backup files
  /// into [newBackupDir] and removes the now-empty legacy folder. Never throws.
  Future<void> _migrateLegacyDesktopBackups(Directory newBackupDir) async {
    if (_legacyMigrationDone || !PlatformHelper.isDesktop) return;
    _legacyMigrationDone = true;
    try {
      final docsDir = await getApplicationDocumentsDirectory();
      final legacyDir = Directory('${docsDir.path}/backups');
      if (legacyDir.path == newBackupDir.path || !await legacyDir.exists()) {
        return;
      }
      for (final entity in await legacyDir.list().toList()) {
        if (entity is! File) continue;
        final name = entity.uri.pathSegments.last;
        if (!name.startsWith(BackupFile.baseName)) continue;
        final target = File('${newBackupDir.path}/$name');
        if (await target.exists()) {
          await entity.delete();
        } else {
          // copy+delete is robust even across filesystems (rename is not).
          await entity.copy(target.path);
          await entity.delete();
        }
      }
      if ((await legacyDir.list().toList()).isEmpty) {
        await legacyDir.delete();
      }
    } catch (e) {
      if (kDebugMode) {
        print('LocalBackupService: legacy backup migration failed: $e');
      }
    }
  }

  /// Test hook: resolve (and create) the backup directory, exercising the
  /// desktop vs. mobile placement and the legacy migration.
  @visibleForTesting
  Future<Directory> getBackupDirectoryForTesting() => _getBackupDirectory();

  /// Test hook: re-arm the one-time legacy migration so each test starts fresh
  /// (the service is a process-wide singleton).
  @visibleForTesting
  void resetLegacyMigrationForTesting() => _legacyMigrationDone = false;

  /// Makes a backup in a moment, so that quick changes share one.
  void scheduleBackup() {
    _timer?.cancel();
    _timer = Timer(_delay, () async {
      try {
        await createBackupNow();
      } catch (e) {
        if (kDebugMode) print('LocalBackupService: backup failed: $e');
      }
    });
  }

  /// Drops a scheduled backup that has not been made yet.
  void cancelPendingBackup() => _timer?.cancel();

  /// Makes a backup of the data as it is when the one before it has ended.
  /// Throws when it could not be written.
  Future<void> createBackupNow() {
    _timer?.cancel(); // This one holds that change too
    final backup = _last.then((_) => _write());
    _last = backup.then((_) {}, onError: (_) {});
    return backup;
  }

  Future<void> _write() async {
    final content = SyncPayloadBuilder.buildJsonString();
    final folder = await _getBackupDirectory();
    final now = DateTime.now();
    await File(
      '${folder.path}/${BackupFile.nameFor(now)}',
    ).writeAsString(content, flush: true);

    // A file that cannot be deleted does not undo the backup.
    try {
      final outdated = BackupFile.outdated(
        await listAvailableBackups(),
        now: now,
        monthly: false,
      );
      for (final file in outdated) {
        await File('${folder.path}/${file.name}').delete();
      }
    } catch (e) {
      if (kDebugMode) print('LocalBackupService: clean-up failed: $e');
    }
  }

  /// All local backups, newest first.
  Future<List<BackupFile>> listAvailableBackups() async {
    final folder = await _getBackupDirectory();
    final backups = (await folder.list().toList())
        .whereType<File>()
        .map((file) => BackupFile.tryParse(file.uri.pathSegments.last))
        .nonNulls
        .toList();
    BackupFile.sortNewestFirst(backups);
    return backups;
  }

  /// The content of [backup]; null when the file is gone.
  Future<String?> read(BackupFile backup) async {
    final folder = await _getBackupDirectory();
    final file = File('${folder.path}/${backup.name}');
    return await file.exists() ? file.readAsString() : null;
  }
}
