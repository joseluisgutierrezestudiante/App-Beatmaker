import 'dart:async';

import 'package:flutter/foundation.dart';

import '../controllers/connectivity_controller.dart';
import '../models/server_status.dart';
import '../services/api_exceptions.dart';
import '../services/api_service.dart';
import '../services/cache_store.dart';
import '../services/offline_queue.dart';

enum SyncStatus { idle, syncing, synced, failed }

class OfflineSyncController extends ChangeNotifier {
  OfflineSyncController({
    required this.api,
    required this.connectivity,
    required this.queue,
    required this.cache,
  }) {
    connectivity.addListener(_onConnectivityChanged);
    unawaited(refreshPendingCount());
  }

  final ApiService api;
  final ConnectivityController connectivity;
  final OfflineQueue queue;
  final CacheStore cache;

  SyncStatus _status = SyncStatus.idle;
  int _pending = 0;
  String? _message;
  bool _syncing = false;
  bool _disposed = false;

  SyncStatus get status => _status;
  int get pending => _pending;
  String? get message => _message;
  bool get isSyncing => _syncing;

  Future<bool> send(String method, String path, {Object? body}) async {
    try {
      await api.request(method, path, body: body);
      await refreshPendingCount();
      return true;
    } on NetworkException catch (error) {
      try {
        await queue.enqueue(method: method, path: path, body: body);
        _message =
            '${error.message} El cambio quedó guardado para sincronizar.';
      } catch (_) {
        _message = '${error.message} No se pudo guardar el cambio pendiente.';
      }
      _status = SyncStatus.failed;
      await refreshPendingCount();
      _notify();
      return false;
    } on RestException catch (error) {
      _message = error.message;
      _status = SyncStatus.failed;
      _notify();
      return false;
    }
  }

  Future<void> syncPending() async {
    if (_syncing) return;

    final changes = await queue.pending();
    if (changes.isEmpty) {
      _status = SyncStatus.synced;
      _message = 'No hay cambios pendientes.';
      _notify();
      return;
    }

    _syncing = true;
    _status = SyncStatus.syncing;
    _message = 'Sincronizando ${changes.length} cambio(s)...';
    _notify();

    try {
      for (final change in changes) {
        await api.request(
          change.method,
          change.path,
          body: change.decodedBody(),
        );
        await queue.remove(change.id!);
      }
      _status = SyncStatus.synced;
      _message = 'Cambios sincronizados.';
    } on RestException catch (error) {
      _status = SyncStatus.failed;
      _message = error.message;
      debugPrint('Sync pendiente fallido: ${error.message}');
    } finally {
      _syncing = false;
      await refreshPendingCount();
      _notify();
    }
  }

  Future<void> refreshPendingCount() async {
    try {
      _pending = await queue.countPending();
    } catch (_) {
      _pending = 0;
    }
    _notify();
  }

  Future<void> cacheStatus(ServerStatus status) {
    return cache.write(
      CacheKeys.serverStatus,
      status.toJson(),
      ttl: const Duration(minutes: 5),
    );
  }

  Future<ServerStatus?> readCachedStatus() async {
    final payload = await cache.read(CacheKeys.serverStatus);
    if (payload == null) return null;
    return ServerStatus.fromJson(payload);
  }

  void _onConnectivityChanged() {
    if (connectivity.isOnline) {
      unawaited(syncPending());
    } else {
      _message = 'Sin conexión: los cambios se guardarán en el dispositivo.';
      _notify();
    }
    unawaited(refreshPendingCount());
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    connectivity.removeListener(_onConnectivityChanged);
    super.dispose();
  }
}
