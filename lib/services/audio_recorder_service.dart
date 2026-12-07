import 'dart:typed_data';

import 'package:record/record.dart';

class AudioRecorderService {
  AudioRecorderService({AudioRecorder? recorder})
    : _recorder = recorder ?? AudioRecorder();

  final AudioRecorder _recorder;

  Future<bool> hasPermission() => _recorder.hasPermission();

  Future<void> start(String path) {
    return _recorder.start(
      const RecordConfig(
        encoder: AudioEncoder.wav,
        sampleRate: 44100,
        numChannels: 1,
      ),
      path: path,
    );
  }

  Future<Stream<Uint8List>> startStream() {
    return _recorder.startStream(
      const RecordConfig(
        encoder: AudioEncoder.pcm16bits,
        sampleRate: 44100,
        numChannels: 1,
      ),
    );
  }

  Future<String?> stop() => _recorder.stop();

  Future<void> dispose() => _recorder.dispose();

  static Uint8List pcm16ToWav(
    Uint8List pcm, {
    int sampleRate = 44100,
    int channels = 1,
  }) {
    const headerLength = 44;
    const bitsPerSample = 16;
    final blockAlign = channels * bitsPerSample ~/ 8;
    final wav = Uint8List(headerLength + pcm.length);
    final view = ByteData.sublistView(wav);

    void writeAscii(int offset, String value) {
      for (var index = 0; index < value.length; index++) {
        wav[offset + index] = value.codeUnitAt(index);
      }
    }

    writeAscii(0, 'RIFF');
    view.setUint32(4, wav.length - 8, Endian.little);
    writeAscii(8, 'WAVE');
    writeAscii(12, 'fmt ');
    view.setUint32(16, 16, Endian.little);
    view.setUint16(20, 1, Endian.little);
    view.setUint16(22, channels, Endian.little);
    view.setUint32(24, sampleRate, Endian.little);
    view.setUint32(28, sampleRate * blockAlign, Endian.little);
    view.setUint16(32, blockAlign, Endian.little);
    view.setUint16(34, bitsPerSample, Endian.little);
    writeAscii(36, 'data');
    view.setUint32(40, pcm.length, Endian.little);
    wav.setRange(headerLength, wav.length, pcm);
    return wav;
  }
}
