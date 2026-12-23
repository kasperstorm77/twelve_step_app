import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:hive_flutter/hive_flutter.dart';
import '../../fourth_step/models/inventory_entry.dart';
import 'google_drive/drive_config.dart';
import 'google_drive/mobile_drive_service.dart';
import 'google_drive/windows_drive_service_wrapper.dart';
import '../utils/platform_helper.dart';
import 'sync_clocks.dart';
import 'local_backup_service.dart';
import 'sync_payload_builder.dart';

// --------------------------------------------------------------------------
// All Apps Drive Service - Platform-Aware Implementation
// --------------------------------------------------------------------------

/// Google Drive service that syncs the whole suite — the six tools plus
/// notifications — as one JSON file in the user's `drive.appdata` folder.
/// The payload is always built by `SyncPayloadBuilder`, which re-reads every
/// box; the box passed to `scheduleUploadFromBox` is only a trigger handle.
/// Uses platform-specific drive services (mobile or Windows).
class AllAppsDriveService {
  static AllAppsDriveService? _instance;
  static AllAppsDriveService get instance {
    _instance ??= AllAppsDriveService._();
    return _instance!;
  }

  // Platform-specific drive services
  MobileDriveService? _mobileDriveService;
  WindowsDriveServiceWrapper? _windowsDriveService;

  final StreamController<int> _uploadCountController =
      StreamController<int>.broadcast();

  /// Flag to block uploads when remote has newer data.
  /// This prevents overwriting newer Drive data before user decides what to do.
  bool _uploadsBlocked = false;

  /// Stream to notify UI when uploads are blocked due to newer remote data
  final StreamController<bool> _uploadsBlockedController =
      StreamController<bool>.broadcast();

  /// Whether uploads are currently blocked (remote has newer data)
  bool get uploadsBlocked => _uploadsBlocked;

  /// Stream that emits when upload blocking state changes
  Stream<bool> get onUploadsBlockedChanged => _uploadsBlockedController.stream;

  /// Debounce timer for scheduling uploads (prevents rapid rebuilding of JSON)
  Timer? _uploadDebounceTimer;
  static const Duration _uploadDebounceDelay = Duration(milliseconds: 1000);

  /// Flag to prevent concurrent uploads
  bool _uploadInProgress = false;

  /// A change came while an upload ran, so another one has to follow it.
  bool _changedDuringUpload = false;

  /// How often "Clear all" ran, for an upload that was already on its way.
  int _clears = 0;

  /// When "Clear all" last ran, in `settings`. See [uploadIfLocalNewer].
  static const String _clearedAtKey = 'clearedAt';

  AllAppsDriveService._() {
    _initializePlatformService();
  }

  /// Tests run on a computer, so they reach Drive through the desktop service.
  @visibleForTesting
  set desktopServiceForTesting(WindowsDriveServiceWrapper? service) =>
      _windowsDriveService = service;

  /// Initialize the appropriate platform-specific service
  void _initializePlatformService() {
    // Configure for inventory app
    const config = GoogleDriveConfig(
      fileName: 'twelve_steps_backup.json',
      mimeType: 'application/json',
      scope: 'https://www.googleapis.com/auth/drive.appdata',
      parentFolder: 'appDataFolder',
    );

    if (PlatformHelper.isDesktop) {
      // Desktop (Windows, macOS, Linux) uses the loopback OAuth WindowsDriveServiceWrapper
      if (kDebugMode) {
        print(
          'AllAppsDriveService: Initializing for Desktop (${PlatformHelper.platformName})',
        );
      }
      // Will be created async in initialize()
    } else {
      // Mobile (Android/iOS) uses MobileDriveService
      if (kDebugMode) print('AllAppsDriveService: Initializing for Mobile');
      _mobileDriveService = MobileDriveService(config: config);
    }

    // Note: We don't auto-listen to all upload events anymore
    // UI notifications are only triggered for user-initiated actions
  }

  // Expose underlying service properties
  bool get syncEnabled {
    if (PlatformHelper.isDesktop) {
      return _windowsDriveService?.syncEnabled ?? false;
    } else {
      return _mobileDriveService?.syncEnabled ?? false;
    }
  }

