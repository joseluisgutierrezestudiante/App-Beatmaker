import 'package:beatmaker/models/pattern_set.dart';
import 'package:beatmaker/storage/pattern_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('guarda y restaura patrones, nombres, canción y bpm', () async {
    final store = PatternStore();
    final patterns = PatternSet.demo(tracks: 2, steps: 4);
    patterns.rename(0, 'Principal');
    patterns.add(tracks: 2, steps: 4);
    patterns.pattern.setStep(1, 2, true);
    patterns.songMode = true;

    await store.save(patterns.toJson(bpm: 132));
    final data = await store.load();

    expect(data, isNotNull);
    expect(data!['bpm'], 132);

    final restored = PatternSet.fromJson(data, tracks: 2, steps: 4);

    expect(restored.slots, hasLength(2));
    expect(restored.slots.first.name, 'Principal');
    expect(restored.songMode, isTrue);
    expect(restored.current, 1);
    expect(restored.pattern.isActive(1, 2), isTrue);
  });

  test('devuelve null cuando no hay nada guardado', () async {
    expect(await PatternStore().load(), isNull);
  });

  test('clear elimina la sesión guardada', () async {
    final store = PatternStore();
    await store.save(PatternSet.demo(tracks: 1, steps: 1).toJson(bpm: 120));

    await store.clear();

    expect(await store.load(), isNull);
  });
}
