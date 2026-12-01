import 'dart:async';

import 'package:flutter/material.dart';

import '../controllers/api_controller.dart';
import '../controllers/connectivity_controller.dart';
import '../controllers/offline_sync_controller.dart';
import '../controllers/reminder_controller.dart';
import '../controllers/studio_controller.dart';
import 'studio_palette.dart';
import 'widgets/recording_sheet.dart';
import 'views/mixer_view.dart';
import 'views/mpc_station_view.dart';
import 'views/sample_editor_view.dart';
import 'views/settings_view.dart';
import 'views/song_view.dart';

class StudioShell extends StatefulWidget {
  const StudioShell({
    super.key,
    required this.controller,
    required this.reminderController,
    this.apiController,
    this.connectivityController,
    this.syncController,
    this.onLogout,
    this.canLock = false,
    this.onLock,
  });

  final StudioController controller;
  final ReminderController reminderController;
  final ApiController? apiController;
  final ConnectivityController? connectivityController;
  final OfflineSyncController? syncController;
  final VoidCallback? onLogout;
  final bool canLock;
  final VoidCallback? onLock;

  @override
  State<StudioShell> createState() => _StudioShellState();
}

class _StudioShellState extends State<StudioShell> {
  _StudioTab _selectedTab = _StudioTab.pad;