  bool get isAuthenticated {
    if (PlatformHelper.isDesktop) {
      return _windowsDriveService?.isAuthenticated ?? false;
    } else {
      return _mobileDriveService?.isAuthenticated ?? false;
    }
  }

  Stream<bool> get onSyncStateChanged {
    if (PlatformHelper.isDesktop) {
      return _windowsDriveService?.onSyncStateChanged ?? Stream.empty();
    } else {
      return _mobileDriveService?.onSyncStateChanged ?? Stream.empty();
    }
  }

  Stream<int> get onUpload => _uploadCountController.stream;

  Stream<String> get onError {
    if (PlatformHelper.isDesktop) {
      return _windowsDriveService?.onError ?? Stream.empty();
    } else {
      return _mobileDriveService?.onError ?? Stream.empty();
    }
  }

  /// Initialize the service
  Future<void> initialize() async {
    if (PlatformHelper.isDesktop) {
      // Create WindowsDriveService and wrap it
      const config = GoogleDriveConfig(
        fileName: 'twelve_steps_backup.json',
        mimeType: 'application/json',
        scope: 'https://www.googleapis.com/auth/drive.appdata',
        parentFolder: 'appDataFolder',
      );
      _windowsDriveService = await WindowsDriveServiceWrapper.create(
        config: config,
        syncEnabled: false,
      );
      await _windowsDriveService!.initialize();
    } else {
      await _mobileDriveService!.initialize();
    }
    await _loadSyncState();
  }

  /// Sign in to Google
  Future<bool> signIn() {
    if (PlatformHelper.isDesktop) {
      return _windowsDriveService!.driveService.signIn();
    } else {
      return _mobileDriveService!.signIn();
    }
  }

  /// Sign out from Google
  Future<void> signOut() async {
    if (PlatformHelper.isDesktop) {
      await _windowsDriveService!.driveService.signOut();
    } else {
      await _mobileDriveService!.signOut();
    }
    await _saveSyncState(false);
  }

  /// Enable/disable sync
  Future<void> setSyncEnabled(bool enabled) async {
    if (PlatformHelper.isDesktop) {
      _windowsDriveService!.setSyncEnabled(enabled);
    } else {
      _mobileDriveService!.setSyncEnabled(enabled);
    }
    await _saveSyncState(enabled);
  }

  /// Set external client from access token (for mobile when auth happens in data management tab)
  Future<void> setClientFromToken(String accessToken) async {
    if (!PlatformHelper.isDesktop) {
      await _mobileDriveService?.setExternalClientFromToken(accessToken);
    }
  }

  /// Clear the drive client (used on sign-out)
  void clearClient() {
    if (!PlatformHelper.isDesktop) {
      _mobileDriveService?.clearExternalClient();
    }
  }

  /// Load sync state from settings (alias for backward compatibility)
  Future<void> loadSyncState() async {
    await _loadSyncState();
  }

  /// Sends [content] to Drive. Throws when it did not get there.
  Future<void> _upload(String content) => PlatformHelper.isDesktop
      ? _windowsDriveService!.uploadContent(content)
      : _mobileDriveService!.uploadContent(content);

  /// Upload inventory entries from Hive box
  Future<void> uploadFromBox(
    Box<InventoryEntry> box, {
    bool notifyUI = false,
  }) async {
    if (!syncEnabled || !isAuthenticated) {
      return;
    }

    try {
      // Use centralized payload builder
      final payload = SyncPayloadBuilder.buildPayload(entriesBox: box);
      final jsonString = json.encode(payload);
      final timestamp = SyncPayloadBuilder.getPayloadTimestamp(payload);

      // Save the timestamp first, as the background upload does: if this one
      // fails, the next start finds the device ahead of Drive and tries again.
      await _saveLastModified(timestamp);
      await _upload(jsonString);

      // The upload is awaited, so reaching here means the bytes actually
      // reached Drive. Record success so the sync-status chip clears any
      // previously-persisted error (e.g. the legacy UTF-16 'CodeUnits' upload
      // failure). Without this, a stale error string lingers in the settings box
      // and is shown forever even though uploads now work — only
      // _performDebouncedUpload cleared it before, so a successful manual or
      // post-import upload left the old error on screen.
      await _saveLastSyncSuccess(timestamp);

      // Only notify UI for user-initiated uploads
      if (notifyUI) {
        _notifyUploadCount();
      }
    } catch (e) {
      // Surface the failure on the status chip too.
      await _saveLastSyncError(e.toString());
      rethrow;
    }
  }

