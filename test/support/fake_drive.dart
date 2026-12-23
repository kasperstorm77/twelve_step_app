import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:googleapis/drive/v3.dart' as drive_api;
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';
import 'package:twelvestepsapp/shared/services/backup_file.dart';
import 'package:twelvestepsapp/shared/services/google_drive/drive_account.dart';
import 'package:twelvestepsapp/shared/services/google_drive/drive_crud_client.dart';

/// A Google account that signs in when asked.
class FakeAccount implements DriveAccount {
  FakeAccount(this.drive, {this.isSignedIn = true, this.id = 'account'});

  final FakeDrive drive;
  @override
  bool isSignedIn;
  @override
  String? id;
  @override
  String? get name => id;

  /// Whether the phone still knows the account when the app starts.
  bool remembered = true;
  int renewals = 0;

  @override
  Future<bool> signInSilently() async => isSignedIn = remembered;
  @override
  Future<bool> signIn() async => isSignedIn = true;
  @override
  Future<void> signOut() async => isSignedIn = false;
  @override
  Future<bool> renewToken() async {
    renewals++;
    return true;
  }

  @override
  Future<GoogleDriveCrudClient?> createDriveClient() async =>
      isSignedIn ? drive : null;
}

/// The app's folder in Drive. It can refuse requests, or keep an upload
/// waiting.
class FakeDrive extends Fake implements GoogleDriveCrudClient {
  final files = <drive_api.File>[];
  final contents = <String, String>{};

  /// What was uploaded, oldest first.
  final uploads = <String>[];

  /// Thrown by every request, or by the next [refusals] when that is set.
  Object? error;
  int? refusals;
  int requests = 0;

  /// The content of the first upload has reached Drive.
  final received = Completer<String>();

  /// The next upload is stored, but its answer never arrives.
  bool answerLost = false;

  /// An upload waits for this before it is stored.
  Completer<void>? gate;

  void _request() {
    requests++;
    final error = this.error;
    if (error == null) return;
    if (refusals case final left?) {
      if (left == 0) return;
      refusals = left - 1;
    }
    throw error;
  }

  /// Puts a backup there, as another device would. [name] is its local time.
  void add(String content, {required DateTime created, DateTime? name}) {
    final id = 'file${files.length}';
    contents[id] = content;
    files.add(
      drive_api.File()
        ..id = id
        ..name = BackupFile.nameFor(name ?? created.toLocal())
        ..createdTime = created,
    );
  }

  @override
  Future<List<drive_api.File>> findBackupFiles() async {
    _request();
    return [...files];
  }

  @override
  Future<String?> readFile(String fileId) async {
    _request();
    return contents[fileId] ??
        (throw drive_api.DetailedApiRequestError(404, 'File not found'));
  }

  @override
  Future<String?> readFilePrefix(String fileId, {int maxBytes = 8192}) async {
    final whole = await readFile(fileId);
    return whole!.length > maxBytes ? whole.substring(0, maxBytes) : whole;
  }

  @override
  Future<void> createDatedBackupFile(String content, DateTime date) async {
    if (!received.isCompleted) received.complete(content);
    await gate?.future;
    _request();
    uploads.add(content);
    add(content, created: DateTime.now().toUtc(), name: date);
    if (answerLost) {
      answerLost = false;
      throw TimeoutException('no answer');
    }
  }

  @override
  Future<void> deleteFile(String fileId) async {
    _request();
    files.removeWhere((file) => file.id == fileId);
    contents.remove(fileId);
  }
}

/// Sends the app's folders to [path].
class TemporaryPaths extends PathProviderPlatform
    with MockPlatformInterfaceMixin {
  TemporaryPaths(this.path);
  final String path;

  @override
  Future<String?> getApplicationDocumentsPath() async => path;
  @override
  Future<String?> getApplicationSupportPath() async => path;
}
