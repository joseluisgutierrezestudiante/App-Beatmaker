import 'dart:async';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';

import '../audio/wav_session.dart';
import '../controllers/api_controller.dart';
import '../controllers/connectivity_controller.dart';
import '../controllers/offline_sync_controller.dart';
import '../controllers/reminder_controller.dart';
import '../controllers/studio_controller.dart';
import 'studio_palette.dart';
import 'widgets/recording_sheet.dart';
import 'widgets/studio_card.dart';
import 'views/pad_view.dart';
import 'views/sample_view.dart';
import 'views/sequencer_view.dart';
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
  });

  final StudioController controller;
  final ReminderController reminderController;
  final ApiController? apiController;
  final ConnectivityController? connectivityController;
  final OfflineSyncController? syncController;
  final VoidCallback? onLogout;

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

  Future<void> _exportAudio() async {
    if (_controller.exporting) return;

    final box = context.findRenderObject() as RenderBox?;
    final origin = box == null
        ? null
        : box.localToGlobal(Offset.zero) & box.size;

    _controller.setExporting(true);

    try {
      final audio = await _controller.renderAudio();

      await SharePlus.instance.share(
        ShareParams(
          files: [
            XFile.fromData(
              WavSession.withSession(audio.bytes, _controller.sessionJson()),
              mimeType: 'audio/wav',
              name: '${_controller.exportFileName()}.wav',
            ),
          ],
          subject: 'MONOLITO BEATS · ${_controller.bpm} BPM',
          text: 'Beat de MONOLITO BEATS a ${_controller.bpm} BPM.',
          sharePositionOrigin: origin,
        ),
      );

      final seconds = (audio.duration.inMilliseconds / 1000).toStringAsFixed(1);
      _showMessage('Audio exportado: $seconds s en WAV.');
    } catch (error) {
      debugPrint('No se pudo exportar el audio: $error');
      _showMessage('No se pudo generar el audio del patrón.');
    } finally {
      if (mounted) {
        _controller.setExporting(false);
      }
    }
  }

  Future<void> _showRecordingSheet() async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: StudioPalette.surface,
      showDragHandle: true,
      useSafeArea: true,
      builder: (_) => const RecordingSheet(),
    );
  }

  Future<void> _showImportAudio() async {
    final picked = await FilePicker.pickFile(
      dialogTitle: 'Importar audio de MONOLITO BEATS',
      type: FileType.custom,
      allowedExtensions: const ['wav'],
    );
    if (picked == null || !mounted) return;

    try {
      final wav = WavSession.read(await picked.readAsBytes());
      if (wav == null) {
        _showMessage('El archivo seleccionado no es un WAV válido.');
        return;
      }

      final session = wav.session;
      if (session == null) {
        _showMessage('Ese WAV no contiene un patrón de MONOLITO BEATS.');
        return;
      }

      _controller.applySession(session);
      unawaited(_controller.saveSession());
      final seconds = (wav.duration.inMilliseconds / 1000).toStringAsFixed(1);
      _showMessage('Audio importado: $seconds s.');
    } catch (error) {
      debugPrint('No se pudo importar el audio: $error');
      _showMessage('No se pudo importar el audio.');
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
                      const SizedBox(height: 16),
                      _buildTransport(),
                      const SizedBox(height: 12),
                      _buildStudioIndicators(),
                      const SizedBox(height: 8),
                      _buildQuickTools(),
                      const SizedBox(height: 16),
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
            label: 'PAD',
          ),
          NavigationDestination(
            icon: Icon(Icons.library_music_outlined),
            label: 'SAMPLE',
          ),
          NavigationDestination(
            icon: Icon(Icons.view_week_outlined),
            label: 'SEQ',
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
      _StudioTab.pad => PadView(controller: _controller),
      _StudioTab.sample => SampleView(controller: _controller),
      _StudioTab.seq => SequencerView(controller: _controller),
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
                'Estudio de 16 pasos',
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

  Widget _buildTransport() {
    final playing = _controller.sequencer.isPlaying;

    return StudioCard(
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: _controller.togglePlay,
                  icon: Icon(playing ? Icons.pause : Icons.play_arrow),
                  label: Text(playing ? 'Pausar' : 'Reproducir'),
                ),
              ),
              const SizedBox(width: 8),
              OutlinedButton(
                onPressed: _controller.stop,
                child: const Text('Detener'),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              const Text(
                'BPM',
                style: TextStyle(
                  fontSize: 12,
                  letterSpacing: 1,
                  color: StudioPalette.textMuted,
                ),
              ),
              Expanded(
                child: Slider(
                  value: _controller.bpm.toDouble(),
                  min: 60,
                  max: 200,
                  divisions: 140,
                  label: '${_controller.bpm}',
                  onChanged: _controller.setBpm,
                ),
              ),
              SizedBox(
                width: 40,
                child: Text(
                  '${_controller.bpm}',
                  textAlign: TextAlign.end,
                  style: const TextStyle(color: StudioPalette.textPrimary),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: _controller.loadDemo,
                  child: const Text('Demo'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton(
                  onPressed: _controller.clearPattern,
                  child: const Text('Borrar'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStudioIndicators() {
    final pattern = _controller.pattern;
    final bars = (pattern.steps / StudioController.steps).ceil();

    return Row(
      children: [
        _statusChip(
          icon: Icons.repeat_rounded,
          label: '$bars ${bars == 1 ? 'COMPÁS' : 'COMPASES'}',
          key: const Key('bar-count-indicator'),
        ),
        const SizedBox(width: 8),
        _statusChip(
          icon: Icons.speed_rounded,
          label: '${_controller.bpm} BPM',
          key: const Key('bpm-indicator'),
        ),
        const Spacer(),
        Text(
          '${pattern.steps} PASOS · 4/4',
          style: const TextStyle(
            fontSize: 10,
            letterSpacing: 0.6,
            color: StudioPalette.textMuted,
          ),
        ),
      ],
    );
  }

  Widget _statusChip({
    required IconData icon,
    required String label,
    required Key key,
  }) {
    return Container(
      key: key,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: StudioPalette.surfaceRaised,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: StudioPalette.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: StudioPalette.accentAlt),
          const SizedBox(width: 6),
          Text(
            label,
            style: const TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.5,
              color: StudioPalette.textPrimary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickTools() {
    final pattern = _controller.pattern;
    final allMuted = List.generate(
      pattern.trackCount,
      _controller.sequencer.isMuted,
    ).every((isMuted) => isMuted);

    return SizedBox(
      height: 42,
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: [
          IconButton(
            key: const Key('undo-tool'),
            tooltip: 'Deshacer',
            visualDensity: VisualDensity.compact,
            onPressed: _controller.canUndo ? _controller.undo : null,
            icon: const Icon(Icons.undo_rounded),
          ),
          IconButton(
            key: const Key('redo-tool'),
            tooltip: 'Rehacer',
            visualDensity: VisualDensity.compact,
            onPressed: _controller.canRedo ? _controller.redo : null,
            icon: const Icon(Icons.redo_rounded),
          ),
          IconButton(
            tooltip: allMuted
                ? 'Activar todas las pistas'
                : 'Silenciar todas las pistas',
            visualDensity: VisualDensity.compact,
            isSelected: allMuted,
            onPressed: _controller.toggleAllMute,
            selectedIcon: const Icon(Icons.volume_off_rounded),
            icon: const Icon(Icons.volume_off_outlined),
          ),
          IconButton(
            tooltip: 'Quitar todos los solos',
            visualDensity: VisualDensity.compact,
            onPressed: _controller.clearSolo,
            icon: const Icon(Icons.headphones_outlined),
          ),
          const VerticalDivider(
            width: 12,
            indent: 9,
            endIndent: 9,
            color: StudioPalette.borderStrong,
          ),
          IconButton(
            tooltip: 'Exportar audio',
            visualDensity: VisualDensity.compact,
            onPressed: _controller.exporting ? null : _exportAudio,
            icon: const Icon(Icons.audio_file_outlined),
          ),
          IconButton(
            tooltip: 'Importar audio',
            visualDensity: VisualDensity.compact,
            onPressed: _showImportAudio,
            icon: const Icon(Icons.file_download_outlined),
          ),
          IconButton(
            key: const Key('record-tool'),
            tooltip: 'Grabar muestra',
            visualDensity: VisualDensity.compact,
            onPressed: _showRecordingSheet,
            icon: const Icon(Icons.mic_none_rounded),
          ),
          IconButton(
            key: const Key('live-mode-tool'),
            tooltip: _controller.liveMode
                ? 'Desactivar modo en vivo'
                : 'Modo en vivo',
            visualDensity: VisualDensity.compact,
            isSelected: _controller.liveMode,
            onPressed: _controller.toggleLiveMode,
            selectedIcon: const Icon(Icons.bolt_rounded),
            icon: const Icon(Icons.bolt_outlined),
          ),
          Center(
            child: Text(
              _controller.liveMode ? 'LIVE' : 'PAD',
              style: TextStyle(
                color: _controller.liveMode
                    ? StudioPalette.playing
                    : StudioPalette.textDim,
                fontSize: 9,
                fontWeight: FontWeight.bold,
                letterSpacing: 1,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

enum _StudioTab { pad, sample, seq, loop, more }