  /// Block uploads (called when remote has newer data)
  void blockUploads() {
    if (!_uploadsBlocked) {
      _uploadsBlocked = true;
      _uploadsBlockedController.add(true);
      if (kDebugMode) {
        print(
          'AllAppsDriveService: ⚠️ Uploads BLOCKED - remote has newer data',
        );
      }
    }
  }

  /// Unblock uploads (called after user fetches data or dismisses the prompt)
  void unblockUploads() {
    if (_uploadsBlocked) {
      _uploadsBlocked = false;
      _uploadsBlockedController.add(false);
      if (kDebugMode) print('AllAppsDriveService: ✓ Uploads UNBLOCKED');
    }
  }

  /// Schedule debounced upload from box (background sync - no UI notifications)
  /// The box parameter is optional - if not provided, entries will be fetched from the standard entries box
  /// Uses debouncing to coalesce rapid changes (e.g., multiple reorders) into a single upload
  /// Also triggers local backup regardless of Drive sync status
  void scheduleUploadFromBox([Box<InventoryEntry>? box]) {
    if (kDebugMode) {
      print(
        'AllAppsDriveService: scheduleUploadFromBox called - syncEnabled=$syncEnabled, isAuthenticated=$isAuthenticated, uploadsBlocked=$_uploadsBlocked',
      );
    }

    // Always schedule local backup regardless of Drive sync status
    LocalBackupService.instance.scheduleBackup();

    if (!syncEnabled) {
      if (kDebugMode) {
        print(
          'AllAppsDriveService: ⚠️ Drive upload skipped - sync not enabled',
        );
      }
      return;
    }

    // SAFETY: Don't upload if remote has newer data - would overwrite it!
    if (_uploadsBlocked) {
      if (kDebugMode) {
        print(
          'AllAppsDriveService: ⚠️ Upload BLOCKED - remote has newer data, user must fetch or dismiss first',
        );
      }
      return;
    }

    // Cancel any pending upload and reset the timer
    // This ensures rapid changes (like multiple reorders) are coalesced.
    // NOTE: isAuthenticated is checked inside _performDebouncedUpload AFTER an
    // auth-recovery attempt, so we still schedule even when currently false.
    _uploadDebounceTimer?.cancel();

    _uploadDebounceTimer = Timer(_uploadDebounceDelay, () async {
      await _performDebouncedUpload(box);
    });

    if (kDebugMode) {
      print(
        'AllAppsDriveService: Upload scheduled (debounced ${_uploadDebounceDelay.inMilliseconds}ms)',
      );
    }
  }

  /// Internal method to perform the actual upload after debounce
  Future<void> _performDebouncedUpload([Box<InventoryEntry>? box]) async {
    if (!syncEnabled || _uploadsBlocked) {
      if (kDebugMode) {
        print(
          'AllAppsDriveService: _performDebouncedUpload skipped - sync disabled or blocked',
        );
      }
      return;
    }

    // Prevent concurrent uploads. The one that runs was built before this
    // change, so it starts another when it ends.
    if (_uploadInProgress) {
      _changedDuringUpload = true;
      // Should the app be closed before that, the next start sees that this
      // device is ahead of Drive.
      await _saveLastModified(DateTime.now().toUtc());
      if (kDebugMode) {
        print(
          'AllAppsDriveService: _performDebouncedUpload waits - upload already in progress',
        );
      }
      return;
    }

    // Auth recovery: if not authenticated, attempt to recover by re-running
    // silent sign-in. Handles the case where signInSilently() failed at app
    // startup (transient Play Services state, race, etc.) but can succeed now.
    final clears = _clears;
    if (!isAuthenticated && !PlatformHelper.isDesktop) {
      if (kDebugMode) {
        print(
          'AllAppsDriveService: not authenticated, attempting auth recovery',
        );
      }
      try {
        await _mobileDriveService!.initialize();
      } catch (e) {
        if (kDebugMode) {
          print('AllAppsDriveService: auth recovery init failed: $e');
        }
      }
    }

    if (!isAuthenticated) {
      if (kDebugMode) {
        print(
          'AllAppsDriveService: _performDebouncedUpload skipped - not authenticated after recovery attempt',
        );
      }
      _saveLastSyncError('Not authenticated - open Data Management to sign in');
      return;
    }

    // "Clear all" came while the sign-in was recovered.
    if (clears != _clears) return;

    _uploadInProgress = true;

    try {
      // Use centralized payload builder
      final payload = SyncPayloadBuilder.buildPayload(entriesBox: box);
      final jsonString = json.encode(payload);
      final timestamp = SyncPayloadBuilder.getPayloadTimestamp(payload);

      // Save the upload timestamp locally (fire and forget)
      _saveLastModified(timestamp);

      // Perform upload directly (debouncing already happened at this level)
      await _upload(jsonString);
      if (kDebugMode) print('AllAppsDriveService: Debounced upload completed');
      await _saveLastSyncSuccess(timestamp);
    } catch (e) {
      if (kDebugMode) print('AllAppsDriveService: Background sync failed: $e');
      await _saveLastSyncError(e.toString());
      // Background sync failed, will retry on next change
    } finally {
      _uploadInProgress = false;
    }

    if (_changedDuringUpload) {
      _changedDuringUpload = false;
      await _performDebouncedUpload(box);
    }
  }

