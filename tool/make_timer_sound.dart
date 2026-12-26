// Makes assets/sounds/timer.wav, the sound a ritual's timer ends with on a
// computer. It is made here, so no one else holds a right to it.
//
// Usage: dart run tool/make_timer_sound.dart
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

const _rate = 22050;
const _seconds = 6;

/// A bell: a tone with its overtones, each fading faster than the one below.
const _overtones = [
  (1.0, 1.0, 1.6),
  (2.0, 0.5, 2.4),
  (2.76, 0.35, 3.4),
  (5.4, 0.15, 6.0),
];

/// When each stroke comes, and its pitch.
const _strokes = [
  (0.0, 659.3),
  (0.7, 784.0),
  (1.4, 987.8),
  (3.0, 659.3),
  (3.7, 784.0),
  (4.4, 987.8),
];

void main() {
  final wave = Float64List(_rate * _seconds);
  for (final (start, pitch) in _strokes) {
    final first = (start * _rate).round();
    for (var i = first; i < wave.length; i++) {
      final t = (i - first) / _rate;
      for (final (multiple, strength, fading) in _overtones) {
        // The first 5 ms rise, or each stroke would begin with a click.
        wave[i] +=
            min(1, t / 0.005) *
            strength *
            exp(-fading * t) *
            sin(2 * pi * pitch * multiple * t);
      }
    }
  }
  final loudest = wave.fold<double>(0, (most, v) => max(most, v.abs()));
  final end = _rate ~/ 5;
  final samples = Int16List(wave.length);
  for (var i = 0; i < wave.length; i++) {
    final fade = min(1, (wave.length - i) / end);
    samples[i] = (wave[i] / loudest * 0.85 * fade * 32767).round();
  }

  final size = samples.lengthInBytes;
  final header = ByteData(44);
  void text(int at, String value) {
    for (var i = 0; i < 4; i++) {
      header.setUint8(at + i, value.codeUnitAt(i));
    }
  }

  text(0, 'RIFF');
  header.setUint32(4, 36 + size, Endian.little);
  text(8, 'WAVE');
  text(12, 'fmt ');
  header
    ..setUint32(16, 16, Endian.little)
    ..setUint16(20, 1, Endian.little)
    ..setUint16(22, 1, Endian.little)
    ..setUint32(24, _rate, Endian.little)
    ..setUint32(28, _rate * 2, Endian.little)
    ..setUint16(32, 2, Endian.little)
    ..setUint16(34, 16, Endian.little);
  text(36, 'data');
  header.setUint32(40, size, Endian.little);
  final data = ByteData(size);
  for (var i = 0; i < samples.length; i++) {
    data.setInt16(i * 2, samples[i], Endian.little);
  }
  File('assets/sounds/timer.wav').writeAsBytesSync([
    ...header.buffer.asUint8List(),
    ...data.buffer.asUint8List(),
  ]);
}
