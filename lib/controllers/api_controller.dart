import 'package:flutter/foundation.dart';

import '../config/api_config.dart';
import '../models/server_status.dart';
import '../services/api_exceptions.dart';
import '../services/api_service.dart';
import '../services/cache_store.dart';

enum ApiLoadStatus { idle, loading, ready, error }

class ApiController extends ChangeNotifier {
  ApiController({
    required this.service,
    this.path = ApiConfig.healthPath,
    this.cache,
  });

  final ApiService service;
  final String path;
  final CacheStore? cache;

  ApiLoadStatus _status = ApiLoadStatus.idle;
  ServerStatus? _data;
  String? _error;
  bool _disposed = false;

  ApiLoadStatus get status => _status;
  ServerStatus? get data => _data;
  String? get error => _error;
  bool get isLoading => _status == ApiLoadStatus.loading;
  bool get hasData => _status == ApiLoadStatus.ready && _data != null;

  Future<void> refresh() async {
    _status = ApiLoadStatus.loading;
    _error = null;
    _notify();

    try {
      final payload = await service.get(path, authenticated: false);
      if (payload is! Map<String, dynamic>) {
        throw const RestException('El servidor devolvió un estado no válido.');
      }
      _data = ServerStatus.fromJson(payload);
      _status = ApiLoadStatus.ready;
      await cache?.write(
        CacheKeys.serverStatus,
        payload,
        ttl: const Duration(minutes: 5),
      );
    } on RestException catch (e) {
      final cached = await cache?.read(CacheKeys.serverStatus);
      if (cached != null) {
        _data = ServerStatus.fromJson(cached);
        _status = ApiLoadStatus.ready;
        _error = 'Sin conexión: mostrando datos guardados.';
        debugPrint('API en caché: ${e.message}');
        return;
      }
      _error = e.message;
      _status = ApiLoadStatus.error;
      debugPrint('No se pudo consultar la API: ${e.message}');
    } catch (_) {
      _error = 'No se pudo consultar el estado del servidor.';
      _status = ApiLoadStatus.error;
    } finally {
      _notify();
    }
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