  /// Upload from box with UI notification (for user-initiated actions)
  Future<void> uploadFromBoxWithNotification(Box<InventoryEntry> box) async {
    await uploadFromBox(box, notifyUI: true);
  }

  /// Download and restore inventory entries
  Future<List<InventoryEntry>?> downloadEntries() async {
    if (!isAuthenticated) {
      if (kDebugMode) {
        print('AllAppsDriveService: Download skipped - not authenticated');
      }
      return null;
    }

    try {
      final String? content;
      if (PlatformHelper.isDesktop) {
        content = await _windowsDriveService!.downloadContent();
      } else {
        content = await _mobileDriveService!.downloadContent();
      }

      if (content == null) return null;

      return await _parseInventoryContent(content);
    } catch (e) {
      if (kDebugMode) print('AllAppsDriveService: Download failed - $e');
      rethrow;
    }
  }

  /// List available backup restore points
  Future<List<Map<String, dynamic>>> listAvailableBackups() async {
    if (PlatformHelper.isDesktop) {
      return await _windowsDriveService!.listAvailableBackups();
    } else {
      return await _mobileDriveService!.listAvailableBackups();
    }
  }

  /// Download and restore from a specific backup file
  Future<String?> downloadBackupContent(String fileName) async {
    if (!isAuthenticated) {
      if (kDebugMode) {
        print('AllAppsDriveService: Download skipped - not authenticated');
      }
      return null;
    }

    try {
      if (PlatformHelper.isDesktop) {
        return await _windowsDriveService!.downloadBackupContent(fileName);
      } else {
        return await _mobileDriveService!.downloadBackupContent(fileName);
      }
    } catch (e) {
      if (kDebugMode) print('AllAppsDriveService: Backup download failed - $e');
      rethrow;
    }
  }

  /// Check if inventory file exists on Drive
  Future<bool> inventoryFileExists() {
    if (PlatformHelper.isDesktop) {
      return _windowsDriveService!.fileExists();
    } else {
      return _mobileDriveService!.fileExists();
    }
  }

  /// Delete inventory file from Drive
  Future<bool> deleteInventoryFile() {
    if (PlatformHelper.isDesktop) {
      return _windowsDriveService!.deleteContent();
    } else {
      return _mobileDriveService!.deleteContent();
    }
  }

  /// Delete all backup files (DEBUG ONLY)
  Future<int> deleteAllBackups() async {
    if (PlatformHelper.isDesktop) {
      return 0;
    } else {
      return await _mobileDriveService!.deleteAllBackups();
    }
  }

  /// Parse downloaded content into InventoryEntry objects
  Future<List<InventoryEntry>> _parseInventoryContent(String content) async {
    return compute(_parseInventoryJson, content);
  }

