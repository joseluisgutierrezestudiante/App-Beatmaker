import 'dart:async';

import 'package:flutter/material.dart';

import '../controllers/api_controller.dart';
import '../controllers/connectivity_controller.dart';
import '../controllers/offline_sync_controller.dart';
import '../controllers/reminder_controller.dart';
import '../controllers/studio_controller.dart';
import '../services/api_service.dart';
import '../services/cache_store.dart';
import 'studio_shell.dart';

class BeatmakerScreen extends StatefulWidget {
  const BeatmakerScreen({
    super.key,
    this.onLogout,
    this.apiService,
    this.cache,
    this.connectivityController,
    this.syncController,
  });

  final VoidCallback? onLogout;
  final ApiService? apiService;
  final CacheStore? cache;
  final ConnectivityController? connectivityController;
  final OfflineSyncController? syncController;

  @override
  State<BeatmakerScreen> createState() => _BeatmakerScreenState();
}

class _BeatmakerScreenState extends State<BeatmakerScreen> {
  late final StudioController _controller;
  late final ReminderController _reminderController;
  ApiController? _apiController;

  @override
  void initState() {
    super.initState();
    _controller = StudioController();
    _reminderController = ReminderController();

    final apiService = widget.apiService;
    if (apiService != null) {
      _apiController = ApiController(service: apiService, cache: widget.cache);
      unawaited(_apiController!.refresh());
    }
  }

  @override
  void dispose() {
    _apiController?.dispose();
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
      syncController: widget.syncController,
      onLogout: widget.onLogout,
    );
  }
}
