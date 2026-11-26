import 'package:flutter_test/flutter_test.dart';

import 'package:beatmaker/models/api_message.dart';
import 'package:beatmaker/models/server_status.dart';

void main() {
  group('ServerStatus', () {
    test('fromJson acepta status/version/timestamp y normaliza la fecha', () {
      final status = ServerStatus.fromJson({
        'status': 'ok',
        'version': '1.4.0',
        'timestamp': '2026-11-22T10:30:00Z',
      });

      expect(status.status, 'ok');
      expect(status.version, '1.4.0');
      expect(status.checkedAt?.toIso8601String(), '2026-11-22T10:30:00.000Z');
      expect(status.isOnline, isTrue);
    });

    test('fromJson usa alternativas y valores seguros', () {
      final status = ServerStatus.fromJson({
        'state': 'up',
        'date': 'no-es-una-fecha',
      });

      expect(status.status, 'up');
      expect(status.version, isNull);
      expect(status.checkedAt, isNull);
      expect(status.isOnline, isTrue);

      final empty = ServerStatus.fromJson(const {'status': ''});
      expect(empty.status, 'desconocido');
      expect(empty.isOnline, isFalse);
    });

    test('toJson conserva los campos presentes', () {
      final status = ServerStatus(
        status: 'ok',
        version: '2.0',
        checkedAt: DateTime.utc(2026, 11, 22, 10, 30),
      );

      expect(status.toJson(), {
        'status': 'ok',
        'version': '2.0',
        'checkedAt': '2026-11-22T10:30:00.000Z',
      });

      expect(ServerStatus(status: 'down').toJson(), {'status': 'down'});
    });
  });

  group('ApiMessage', () {
    test('fromJson prioriza message y acepta error como alternativa', () {
      final message = ApiMessage.fromJson({'message': 'Guardado', 'code': 201});
      expect(message.message, 'Guardado');
      expect(message.code, 201);
      expect(message.toJson(), {'message': 'Guardado', 'code': 201});

      final fallback = ApiMessage.fromJson({'error': 'Fallo'});
      expect(fallback.message, 'Fallo');
      expect(fallback.code, isNull);
      expect(fallback.toJson(), {'message': 'Fallo'});
    });
  });
}
