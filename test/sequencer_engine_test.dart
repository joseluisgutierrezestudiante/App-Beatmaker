import 'package:beatmaker/audio/audio_engine.dart';
import 'package:beatmaker/models/beat_pattern.dart';
import 'package:beatmaker/sequencer/sequencer_engine.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late BeatPattern pattern;
  late SequencerEngine sequencer;

  setUp(() {
    pattern = BeatPattern(tracks: 3, steps: 4);
    sequencer = SequencerEngine(
      pattern: pattern,
      sampleFiles: const [
        'sounds/kick.wav',
        'sounds/snare.wav',
        'sounds/hihat.wav',
      ],
      audio: AudioEngine(),
    );
  });

  tearDown(() {
    sequencer.dispose();
  });

  test('mute y solo controlan la audibilidad de cada pista', () {
    expect(sequencer.isAudible(0), isTrue);
    expect(sequencer.isAudible(1), isTrue);

    sequencer.toggleMute(1);
    expect(sequencer.isMuted(1), isTrue);
    expect(sequencer.isAudible(1), isFalse);
    expect(sequencer.isAudible(0), isTrue);

    sequencer.toggleSolo(0);
    expect(sequencer.hasSolo, isTrue);
    expect(sequencer.isAudible(0), isTrue);
    expect(sequencer.isAudible(2), isFalse);

    sequencer.toggleMute(0);
    expect(sequencer.isAudible(0), isFalse);

    sequencer.toggleSolo(0);
    expect(sequencer.hasSolo, isFalse);
    expect(sequencer.isAudible(2), isTrue);
  });

  test('setBpm limita el tempo al rango 60-200', () {
    sequencer.setBpm(300);
    expect(sequencer.bpm, 200);

    sequencer.setBpm(10);
    expect(sequencer.bpm, 60);
  });

  test('start y stop actualizan el estado de reproducción', () {
    expect(sequencer.isPlaying, isFalse);

    sequencer.start();
    expect(sequencer.isPlaying, isTrue);

    sequencer.stop();
    expect(sequencer.isPlaying, isFalse);
    expect(sequencer.currentStep.value, -1);
  });

  test('usePattern cambia el patrón sin detener el motor', () {
    final next = BeatPattern(tracks: 3, steps: 4)..setStep(0, 2, true);

    sequencer.start();
    sequencer.usePattern(next);

    expect(identical(sequencer.pattern, next), isTrue);
    expect(sequencer.isPlaying, isTrue);
    expect(sequencer.pattern.isActive(0, 2), isTrue);

    sequencer.stop();
  });

  testWidgets('el volumen de pista escala la velocidad del paso', (
    tester,
  ) async {
    final audio = _RecordingAudioEngine();
    final pattern = BeatPattern(tracks: 1, steps: 4)..setVelocity(0, 0, 0.8);
    final engine = SequencerEngine(
      pattern: pattern,
      sampleFiles: const ['sounds/kick.wav'],
      audio: audio,
      trackVolumes: const [0.5],
    );
    addTearDown(engine.dispose);

    engine.start();
    await tester.pump(const Duration(milliseconds: 1));

    expect(audio.volumes, [0.4]);
    engine.stop();
  });
}

class _RecordingAudioEngine extends AudioEngine {
  final List<double> volumes = [];

  @override
  Future<void> play(
    String file, {
    double volume = 1.0,
    String? chokeGroup,
  }) async {
    volumes.add(volume);
  }
}
