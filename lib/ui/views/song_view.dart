import 'dart:async';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../controllers/studio_controller.dart';
import '../../services/imported_audio_service.dart';
import '../studio_palette.dart';
import '../widgets/rename_pattern_dialog.dart';
import '../widgets/studio_card.dart';

class SongView extends StatelessWidget {
  const SongView({super.key, required this.controller});

  final StudioController controller;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        return StudioCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'SONG / LOOP',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.2,
                ),
              ),
              const SizedBox(height: 12),
              _TransportBar(controller: controller),
              const SizedBox(height: 12),
              _PatternBar(controller: controller),
              const SizedBox(height: 12),
              _AudioLoopCard(controller: controller),
            ],
          ),
        );
      },
    );
  }
}

/// Transporte mínimo del secuenciador: reproducir/detener y ajustar BPM.
/// El motor ya está probado; esta barra solo lo expone para la demo.
class _TransportBar extends StatelessWidget {
  const _TransportBar({required this.controller});

  final StudioController controller;

  @override
  Widget build(BuildContext context) {
    final sequencer = controller.sequencer;
    final playing = sequencer.isPlaying;

    return Container(
      padding: const EdgeInsets.fromLTRB(10, 8, 10, 4),
      decoration: BoxDecoration(
        color: StudioPalette.surfaceRaised,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: playing ? StudioPalette.accent : StudioPalette.border,
        ),
      ),
      child: Column(
        children: [
          Row(
            children: [
              FilledButton.icon(
                key: const Key('transport-toggle'),
                onPressed: controller.togglePlay,
                icon: Icon(
                  playing ? Icons.stop_rounded : Icons.play_arrow_rounded,
                  size: 18,
                ),
                label: Text(playing ? 'Detener' : 'Reproducir'),
                style: FilledButton.styleFrom(
                  backgroundColor: playing
                      ? StudioPalette.error
                      : StudioPalette.accent,
                  foregroundColor: Colors.white,
                  visualDensity: VisualDensity.compact,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ValueListenableBuilder<int>(
                  valueListenable: sequencer.currentStep,
                  builder: (context, step, _) {
                    final label = step < 0
                        ? 'Listo para reproducir'
                        : 'Paso ${step + 1}/${controller.pattern.steps}';
                    return Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.end,
                      style: const TextStyle(
                        fontFamily: 'monospace',
                        fontSize: 11,
                        color: StudioPalette.textMuted,
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
          Row(
            children: [
              const Text(
                'BPM',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1,
                  color: StudioPalette.textMuted,
                ),
              ),
              Expanded(
                child: Slider(
                  key: const Key('bpm-slider'),
                  value: controller.bpm.toDouble(),
                  min: 60,
                  max: 200,
                  divisions: 140,
                  onChanged: controller.setBpm,
                ),
              ),
              SizedBox(
                width: 32,
                child: Text(
                  '${controller.bpm}',
                  textAlign: TextAlign.end,
                  style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _AudioLoopCard extends StatefulWidget {
  const _AudioLoopCard({required this.controller});

  final StudioController controller;

  @override
  State<_AudioLoopCard> createState() => _AudioLoopCardState();
}

class _AudioLoopCardState extends State<_AudioLoopCard> {
  bool _busy = false;

  Future<void> _importLoop() async {
    try {
      final picked = await FilePicker.pickFile(
        dialogTitle: 'Importar loop de fondo',
        type: FileType.custom,
        allowedExtensions: ImportedAudioService.supportedExtensions,
      );
      if (picked == null || !mounted) return;
      setState(() => _busy = true);
      final path = picked.path;
      final sourceBytes = kIsWeb ? await picked.readAsBytes() : null;
      if (!mounted) return;
      if (!kIsWeb && path == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('No se pudo leer el archivo seleccionado.'),
          ),
        );
        return;
      }

      final audio = await ImportedAudioService.importFile(
        sourcePath: kIsWeb ? null : path,
        sourceBytes: sourceBytes,
        originalName: picked.name,
        keepOriginal: false,
        namespace: widget.controller.namespace,
      );
      await widget.controller.setLoopAudio(audio);

      if (!mounted) return;
      final sessionNote = kIsWeb
          ? ' Estará disponible hasta recargar la página.'
          : '';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Loop listo: ${audio.name}.$sessionNote')),
      );
    } on ImportedAudioException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(error.message)));
    } catch (error) {
      debugPrint('No se pudo importar el loop: $error');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('No se pudo importar el loop: $error')),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _clearLoop() async {
    await widget.controller.clearLoopAudio();
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('Loop eliminado.')));
  }

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    final audio = controller.loopAudio;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: StudioPalette.surfaceRaised,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: audio == null
              ? StudioPalette.border
              : StudioPalette.accent.withValues(alpha: 0.6),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(
                Icons.library_music_outlined,
                size: 18,
                color: StudioPalette.accentAlt,
              ),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'AUDIO LOOP',
                  style: TextStyle(
                    fontSize: 10,
                    letterSpacing: 1,
                    color: StudioPalette.textMuted,
                  ),
                ),
              ),
              if (_busy)
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 6),
                  child: Icon(
                    Icons.hourglass_top_rounded,
                    size: 18,
                    color: StudioPalette.accentAlt,
                  ),
                )
              else if (audio != null)
                IconButton(
                  tooltip: 'Reemplazar loop',
                  visualDensity: VisualDensity.compact,
                  onPressed: _importLoop,
                  icon: const Icon(Icons.file_open_outlined, size: 18),
                ),
              if (audio != null && !_busy)
                IconButton(
                  tooltip: 'Quitar loop',
                  visualDensity: VisualDensity.compact,
                  onPressed: _clearLoop,
                  icon: const Icon(Icons.delete_outline, size: 18),
                ),
            ],
          ),
          if (audio == null) ...[
            const Padding(
              padding: EdgeInsets.only(top: 4),
              child: Text(
                'Importa un loop de fondo para acompañar el patrón.',
                style: TextStyle(fontSize: 11, color: StudioPalette.textMuted),
              ),
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: _busy ? null : _importLoop,
              icon: const Icon(Icons.upload_file_outlined, size: 18),
              label: const Text('Importar loop'),
            ),
          ] else ...[
            const SizedBox(height: 6),
            Text(
              audio.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 12,
                color: StudioPalette.textPrimary,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              '${_formatDuration(audio.duration)} · bucle de fondo',
              style: const TextStyle(
                fontSize: 10,
                color: StudioPalette.accentAlt,
              ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              height: 44,
              width: double.infinity,
              child: CustomPaint(
                painter: _WaveformPainter(
                  samples: audio.waveform,
                  color: StudioPalette.accentAlt,
                ),
              ),
            ),
            Row(
              children: [
                IconButton(
                  tooltip: controller.loopPlaying
                      ? 'Pausar loop'
                      : 'Reproducir loop',
                  onPressed: () => unawaited(controller.toggleLoopPlayback()),
                  icon: Icon(
                    controller.loopPlaying
                        ? Icons.pause_rounded
                        : Icons.play_arrow_rounded,
                  ),
                ),
                Expanded(
                  child: Slider(
                    value: controller.loopVolume,
                    onChanged: controller.setLoopVolume,
                  ),
                ),
                Text(
                  '${(controller.loopVolume * 100).round()}%',
                  style: const TextStyle(
                    fontSize: 10,
                    color: StudioPalette.textMuted,
                  ),
                ),
              ],
            ),
            const Text(
              'Se mezcla en la exportación durante la duración del patrón.',
              style: TextStyle(fontSize: 10, color: StudioPalette.textMuted),
            ),
          ],
        ],
      ),
    );
  }
}

