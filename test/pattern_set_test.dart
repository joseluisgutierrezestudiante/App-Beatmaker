import 'package:beatmaker/models/pattern_set.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('demo crea un patrón con groove', () {
    final set = PatternSet.demo(tracks: 6, steps: 16);

    expect(set.slots, hasLength(1));
    expect(set.pattern.isActive(0, 0), isTrue);
    expect(set.songMode, isFalse);
  });

  test('add selecciona el patrón nuevo y remove ajusta el índice', () {
    final set = PatternSet.demo(tracks: 6, steps: 16);

    set.add(tracks: 6, steps: 16);
    expect(set.slots, hasLength(2));
    expect(set.current, 1);
    expect(set.nextIndex, 0);

    set.removeAt(1);
    expect(set.slots, hasLength(1));
    expect(set.current, 0);
    expect(set.slots.first.name, 'Patrón 1');
  });

  test('no elimina el último patrón', () {
    final set = PatternSet.demo(tracks: 1, steps: 4);

    set.removeAt(0);

    expect(set.slots, hasLength(1));
  });

  test('rename ignora nombres vacíos', () {
    final set = PatternSet.demo(tracks: 1, steps: 4);

    set.rename(0, '   ');
    expect(set.slots.first.name, 'Patrón 1');

    set.rename(0, 'Estribillo');
    expect(set.slots.first.name, 'Estribillo');
  });

  test('round-trip conserva patrones, acentos, canción y posición', () {
    final set = PatternSet.demo(tracks: 2, steps: 4);
    set.pattern.toggleAccent(0, 1);
    set.rename(0, 'A');

    set.add(tracks: 2, steps: 4);
    set.rename(1, 'B');
    set.pattern.setVelocity(1, 3, 0.4);
    set.songMode = true;

    final copy = PatternSet.fromJson(set.toJson(bpm: 99), tracks: 2, steps: 4);

    expect(copy.slots, hasLength(2));
    expect(copy.slots[0].name, 'A');
    expect(copy.slots[1].name, 'B');
    expect(copy.slots[0].pattern.isAccented(0, 1), isTrue);
    expect(copy.slots[1].pattern.velocity(1, 3), closeTo(0.4, 1e-9));
    expect(copy.songMode, isTrue);
    expect(copy.current, 1);
  });

  test('fromJson acepta el formato antiguo de un solo patrón', () {
    final copy = PatternSet.fromJson(
      {
        'stepCount': 4,
        'bpm': 110,
        'matrix': [
          [true, false, false, false],
          [false, false, true, false],
        ],
      },
      tracks: 2,
      steps: 4,
    );

    expect(copy.slots, hasLength(1));
    expect(copy.slots.first.name, 'Patrón 1');
    expect(copy.pattern.trackCount, 2);
    expect(copy.pattern.isActive(1, 2), isTrue);
  });

  test('fromJson cae a un patrón vacío si no hay datos válidos', () {
    final copy = PatternSet.fromJson({'stepCount': 16}, tracks: 6, steps: 16);

    expect(copy.slots, hasLength(1));
    expect(copy.pattern.trackCount, 6);
    expect(copy.pattern.steps, 16);
    expect(copy.pattern.isActive(0, 0), isFalse);
  });
}