  StudioController get _controller => widget.controller;

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _showRecordingSheet() async {
    final pad = _controller.selectedPad;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: StudioPalette.surface,
      showDragHandle: true,
      useSafeArea: true,
      builder: (_) => RecordingSheet(
        namespace: _controller.namespace,
        targetPadLabel: pad.label,
        onAssign: (sample) async {
          await _controller.assignRecordingToPad(
            pad,
            path: sample.path,
            name: sample.label,
          );
        },
      ),
    );
  }

  Future<void> _saveProject() async {
    final field = TextEditingController(text: 'Sesión');
    String? name;
    try {
      name = await showDialog<String>(
        context: context,
        builder: (dialogContext) {
          return AlertDialog(
            title: const Text('Guardar proyecto'),
            content: TextField(
              controller: field,
              autofocus: true,
              decoration: const InputDecoration(
                labelText: 'Nombre del proyecto',
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext),
                child: const Text('Cancelar'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(dialogContext, field.text),
                child: const Text('Guardar'),
              ),
            ],
          );
        },
      );
    } finally {
      field.dispose();
    }
    if (name == null || !mounted) return;
    try {
      await _controller.saveProject(name);
      if (mounted) _showMessage('Proyecto guardado en este dispositivo.');
    } catch (error) {
      debugPrint('No se pudo guardar el proyecto: $error');
      if (mounted) _showMessage('No se pudo guardar el proyecto.');
    }
  }

  Future<void> _loadProject() async {
    try {
      final projects = await _controller.listProjects();
      if (!mounted) return;
      if (projects.isEmpty) {
        _showMessage('Todavía no hay proyectos guardados.');
        return;
      }
      final id = await showDialog<String>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Abrir proyecto'),
          content: SizedBox(
            width: 360,
            child: ListView(
              shrinkWrap: true,
              children: [
                for (final project in projects)
                  ListTile(
                    title: Text(project.name),
                    subtitle: Text(
                      'Actualizado ${project.updatedAt.toLocal()}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    onTap: () => Navigator.pop(dialogContext, project.id),
                  ),
              ],
            ),
          ),
        ),
      );
      if (id == null || !mounted) return;
      await _controller.loadProject(id);
      if (mounted) _showMessage('Proyecto cargado.');
    } catch (error) {
      debugPrint('No se pudo abrir el proyecto: $error');
      if (mounted) _showMessage('No se pudo abrir el proyecto.');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [StudioPalette.canvas, StudioPalette.canvasDeep],
          ),
        ),
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AnimatedBuilder(
                  animation: _controller,
                  builder: (context, _) => Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _buildHeader(),
                      const SizedBox(height: 8),
                      _buildProjectTools(),
                      const SizedBox(height: 12),
                    ],
                  ),
                ),
                _buildSelectedView(),
              ],
            ),
          ),
        ),
      ),
      bottomNavigationBar: NavigationBar(
        height: 68,
        selectedIndex: _selectedTab.index,
        onDestinationSelected: (index) {
          setState(() {
            _selectedTab = _StudioTab.values[index];
          });
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.grid_view_rounded),
            label: 'PADS',
          ),
          NavigationDestination(icon: Icon(Icons.tune_rounded), label: 'MIXER'),
          NavigationDestination(
            icon: Icon(Icons.graphic_eq_rounded),
            label: 'EDITOR',
          ),
          NavigationDestination(
            icon: Icon(Icons.repeat_rounded),
            label: 'LOOP',
          ),
          NavigationDestination(
            icon: Icon(Icons.more_horiz_rounded),
            label: 'MORE',
          ),
        ],
      ),
    );
  }

  Widget _buildSelectedView() {
    return switch (_selectedTab) {
      _StudioTab.pad => MpcStationView(
        controller: _controller,
        onRecord: () => unawaited(_showRecordingSheet()),
      ),
      _StudioTab.mixer => MixerView(controller: _controller),
      _StudioTab.editor => SampleEditorView(controller: _controller),
      _StudioTab.loop => SongView(controller: _controller),
      _StudioTab.more => SettingsView(
        controller: _controller,
        reminderController: widget.reminderController,
        apiController: widget.apiController,
        connectivityController: widget.connectivityController,
        syncController: widget.syncController,
      ),
    };
  }

  Widget _buildHeader() {
    return Row(
      children: [
        Container(
          width: 46,
          height: 46,
          decoration: BoxDecoration(
            color: StudioPalette.accent,
            borderRadius: BorderRadius.circular(14),
          ),
          child: const Icon(Icons.graphic_eq, color: Colors.white, size: 24),
        ),
        const SizedBox(width: 12),
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'MONOLITO BEATS',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.6,
                  color: StudioPalette.textPrimary,
                ),
              ),
              Text(
                'Pads · grabación · mezcla',
                style: TextStyle(fontSize: 12, color: StudioPalette.textMuted),
              ),
            ],
          ),
        ),
        Column(
          children: [
            Icon(
              Icons.circle,
              size: 8,
              color: _controller.audioReady
                  ? StudioPalette.playing
                  : StudioPalette.mute,
            ),
            const SizedBox(height: 4),
            Text(
              _controller.audioReady ? 'Audio' : 'Cargando',
              style: const TextStyle(
                fontSize: 9,
                color: StudioPalette.textMuted,
              ),
            ),
          ],
        ),
        if (widget.canLock && widget.onLock != null) ...[
          const SizedBox(width: 8),
          IconButton(
            icon: const Icon(Icons.lock_outline_rounded),
            tooltip: 'Bloquear sesión',
            color: StudioPalette.textMuted,
            onPressed: widget.onLock,
          ),
        ],
        if (widget.onLogout != null) ...[
          const SizedBox(width: 8),
          IconButton(
            icon: const Icon(Icons.logout_rounded),
            tooltip: 'Cerrar sesión',
            color: StudioPalette.textMuted,
            onPressed: widget.onLogout,
          ),
        ],
      ],
    );
  }

  Widget _buildProjectTools() {
    final sync = widget.syncController;
    final connectivity = widget.connectivityController;
    final syncLabel = connectivity == null
        ? 'LOCAL'
        : connectivity.isOnline
        ? (sync?.isSyncing == true ? 'SINCRONIZANDO' : 'ONLINE')
        : 'OFFLINE · ${sync?.pending ?? 0} PEND.';

    return Row(
      children: [
        Expanded(
          child: Text(
            syncLabel,
            style: TextStyle(
              color: connectivity?.isOnline == false
                  ? StudioPalette.mute
                  : StudioPalette.textMuted,
              fontFamily: 'monospace',
              fontSize: 10,
              letterSpacing: 0.5,
            ),
          ),
        ),
        IconButton(
          tooltip: 'Abrir proyecto local',
          onPressed: _loadProject,
          icon: const Icon(Icons.folder_open_outlined),
        ),
        IconButton(
          tooltip: 'Guardar proyecto local',
          onPressed: _controller.consoleSaving ? null : _saveProject,
          icon: _controller.consoleSaving
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.save_outlined),
        ),
        IconButton(
          key: const Key('live-mode-tool'),
          tooltip: _controller.liveMode
              ? 'Desactivar modo en vivo'
              : 'Modo en vivo',
          isSelected: _controller.liveMode,
          onPressed: _controller.toggleLiveMode,
          selectedIcon: const Icon(Icons.bolt_rounded),
          icon: const Icon(Icons.bolt_outlined),
        ),
      ],
    );
  }
}

enum _StudioTab { pad, mixer, editor, loop, more }
