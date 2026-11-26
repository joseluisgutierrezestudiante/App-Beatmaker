import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:beatmaker/controllers/connectivity_controller.dart';
import 'package:beatmaker/controllers/offline_sync_controller.dart';
import 'package:beatmaker/models/offline_change.dart';
import 'package:beatmaker/services/api_service.dart';
import 'package:beatmaker/services/cache_store.dart';
import 'package:beatmaker/services/connectivity_service.dart';
import 'package:beatmaker/services/offline_queue.dart';

class InMemoryOfflineQueue implements OfflineQueue {
  final List<OfflineChange> _items = [];
  int _nextId = 1;

  @override
  Future<int> enqueue({
    required String method,
    required String path,
    Object? body,
  }) async {
    final change = OfflineChange.create(method: method, path: path, body: body);
    final stored = OfflineChange(
      id: _nextId++,
      method: change.method,
      path: change.path,
      body: change.body,
      createdAt: change.createdAt,
    );
    _items.add(stored);
    return stored.id!;
  }

  @override
  Future<List<OfflineChange>> pending() async => List.unmodifiable(_items);

  @override
  Future<void> remove(int id) async => _items.removeWhere((e) => e.id == id);

  @override
  Future<int> countPending() async => _items.length;
}

class FakeNetworkMonitor implements NetworkMonitor {
  FakeNetworkMonitor(this._current);

  List<ConnectivityResult> _current;
  final StreamController<List<ConnectivityResult>> _controller =
      StreamController<List<ConnectivityResult>>.broadcast();

  @override
  Stream<List<ConnectivityResult>> get changes => _controller.stream;

  @override
  Future<List<ConnectivityResult>> current() async => _current;

  void emit(List<ConnectivityResult> results) {
    _current = results;
    _controller.add(results);
  }

  void dispose() => _controller.close();
}

void main() {
  late FakeNetworkMonitor monitor;
  late ConnectivityController connectivity;
  late InMemoryOfflineQueue queue;
  late ApiService api;
  late OfflineSyncController sync;

  setUp(() {
    monitor = FakeNetworkMonitor([ConnectivityResult.none]);
    connectivity = ConnectivityController(monitor: monitor);
    queue = InMemoryOfflineQueue();
    api = ApiService(
      baseUrl: 'https://api.example.com',
      client: MockClient((_) async => throw StateError('sin red')),
    );
    sync = OfflineSyncController(
      api: api,
      connectivity: connectivity,
      queue: queue,
      cache: CacheStore(),
    );
  });

  tearDown(() {
    sync.dispose();
    connectivity.dispose();
    monitor.dispose();
  });

  test('ConnectivityController refleja cambios de red', () async {
    expect(connectivity.isOnline, isFalse);

    monitor.emit([ConnectivityResult.wifi]);
    await Future<void>.delayed(Duration.zero);

    expect(connectivity.isOnline, isTrue);
  });

  test('send sin red encola el cambio y avisa al usuario', () async {
    final sent = await sync.send('POST', '/items', body: {'name': 'demo'});

    expect(sent, isFalse);
    expect(sync.pending, 1);
    expect(sync.status, SyncStatus.failed);
    expect(sync.message, contains('guardado'));
  });

  test('syncPending reenvía cambios y limpia la cola', () async {
    final requests = <http.Request>[];
    final onlineApi = ApiService(
      baseUrl: 'https://api.example.com',
      client: MockClient((request) async {
        requests.add(request);
        return http.Response('{}', 201);
      }),
    );
    final onlineSync = OfflineSyncController(
      api: onlineApi,
      connectivity: connectivity,
      queue: queue,
      cache: CacheStore(),
    );
    addTearDown(onlineSync.dispose);

    await queue.enqueue(method: 'PUT', path: '/items/1', body: {'ok': true});
    await onlineSync.syncPending();

    expect(requests, hasLength(1));
    expect(requests.single.method, 'PUT');
    expect(requests.single.url.path, '/items/1');
    expect(onlineSync.pending, 0);
    expect(onlineSync.status, SyncStatus.synced);
  });
}
