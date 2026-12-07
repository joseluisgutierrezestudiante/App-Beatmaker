import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/services.dart' show rootBundle;

import '../services/imported_audio_memory_store.dart';

/// Resultado de un recorte WAV independiente (listo para compartir o guardar).
class WavSlice {
  const WavSlice({required this.bytes, required this.duration});

  final Uint8List bytes;
  final Duration duration;
}

/// Recorte no destructivo de WAV PCM de 16 bits.
///
/// El original nunca se modifica: se leen los chunks `fmt ` y `data` y se
/// construye un RIFF nuevo con el rango de frames solicitado.
class WavSlicer {
  static const int _headerBytes = 44;

  static Future<Uint8List> readPath(String path) async {
    if (path.startsWith('sounds/')) {
      final data = await rootBundle.load('assets/$path');
      return data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
    }
    final memoryBytes = ImportedAudioMemoryStore.read(path);
    if (memoryBytes != null) return memoryBytes;
    if (ImportedAudioMemoryStore.isMemoryPath(path)) {
      throw StateError(
        'El audio importado ya no está disponible en esta sesión.',
      );
    }
    return File(path).readAsBytes();
  }

  static WavSlice slice(Uint8List wav, {required int startMs, int? endMs}) {
    if (startMs < 0 || (endMs != null && endMs <= startMs)) {
      throw const FormatException('Rango de recorte inválido.');
    }

    final view = ByteData.sublistView(wav);
    if (_ascii(wav, 0) != 'RIFF' || _ascii(wav, 8) != 'WAVE') {
      throw const FormatException('El archivo no es un WAV válido.');
    }

    int? dataOffset;
    int? dataSize;
    int? channels;
    int? sampleRate;
    int? bitsPerSample;

    var offset = 12;
    while (offset + 8 <= wav.length) {
      final id = _ascii(wav, offset);
      final size = view.getUint32(offset + 4, Endian.little);
      final payload = offset + 8;
      if (payload + size > wav.length) break;

      if (id == 'fmt ' && size >= 16) {
        if (view.getUint16(payload, Endian.little) != 1) {
          throw const FormatException('Solo se recorta PCM sin comprimir.');
        }
        channels = view.getUint16(payload + 2, Endian.little);
        sampleRate = view.getUint32(payload + 4, Endian.little);
        bitsPerSample = view.getUint16(payload + 14, Endian.little);
      } else if (id == 'data') {
        dataOffset = payload;
        dataSize = size;
      }

      offset = payload + size + (size.isOdd ? 1 : 0);
    }

    if (dataOffset == null ||
        dataSize == null ||
        channels == null ||
        sampleRate == null ||
        bitsPerSample == null) {
      throw const FormatException('El WAV no tiene datos PCM útiles.');
    }
    if (bitsPerSample != 16) {
      throw const FormatException('Solo se recorta WAV de 16 bits.');
    }

    final frameBytes = channels * 2;
    final totalFrames = dataSize ~/ frameBytes;
    final startMsFrame = (startMs * sampleRate / 1000).floor();
    final endMsFrame = endMs == null
        ? null
        : (endMs * sampleRate / 1000).ceil();
    final startFrame = startMsFrame.clamp(0, totalFrames).toInt();
    final endFrame = endMsFrame == null
        ? totalFrames
        : endMsFrame.clamp(0, totalFrames).toInt();

    if (endFrame <= startFrame) {
      throw const FormatException('El rango solicitado está vacío.');
    }

    final from = dataOffset + startFrame * frameBytes;
    final to = dataOffset + endFrame * frameBytes;
    final payloadLength = to - from;
    final out = Uint8List(_headerBytes + payloadLength);
    final outView = ByteData.sublistView(out);

    _writeAscii(out, 0, 'RIFF');
    outView.setUint32(4, out.length - 8, Endian.little);
    _writeAscii(out, 8, 'WAVE');
    _writeAscii(out, 12, 'fmt ');
    outView.setUint32(16, 16, Endian.little);
    outView.setUint16(20, 1, Endian.little);
    outView.setUint16(22, channels, Endian.little);
    outView.setUint32(24, sampleRate, Endian.little);
    outView.setUint32(28, sampleRate * frameBytes, Endian.little);
    outView.setUint16(32, frameBytes, Endian.little);
    outView.setUint16(34, bitsPerSample, Endian.little);
    _writeAscii(out, 36, 'data');
    outView.setUint32(40, payloadLength, Endian.little);
    out.setRange(_headerBytes, out.length, wav, from);

    final durationMs = ((endFrame - startFrame) * 1000 / sampleRate).round();
    return WavSlice(
      bytes: out,
      duration: Duration(milliseconds: durationMs),
    );
  }

  static Future<File> saveSlice(WavSlice slice, {required String outputPath}) {
    return File(outputPath).writeAsBytes(slice.bytes, flush: true);
  }

  static String _ascii(Uint8List bytes, int offset) {
    if (offset + 4 > bytes.length) return '';
    return String.fromCharCodes(bytes, offset, offset + 4);
  }

  static void _writeAscii(Uint8List bytes, int offset, String value) {
    for (var i = 0; i < value.length; i++) {
      bytes[offset + i] = value.codeUnitAt(i);
    }
  }
}