class _WaveformPainter extends CustomPainter {
  _WaveformPainter({required this.samples, required this.color});

  final List<double> samples;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 0 || size.height <= 0) return;

    final paint = Paint()
      ..color = color
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    final values = samples.isEmpty
        ? List<double>.generate(48, (index) => 0.2 + (index % 7) / 12)
        : samples;
    final step = size.width / values.length;

    for (var index = 0; index < values.length; index++) {
      final normalized = values[index].clamp(0.05, 1.0).toDouble();
      final height = normalized * size.height;
      final x = step * index + step / 2;
      canvas.drawLine(
        Offset(x, (size.height - height) / 2),
        Offset(x, (size.height + height) / 2),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _WaveformPainter oldDelegate) {
    return oldDelegate.samples != samples || oldDelegate.color != color;
  }
}

String _formatDuration(Duration duration) {
  final minutes = duration.inMinutes;
  final seconds = duration.inSeconds.remainder(60);
  return '$minutes:${seconds.toString().padLeft(2, '0')}';
}

class _PatternBar extends StatelessWidget {
  const _PatternBar({required this.controller});

  final StudioController controller;

  Future<void> _showPatternMenu(BuildContext context, int index) async {
    final set = controller.patternSet;
    final action = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: StudioPalette.surface,
        title: Text(set.slots[index].name),
        content: Text(
          '${index + 1} de ${set.slots.length} patrones',
          style: const TextStyle(fontSize: 12, color: StudioPalette.textMuted),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop('rename'),
            child: const Text('Renombrar'),
          ),
          TextButton(
            onPressed: set.slots.length <= 1
                ? null
                : () => Navigator.of(dialogContext).pop('delete'),
            child: const Text('Borrar'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Cerrar'),
          ),
        ],
      ),
    );

    if (action == null || !context.mounted) return;
    if (action == 'rename') {
      await _renamePattern(context, index);
    }
    if (action == 'delete' && context.mounted) {
      _deletePattern(context, index);
    }
  }

  Future<void> _renamePattern(BuildContext context, int index) async {
    final name = await showDialog<String>(
      context: context,
      builder: (_) => RenamePatternDialog(
        initialName: controller.patternSet.slots[index].name,
      ),
    );

    if (name == null || !context.mounted) return;
    controller.renamePattern(index, name);
  }

  void _deletePattern(BuildContext context, int index) {
    if (!controller.deletePattern(index)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Debe quedar al menos un patrón.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final set = controller.patternSet;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            const Text(
              'BANCO DE PATRONES',
              style: TextStyle(
                fontSize: 10,
                letterSpacing: 1,
                color: StudioPalette.textMuted,
              ),
            ),
            const Spacer(),
            const Text(
              'Canción',
              style: TextStyle(fontSize: 11, color: StudioPalette.textMuted),
            ),
            Switch(
              key: const Key('song-mode-switch'),
              value: set.songMode,
              onChanged: controller.toggleSongMode,
            ),
          ],
        ),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (var index = 0; index < set.slots.length; index++) ...[
                Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: GestureDetector(
                    onTap: () => controller.selectPattern(index),
                    onLongPress: () => _showPatternMenu(context, index),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 120),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: index == set.current
                            ? StudioPalette.accent.withValues(alpha: 0.16)
                            : StudioPalette.surfaceRaised,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: index == set.current
                              ? StudioPalette.accent
                              : StudioPalette.border,
                        ),
                      ),
                      child: Text(
                        '${index + 1}. ${set.slots[index].name}',
                        style: TextStyle(
                          fontSize: 11,
                          color: index == set.current
                              ? StudioPalette.textPrimary
                              : StudioPalette.textMuted,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
              IconButton(
                tooltip: 'Añadir patrón',
                visualDensity: VisualDensity.compact,
                onPressed: controller.addPattern,
                icon: const Icon(Icons.add_circle_outline, size: 20),
              ),
              IconButton(
                tooltip: 'Renombrar o borrar patrón',
                visualDensity: VisualDensity.compact,
                onPressed: () => _showPatternMenu(context, set.current),
                icon: const Icon(Icons.more_horiz, size: 20),
              ),
            ],
          ),
        ),
        if (set.songMode && set.slots.length < 2)
          const Padding(
            padding: EdgeInsets.only(top: 4),
            child: Text(
              'Añade otro patrón para encadenarlos en modo canción.',
              style: TextStyle(fontSize: 10, color: StudioPalette.mute),
            ),
          ),
      ],
    );
  }
}
