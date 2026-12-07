import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

import '../models/pad_playback_mode.dart';
import '../services/imported_audio_memory_store.dart';

class AudioEngine {
  static const int _minVoicesPerSample = 2;
  static const int _maxVoicesPerSample = 4;

  final Map<String, AudioPool> _pools = {};
  final Map<String, Future<void>> _loading = {};
  final Map<String, StopFunction> _choked = {};

  // Voces "editadas" (trim/pitch/loop) viven fuera del pool para poder
  // usar seek, playbackRate y releaseMode.
  final Map<String, AudioPlayer> _voices = {};
  final Map<String, Timer> _voiceTimers = {};
  final Map<String, Timer> _loopTimers = {};
  final Map<String, StreamSubscription<void>> _voiceCompletions = {};
  int _oneShotSequence = 0;
  bool _disposed = false;

  bool get isReady => _pools.isNotEmpty || _voices.isNotEmpty;

  Source sourceFor(String file) {
    if (file.startsWith('sounds/')) return AssetSource(file);

    final bytes = ImportedAudioMemoryStore.read(file);
    if (bytes != null) return BytesSource(bytes, mimeType: 'audio/wav');
    if (ImportedAudioMemoryStore.isMemoryPath(file)) {
      throw StateError(
        'El audio importado ya no está disponible en esta sesión.',
      );
    }
    return DeviceFileSource(file);
  }

  Future<void> preload(Iterable<String> files) async {
    await Future.wait(files.toSet().map(_load));
  }

  Future<void> _load(String file) {
    if (_disposed || _pools.containsKey(file)) return Future.value();

    return _loading.putIfAbsent(file, () async {
      try {
        final pool = file.startsWith('sounds/')
            ? await AudioPool.createFromAsset(
                path: file,
                minPlayers: _minVoicesPerSample,
                maxPlayers: _maxVoicesPerSample,
              )
            : await AudioPool.create(
                source: sourceFor(file),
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

  /// Disparo simple usado por el secuenciador interno. Se mantiene intacto
  /// para no romper la exportación ni las pruebas del motor.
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
        await _stopChoke(chokeGroup);
      }
      final stop = await pool.start(volume: volume);
      if (hasChoke) _choked[chokeGroup] = stop;
    } catch (error) {
      debugPrint('No se pudo reproducir el sonido: $error');
    }
  }

  /// Disparo de un pad: one-shot, loop o retrigger con recorte y pitch.
  Future<void> playSample(
    String file, {
    double volume = 1.0,
    String? chokeGroup,
    PadPlaybackMode mode = PadPlaybackMode.oneShot,
    int startMs = 0,
    int? endMs,
    double pitch = 1.0,
    String? channel,
  }) async {
    if (_disposed) return;

    final key = channel ?? file;
    final edited = startMs > 0 || endMs != null || pitch != 1.0;

    if (mode == PadPlaybackMode.loop) {
      await stopLoop(key);
      await _startVoice(
        key,
        file,
        volume: volume,
        startMs: startMs,
        endMs: endMs,
        pitch: pitch,
        loop: true,
      );
      return;
    }

    if (mode == PadPlaybackMode.retrigger) {
      await _stopVoice(key);
      await _startVoice(
        key,
        file,
        volume: volume,
        startMs: startMs,
        endMs: endMs,
        pitch: pitch,
        loop: false,
      );
      return;
    }

    if (edited) {
      final oneShotKey = '$key#${_oneShotSequence++}';
      await _startVoice(
        oneShotKey,
        file,
        volume: volume,
        startMs: startMs,
        endMs: endMs,
        pitch: pitch,
        loop: false,
      );
      return;
    }

    await play(file, volume: volume, chokeGroup: chokeGroup);
  }

  Future<void> _startVoice(
    String key,
    String file, {
    required double volume,
    required int startMs,
    required int? endMs,
    required double pitch,
    required bool loop,
  }) async {
    final player = AudioPlayer();
    _voices[key] = player;

    try {
      await player.setReleaseMode(loop ? ReleaseMode.loop : ReleaseMode.stop);
      await player.setVolume(volume.clamp(0.0, 1.0).toDouble());

      await player.play(sourceFor(file));
      await player.setPlaybackRate(pitch.clamp(0.5, 2.0).toDouble());
      if (startMs > 0) await player.seek(Duration(milliseconds: startMs));

      if (!loop) {
        _voiceCompletions[key] = player.onPlayerComplete.listen((_) {
          unawaited(_stopVoice(key));
        });
      }

      if (loop && endMs != null) {
        // Bucle de región: vuelve al inicio en cuanto se pasa el final.
        _loopTimers[key] = Timer.periodic(const Duration(milliseconds: 40), (
          _,
        ) async {
          final position = await player.getCurrentPosition();
          if (position != null && position.inMilliseconds >= endMs) {
            await player.seek(Duration(milliseconds: startMs));
          }
        });
      } else if (!loop && endMs != null) {
        _voiceTimers[key] = Timer(
          Duration(milliseconds: endMs - startMs),
          () => unawaited(_stopVoice(key)),
        );
      }
    } catch (error) {
      debugPrint('No se pudo preparar la voz de $file: $error');
      await _stopVoice(key);
    }
  }

  Future<void> stopLoop(String channel) async {
    final keys = _voices.keys
        .where((key) => key == channel || key.startsWith('$channel#'))
        .toList();
    for (final key in keys) {
      await _stopVoice(key);
    }
  }

  Future<void> stopAllVoices() async {
    final keys = _voices.keys.toList();
    for (final key in keys) {
      await _stopVoice(key);
    }
  }

  Future<void> _stopVoice(String key) async {
    _voiceTimers.remove(key)?.cancel();
    _loopTimers.remove(key)?.cancel();
    await _voiceCompletions.remove(key)?.cancel();
    final player = _voices.remove(key);
    if (player == null) return;

    try {
      await player.stop();
    } catch (error) {
      debugPrint('No se pudo detener la voz $key: $error');
    }
    await player.dispose();
  }

  Future<void> _stopChoke(String group) async {
    final previous = _choked.remove(group);
    if (previous == null) return;
    try {
      await previous();
    } catch (error) {
      debugPrint('No se pudo cortar el grupo $group: $error');
    }
  }

  Future<void> release(String file) async {
    final pool = _pools.remove(file);
    if (pool == null) return;

    try {
      await pool.dispose();
    } catch (error) {
      debugPrint('No se pudo liberar $file: $error');
    }
  }

  Future<void> dispose() async {
    _disposed = true;
    _choked.clear();
    await stopAllVoices();
    final pools = _pools.values.toList();
    _pools.clear();
    await Future.wait(pools.map((pool) => pool.dispose()));
  }
}
