import 'dart:convert';
import 'dart:typed_data';

class ImportedWav {
  const ImportedWav(this.duration, this.session);

  final Duration duration;
  final Map<String, dynamic>? session;
}

class WavSession {
  static const String _chunkId = 'MONO';
  static const int maxSessionBytes = 256 * 1024;

  static Uint8List withSession(Uint8List wav, Map<String, dynamic> session) {
    final payload = utf8.encode(jsonEncode(session));
    final padded = payload.length + (payload.length.isOdd ? 1 : 0);
    final out = Uint8List(wav.length + 8 + padded);

    out.setAll(0, wav);
    final view = ByteData.sublistView(out);
    _writeAscii(view, wav.length, _chunkId);
    view.setUint32(wav.length + 4, payload.length, Endian.little);
    out.setAll(wav.length + 8, payload);

    view.setUint32(4, out.length - 8, Endian.little);
    return out;
  }

  static ImportedWav? read(Uint8List bytes) {
    if (bytes.length < 12 ||
        String.fromCharCodes(bytes, 0, 4) != 'RIFF' ||
        String.fromCharCodes(bytes, 8, 12) != 'WAVE') {
      return null;
    }

    int? rate;
    int? dataSize;
    Uint8List? sessionBytes;

    var offset = 12;
    while (offset + 8 <= bytes.length) {
      final id = String.fromCharCodes(bytes, offset, offset + 4);
      final size = ByteData.sublistView(
        bytes,
        offset + 4,
        offset + 8,
      ).getUint32(0, Endian.little);
      final body = offset + 8;
      if (body + size > bytes.length) return null;

      if (id == 'fmt ' && size >= 16) {
        final fmt = ByteData.sublistView(bytes, body, body + size);
        rate = fmt.getUint32(4, Endian.little);
      } else if (id == 'data') {
        dataSize = size;
      } else if (id == _chunkId && size <= maxSessionBytes) {
        sessionBytes = Uint8List.sublistView(bytes, body, body + size);
      }

      offset = body + size + (size.isOdd ? 1 : 0);
    }

    if (rate == null || rate <= 0 || dataSize == null) return null;

    return ImportedWav(
      Duration(
        microseconds: (dataSize * Duration.microsecondsPerSecond / rate / 2)
            .round(),
      ),
      _decodeSession(sessionBytes),
    );
  }

  static Map<String, dynamic>? _decodeSession(Uint8List? bytes) {
    if (bytes == null || bytes.isEmpty) return null;
    try {
      final decoded = jsonDecode(utf8.decode(bytes));
      return decoded is Map<String, dynamic> ? decoded : null;
    } catch (_) {
      return null;
    }
  }

  static void _writeAscii(ByteData target, int offset, String value) {
    for (var i = 0; i < value.length; i++) {
      target.setUint8(offset + i, value.codeUnitAt(i));
    }
  }
}
