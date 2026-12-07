import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/services.dart' show rootBundle;

import '../models/beat_pattern.dart';
import '../services/imported_audio_memory_store.dart';

/// Resultado de renderizar un patrón: los bytes de un WAV PCM y su duración.
class RenderedAudio {
  const RenderedAudio(this.bytes, this.duration);

  final Uint8List bytes;
  final Duration duration;
}

/// Mezcla las muestras del secuenciador en un archivo WAV de una pasada
/// del patrón (16 pasos) más la cola de los sonidos.
class WavRenderer {
  static const int sampleRate = 44100;
  static const int _bitsPerSample = 16;
  static const int _channels = 1;

  // Las muestras decodificadas se reutilizan entre exportaciones.
  static final Map<String, Float32List> _cache = {};

  static void clearCache() => _cache.clear();

  Future<RenderedAudio> render({
    required BeatPattern pattern,
    required List<String> sampleFiles,
    required int bpm,
    bool Function(int track)? isAudible,
    String? backgroundLoopPath,
    double backgroundLoopVolume = 0.8,
  }) async {
    final stepSamples = (sampleRate * 60 / bpm / 4).round();
    final samples = <int, Float32List>{};
    var tail = 0;

    for (
      var track = 0;
      track < pattern.trackCount && track < sampleFiles.length;
      track++
    ) {
      final sample = _cache[sampleFiles[track]] ??= await _loadSample(
        sampleFiles[track],
      );
      samples[track] = sample;
      tail = math.max(tail, sample.length);
    }

    final mix = Float32List(stepSamples * pattern.steps + tail);

    for (var track = 0; track < pattern.trackCount; track++) {
      final sample = samples[track];
      if (sample == null) continue;
      if (isAudible != null && !isAudible(track)) continue;

      for (var step = 0; step < pattern.steps; step++) {
        final velocity = pattern.velocity(track, step);
        if (velocity <= 0) continue;

        final offset = step * stepSamples;
        final limit = math.min(sample.length, mix.length - offset);

        for (var i = 0; i < limit; i++) {
          mix[offset + i] += sample[i] * velocity;
        }
      }
    }

    if (backgroundLoopPath != null && backgroundLoopPath.isNotEmpty) {
      final loop = _cache['$backgroundLoopPath@${mix.length}'] ??=
          await _loadSample(backgroundLoopPath, maxFrames: mix.length);
      if (loop.isNotEmpty) {
        for (var i = 0; i < mix.length; i++) {
          mix[i] += loop[i % loop.length] * backgroundLoopVolume;
        }
      }
    }

    // Si la suma supera el rango, se baja el volumen en vez de recortar.
    var peak = 0.0;
    for (final value in mix) {
      final magnitude = value.abs();
      if (magnitude > peak) peak = magnitude;
    }
    final gain = peak > 1.0 ? 0.999 / peak : 1.0;

    return RenderedAudio(
      _encodeWav(mix, gain),
      Duration(
        microseconds: (mix.length * Duration.microsecondsPerSecond / sampleRate)
            .round(),
      ),
    );
  }

  Future<Float32List> _loadSample(String path, {int? maxFrames}) async {
    final memoryBytes = ImportedAudioMemoryStore.read(path);
    final bytes = path.startsWith('sounds/')
        ? await _loadAsset(path)
        : memoryBytes ??
              (ImportedAudioMemoryStore.isMemoryPath(path)
                  ? throw StateError(
                      'El audio importado ya no está disponible en esta sesión.',
                    )
                  : await File(path).readAsBytes());
    return _decodeWav(bytes, maxFrames: maxFrames);
  }

  Future<Uint8List> _loadAsset(String asset) async {
    final data = await rootBundle.load('assets/$asset');
    return data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
  }

