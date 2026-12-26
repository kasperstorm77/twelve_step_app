import 'dart:async';
import 'dart:ffi';
import 'dart:io';

import 'package:ffi/ffi.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// The sound a timer ends with on a computer, where `flutter_ringtone_player`
/// has none. Each system plays the file with what it comes with.
abstract final class DesktopAlarm {
  static const _asset = 'assets/sounds/timer.wav';

  /// Stands in for the system in a test. True when it has played the sound.
  @visibleForTesting
  static Future<bool> Function()? player;

  static int _turn = 0;
  static Process? _program;

  /// Plays it once, and ends when it has. The system's alert is the last way
  /// out, so a timer does not end in silence.
  static Future<void> play() async {
    final turn = ++_turn;
    var played = false;
    try {
      played = await (player ?? _system)();
    } catch (e) {
      debugPrint('DesktopAlarm: $e');
    }
    if (!played && turn == _turn) SystemSound.play(SystemSoundType.alert);
  }

  static void stop() {
    _turn++;
    _program?.kill();
    _program = null;
    if (Platform.isWindows && player == null) _playOnWindows(null);
  }

  /// The sound as a file, which the players need. The app's own lies packed
  /// away in a different place on each system.
  @visibleForTesting
  static Future<String> file() async {
    final file = File('${Directory.systemTemp.path}/twelve_steps_timer.wav');
    final sound = await rootBundle.load(_asset);
    await file.writeAsBytes(Uint8List.sublistView(sound));
    return file.path;
  }

  static Future<bool> _system() async {
    final turn = _turn;
    final path = await file();
    if (turn != _turn) return true;
    if (Platform.isWindows) return _playOnWindows(path);
    if (Platform.isMacOS) return run(['/usr/bin/afplay'], path);
    // PipeWire, PulseAudio and ALSA: a Linux has one of them.
    return run(['pw-play', 'paplay', 'aplay'], path);
  }

  /// Plays [path] with the first of [programs] that is there and can. A
  /// [stop] ends it, and counts as played.
  @visibleForTesting
  static Future<bool> run(List<String> programs, String path) async {
    final turn = _turn;
    for (final name in programs) {
      final Process program;
      try {
        program = await Process.start(name, [path]);
      } on ProcessException {
        continue;
      }
      if (turn != _turn) {
        program.kill();
        return true;
      }
      _program = program;
      // A program whose output nobody reads can stop halfway.
      program.stdout.drain<void>().ignore();
      program.stderr.drain<void>().ignore();
      if (await program.exitCode == 0 || turn != _turn) return true;
    }
    return false;
  }

  /// Null stops what plays. It comes back at once, while the sound goes on.
  static bool _playOnWindows(String? path) {
    final playSound = DynamicLibrary.open('winmm.dll')
        .lookupFunction<
          Int32 Function(Pointer<Utf16>, IntPtr, Uint32),
          int Function(Pointer<Utf16>, int, int)
        >('PlaySoundW');
    if (path == null) return playSound(nullptr, 0, 0) != 0;
    final name = path.toNativeUtf16();
    // SND_ASYNC | SND_NODEFAULT | SND_FILENAME
    final played = playSound(name, 0, 0x1 | 0x2 | 0x20000) != 0;
    malloc.free(name);
    return played;
  }
}
