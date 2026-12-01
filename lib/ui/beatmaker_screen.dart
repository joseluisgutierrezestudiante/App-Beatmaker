import 'dart:async';

import 'package:flutter/material.dart';

import '../controllers/api_controller.dart';
import '../controllers/connectivity_controller.dart';
import '../controllers/offline_sync_controller.dart';
import '../controllers/reminder_controller.dart';
import '../controllers/studio_controller.dart';
import '../services/api_service.dart';
import '../services/cache_store.dart';
import '../services/offline_queue.dart';
import '../storage/session_namespace.dart';
import 'studio_shell.dart';

class BeatmakerScreen extends StatefulWidget {
  const BeatmakerScreen({
    super.key,
    this.onLogout,
    this.canLock = false,
    this.onLock,
    this.sessionKey,
    this.apiService,
    this.cache,
    this.connectivityController,
    this.syncController,
    this.offlineQueue,
  });

  final VoidCallback? onLogout;
  final bool canLock;
  final VoidCallback? onLock;
  final String? sessionKey;
  final ApiService? apiService;
  final CacheStore? cache;
  final ConnectivityController? connectivityController;
  final OfflineSyncController? syncController;
  final OfflineQueue? offlineQueue;

  @override
  State<BeatmakerScreen> createState() => _BeatmakerScreenState();
}

class _BeatmakerScreenState extends State<BeatmakerScreen> {
  late final StudioController _controller;
  late final ReminderController _reminderController;
  ApiController? _apiController;
  OfflineSyncController? _syncController;
  bool _ownsSyncController = false;

  @override
  void initState() {
    super.initState();
    // El estudio vive lo que dura la sesión; AuthGate lo remonta con otra key
    // cuando cambia el usuario, así que aquí basta con crearlo una vez.
    _controller = StudioController(sessionKey: widget.sessionKey);
    _reminderController = ReminderController();

    final apiService = widget.apiService;
    if (apiService != null) {
      final namespace = safeSessionNamespace(widget.sessionKey) ?? 'default';
      final cache =
          widget.cache ?? CacheStore(prefix: 'beatmaker.cache.$namespace.');

      final connectivity = widget.connectivityController;
      if (widget.syncController != null) {
        _syncController = widget.syncController;
      } else if (connectivity != null) {
        _syncController = OfflineSyncController(
          api: apiService,
          connectivity: connectivity,
          queue:
              widget.offlineQueue ??
              SqfliteOfflineQueue(fileName: 'beatmaker_offline_$namespace.db'),
          cache: cache,
        );
        _ownsSyncController = true;
      }

      _apiController = ApiController(service: apiService, cache: cache);
      unawaited(_apiController!.refresh());
    } else {
      _syncController = widget.syncController;
    }
  }

  @override
  void dispose() {
    // Solo se libera el sync controller si lo creó esta pantalla; si vino
    // inyectado, su dueño (main.dart) se encarga de cerrarlo.
    _apiController?.dispose();
    if (_ownsSyncController) {
      _syncController?.dispose();
    }
    _controller.dispose();
    _reminderController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return StudioShell(
      controller: _controller,
      reminderController: _reminderController,
      apiController: _apiController,
      connectivityController: widget.connectivityController,
      syncController: _syncController,
      onLogout: widget.onLogout,
      canLock: widget.canLock,
      onLock: widget.onLock,
    );
  }
}