  /// Load sync state from Hive
  Future<void> _loadSyncState() async {
    try {
      final settingsBox = await _getSettingsBox();
      final enabled =
          settingsBox.get('syncEnabled', defaultValue: false) ?? false;
      if (PlatformHelper.isDesktop) {
        _windowsDriveService?.setSyncEnabled(enabled);
      } else {
        _mobileDriveService?.setSyncEnabled(enabled);
      }
    } catch (e) {
      if (kDebugMode) {
        print('AllAppsDriveService: Failed to load sync state - $e');
      }
    }
  }

  Future<Box<dynamic>> _getSettingsBox() async {
    if (Hive.isBoxOpen('settings')) {
      return Hive.box('settings');
    }
    return Hive.openBox('settings');
  }

  /// Save sync state to Hive
  Future<void> _saveSyncState(bool enabled) async {
    try {
      final settingsBox = await _getSettingsBox();
      await settingsBox.put('syncEnabled', enabled);
    } catch (e) {
      if (kDebugMode) {
        print('AllAppsDriveService: Failed to save sync state - $e');
      }
    }
  }

  /// Save last modified timestamp
  Future<void> _saveLastModified(DateTime timestamp) async {
    try {
      final settingsBox = await _getSettingsBox();
      await settingsBox.put('lastModified', timestamp.toIso8601String());
    } catch (e) {
      if (kDebugMode) {
        print('AllAppsDriveService: Failed to save lastModified - $e');
      }
    }
  }

  /// Persist a successful Drive upload for diagnostics. Best-effort.
  Future<void> _saveLastSyncSuccess(DateTime timestamp) async {
    try {
      final settingsBox = await _getSettingsBox();
      await settingsBox.put('lastSyncSuccessAt', timestamp.toIso8601String());
      await settingsBox.put('lastSyncError', null);
    } catch (e) {
      if (kDebugMode) {
        print('AllAppsDriveService: Failed to save lastSyncSuccessAt - $e');
      }
    }
  }

  /// Persist a failed Drive upload for diagnostics. Best-effort.
  Future<void> _saveLastSyncError(String error) async {
    try {
      final settingsBox = await _getSettingsBox();
      await settingsBox.put('lastSyncError', error);
      await settingsBox.put(
        'lastSyncErrorAt',
        DateTime.now().toUtc().toIso8601String(),
      );
    } catch (e) {
      if (kDebugMode) {
        print('AllAppsDriveService: Failed to save lastSyncError - $e');
      }
    }
  }

  /// Clear a persisted sync error. Used to drop an error that can no longer
  /// occur (e.g. the legacy UTF-16 'CodeUnits' upload failure, now that backups
  /// are written as UTF-8) so a stale diagnostic doesn't linger on the status
  /// chip. Touches ONLY the diagnostic string — never user data, the backup
  /// payload, or any Drive file — so it is always data-safe.
  Future<void> clearPersistedSyncError() async {
    try {
      final settingsBox = await _getSettingsBox();
      await settingsBox.put('lastSyncError', null);
    } catch (e) {
      if (kDebugMode) {
        print('AllAppsDriveService: Failed to clear lastSyncError - $e');
      }
    }
  }

  /// Get local last modified timestamp
  Future<DateTime?> _getLocalLastModified() async {
    try {
      final settingsBox = await _getSettingsBox();
      final timestampStr = settingsBox.get('lastModified') as String?;
      if (timestampStr != null) {
        return DateTime.parse(timestampStr);
      }
    } catch (e) {
      if (kDebugMode) {
        print('AllAppsDriveService: Failed to get lastModified - $e');
      }
    }
    return null;
  }

