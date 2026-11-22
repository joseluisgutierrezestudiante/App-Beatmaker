import 'dart:convert';
import 'dart:typed_data';

import 'package:beatmaker/audio/wav_session.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Uint8List baseWav() {
    final out = ByteData(48);

    void ascii(int offset, String value) {
      for (var i = 0; i < value.length; i++) {
        out.setUint8(offset + i, value.codeUnitAt(i));
      }
    }

    ascii(0, 'RIFF');
    out.setUint32(4, 40, Endian.little);
    ascii(8, 'WAVE');
    ascii(12, 'fmt ');
    out.setUint32(16, 16, Endian.little);
    out.setUint16(20, 1, Endian.little);
    out.setUint16(22, 1, Endian.little);
    out.setUint32(24, 44100, Endian.little);
    out.setUint32(28, 88200, Endian.little);
    out.setUint16(32, 2, Endian.little);
    out.setUint16(34, 16, Endian.little);
    ascii(36, 'data');
    out.setUint32(40, 4, Endian.little);

    return out.buffer.asUint8List();
  }

  test('guarda y recupera la sesión dentro del WAV', () {
    final wav = WavSession.withSession(baseWav(), const {
      'bpm': 140,
      'name': 'Estribillo',
    });
    final imported = WavSession.read(wav);

    expect(String.fromCharCodes(wav.sublist(0, 4)), 'RIFF');
    expect(String.fromCharCodes(wav.sublist(36, 40)), 'data');
    expect(
      ByteData.sublistView(wav).getUint32(4, Endian.little),
      wav.length - 8,
    );
    expect(imported, isNotNull);
    expect(imported!.session?['bpm'], 140);
    expect(imported.session?['name'], 'Estribillo');
  });

  test('un WAV sin sesión se lee sin datos de patrón', () {
    final imported = WavSession.read(baseWav());

    expect(imported, isNotNull);
    expect(imported!.session, isNull);
  });

  test('rechaza archivos que no son WAV', () {
    expect(
      WavSession.read(Uint8List.fromList(utf8.encode('no es wav'))),
      isNull,
    );
  });
}
