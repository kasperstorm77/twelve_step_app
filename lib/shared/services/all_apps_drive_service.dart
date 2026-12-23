import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:hive_flutter/hive_flutter.dart';

import '../utils/platform_helper.dart';
import 'backup_file.dart';
import 'google_drive/drive_backups.dart';
import 'google_drive/mobile_google_auth_service.dart';
import 'google_drive/windows_google_auth_service.dart';
import 'local_backup_service.dart';
import 'sync_clocks.dart';
import 'sync_payload_builder.dart';

/// Keeps the person's Drive in step with this device, for the whole app.
///
/// What it knows is in the `settings` box:
/// * `lastModified`: the newest data in Drive that this device has seen. Only
///   data that is newer than this can hold something the device lacks.
/// * `unsentChanges`: there is work here that Drive does not have.
///
/// A device uploads by itself, but only after it has seen that Drive holds
/// nothing newer. When Drive does, uploads are blocked and the person is asked
/// [ADR-0002]. An upload is always a new file.
///
/// Listeners hear about sign-in, the sync switch and blocked uploads.
class AllAppsDriveService extends ChangeNotifier {
  AllAppsDriveService._();
  static final AllAppsDriveService instance = AllAppsDriveService._();

  static const _syncEnabledKey = 'syncEnabled';
  static const _lastModifiedKey = 'lastModified';
  static const _unsentKey = 'unsentChanges';
  static const _accountKey = 'syncAccount';

  /// The time in an upload that was started. If the app is closed before Drive
  /// answers, the file found there later is this device's own.
  static const _uploadStartedKey = 'uploadStartedAt';

  /// Quick changes, such as a list that is reordered, go up together.
  static const _uploadDelay = Duration(seconds: 1);

  DriveBackups? _drive;
  Timer? _uploadTimer;

  /// Ends when the upload or the restore that runs has ended, well or not.
  Future<void>? _runningUpload;
  Future<bool>? _runningCheck;
  Future<void>? _runningStart;

  /// Counts changes, to see whether one came while an upload ran.
  int _changes = 0;

  bool _uploadsBlocked = false;

  /// Drive was asked for newer data since the app was last opened.
  bool _checked = false;

  @visibleForTesting
  set driveForTesting(DriveBackups? drive) {
    _uploadTimer?.cancel();
    _drive = drive;
    _checked = false;
    _uploadsBlocked = false;
  }

  Box<dynamic> get _settings => Hive.box<dynamic>('settings');

  DateTime? _time(String key) =>
      DateTime.tryParse(_settings.get(key) as String? ?? '');

  bool get isAuthenticated => _drive?.account.isSignedIn ?? false;
  String? get accountName => _drive?.account.name;
  bool get syncEnabled => _settings.get(_syncEnabledKey) == true;

  /// Drive has newer data and the person has not chosen yet.
  bool get uploadsBlocked => _uploadsBlocked;

  bool get _hasUnsentChanges => _settings.get(_unsentKey) == true;

  // ---------------------------------------------------------------------------
  // Account
  // ---------------------------------------------------------------------------

  /// Signs in again without asking, if the person was signed in.
  Future<void> initialize() =>
      _runningStart ??= _initialize().whenComplete(() => _runningStart = null);

  Future<void> _initialize() async {
    final drive = await _openDrive();
    if (!drive.account.isSignedIn) await drive.account.signInSilently();
    if (drive.account.isSignedIn) {
      if (_settings.get(_syncEnabledKey) == null) {
        await _settings.put(_syncEnabledKey, true);
      }
      // Installations from before the account was remembered.
      if (_settings.get(_accountKey) == null) {
        await _settings.put(_accountKey, drive.account.id);
      }
    }
    notifyListeners();
  }

  Future<DriveBackups> _openDrive() async => _drive ??= DriveBackups(
    PlatformHelper.isDesktop
        ? WindowsGoogleAuthService(
            await Hive.openBox<dynamic>('windows_google_credentials'),
          )
        : MobileGoogleAuthService(),
  );

  /// Asks the person to sign in, and turns sync on. False when they cancel;
  /// throws when it fails.
  Future<bool> signIn() async {
    await _runningStart;
    final drive = await _openDrive();
    if (!await drive.signIn()) return false;

    // What this device has seen says nothing about another account's Drive.
    final account = drive.account.id;
    if (account == null || account != _settings.get(_accountKey)) {
      await _settings.deleteAll([_lastModifiedKey, _uploadStartedKey]);
      await _settings.put(_accountKey, account);
      if (SyncPayloadBuilder.hasData) await _markUnsent();
    }
    _checked = false;
    _uploadsBlocked = false;
    await _settings.put(_syncEnabledKey, true);
    notifyListeners();
    return true;
  }

