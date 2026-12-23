import 'package:flutter_test/flutter_test.dart';
import 'package:googleapis_auth/googleapis_auth.dart'
    show AccessDeniedException;
import 'package:twelvestepsapp/shared/services/backup_file.dart';
import 'package:twelvestepsapp/shared/services/google_drive/drive_backups.dart';

import 'support/fake_drive.dart';

/// The backups in Drive: which is the newest, which are kept, and what happens
/// when Drive refuses.
void main() {
  // The exact text from a phone, see drive_auth_error_test.dart.
  final deadToken = AccessDeniedException(
    'Access was denied (www-authenticate header was: Bearer '
    'realm="https://accounts.google.com/", error="invalid_token").',
  );
  const content = '{"lastModified":"2026-12-23T09:00:00.000Z"}';

  late FakeDrive drive;
  late FakeAccount account;
  late DriveBackups backups;

  setUp(() {
    drive = FakeDrive()
      ..add(content, created: DateTime.utc(2026, 12, 23, 9, 0, 1));
    account = FakeAccount(drive);
    backups = DriveBackups(account);
  });

  // An access token lives an hour and the app keeps the one it got.
  final requests = <String, Future<Object?> Function()>{
    'the list of backups': () => backups.list(),
    'a backup\'s content': () => backups.download(
      BackupFile.tryParse(drive.files[0].name, id: 'file0')!,
    ),
    'the newest backup\'s time': () => backups.newestLastModified(),
    'an upload': () => backups.upload(content),
  };
  for (final MapEntry(key: what, value: request) in requests.entries) {
    group(what, () {
      test('a dead token is renewed, once', () async {
        drive
          ..error = deadToken
          ..refusals = 1;
        await request();
        expect(account.renewals, 1);
      });

      test('a token that works is not renewed', () async {
        await request();
        expect(account.renewals, 0);
      });

      test('a network fault is reported, and renews nothing', () async {
        final fault = Exception('Failed host lookup');
        drive.error = fault;
        await expectLater(request(), throwsA(fault));
        expect(account.renewals, 0);
        expect(drive.requests, 1);
      });

      test('a token refused twice is reported', () async {
        drive.error = deadToken;
        await expectLater(request(), throwsA(deadToken));
        expect(account.renewals, 1);
        expect(drive.requests, 2);
      });

      test('no account is reported', () async {
        account.isSignedIn = false;
        await expectLater(request(), throwsA(isA<NotSignedInException>()));
      });
    });
  }

  test('an empty Drive has no newest backup', () async {
    drive.files.clear();
    expect(await backups.newestLastModified(), isNull);
  });

  test(
    'the newest is the one Drive got last, whatever its name says',
    () async {
      // A device further east names an older file with a later hour.
      drive.add(
        '{"lastModified":"2026-12-23T08:00:00.000Z"}',
        created: DateTime.utc(2026, 12, 23, 8),
        name: DateTime(2026, 12, 23, 23),
      );
      expect(await backups.newestLastModified(), DateTime.utc(2026, 12, 23, 9));
      expect((await backups.list()).map((backup) => backup.id), [
        'file0',
        'file1',
      ]);
    },
  );

  test('a backup that is gone gives nothing', () async {
    final backup = (await backups.list()).single;
    drive
      ..files.clear()
      ..contents.clear();
    expect(await backups.download(backup), isNull);
  });

  test('the names are read as they are written', () {
    final time = DateTime(2025, 1, 3, 4, 5, 6);
    final name = BackupFile.nameFor(time);
    expect(name, 'twelve_steps_backup_2025-01-03_04-05-06.json');
    expect(BackupFile.tryParse(name)!.date, time);
    expect(BackupFile.tryParse('twelve_steps_backup.json'), isNull);
    expect(BackupFile.tryParse('other_2025-01-03_04-05-06.json'), isNull);
  });

  group('kept are', () {
    final now = DateTime(2026, 12, 23, 12);
    List<String> kept({required bool monthly}) {
      final all = [
        for (final time in [
          DateTime(2026, 12, 23, 9),
          DateTime(2026, 12, 23, 8),
          DateTime(2026, 12, 22, 20),
          DateTime(2026, 12, 22, 7),
          DateTime(2026, 12, 16, 9),
          DateTime(2026, 12, 16, 8),
          DateTime(2026, 12, 15, 9),
          DateTime(2026, 12, 2, 9),
          DateTime(2026, 3, 9, 9),
          DateTime(2026, 3, 8, 9),
          DateTime(2025, 12, 23, 9),
          DateTime(2025, 12, 22, 9),
        ])
          BackupFile(name: '$time', date: time),
      ];
      final outdated = BackupFile.outdated(all, now: now, monthly: monthly);
      return [
        for (final file in all)
          if (!outdated.contains(file)) file.label,
      ];
    }

    const week = [
      '2026-12-23 09:00',
      '2026-12-23 08:00',
      '2026-12-22 20:00',
      '2026-12-16 09:00',
    ];
    test('on the device: today, and one for each of 7 days', () {
      expect(kept(monthly: false), week);
    });
    test('in Drive: also one for each month of a year', () {
      expect(kept(monthly: true), [
        ...week,
        '2026-12-15 09:00',
        '2026-03-09 09:00',
        '2025-12-23 09:00',
      ]);
    });
  });
}
