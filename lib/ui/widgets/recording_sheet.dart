import 'dart:async';

import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';

import '../../controllers/recording_controller.dart';
import '../../services/imported_audio_memory_store.dart';
import '../../services/recordings_store.dart';
import '../studio_palette.dart';

class RecordingSheet extends StatefulWidget {
  const RecordingSheet({
    super.key,
    this.namespace,
    this.onAssign,
    this.targetPadLabel,
  });

  final String? namespace;
  final Future<void> Function(RecordedSample sample)? onAssign;
  final String? targetPadLabel;

  @override
  State<RecordingSheet> createState() => _RecordingSheetState();
}

class _RecordingSheetState extends State<RecordingSheet> {
  late final RecordingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = RecordingController(
      store: RecordingsStore(namespace: widget.namespace),
    );
    unawaited(_controller.load());
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  String _formatElapsed(Duration duration) {
    final minutes = duration.inMinutes.toString().padLeft(2, '0');
    final seconds = (duration.inSeconds % 60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  Future<void> _share(RecordedSample sample) async {
    final box = context.findRenderObject() as RenderBox?;
    final origin = box == null
        ? null
        : box.localToGlobal(Offset.zero) & box.size;

    try {
      final bytes = ImportedAudioMemoryStore.read(sample.path);
      final file = bytes == null
          ? XFile(sample.path, mimeType: 'audio/wav')
          : XFile.fromData(bytes, mimeType: 'audio/wav', name: sample.name);
      await SharePlus.instance.share(
        ShareParams(
          files: [file],
          subject: 'Grabación de MONOLITO BEATS',
          text: 'Muestra grabada en MONOLITO BEATS.',
          sharePositionOrigin: origin,
        ),
      );
    } catch (error) {
      debugPrint('No se pudo compartir la grabación: $error');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No se pudo compartir la grabación.')),
        );
      }
    }
  }