  Future<void> signOut() async {
    _uploadTimer?.cancel();
    await _settings.put(_syncEnabledKey, false);
    await _drive?.signOut();
    await _settings.delete('lastSyncError');
    _checked = false;
    _uploadsBlocked = false;
    notifyListeners();
  }

  Future<void> setSyncEnabled(bool enabled) async {
    // An older version did not note what was written while sync was off.
    if (enabled && SyncPayloadBuilder.hasData) await _markUnsent();
    await _settings.put(_syncEnabledKey, enabled);
    notifyListeners();
  }

  // ---------------------------------------------------------------------------
  // Which side is newer
  // ---------------------------------------------------------------------------

  /// At start-up and when the app comes back: looks for newer data in Drive,
  /// and sends what never got there. Never throws.
  Future<void> syncWithDrive() async {
    _checked = false;
    try {
      if (!isAuthenticated) await initialize();
      if (!syncEnabled || !isAuthenticated) return;
      if (await checkDrive()) await sendUnsentChanges();
    } catch (e) {
      if (kDebugMode) print('AllAppsDriveService: start failed: $e');
      if (_hasUnsentChanges) await _saveError(e);
    }
  }

  /// When the app comes back. Another device may have uploaded meanwhile, and
  /// the person should hear of that before they write on older data.
  Future<void> resume() async {
    _checked = false;
    if (syncEnabled) await syncWithDrive();
  }

  /// Whether this device may upload. False, and uploads blocked, when Drive
  /// has newer data. Throws when Drive could not be asked.
  Future<bool> checkDrive() async {
    if (_uploadsBlocked) return false;
    if (_checked) return true;
    return _runningCheck ??= _check().whenComplete(() => _runningCheck = null);
  }

  Future<bool> _check() async {
    final drive = _drive;
    if (drive == null) throw const NotSignedInException();
    final remote = await drive.newestLastModified();
    if (remote != null &&
        _time(_uploadStartedKey)?.isAtSameMomentAs(remote) == true) {
      await _settings.put(_lastModifiedKey, remote.toIso8601String());
    }

    final local = _time(_lastModifiedKey);
    final verdict = compareSyncClocks(local: local, remote: remote);
    _checked = true;
    if (verdict.shouldBlockUploads) {
      blockUploads();
      return false;
    }
    // An older version noted an upload that failed only by its time, and a
    // Drive that was emptied needs the data again. An app that is empty, as
    // after "Clear all", has nothing to send.
    if (verdict.shouldCatchUpUpload && SyncPayloadBuilder.hasData) {
      await _markUnsent();
    }
    return true;
  }

  void blockUploads() => _setBlocked(true);

  void unblockUploads() => _setBlocked(false);

  void _setBlocked(bool blocked) {
    if (_uploadsBlocked == blocked) return;
    _uploadsBlocked = blocked;
    notifyListeners();
  }

  /// The person chose this device's data over what is in Drive: by "Keep
  /// Local", or by going back to an older backup. It becomes the newest.
  Future<void> keepLocalData() async {
    if (SyncPayloadBuilder.hasData) await _markUnsent();
    await _settings.put(
      _lastModifiedKey,
      DateTime.now().toUtc().toIso8601String(),
    );
    _checked = true;
    unblockUploads();
    if (_hasUnsentChanges) _startUploadTimer();
  }

  // ---------------------------------------------------------------------------
  // Changes
  // ---------------------------------------------------------------------------

  Future<void> _markUnsent() async {
    _changes++;
    if (!_hasUnsentChanges) await _settings.put(_unsentKey, true);
  }

  /// Every service calls this after it has written to a box. The change goes
  /// into a local backup, and to Drive when sync is on. It is remembered as
  /// not sent until Drive has it, so it survives a closed app, a missing
  /// connection and a sync that is off.
  void scheduleUploadFromBox() {
    LocalBackupService.instance.scheduleBackup();
    _markUnsent();
    _startUploadTimer();
  }

  void _startUploadTimer() {
    if (!syncEnabled || _uploadsBlocked) return;
    _uploadTimer?.cancel();
    _uploadTimer = Timer(_uploadDelay, sendUnsentChanges);
  }

  /// Sends a change that still waits, before the app is suspended and the
  /// timer with it.
  Future<void> flushPendingUpload() async {
    if (_uploadTimer?.isActive ?? false) await sendUnsentChanges();
  }