  Float32List _decodeWav(Uint8List bytes, {int? maxFrames}) {
    var offset = 12;
    int? format;
    int? channels;
    int? rate;
    int? bits;
    Float32List? pcm;

    while (offset + 8 <= bytes.length) {
      final id = String.fromCharCodes(bytes, offset, offset + 4);
      final size = ByteData.sublistView(
        bytes,
        offset + 4,
        offset + 8,
      ).getUint32(0, Endian.little);
      final body = offset + 8;

      if (body + size > bytes.length) break;

      if (id == 'fmt ') {
        final fmt = ByteData.sublistView(bytes, body, body + size);
        format = fmt.getUint16(0, Endian.little);
        channels = fmt.getUint16(2, Endian.little);
        rate = fmt.getUint32(4, Endian.little);
        bits = fmt.getUint16(14, Endian.little);
      } else if (id == 'data') {
        if (format == null || channels == null || bits == null) {
          throw const FormatException('El WAV no tiene cabecera fmt.');
        }
        pcm = _decodePcm(
          bytes,
          body,
          size,
          channels,
          bits,
          maxFrames: maxFrames,
        );
      }

      // Los chunks se alinean a dos bytes.
      offset = body + size + (size.isOdd ? 1 : 0);
    }

    if (pcm == null || rate == null) {
      throw const FormatException('El WAV no tiene datos de audio.');
    }

    return rate == sampleRate ? pcm : _resample(pcm, rate, sampleRate);
  }

  Float32List _decodePcm(
    Uint8List bytes,
    int start,
    int length,
    int channels,
    int bits, {
    int? maxFrames,
  }) {
    // Todas las muestras de la app son PCM mono de 16 bits.
    if (bits != 16) {
      throw FormatException('Formato de audio no soportado ($bits bits).');
    }

    final frameBytes = channels * 2;
    final availableFrames = length ~/ frameBytes;
    final frames = maxFrames == null
        ? availableFrames
        : math.min(availableFrames, maxFrames);
    final view = ByteData.sublistView(
      bytes,
      start,
      start + frames * frameBytes,
    );
    final out = Float32List(frames);

    for (var frame = 0; frame < frames; frame++) {
      var sum = 0.0;
      for (var channel = 0; channel < channels; channel++) {
        sum += view.getInt16(frame * frameBytes + channel * 2, Endian.little);
      }
      out[frame] = sum / channels / 32768.0;
    }

    return out;
  }

  Float32List _resample(Float32List input, int from, int to) {
    final length = (input.length * to / from).round();
    final out = Float32List(length);
    final ratio = from / to;

    for (var i = 0; i < length; i++) {
      final position = i * ratio;
      final index = math.min(position.floor(), input.length - 1);
      final next = math.min(index + 1, input.length - 1);
      final weight = position - index;
      out[i] = input[index] * (1 - weight) + input[next] * weight;
    }

    return out;
  }

  Uint8List _encodeWav(Float32List mix, double gain) {
    final dataBytes = mix.length * 2;
    final out = ByteData(44 + dataBytes);
    final blockAlign = _channels * _bitsPerSample ~/ 8;

    _writeAscii(out, 0, 'RIFF');
    out.setUint32(4, 36 + dataBytes, Endian.little);
    _writeAscii(out, 8, 'WAVE');
    _writeAscii(out, 12, 'fmt ');
    out.setUint32(16, 16, Endian.little);
    out.setUint16(20, 1, Endian.little); // PCM sin comprimir
    out.setUint16(22, _channels, Endian.little);
    out.setUint32(24, sampleRate, Endian.little);
    out.setUint32(28, sampleRate * blockAlign, Endian.little);
    out.setUint16(32, blockAlign, Endian.little);
    out.setUint16(34, _bitsPerSample, Endian.little);
    _writeAscii(out, 36, 'data');
    out.setUint32(40, dataBytes, Endian.little);

    for (var i = 0; i < mix.length; i++) {
      final value = (mix[i] * gain).clamp(-1.0, 1.0);
      out.setInt16(44 + i * 2, (value * 32767).round(), Endian.little);
    }

    return out.buffer.asUint8List();
  }

  void _writeAscii(ByteData target, int offset, String value) {
    for (var i = 0; i < value.length; i++) {
      target.setUint8(offset + i, value.codeUnitAt(i));
    }
  }
}
