import 'package:flutter/foundation.dart';
import 'package:googleapis/drive/v3.dart' show DetailedApiRequestError;

import '../backup_file.dart';
import 'drive_account.dart';
import 'drive_auth_errors.dart';
import 'drive_crud_client.dart';

/// The backups in one account's Drive, on phones and on computers alike.
///
/// Every method throws when Drive could not be asked, so nobody takes a
/// failure for "there is nothing".
class DriveBackups {
  DriveBackups(this.account);

  final DriveAccount account;

  /// Long enough for a slow connection. Without a limit, one request that
  /// never ends would hold back every upload after it.
  static const _patience = Duration(minutes: 1);

  static final _lastModifiedPattern = RegExp(r'"lastModified"\s*:\s*"([^"]+)"');

  GoogleDriveCrudClient? _client;

  Future<bool> signIn() {
    _client = null;
    return account.signIn();
  }

  Future<void> signOut() {
    _client = null;
    return account.signOut();
  }

  /// All backups, newest first.
  Future<List<BackupFile>> list() async {
    final files = await _request((client) => client.findBackupFiles());
    final backups = files
        .map(
          (file) => BackupFile.tryParse(
            file.name,
            id: file.id,
            created: file.createdTime,
          ),
        )
        .nonNulls
        .toList();
    BackupFile.sortNewestFirst(backups);
    return backups;
  }

  /// When the data in the newest backup was last changed; null when Drive has
  /// no backup.
  ///
  /// The time stands at the start of the file, so a small part is enough.
  Future<DateTime?> newestLastModified() async {
    final backups = await list();
    if (backups.isEmpty) return null;
    final newest = backups.first;

    for (final maxBytes in const [8192, 65536]) {
      final start = await _request(
        (client) => client.readFilePrefix(newest.id!, maxBytes: maxBytes),
      );
      final found = _lastModifiedIn(start);
      if (found != null) return found;
    }
    final whole = await _request((client) => client.readFile(newest.id!));
    return _lastModifiedIn(whole) ?? (newest.created ?? newest.date).toUtc();
  }

  static DateTime? _lastModifiedIn(String? content) {
    final time = _lastModifiedPattern.firstMatch(content ?? '')?.group(1);
    return time == null ? null : DateTime.tryParse(time)?.toUtc();
  }

  /// The content of [backup]; null when it is no longer in Drive.
  Future<String?> download(BackupFile backup) async {
    try {
      return await _request((client) => client.readFile(backup.id!));
    } on DetailedApiRequestError catch (e) {
      if (e.status == 404) return null;
      rethrow;
    }
  }

  /// Writes [content] as a new backup. No file is ever overwritten.
  Future<void> upload(String content) => _request(
    (client) => client.createDatedBackupFile(content, DateTime.now()),
  );

  /// Deletes the backups that are no longer kept. After an upload only, so a
  /// new installation can still see the old ones. The next upload tries again
  /// when it fails.
  Future<void> cleanUp() async {
    try {
      await _delete(
        BackupFile.outdated(await list(), now: DateTime.now(), monthly: true),
      );
    } catch (e) {
      if (kDebugMode) print('DriveBackups: clean-up failed: $e');
    }
  }

  /// Deletes every backup. For development only.
  Future<void> deleteAll() async => _delete(await list());

  Future<void> _delete(List<BackupFile> backups) async {
    for (final backup in backups) {
      try {
        await _request((client) => client.deleteFile(backup.id!));
      } on DetailedApiRequestError catch (e) {
        if (e.status != 404) rethrow; // Gone already
      }
    }
  }

  /// Runs [request], and once more with a new token when Drive refuses the
  /// credential. A token lives for an hour while the person stays signed in.
  Future<T> _request<T>(
    Future<T> Function(GoogleDriveCrudClient client) request,
  ) async {
    try {
      return await request(await _connect()).timeout(_patience);
    } catch (e) {
      if (!isRecoverableAuthError(e) || !await account.renewToken()) rethrow;
      _client = null;
      return request(await _connect()).timeout(_patience);
    }
  }

  Future<GoogleDriveCrudClient> _connect() async {
    final client = _client ??= await account.createDriveClient();
    return client ?? (throw const NotSignedInException());
  }
}

/// There is no account, or it gives no access to Drive.
class NotSignedInException implements Exception {
  const NotSignedInException();

  @override
  String toString() => 'Not authenticated';
}