  /// Check if remote data is newer than local data
  /// Returns true if remote is newer, false otherwise
  /// Does NOT modify any data - only compares timestamps
  Future<bool> isRemoteNewer() async {
    if (kDebugMode) {
      print('AllAppsDriveService: isRemoteNewer() - checking timestamps...');
    }

    if (!isAuthenticated) {
      if (kDebugMode) {
        print('AllAppsDriveService: isRemoteNewer() - not authenticated');
      }
      return false;
    }

    try {
      final localSw = Stopwatch()..start();
      final localTimestamp = await _getLocalLastModified();
      localSw.stop();
      if (kDebugMode) {
        print(
          'AllAppsDriveService: isRemoteNewer() - local timestamp: ${localTimestamp?.toIso8601String() ?? "null"} (${localSw.elapsedMilliseconds}ms)',
        );
      }

      // Fast-path: extract `lastModified` from the newest backup JSON via prefix download.
      // This avoids downloading/parsing the full JSON backup while matching our conflict semantics.
      final remoteSw = Stopwatch()..start();
      final DateTime? remoteTimestamp;
      if (PlatformHelper.isDesktop) {
        remoteTimestamp = await _windowsDriveService!
            .getNewestBackupJsonLastModified(runCleanup: false);
      } else {
        remoteTimestamp = await _mobileDriveService!
            .getNewestBackupJsonLastModified(runCleanup: false);
      }
      remoteSw.stop();

      if (remoteTimestamp == null) {
        if (kDebugMode) {
          print(
            'AllAppsDriveService: isRemoteNewer() - no remote backup found (${remoteSw.elapsedMilliseconds}ms)',
          );
        }
        return false;
      }

      if (kDebugMode) {
        print(
          'AllAppsDriveService: isRemoteNewer() - remote timestamp: ${remoteTimestamp.toIso8601String()} (${remoteSw.elapsedMilliseconds}ms)',
        );
      }

      // If no local timestamp, remote is considered newer
      if (localTimestamp == null) {
        if (kDebugMode) {
          print(
            'AllAppsDriveService: isRemoteNewer() - no local timestamp, remote is newer',
          );
        }
        return true;
      }

      // Compare timestamps through the shared verdict, so this and
      // uploadIfLocalNewer() can never disagree about which side is ahead.
      final verdict = compareSyncClocks(
        local: localTimestamp,
        remote: remoteTimestamp,
      );
      if (kDebugMode) {
        print('AllAppsDriveService: isRemoteNewer() - verdict $verdict');
      }
      return verdict.shouldBlockUploads;
    } catch (e) {
      if (kDebugMode) print('AllAppsDriveService: isRemoteNewer() - error: $e');
      return false;
    }
  }

  /// Push local work that never reached Drive.
  ///
  /// The counterpart to [isRemoteNewer]. A debounced upload is only a 1000 ms
  /// timer, so backgrounding the app inside that second drops it — which is
  /// exactly what happens when someone finishes a morning ritual and puts the
  /// phone down. Nothing used to retry: startup asked only whether the remote
  /// was ahead, so a lost upload stayed lost until an unrelated edit scheduled
  /// another one.
  ///
  /// Safe by construction: an upload writes a **new timestamped backup**, never
  /// an overwrite, so pushing can't destroy anything in Drive. It runs only
  /// when the local clock is strictly ahead, and never while uploads are
  /// blocked — that guard keeps a restore the person's choice [ADR-0002]. Work
  /// from before "Clear all" is gone, so it is not pushed either.
  ///
  /// Returns true when an upload was scheduled.
  Future<bool> uploadIfLocalNewer() async {
    if (!syncEnabled || !isAuthenticated || _uploadsBlocked) return false;

    try {
      final localTimestamp = await _getLocalLastModified();
      final clearedAt = DateTime.tryParse(
        (await _getSettingsBox()).get(_clearedAtKey) as String? ?? '',
      );
      if (localTimestamp != null &&
          clearedAt != null &&
          !localTimestamp.isAfter(clearedAt)) {
        return false;
      }

      final DateTime? remoteTimestamp;
      if (PlatformHelper.isDesktop) {
        remoteTimestamp = await _windowsDriveService!
            .getNewestBackupJsonLastModified(runCleanup: false);
      } else {
        remoteTimestamp = await _mobileDriveService!
            .getNewestBackupJsonLastModified(runCleanup: false);
      }

      final verdict = compareSyncClocks(
        local: localTimestamp,
        remote: remoteTimestamp,
      );
      if (!verdict.shouldCatchUpUpload) {
        if (kDebugMode) {
          print(
            'AllAppsDriveService: uploadIfLocalNewer() - $verdict, nothing to push',
          );
        }
        return false;
      }

      if (kDebugMode) {
        print(
          'AllAppsDriveService: uploadIfLocalNewer() - local is ahead, pushing work that never uploaded',
        );
      }
      scheduleUploadFromBox();
      return true;
    } catch (e) {
      if (kDebugMode) {
        print('AllAppsDriveService: uploadIfLocalNewer() - error: $e');
      }
      return false;
    }
  }

