import 'dart:typed_data';

import 'package:beatmaker/services/audio_recorder_service.dart';
import 'package:beatmaker/services/recordings_store.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('wraps PCM16 bytes in a valid mono WAV header', () {
    final wav = AudioRecorderService.pcm16ToWav(
      Uint8List.fromList([0, 0, 255, 127]),
    );
    final view = ByteData.sublistView(wav);

    expect(String.fromCharCodes(wav, 0, 4), 'RIFF');
    expect(String.fromCharCodes(wav, 8, 12), 'WAVE');
    expect(view.getUint32(24, Endian.little), 44100);
    expect(view.getUint16(22, Endian.little), 1);
    expect(view.getUint32(40, Endian.little), 4);
    expect(wav.length, 48);
  });

  test('stores web recordings separately for each session', () async {
    final firstSession = RecordingsStore(namespace: 'user-a', isWeb: true);
    final secondSession = RecordingsStore(namespace: 'user-b', isWeb: true);
    final sample = await firstSession.saveBytes(Uint8List.fromList([1, 2, 3]));

    expect(await firstSession.list(), [sample]);
    expect(await secondSession.list(), isEmpty);

    await firstSession.delete(sample);
    expect(await firstSession.list(), isEmpty);
  });
}
