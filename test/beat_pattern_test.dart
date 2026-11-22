import 'dart:convert';

import 'package:beatmaker/models/beat_pattern.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('exporta la matriz como JSON listo para enviar por HTTP', () {
    final pattern = BeatPattern(tracks: 2, steps: 4)
      ..toggle(0, 0)
      ..setStep(1, 3, true);

    final payload = pattern.toJson(
      bpm: 128,
      trackNames: const ['Kick', 'Snare'],
      sampleFiles: const ['sounds/kick.wav', 'sounds/snare.wav'],
    );

    expect(payload['bpm'], 128);
    expect(payload['stepCount'], 4);
    expect(payload['matrix'], [
      [true, false, false, false],
      [false, false, false, true],
    ]);

    final tracks = payload['tracks'] as List;
    expect(tracks, hasLength(2));
    expect(tracks.first['name'], 'Kick');
    expect(tracks.first['sample'], 'sounds/kick.wav');
  });

  test('sobrevive a un viaje por jsonEncode/jsonDecode', () {
    final original = BeatPattern(tracks: 2, steps: 4)
      ..setStep(0, 2, true)
      ..setStep(1, 1, true);

    final decoded =
        jsonDecode(jsonEncode(original.toJson())) as Map<String, dynamic>;
    final copy = BeatPattern.fromJson(decoded);

    expect(copy.trackCount, 2);
    expect(copy.steps, 4);
    expect(copy.isActive(0, 2), isTrue);
    expect(copy.isActive(1, 1), isTrue);
  });

  test('distingue pasos normales y acentuados', () {
    final pattern = BeatPattern(tracks: 1, steps: 4);

    expect(pattern.isActive(0, 0), isFalse);

    pattern.toggle(0, 0);
    expect(pattern.isActive(0, 0), isTrue);
    expect(pattern.isAccented(0, 0), isFalse);
    expect(pattern.velocity(0, 0), BeatPattern.normalVelocity);

    pattern.toggleAccent(0, 0);
    expect(pattern.isAccented(0, 0), isTrue);
    expect(pattern.velocity(0, 0), BeatPattern.accentVelocity);

    pattern.toggleAccent(0, 0);
    expect(pattern.isAccented(0, 0), isFalse);
    expect(pattern.velocity(0, 0), BeatPattern.normalVelocity);

    pattern.toggle(0, 0);
    expect(pattern.isActive(0, 0), isFalse);
    expect(pattern.velocity(0, 0), 0);
  });

  test('la velocidad sobrevive al JSON', () {
    final pattern = BeatPattern(tracks: 1, steps: 4)
      ..setVelocity(0, 2, 0.35)
      ..toggleAccent(0, 3);

    final copy = BeatPattern.fromJson(
      jsonDecode(jsonEncode(pattern.toJson())) as Map<String, dynamic>,
    );

    expect(copy.velocity(0, 2), closeTo(0.35, 1e-9));
    expect(copy.isActive(0, 2), isTrue);
    expect(copy.isAccented(0, 3), isTrue);
  });

  test('el JSON antiguo sin velocidad importa pasos normales', () {
    final copy = BeatPattern.fromJson({
      'stepCount': 4,
      'matrix': [
        [true, false, false, false],
      ],
    });

    expect(copy.isActive(0, 0), isTrue);
    expect(copy.velocity(0, 0), BeatPattern.normalVelocity);
  });

  test('la velocidad se limita al rango 0..1', () {
    final pattern = BeatPattern(tracks: 1, steps: 1);

    pattern.setVelocity(0, 0, 5);
    expect(pattern.velocity(0, 0), 1.0);

    pattern.setVelocity(0, 0, -2);
    expect(pattern.velocity(0, 0), 0.0);
  });
}
