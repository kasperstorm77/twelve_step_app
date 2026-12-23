import 'dart:async';
import 'package:flutter/foundation.dart';
import 'drive_config.dart';
import 'windows_drive_service.dart';

// --------------------------------------------------------------------------
// Windows Drive Service Wrapper - Windows Only
// --------------------------------------------------------------------------

/// High-level Google Drive service wrapper for Windows
/// Matches MobileDriveService API with events and backup management
class WindowsDriveServiceWrapper {
  final WindowsDriveService _driveService;

  bool _syncEnabled;

  // Events
  final StreamController<bool> _syncStateController =
      StreamController.broadcast();
  final StreamController<String> _uploadController =
      StreamController.broadcast();
  final StreamController<String> _downloadController =
      StreamController.broadcast();
  final StreamController<String> _errorController =
      StreamController.broadcast();

  WindowsDriveServiceWrapper({
    required WindowsDriveService driveService,
    bool syncEnabled = false,
  }) : _driveService = driveService,
       _syncEnabled = syncEnabled;

  // Factory constructor
  static Future<WindowsDriveServiceWrapper> create({
    required GoogleDriveConfig config,
    bool syncEnabled = false,
  }) async {
    final driveService = await WindowsDriveService.create();
    return WindowsDriveServiceWrapper(
      driveService: driveService,
      syncEnabled: syncEnabled,
    );
  }

  // Getters
  bool get syncEnabled => _syncEnabled;
  bool get isAuthenticated => _driveService.isSignedIn;
  WindowsDriveService get driveService => _driveService;

  // Streams
  Stream<bool> get onSyncStateChanged => _syncStateController.stream;
  Stream<String> get onUpload => _uploadController.stream;
  Stream<String> get onDownload => _downloadController.stream;
  Stream<String> get onError => _errorController.stream;

  /// Initialize the service
  Future<void> initialize() async {
    await _driveService.initializeAuth();
  }

  /// Set sync enabled state
  Future<void> setSyncEnabled(bool enabled) async {
    if (kDebugMode) {
      print('WindowsDriveServiceWrapper: setSyncEnabled($enabled)');
    }
    _syncEnabled = enabled;
    _syncStateController.add(enabled);
  }

  /// Upload content to Drive. Throws when it did not get there.
  Future<void> uploadContent(String content) async {
    if (!_syncEnabled) return;
    try {
      await _driveService.uploadBackup(content);
      _uploadController.add(content);
      if (kDebugMode) print('Windows Drive: Upload successful');
    } catch (e) {
      if (kDebugMode) print('Windows Drive: Upload failed: $e');
      _errorController.add(e.toString());
      rethrow;
    }
  }

  /// Download content from Drive (reads the most recent backup file)
  Future<String?> downloadContent() async {
    if (!_driveService.isSignedIn) {
      if (kDebugMode) print('Windows Drive: Not signed in');
      return null;
    }

    try {
      // Find the most recent backup file
      final backups = await listAvailableBackups();
      if (backups.isEmpty) {
        if (kDebugMode) print('Windows Drive: No backup files found');
        return null;
      }

      // backups are sorted newest first, so take the first one
      final mostRecent = backups.first;
      final fileName = mostRecent['fileName'] as String;
      if (kDebugMode) {
        print('Windows Drive: Downloading most recent backup: $fileName');
      }

      final content = await _driveService.downloadBackupContent(fileName);

      if (content != null) {
        _downloadController.add(content);
      }

      return content;
    } catch (e) {
      if (kDebugMode) print('Windows Drive: Download failed: $e');
      _errorController.add(e.toString());
      return null;
    }
  }

  /// List available backup files from Drive
  Future<List<Map<String, dynamic>>> listAvailableBackups() async {
    if (!_driveService.isSignedIn) {
      if (kDebugMode) print('Windows Drive: Not signed in');
      return [];
    }

    try {
      return await _driveService.listAvailableBackups();
    } catch (e) {
      if (kDebugMode) print('Windows Drive: List backups failed: $e');
      _errorController.add(e.toString());
      return [];
    }
  }

  /// Get the newest backup's Drive-modified timestamp (fast conflict check).
  Future<DateTime?> getNewestBackupModifiedTime({
    bool runCleanup = false,
  }) async {
    if (!_driveService.isSignedIn) {
      if (kDebugMode) print('Windows Drive: Not signed in');
      return null;
    }

    return _driveService.getNewestBackupModifiedTime(runCleanup: runCleanup);
  }

  /// Get the newest backup's `lastModified` timestamp from the JSON itself.
  Future<DateTime?> getNewestBackupJsonLastModified({
    bool runCleanup = false,
  }) async {
    if (!_driveService.isSignedIn) {
      if (kDebugMode) print('Windows Drive: Not signed in');
      return null;
    }

    return _driveService.getNewestBackupJsonLastModified(
      runCleanup: runCleanup,
    );
  }

  /// Download content from a specific backup file
  Future<String?> downloadBackupContent(String fileName) async {
    if (!_driveService.isSignedIn) {
      if (kDebugMode) print('Windows Drive: Not signed in');
      return null;
    }

    try {
      return await _driveService.downloadBackupContent(fileName);
    } catch (e) {
      if (kDebugMode) print('Windows Drive: Download backup failed: $e');
      _errorController.add(e.toString());
      return null;
    }
  }

  /// Check if file exists on Drive
  Future<bool> fileExists() async {
    if (!_driveService.isSignedIn) return false;

    try {
      return await _driveService.fileExists(
        fileName: _driveService.config.fileName,
      );
    } catch (e) {
      if (kDebugMode) print('Windows Drive: File exists check failed: $e');
      return false;
    }
  }

  /// Delete file from Drive
  Future<bool> deleteContent() async {
    if (!_driveService.isSignedIn) return false;

    try {
      return await _driveService.deleteFile(
        fileName: _driveService.config.fileName,
      );
    } catch (e) {
      if (kDebugMode) print('Windows Drive: Delete failed: $e');
      _errorController.add(e.toString());
      return false;
    }
  }

  /// Dispose resources
  void dispose() {
    _syncStateController.close();
    _uploadController.close();
    _downloadController.close();
    _errorController.close();
  }
}
