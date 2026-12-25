import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';

import '../tool/seed_demo_data.dart' as seed;
import '../tool/set_demo_settings.dart' as settings;
import '../tool/store_pictures.dart';

/// The picture version runs with demo data on a real phone, and an iPhone keeps
/// a Google sign-in from before. It must never get beside a person's backup.
void main() {
  test(
    'the picture version reaches neither Google nor the reminders',
    () async {
      final asked = <String>[];
      final messenger = QuietMessenger(_Phone(asked));
      for (final channel in [
        'dev.flutter.pigeon.google_sign_in_ios.GoogleSignInApi.signInSilently',
        'dev.flutter.pigeon.google_sign_in_android.GoogleSignInApi.signIn',
        'plugins.flutter.io/google_sign_in',
        'dexterous.com/flutter/local_notifications',
        'plugins.flutter.io/path_provider',
      ]) {
        await messenger.send(channel, null);
      }
      expect(asked, ['plugins.flutter.io/path_provider']);
    },
  );

  test('demo data has sync turned off, in both languages', () async {
    final folder = await Directory.systemTemp.createTemp('demo_settings_');
    addTearDown(() async {
      await Hive.close();
      await folder.delete(recursive: true);
    });
    Future<void> expectSettings(String language) async {
      Hive.init(folder.path);
      final box = await Hive.openBox<dynamic>('settings');
      expect(box.get('syncEnabled'), isFalse);
      expect(box.get('language'), language);
      await Hive.close();
    }

    // Most pictures use the demo data as it is, without the second tool.
    await seed.main([folder.path, 'da']);
    await expectSettings('da');
    for (final language in ['en', 'da']) {
      await settings.main([folder.path, 'morning_ritual', language]);
      await expectSettings(language);
    }
  });
}

/// Notes what gets through to the phone.
class _Phone implements BinaryMessenger {
  _Phone(this.asked);

  final List<String> asked;

  @override
  Future<ByteData?>? send(String channel, ByteData? message) {
    asked.add(channel);
    return Future.value();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
