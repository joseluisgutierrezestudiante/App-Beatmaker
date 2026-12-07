import 'package:beatmaker/audio/wav_slicer.dart';
import 'package:beatmaker/services/imported_audio_service.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('audio_decoder');
  final wavBytes = Uint8List.fromList([
    82,
    73,
    70,
    70,
    36,
    0,
    0,
    0,
    87,
    65,
    86,
    69,
    102,
    109,
    116,
    32,
    16,
    0,
    0,
    0,
    1,
    0,
    1,
    0,
    68,
    172,
    0,
    0,
    136,
    88,
    1,
    0,
    2,
    0,
    16,
    0,
    100,
    97,
    116,
    97,
    0,
    0,
    0,
    0,
  ]);
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  tearDown(() {
    messenger.setMockMethodCallHandler(channel, null);
  });

  test('imports browser bytes to a temporary WAV source', () async {
    messenger.setMockMethodCallHandler(channel, (call) async {
      switch (call.method) {
        case 'convertToWavBytes':
          expect(call.arguments['formatHint'], 'mp3');
          return wavBytes;
        case 'getAudioInfoBytes':
          return {
            'durationMs': 1000,
            'sampleRate': 44100,
            'channels': 1,
            'bitRate': 705600,
            'format': 'wav',
          };
        case 'getWaveformBytes':
          return List<double>.filled(96, 0.5);
        default:
          fail('Unexpected audio decoder call: ${call.method}');
      }
    });

    final imported = await ImportedAudioService.importFile(
      sourceBytes: Uint8List.fromList([1, 2, 3]),
      originalName: 'ritmo.mp3',
      keepOriginal: false,
    );

    expect(imported.name, 'ritmo');
    expect(imported.duration, const Duration(seconds: 1));
    expect(imported.wavPath, imported.playbackPath);
    expect(await WavSlicer.readPath(imported.wavPath), wavBytes);
    expect(ImportedAudioService.exists(imported), isTrue);

    await ImportedAudioService.delete(imported);
    expect(ImportedAudioService.exists(imported), isFalse);
  });
}
