import 'package:beatmaker/audio/wav_renderer.dart';
import 'package:beatmaker/models/beat_pattern.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  BeatPattern demo() {
    return BeatPattern(tracks: 2, steps: 16)
      ..setVelocity(0, 0, 1.0)
      ..setVelocity(1, 8, 0.75);
  }

  test('genera un WAV con audio mezclado', () async {
    final audio = await WavRenderer().render(
      pattern: demo(),
      sampleFiles: const ['sounds/kick.wav', 'sounds/snare.wav'],
      bpm: 120,
    );

    expect(String.fromCharCodes(audio.bytes.sublist(0, 4)), 'RIFF');
    expect(String.fromCharCodes(audio.bytes.sublist(8, 12)), 'WAVE');

    expect(audio.duration.inMilliseconds, greaterThan(2000));

    var loud = 0;
    for (var i = 44; i + 1 < audio.bytes.length; i += 2) {
      final sample = audio.bytes[i] | (audio.bytes[i + 1] << 8);
      if (sample != 0) loud++;
    }
    expect(loud, greaterThan(1000));
  });

  test('silencia las pistas no audibles', () async {
    final audio = await WavRenderer().render(
      pattern: demo(),
      sampleFiles: const ['sounds/kick.wav', 'sounds/snare.wav'],
      bpm: 120,
      isAudible: (_) => false,
    );

    expect(audio.bytes.sublist(44).every((byte) => byte == 0), isTrue);
  });
}
