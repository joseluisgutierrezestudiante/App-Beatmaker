import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

class AudioEngine {
  static const int _minVoicesPerSample = 2;
  static const int _maxVoicesPerSample = 4;

  final Map<String, AudioPool> _pools = {};
  final Map<String, Future<void>> _loading = {};
  final Map<String, StopFunction> _choked = {};
  bool _disposed = false;

  bool get isReady => _pools.isNotEmpty;

  Future<void> preload(Iterable<String> files) async {
    await Future.wait(files.toSet().map(_load));
  }

  Future<void> _load(String file) {
    if (_disposed || _pools.containsKey(file)) return Future.value();

    return _loading.putIfAbsent(file, () async {
      try {
        final pool = await AudioPool.createFromAsset(
          path: file,
          minPlayers: _minVoicesPerSample,
          maxPlayers: _maxVoicesPerSample,
        );

        if (_disposed) {
          await pool.dispose();
          return;
        }

        _pools[file] = pool;
      } catch (error) {
        debugPrint('No se pudo cargar $file: $error');
      } finally {
        _loading.remove(file);
      }
    });
  }

  Future<void> play(
    String file, {
    double volume = 1.0,
    String? chokeGroup,
  }) async {
    var pool = _pools[file];
    if (pool == null) {
      await _load(file);
      pool = _pools[file];
    }
    if (pool == null || _disposed) return;

    final hasChoke = chokeGroup != null && chokeGroup.isNotEmpty;

    try {
      if (hasChoke) {
        final previous = _choked.remove(chokeGroup);
        if (previous != null) {
          try {
            await previous();
          } catch (error) {
            debugPrint('No se pudo cortar el grupo $chokeGroup: $error');
          }
        }
      }

      final stop = await pool.start(volume: volume);
      if (hasChoke) _choked[chokeGroup] = stop;
    } catch (error) {
      debugPrint('No se pudo reproducir el sonido: $error');
    }
  }

  Future<void> dispose() async {
    _disposed = true;
    _choked.clear();
    final pools = _pools.values.toList();
    _pools.clear();
    await Future.wait(pools.map((pool) => pool.dispose()));
  }
}