  /// For "Clear all", before it empties the boxes: drops the backups that have
  /// not been made. They would hold nothing and become the newest ones.
  Future<void> dropUnsentChanges() async {
    _uploadTimer?.cancel();
    LocalBackupService.instance.cancelPendingBackup();
    await _settings.put(_unsentKey, false);
    // What failed to upload is gone too.
    await _settings.delete('lastSyncError');
  }

  /// Runs [restore] while nothing is uploaded: an upload under way ends first,
  /// and one that is asked for meanwhile waits. It would send half of the
  /// restored data, or put what was replaced on top in Drive.
  Future<T> withoutUploads<T>(Future<T> Function() restore) async {
    final release = await _holdUploads();
    try {
      return await restore();
    } finally {
      release();
    }
  }

  /// Data that was already on this device, or came as a file, is in place. The
  /// device has seen no more of Drive than before. Never throws, because the
  /// restore has already succeeded.
  Future<void> dataRestored() async {
    try {
      await _markUnsent();
    } catch (e) {
      if (kDebugMode) print('AllAppsDriveService: restore not noted: $e');
    }
  }

  /// A backup from Drive, last changed at [asOf], is in place. [newest] is what
  /// the person was told; an upload since then makes it an older one.
  Future<void> driveDataFetched(DateTime? asOf, {required bool newest}) async {
    final seen = _time(_lastModifiedKey);
    final older = asOf != null && seen != null && asOf.isBefore(seen);
    if (!newest || older) return keepLocalData();

    _uploadTimer?.cancel();
    await _settings.putAll({
      if (asOf != null) _lastModifiedKey: asOf.toUtc().toIso8601String(),
      _unsentKey: false,
    });
    // Another device may have uploaded since the list was read.
    _checked = false;
    unblockUploads();
  }

  // ---------------------------------------------------------------------------
  // Upload
  // ---------------------------------------------------------------------------

  /// An upload the person asks for, also when sync is off. False when Drive
  /// has newer data; throws when it failed.
  Future<bool> uploadNow() => _upload(onlyUnsent: false);

  /// Uploads when there is something Drive does not have. Never throws.
  Future<void> sendUnsentChanges() async {
    if (!syncEnabled || !_hasUnsentChanges) return;
    try {
      await _upload(onlyUnsent: true);
    } catch (e) {
      // Remembered for the status line, and tried again at the next change,
      // when the app comes back and at the next start.
      if (kDebugMode) print('AllAppsDriveService: background sync failed: $e');
    }
  }

  Future<bool> _upload({required bool onlyUnsent}) async {
    _uploadTimer?.cancel();
    final release = await _holdUploads();
    try {
      if (!isAuthenticated) await initialize();
      if (!await checkDrive()) return false;
      // "Clear all", or the upload before this one, came first. An app without
      // data uploads only when asked to: it would replace the newest backup.
      if (onlyUnsent && !(_hasUnsentChanges && SyncPayloadBuilder.hasData)) {
        return false;
      }

      final changes = _changes;
      final payload = SyncPayloadBuilder.buildPayload();
      final time = payload['lastModified'] as String;
      await _settings.put(_uploadStartedKey, time);
      await _drive!.upload(json.encode(payload));
      await _settings.putAll({
        _lastModifiedKey: time,
        'lastSyncSuccessAt': time,
        if (changes == _changes) _unsentKey: false,
      });
      await _settings.delete('lastSyncError');
      await _drive?.cleanUp();
      return true;
    } catch (e) {
      // Drive may have the file all the same. The next upload asks before it
      // forgets the time of this one.
      _checked = false;
      await _saveError(e);
      rethrow;
    } finally {
      release();
    }
  }

  /// Waits for its turn; the next one waits until the result is called.
  Future<void Function()> _holdUploads() async {
    while (_runningUpload != null) {
      await _runningUpload;
    }
    final ended = Completer<void>();
    _runningUpload = ended.future;
    return () {
      _runningUpload = null;
      ended.complete();
    };
  }

  Future<void> _saveError(Object error) =>
      _settings.put('lastSyncError', error.toString());

  // ---------------------------------------------------------------------------
  // Backups in Drive. All throw when Drive could not be asked.
  // ---------------------------------------------------------------------------

  /// Newest first.
  Future<List<BackupFile>> listAvailableBackups() => _signedInDrive.list();

  /// Null when the backup is no longer there.
  Future<String?> downloadBackup(BackupFile backup) =>
      _signedInDrive.download(backup);

  /// For development only.
  Future<void> deleteAllBackups() => _signedInDrive.deleteAll();

  DriveBackups get _signedInDrive =>
      _drive ?? (throw const NotSignedInException());
}
