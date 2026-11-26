import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:beatmaker/services/cache_store.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('guarda y lee un valor dentro del TTL', () async {
    final cache = CacheStore();
    await cache.write('status', {'status': 'ok'});

    expect(await cache.read('status'), {'status': 'ok'});
  });

  test('un valor expirado se descarta', () async {
    final cache = CacheStore();
    await cache.write('status', {
      'status': 'ok',
    }, ttl: const Duration(milliseconds: 30));

    await Future<void>.delayed(const Duration(milliseconds: 60));

    expect(await cache.read('status'), isNull);
  });

  test('clear elimina solo la clave indicada', () async {
    final cache = CacheStore();
    await cache.write('a', {'v': 1});
    await cache.write('b', {'v': 2});

    await cache.clear('a');

    expect(await cache.read('a'), isNull);
    expect(await cache.read('b'), {'v': 2});
  });
}
