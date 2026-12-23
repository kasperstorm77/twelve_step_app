import 'package:flutter_test/flutter_test.dart';
import 'package:googleapis/drive/v3.dart' as drive_api;
import 'package:googleapis_auth/googleapis_auth.dart'
    show AccessDeniedException;
import 'package:twelvestepsapp/shared/services/google_drive/drive_config.dart';
import 'package:twelvestepsapp/shared/services/google_drive/drive_crud_client.dart';
import 'package:twelvestepsapp/shared/services/google_drive/mobile_drive_service.dart';
import 'package:twelvestepsapp/shared/services/google_drive/mobile_google_auth_service.dart';

/// An access token lives an hour and the app keeps the one it got. Every
/// request to Drive renews a dead token and tries once more, so the first
/// Fetch after a pause works.
void main() {
  // The exact text from a phone, see drive_auth_error_test.dart.
  final deadToken = AccessDeniedException(
    'Access was denied (www-authenticate header was: Bearer '
    'realm="https://accounts.google.com/", error="invalid_token").',
  );

  late _Account account;
  late MobileDriveService service;

  setUp(() {
    account = _Account();
    service = MobileDriveService(
      config: account.config,
      syncEnabled: true,
      authService: account,
    );
  });

  final requests = <String, (Future<Object?> Function(), Matcher)>{
    'the list of backups': (() => service.listAvailableBackups(), hasLength(1)),
    'a backup\'s content': (
      () => service.downloadBackupContent(_file),
      equals(_content),
    ),
    'the newest backup\'s time': (
      () => service.getNewestBackupJsonLastModified(),
      equals(DateTime.utc(2026, 12, 23, 9)),
    ),
  };

  for (final MapEntry(key: what, value: (read, expected)) in requests.entries) {
    test('$what is read with a new token when the old one is dead', () async {
      account.refuse(deadToken, times: 1);
      expect(await read(), expected);
      expect(account.renewals, 1);
    });

    test('$what: a token that works is not renewed', () async {
      expect(await read(), expected);
      expect(account.renewals, 0);
    });

    test('$what: a network fault does not renew the token', () async {
      account.refuse(Exception('Failed host lookup'), times: 1);
      await _settled(read);
      expect(account.renewals, 0);
      expect(account.requests, 1);
    });

    test('$what: one retry, then it gives up', () async {
      account.refuse(deadToken, times: 9);
      await _settled(read);
      expect(account.renewals, 1);
      expect(account.requests, 2);
    });
  }

  test('an upload renews a dead token too', () async {
    account.refuse(deadToken, times: 1);
    await service.uploadContent(_content);
    expect(account.renewals, 1);
    expect(account.uploads, [_content]);
  });

  test('an upload without access to Drive reports it', () async {
    account.reachable = false;
    await expectLater(service.uploadContent(_content), throwsStateError);
    expect(account.uploads, isEmpty);
  });

  test('an upload that is refused twice reports the error', () async {
    account.refuse(deadToken, times: 9);
    await expectLater(
      service.uploadContent(_content),
      throwsA(isA<AccessDeniedException>()),
    );
    expect(account.renewals, 1);
  });
}

const _file = 'twelve_steps_backup_2026-12-23_10-00-00.json';
const _content = '{"lastModified":"2026-12-23T09:00:00.000Z"}';

/// Ends [request] whether it reports a failure by throwing or by its value.
Future<void> _settled(Future<Object?> Function() request) async {
  try {
    await request();
  } catch (_) {}
}

/// A signed-in account whose Drive refuses as many requests as it is told to.
class _Account extends Fake implements MobileGoogleAuthService {
  @override
  final config = const GoogleDriveConfig(
    fileName: 'twelve_steps_backup.json',
    mimeType: 'application/json',
    scope: 'https://www.googleapis.com/auth/drive.appdata',
    parentFolder: 'appDataFolder',
  );

  final uploads = <String>[];
  bool reachable = true;
  int renewals = 0;
  int requests = 0;
  Object? _error;
  int _refusals = 0;

  void refuse(Object error, {required int times}) {
    _error = error;
    _refusals = times;
  }

  void request() {
    requests++;
    if (_refusals > 0) {
      _refusals--;
      throw _error!;
    }
  }

  @override
  bool get isSignedIn => true;

  @override
  Future<bool> refreshTokenIfNeeded() async {
    renewals++;
    return true;
  }

  @override
  Future<GoogleDriveCrudClient?> createDriveClient() async =>
      reachable ? _Drive(this) : null;
}

class _Drive extends Fake implements GoogleDriveCrudClient {
  _Drive(this.account);
  final _Account account;

  @override
  Future<List<drive_api.File>> findBackupFiles(String fileNamePattern) async {
    account.request();
    return [
      drive_api.File()
        ..id = 'id'
        ..name = _file,
    ];
  }

  @override
  Future<String?> readBackupFile(String fileName) async {
    account.request();
    return _content;
  }

  @override
  Future<String?> readFilePrefix(String fileId, {int maxBytes = 8192}) async =>
      _content;

  @override
  Future<String> createDatedBackupFile(String content, DateTime date) async {
    account.request();
    account.uploads.add(content);
    return 'id';
  }
}
