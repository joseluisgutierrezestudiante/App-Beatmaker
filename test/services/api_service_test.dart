import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:beatmaker/services/api_exceptions.dart';
import 'package:beatmaker/services/api_service.dart';

ApiService buildService(
  http.Client client, {
  TokenReader? tokenReader,
  void Function()? onUnauthorized,
  Duration timeout = const Duration(seconds: 1),
}) {
  return ApiService(
    baseUrl: 'https://api.example.com/',
    client: client,
    tokenReader: tokenReader,
    onUnauthorized: onUnauthorized,
    timeout: timeout,
  );
}

void main() {
  test('GET 200 decodifica JSON y envía headers JSON sin token', () async {
    final client = MockClient((request) async {
      expect(request.method, 'GET');
      expect(request.url.toString(), 'https://api.example.com/health');
      expect(request.headers['Content-Type'], 'application/json');
      expect(request.headers['Accept'], 'application/json');
      expect(request.headers.containsKey('Authorization'), isFalse);
      return http.Response('{"status":"ok","version":"1.2.3"}', 200);
    });

    final payload = await buildService(client)
        .get('/health', authenticated: false);

    expect(payload, isA<Map<String, dynamic>>());
    expect((payload! as Map<String, dynamic>)['status'], 'ok');
  });

  test('POST 201 envía body codificado y acepta respuesta creada', () async {
    final client = MockClient((request) async {
      expect(request.method, 'POST');
      expect(jsonDecode(request.body)['name'], 'demo');
      return http.Response('{"message":"creado"}', 201);
    });

    final payload = await buildService(client)
        .post('/items', body: {'name': 'demo'}, authenticated: false);

    expect((payload! as Map<String, dynamic>)['message'], 'creado');
  });

  test('GET autenticado añade el Bearer del token reader', () async {
    final client = MockClient((request) async {
      expect(request.headers['Authorization'], 'Bearer jwt-de-prueba');
      return http.Response('{"status":"ok"}', 200);
    });

    await buildService(
      client,
      tokenReader: () async => 'jwt-de-prueba',
    ).get('/perfil');
  });

  test('400 lanza BadRequestException con mensaje del servidor', () async {
    final client = MockClient(
      (_) async => http.Response('{"message":"Datos inválidos"}', 400),
    );

    await expectLater(
      buildService(client).get('/items', authenticated: false),
      throwsA(
        isA<BadRequestException>().having(
          (e) => e.message,
          'message',
          'Datos inválidos',
        ),
      ),
    );
  });

  test('401 avisa al callback y lanza UnauthorizedRestException', () async {
    var notified = false;
    final client = MockClient(
      (_) async => http.Response('{"error":"sin sesión"}', 401),
    );

    await expectLater(
      buildService(
        client,
        onUnauthorized: () => notified = true,
      ).get('/perfil'),
      throwsA(isA<UnauthorizedRestException>()),
    );

    expect(notified, isTrue);
  });

  test('404 lanza NotFoundException', () async {
    final client = MockClient(
      (_) async => http.Response('{"message":"No encontrado"}', 404),
    );

    await expectLater(
      buildService(client).get('/items/99', authenticated: false),
      throwsA(isA<NotFoundException>()),
    );
  });

  test('500 lanza ServerException con el código', () async {
    final client = MockClient(
      (_) async => http.Response('{"error":"Fallo interno"}', 500),
    );

    await expectLater(
      buildService(client).get('/items', authenticated: false),
      throwsA(
        isA<ServerException>().having((e) => e.statusCode, 'statusCode', 500),
      ),
    );
  });

  test('timeout lanza NetworkException marcada como timeout', () async {
    final client = MockClient((_) async {
      await Future<void>.delayed(const Duration(milliseconds: 200));
      return http.Response('{"status":"ok"}', 200);
    });

    await expectLater(
      buildService(
        client,
        timeout: const Duration(milliseconds: 10),
      ).get('/health', authenticated: false),
      throwsA(
        isA<NetworkException>().having((e) => e.isTimeout, 'isTimeout', isTrue),
      ),
    );
  });

  group('diagnóstico HTTP', () {
    late List<String> logs;
    late DebugPrintCallback previousDebugPrint;

    setUp(() {
      logs = <String>[];
      previousDebugPrint = debugPrint;
      debugPrint = (String? message, {int? wrapWidth}) {
        if (message != null) logs.add(message);
      };
    });

    tearDown(() {
      debugPrint = previousDebugPrint;
    });

    test('una respuesta correcta no deja rastro', () async {
      final client = MockClient(
        (_) async => http.Response('{"status":"ok"}', 200),
      );

      await buildService(client).get('/health', authenticated: false);

      expect(logs, isEmpty);
    });

    test('un 500 registra código y mensaje del servidor', () async {
      final client = MockClient(
        (_) async => http.Response('{"error":"Fallo interno"}', 500),
      );

      await expectLater(
        buildService(client).get('/items', authenticated: false),
        throwsA(isA<ServerException>()),
      );

      expect(logs, [
        '[HTTP] GET https://api.example.com/items respondió 500: Fallo interno',
      ]);
    });

    test('un 404 sin mensaje registra solo el código', () async {
      final client = MockClient((_) async => http.Response('', 404));

      await expectLater(
        buildService(client).get('/items/99', authenticated: false),
        throwsA(isA<NotFoundException>()),
      );

      expect(logs, [
        '[HTTP] GET https://api.example.com/items/99 respondió 404: '
            'El servidor devolvió un error (404).',
      ]);
    });

    test('un fallo de red registra el tipo de error sin token', () async {
      final client = MockClient((_) async {
        throw http.ClientException(
          'Fallo de conexión',
          Uri.parse('https://api.example.com/health'),
        );
      });

      await expectLater(
        buildService(
          client,
          tokenReader: () async => 'jwt-secreto',
        ).get('/health'),
        throwsA(isA<NetworkException>()),
      );

      expect(logs, hasLength(1));
      expect(
        logs.single,
        startsWith('[HTTP] GET https://api.example.com/health falló: '),
      );
      expect(logs.single, contains('ClientException: Fallo de conexión'));
      expect(logs.single, isNot(contains('CORS')));
      expect(logs.single, isNot(contains('jwt-secreto')));
    });

    test('un timeout registra el tipo de error', () async {
      final client = MockClient((_) async {
        await Future<void>.delayed(const Duration(milliseconds: 200));
        return http.Response('{"status":"ok"}', 200);
      });

      await expectLater(
        buildService(
          client,
          timeout: const Duration(milliseconds: 10),
        ).get('/health', authenticated: false),
        throwsA(isA<NetworkException>()),
      );

      expect(
        logs.single,
        startsWith(
          '[HTTP] GET https://api.example.com/health falló: '
          'TimeoutException: ',
        ),
      );
    });

    test('oculta la query en el diagnóstico', () async {
      final client = MockClient(
        (_) async => http.Response('{"message":"No encontrado"}', 404),
      );

      await expectLater(
        buildService(client)
            .get('/items', query: {'page': '2'}, authenticated: false),
        throwsA(isA<NotFoundException>()),
      );

      expect(logs, [
        '[HTTP] GET https://api.example.com/items respondió 404: '
            'No encontrado',
      ]);
    });
  });
}
