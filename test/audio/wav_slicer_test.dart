import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';

import 'package:beatmaker/audio/wav_slicer.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('exports the requested PCM frame range as a standalone WAV', () {
    final sliced = WavSlicer.slice(
      _wav16Mono([100, 200, 300, 400], sampleRate: 1000),
      startMs: 1,
      endMs: 3,
    );

    final view = ByteData.sublistView(sliced.bytes);
    expect(sliced.bytes.length, 48);
    expect(view.getUint32(40, Endian.little), 4);
    expect(view.getInt16(44, Endian.little), 200);
    expect(view.getInt16(46, Endian.little), 300);
    expect(sliced.duration.inMilliseconds, 2);
  });

  test('rejects empty or reversed sample ranges', () {
    final wav = _wav16Mono([100, 200], sampleRate: 1000);

    expect(
      () => WavSlicer.slice(wav, startMs: 2),
      throwsFormatException,
    );
    expect(
      () => WavSlicer.slice(wav, startMs: 2, endMs: 1),
      throwsFormatException,
    );
  });
}

Uint8List _wav16Mono(List<int> samples, {required int sampleRate}) {
  final payloadSize = samples.length * 2;
  final bytes = Uint8List(44 + payloadSize);
  final view = ByteData.sublistView(bytes);
  void writeAscii(int offset, String value) {
    for (var index = 0; index < value.length; index++) {
      bytes[offset + index] = value.codeUnitAt(index);
    }
  }

  writeAscii(0, 'RIFF');
  view.setUint32(4, bytes.length - 8, Endian.little);
  writeAscii(8, 'WAVE');
  writeAscii(12, 'fmt ');
  view.setUint32(16, 16, Endian.little);
  view.setUint16(20, 1, Endian.little);
  view.setUint16(22, 1, Endian.little);
  view.setUint32(24, sampleRate, Endian.little);
  view.setUint32(28, sampleRate * 2, Endian.little);
  view.setUint16(32, 2, Endian.little);
  view.setUint16(34, 16, Endian.little);
  writeAscii(36, 'data');
  view.setUint32(40, payloadSize, Endian.little);
  for (var index = 0; index < samples.length; index++) {
    view.setInt16(44 + index * 2, samples[index], Endian.little);
  }
  return bytes;
}