  Future<void> _confirmDelete(RecordedSample sample) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: StudioPalette.surface,
        title: const Text('Borrar grabación'),
        content: Text('¿Eliminar "${sample.label}" del dispositivo?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Borrar'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await _controller.delete(sample);
    }
  }

  Future<void> _assign(RecordedSample sample) async {
    final assign = widget.onAssign;
    if (assign == null) return;
    try {
      await assign(sample);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '${sample.label} asignada a '
            '${widget.targetPadLabel ?? 'el pad seleccionado'}.',
          ),
        ),
      );
    } catch (error) {
      debugPrint('No se pudo asignar la grabación al pad: $error');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No se pudo asignar la grabación.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.85,
        ),
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, _) {
            final recording = _controller.isRecording;
            final saving = _controller.isSaving;

            return SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.mic_none_rounded,
                        color: StudioPalette.accent,
                      ),
                      const SizedBox(width: 10),
                      const Expanded(
                        child: Text(
                          'GRABAR MUESTRA',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            letterSpacing: 1.1,
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Cerrar grabación',
                        visualDensity: VisualDensity.compact,
                        onPressed: () => Navigator.of(context).pop(),
                        icon: const Icon(
                          Icons.close_rounded,
                          color: StudioPalette.textMuted,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Graba con el micrófono y guarda un WAV de hasta '
                    '${RecordingController.maxDuration.inSeconds} segundos.',
                    style: const TextStyle(
                      fontSize: 11,
                      color: StudioPalette.textMuted,
                    ),
                  ),
                  if (_controller.isTemporaryInBrowser) ...[
                    const SizedBox(height: 12),
                    const _MessageBanner(
                      message:
                          'Permite el acceso al micrófono. En navegador, la '
                          'grabación se conserva hasta recargar la página; '
                          'usa HTTPS o localhost.',
                      isError: false,
                    ),
                  ],
                  const SizedBox(height: 18),
                  if (recording)
                    _RecordingIndicator(
                      elapsed: _formatElapsed(_controller.elapsed),
                    ),
                  const SizedBox(height: 14),
                  ElevatedButton.icon(
                    key: Key(recording ? 'record-stop' : 'record-start'),
                    onPressed: saving
                        ? null
                        : () {
                            if (recording) {
                              unawaited(_controller.stopAndSave());
                            } else {
                              unawaited(_controller.startRecording());
                            }
                          },
                    icon: saving
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : Icon(
                            recording ? Icons.stop_rounded : Icons.mic_rounded,
                          ),
                    label: Text(
                      saving
                          ? 'Guardando...'
                          : recording
                          ? 'Detener y guardar'
                          : 'Iniciar grabación',
                    ),
                  ),
                  if (_controller.message != null) ...[
                    const SizedBox(height: 12),
                    _MessageBanner(
                      message: _controller.message!,
                      isError: _controller.messageIsError,
                    ),
                  ],
                  const SizedBox(height: 20),
                  const Divider(color: StudioPalette.border),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'GRABACIONES GUARDADAS',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 0.8,
                            color: StudioPalette.textMuted,
                          ),
                        ),
                      ),
                      Text(
                        '${_controller.samples.length}',
                        style: const TextStyle(
                          fontSize: 11,
                          color: StudioPalette.textMuted,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  if (_controller.loading)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 12),
                      child: LinearProgressIndicator(
                        minHeight: 2,
                        color: StudioPalette.accent,
                      ),
                    )
                  else if (_controller.samples.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      child: Text(
                        _controller.isTemporaryInBrowser
                            ? 'Aún no hay grabaciones. En navegador se '
                                  'conservan durante esta sesión.'
                            : 'Aún no hay grabaciones guardadas. Las muestras '
                                  'se guardan en el almacenamiento de la app.',
                        style: const TextStyle(
                          fontSize: 11,
                          color: StudioPalette.textDim,
                        ),
                      ),
                    )
                  else
                    for (final sample in _controller.samples)
                      _SampleTile(
                        sample: sample,
                        playing: _controller.playingPath == sample.path,
                        onPlay: () =>
                            unawaited(_controller.togglePlayback(sample)),
                        onShare: () => unawaited(_share(sample)),
                        onAssign: widget.onAssign == null
                            ? null
                            : () => unawaited(_assign(sample)),
                        targetPadLabel: widget.targetPadLabel,
                        onDelete: () => unawaited(_confirmDelete(sample)),
                      ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _RecordingIndicator extends StatelessWidget {
  const _RecordingIndicator({required this.elapsed});

  final String elapsed;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: StudioPalette.errorSoft,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: StudioPalette.error),
      ),
      child: Row(
        children: [
          const Icon(Icons.fiber_manual_record, color: StudioPalette.error),
          const SizedBox(width: 10),
          const Expanded(
            child: Text(
              'Grabando...',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: StudioPalette.textPrimary,
              ),
            ),
          ),
          Text(
            elapsed,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: StudioPalette.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}

class _MessageBanner extends StatelessWidget {
  const _MessageBanner({required this.message, required this.isError});

  final String message;
  final bool isError;

  @override
  Widget build(BuildContext context) {
    final color = isError ? StudioPalette.error : StudioPalette.playing;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: StudioPalette.surfaceRaised,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.5)),
      ),
      child: Row(
        children: [
          Icon(
            isError ? Icons.error_outline_rounded : Icons.check_circle_outline,
            size: 18,
            color: color,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                fontSize: 11,
                color: StudioPalette.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SampleTile extends StatelessWidget {
  const _SampleTile({
    required this.sample,
    required this.playing,
    required this.onPlay,
    required this.onShare,
    this.onAssign,
    this.targetPadLabel,
    required this.onDelete,
  });

  final RecordedSample sample;
  final bool playing;
  final VoidCallback onPlay;
  final VoidCallback onShare;
  final VoidCallback? onAssign;
  final String? targetPadLabel;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: StudioPalette.surfaceRaised,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: playing ? StudioPalette.accent : StudioPalette.border,
        ),
      ),
      child: ListTile(
        dense: true,
        contentPadding: const EdgeInsets.symmetric(horizontal: 6),
        leading: IconButton(
          tooltip: playing
              ? 'Detener ${sample.label}'
              : 'Reproducir ${sample.label}',
          onPressed: onPlay,
          icon: Icon(
            playing ? Icons.stop_circle_outlined : Icons.play_circle_outline,
            color: playing ? StudioPalette.accent : StudioPalette.textPrimary,
          ),
        ),
        title: Text(
          sample.label,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: StudioPalette.textPrimary,
          ),
        ),
        subtitle: Text(
          '${sample.sizeLabel} · WAV',
          style: const TextStyle(fontSize: 10, color: StudioPalette.textMuted),
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (onAssign != null)
              IconButton(
                tooltip: 'Asignar a ${targetPadLabel ?? 'pad seleccionado'}',
                visualDensity: VisualDensity.compact,
                onPressed: onAssign,
                icon: const Icon(Icons.add_circle_outline, size: 18),
                color: StudioPalette.accent,
              ),
            IconButton(
              tooltip: 'Compartir ${sample.label}',
              visualDensity: VisualDensity.compact,
              onPressed: onShare,
              icon: const Icon(Icons.ios_share_rounded, size: 18),
              color: StudioPalette.textMuted,
            ),
            IconButton(
              tooltip: 'Borrar ${sample.label}',
              visualDensity: VisualDensity.compact,
              onPressed: onDelete,
              icon: const Icon(Icons.delete_outline_rounded, size: 18),
              color: StudioPalette.textMuted,
            ),
          ],
        ),
      ),
    );
  }
}
