import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:twelvestepsapp/morning_ritual/services/desktop_alarm.dart';

void main() {
  final messenger =
      TestWidgetsFlutterBinding.ensureInitialized().defaultBinaryMessenger;
  final sound = File('assets/sounds/timer.wav').readAsBytesSync();
  late int alerts;

  setUp(() {
    alerts = 0;
    messenger
      ..setMockMessageHandler('flutter/assets', (_) async {
        return ByteData.sublistView(sound);
      })
      ..setMockMethodCallHandler(SystemChannels.platform, (call) async {
        if (call.method == 'SystemSound.play') alerts++;
        return null;
      });
  });
  tearDown(() => DesktopAlarm.player = null);

  test('the sound is a WAV file that every desktop plays', () {
    final header = ByteData.sublistView(sound);
    expect(String.fromCharCodes(sound, 0, 4), 'RIFF');
    expect(String.fromCharCodes(sound, 8, 12), 'WAVE');
    expect(header.getUint16(20, Endian.little), 1, reason: 'not compressed');
    expect(header.getUint16(34, Endian.little), 16, reason: 'bits');
    final seconds =
        header.getUint32(40, Endian.little) /
        header.getUint32(28, Endian.little);
    expect(seconds, inInclusiveRange(3, 30), reason: 'heard, and then over');
    final loudest = Int16List.sublistView(
      sound,
      44,
    ).fold<int>(0, (most, v) => v.abs() > most ? v.abs() : most);
    expect(loudest, greaterThan(20000));
  });

  test('the player gets the whole sound as a file', () async {
    expect(File(await DesktopAlarm.file()).readAsBytesSync(), sound);
  });

  test('without a player that works, the system alert sounds', () async {
    DesktopAlarm.player = () async => false;
    await DesktopAlarm.play();
    expect(alerts, 1);
  });

  test('stopped, it does not sound the alert instead', () async {
    final playing = Completer<bool>();
    DesktopAlarm.player = () => playing.future;
    final done = DesktopAlarm.play();
    await Future<void>.delayed(const Duration(milliseconds: 50));
    DesktopAlarm.stop();
    playing.complete(false);
    await done;
    expect(alerts, 0);
  });

  group('programs', () {
    test('the next one is tried when one is missing or fails', () async {
      expect(
        await DesktopAlarm.run(['no-such-player', 'false', 'true'], 'x.wav'),
        isTrue,
      );
      expect(await DesktopAlarm.run(['no-such-player'], 'x.wav'), isFalse);
    });

    test('a stop ends the program', () async {
      final watch = Stopwatch()..start();
      // `sleep 20` stands in for a player with twenty seconds of sound.
      final done = DesktopAlarm.run(['sleep', 'true'], '20');
      await Future<void>.delayed(const Duration(milliseconds: 300));
      DesktopAlarm.stop();
      expect(await done, isTrue, reason: 'no other player begins');
      expect(watch.elapsed, lessThan(const Duration(seconds: 5)));
    });
  }, skip: Platform.isWindows);
}