  /// True while a debounced upload is still waiting to fire.
  bool get hasPendingUpload => _uploadDebounceTimer?.isActive ?? false;

  /// For "Clear all", before it empties the boxes: drops the backups that have
  /// not been made. They would hold nothing and become the newest ones.
  Future<void> dropUnsentChanges() async {
    _clears++;
    _uploadDebounceTimer?.cancel();
    _changedDuringUpload = false;
    LocalBackupService.instance.cancelPendingBackup();
    final settingsBox = await _getSettingsBox();
    await settingsBox.put(
      _clearedAtKey,
      DateTime.now().toUtc().toIso8601String(),
    );
    // What failed to upload is gone too.
    await clearPersistedSyncError();
  }

  /// For a restore after "Clear all": its data is work to send again. Never
  /// throws, because the restore has already succeeded.
  Future<void> dataIsBack() async {
    try {
      await (await _getSettingsBox()).delete(_clearedAtKey);
    } catch (e) {
      if (kDebugMode) print('AllAppsDriveService: clearedAt not removed - $e');
    }
  }

  /// Run a pending debounced upload now instead of waiting out the timer.
  ///
  /// Called when the app is about to be backgrounded. The debounce exists to
  /// coalesce rapid edits, but the OS can suspend the process before it
  /// elapses, and a lost timer is lost data-in-transit.
  Future<void> flushPendingUpload() async {
    if (!hasPendingUpload) return;
    _uploadDebounceTimer?.cancel();
    _uploadDebounceTimer = null;
    if (kDebugMode) {
      print('AllAppsDriveService: flushing a pending upload before suspend');
    }
    await _performDebouncedUpload();
  }

  /// @deprecated This method always returns false. Auto-restore is disabled for data safety.
  /// Use [isRemoteNewer] to check if remote has newer data, then prompt user to fetch manually.
  /// Local data is ONLY modified through explicit user action (tap "Restore from backup").
  @Deprecated(
    'Auto-restore disabled. Use isRemoteNewer() and prompt user instead.',
  )
  Future<bool> checkAndSyncIfNeeded() async {
    // SAFETY: Never automatically modify local data.
    return false;
  }

  /// Notify upload count to listeners
  void _notifyUploadCount() {
    try {
      if (Hive.isBoxOpen('entries')) {
        final box = Hive.box<InventoryEntry>('entries');
        _uploadCountController.add(box.length);
      }
    } catch (e) {
      if (kDebugMode) {
        print('AllAppsDriveService: Failed to get entries count - $e');
      }
    }
  }

  /// Dispose resources
  void dispose() {
    if (PlatformHelper.isDesktop) {
      _windowsDriveService?.dispose();
    } else {
      _mobileDriveService?.dispose();
    }
    _uploadDebounceTimer?.cancel();
    _uploadCountController.close();
    _uploadsBlockedController.close();
  }
}

// --------------------------------------------------------------------------
// Static parsing function for compute isolate
// --------------------------------------------------------------------------

/// Parse JSON content into InventoryEntry list (runs in isolate)
List<InventoryEntry> _parseInventoryJson(String content) {
  try {
    final decoded = json.decode(content) as Map<String, dynamic>;

    final entries = decoded['entries'] as List<dynamic>?;
    if (entries == null) return [];

    if (kDebugMode && entries.isNotEmpty) {
      debugPrint('_parseInventoryJson: First entry raw JSON: ${entries.first}');
      debugPrint(
        '_parseInventoryJson: Has iAmId field? ${(entries.first as Map).containsKey('iAmId')}',
      );
      if ((entries.first as Map).containsKey('iAmId')) {
        debugPrint(
          '_parseInventoryJson: iAmId value: ${(entries.first as Map)['iAmId']}',
        );
      }
    }

    return entries
        .cast<Map<String, dynamic>>()
        .map((item) => InventoryEntry.fromJson(item))
        .toList();
  } catch (e) {
    if (kDebugMode) print('Failed to parse inventory JSON: $e');
    return [];
  }
}
