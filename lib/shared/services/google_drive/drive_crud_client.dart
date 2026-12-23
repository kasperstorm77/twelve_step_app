import 'dart:async';
import 'dart:convert';
import 'package:googleapis/drive/v3.dart' as drive_api;
import 'package:googleapis_auth/googleapis_auth.dart' as auth;
import 'package:http/http.dart' as http;
import '../backup_file.dart';
import 'drive_config.dart';

/// The requests to Drive, and nothing else.
class GoogleDriveCrudClient {
  final drive_api.DriveApi _driveApi;
  final auth.AuthClient _authClient;

  GoogleDriveCrudClient._(this._driveApi, this._authClient);

  factory GoogleDriveCrudClient({required String accessToken}) {
    final authClient = auth.authenticatedClient(
      http.Client(),
      auth.AccessCredentials(
        auth.AccessToken(
          'Bearer',
          accessToken,
          DateTime.now().toUtc().add(const Duration(minutes: 59)),
        ),
        null,
        [driveScope],
      ),
    );
    return GoogleDriveCrudClient._(drive_api.DriveApi(authClient), authClient);
  }

  /// Decode raw backup bytes into a string.
  ///
  /// Backups are written as UTF-8 (see [createDatedBackupFile]). Decode
  /// strictly first; if the bytes are not valid UTF-8 it's a legacy backup written via
  /// `String.codeUnits` — i.e. Latin1 for the chars <= 0xFF that such files are
  /// guaranteed to contain (chars > 0xFF never uploaded successfully under the
  /// old path, so no legacy file contains them). Falling back to Latin1
  /// preserves those characters (e.g. Danish æ/ø/å), keeping every
  /// previously-saved backup readable.
  ///
  /// Known, accepted limitation: a legacy file whose stored text already
  /// contained literal adjacent mojibake bytes forming a valid UTF-8 sequence
  /// (e.g. the two characters "Ã©" = bytes [0xC3, 0xA9]) decodes as the composed
  /// char ("é") without error. This only affects pre-existing double-encoded
  /// data and can never occur for new (always-UTF-8) backups.
  static String decodeBackupBytes(List<int> bytes) {
    try {
      return utf8.decode(bytes);
    } on FormatException {
      return latin1.decode(bytes);
    }
  }

  /// Read file content by ID
  Future<String?> readFile(String fileId) async {
    final media =
        await _driveApi.files.get(
              fileId,
              downloadOptions: drive_api.DownloadOptions.fullMedia,
            )
            as drive_api.Media?;

    if (media != null) {
      final bytes = await media.stream.expand((chunk) => chunk).toList();
      return decodeBackupBytes(bytes);
    }
    return null;
  }

  /// Read only the first part of a file using an HTTP Range request.
  ///
  /// Useful for extracting small metadata fields from JSON (e.g., `lastModified`)
  /// without downloading the full backup file.
  Future<String?> readFilePrefix(String fileId, {int maxBytes = 8192}) async {
    if (maxBytes <= 0) return '';

    final end = maxBytes - 1;
    final uri = Uri.parse(
      'https://www.googleapis.com/drive/v3/files/$fileId?alt=media',
    );
    final response = await _authClient.get(
      uri,
      headers: {'Range': 'bytes=0-$end'},
    );

    if (response.statusCode == 206 || response.statusCode == 200) {
      // The JSON is ASCII/UTF-8; if we cut mid-codepoint, allow malformed.
      return utf8.decode(response.bodyBytes, allowMalformed: true);
    }

    return null;
  }

  /// Every backup in the app's folder. Drive gives 100 files unless asked for
  /// more, and one busy day can make that many.
  Future<List<drive_api.File>> findBackupFiles() async {
    final result = await _driveApi.files.list(
      q: "name contains '${BackupFile.baseName}' and trashed=false",
      spaces: driveFolder,
      pageSize: 1000,
      orderBy: 'createdTime desc',
      $fields: 'files(id, name, createdTime)',
    );
    return result.files ?? [];
  }

  /// Creates a new file, named after [date].
  Future<void> createDatedBackupFile(String content, DateTime date) async {
    final bytes = utf8.encode(content);
    await _driveApi.files.create(
      drive_api.File()
        ..name = BackupFile.nameFor(date)
        ..mimeType = 'application/json'
        ..parents = [driveFolder],
      uploadMedia: drive_api.Media(Stream.value(bytes), bytes.length),
    );
  }

  Future<void> deleteFile(String fileId) => _driveApi.files.delete(fileId);
}
