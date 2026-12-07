import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';

import '../../audio/wav_slicer.dart';
import '../../controllers/studio_controller.dart';
import '../../models/pad_bank.dart';
import '../../models/pad_playback_mode.dart';
import '../../services/imported_audio_service.dart';
import '../studio_palette.dart';
import '../widgets/studio_card.dart';

class SampleEditorView extends StatefulWidget {
  const SampleEditorView({super.key, required this.controller});

  final StudioController controller;

  @override
  State<SampleEditorView> createState() => _SampleEditorViewState();
}

class _SampleEditorViewState extends State<SampleEditorView> {
  String? _durationPath;
  int? _durationMs;
  List<double> _waveform = const [];
  String? _loadError;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_onControllerChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadDuration());
  }

  @override
  void didUpdateWidget(covariant SampleEditorView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_onControllerChanged);
      widget.controller.addListener(_onControllerChanged);
      _loadDuration();
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onControllerChanged);
    super.dispose();
  }

  void _onControllerChanged() {
    final path = widget.controller
        .sampleFor(widget.controller.selectedPad)
        .path;
    if (path != _durationPath) _loadDuration();
  }

  Future<void> _loadDuration() async {
    final sample = widget.controller.sampleFor(widget.controller.selectedPad);
    final path = sample.path;
    _durationPath = path;
    if (mounted) {
      setState(() {
        _durationMs = null;
        _loadError = null;
      });
    }

    try {
      final bytes = await WavSlicer.readPath(path);
      final duration = WavSlicer.slice(
        bytes,
        startMs: 0,
      ).duration.inMilliseconds;
      final waveform = _waveformFromWav(bytes);
      if (!mounted || _durationPath != path) return;
      setState(() {
        _durationMs = duration;
        _waveform = waveform;
      });
    } catch (error) {
      debugPrint('No se pudo leer la duración del sample: $error');
      if (!mounted || _durationPath != path) return;
      setState(() => _loadError = 'No se pudo cargar la forma de onda.');
    }
  }

  Future<void> _importSample(PadSound pad) async {
    try {
      final picked = await FilePicker.pickFile(
        dialogTitle: 'Importar muestra para ${pad.label}',
        type: FileType.custom,
        allowedExtensions: ImportedAudioService.supportedExtensions,
      );
      if (picked == null || !mounted) return;
      setState(() => _busy = true);
      final path = picked.path;
      final sourceBytes = kIsWeb ? await picked.readAsBytes() : null;
      if (!kIsWeb && path == null) {
        _showMessage('No se pudo leer el archivo seleccionado.');
        return;
      }
      final audio = await ImportedAudioService.importFile(
        sourcePath: kIsWeb ? null : path,
        sourceBytes: sourceBytes,
        originalName: picked.name,
        keepOriginal: false,
        namespace: widget.controller.namespace,
      );
      await widget.controller.assignRecordingToPad(
        pad,
        path: audio.wavPath,
        name: audio.name,
      );
      if (mounted) {
        final sessionNote = kIsWeb
            ? ' Estará disponible hasta recargar la página.'
            : '';
        _showMessage('${audio.name} asignado a ${pad.label}.$sessionNote');
      }
    } on ImportedAudioException catch (error) {
      if (mounted) _showMessage(error.message);
    } catch (error) {
      debugPrint('No se pudo importar la muestra: $error');
      if (mounted) _showMessage('No se pudo importar la muestra: $error');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _exportCrop(PadSound pad) async {
    try {
      final sample = widget.controller.sampleFor(pad);
      final bytes = await WavSlicer.readPath(sample.path);
      final crop = WavSlicer.slice(
        bytes,
        startMs: sample.startMs,
        endMs: sample.endMs,
      );
      await SharePlus.instance.share(
        ShareParams(
          files: [
            XFile.fromData(
              crop.bytes,
              mimeType: 'audio/wav',
              name:
                  '${sample.name.replaceAll(RegExp(r'[^A-Za-z0-9_-]'), '_')}-crop.wav',
            ),
          ],
          subject: 'Recorte WAV · ${sample.name}',
          text: 'Recorte de sample de MONOLITO BEATS.',
        ),
      );
    } catch (error) {
      debugPrint('No se pudo exportar el recorte WAV: $error');
      if (mounted) _showMessage('No se pudo exportar el recorte WAV.');
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  String _formatMs(int value) => '${(value / 1000).toStringAsFixed(2)} s';

  List<double> _waveformFromWav(Uint8List bytes) {
    final view = ByteData.sublistView(bytes);
    int? channels;
    int? bits;
    int? dataOffset;
    int? dataLength;
    var offset = 12;

    while (offset + 8 <= bytes.length) {
      final chunk = String.fromCharCodes(bytes, offset, offset + 4);
      final size = view.getUint32(offset + 4, Endian.little);
      final body = offset + 8;
      if (body + size > bytes.length) break;
      if (chunk == 'fmt ' && size >= 16) {
        channels = view.getUint16(body + 2, Endian.little);
        bits = view.getUint16(body + 14, Endian.little);
      } else if (chunk == 'data') {
        dataOffset = body;
        dataLength = size;
      }
      offset = body + size + (size.isOdd ? 1 : 0);
    }

    if (channels == null ||
        bits != 16 ||
        dataOffset == null ||
        dataLength == null) {
      return const [];
    }
    final channelCount = channels;
    final dataStart = dataOffset;
    final availableBytes = dataLength;
    final frameBytes = channelCount * 2;
    final frameCount = availableBytes ~/ frameBytes;
    if (frameCount == 0) return const [];
    const bucketCount = 64;

    return List<double>.generate(bucketCount, (bucket) {
      final first = bucket * frameCount ~/ bucketCount;
      final last = (bucket + 1) * frameCount ~/ bucketCount;
      var peak = 0;
      for (var frame = first; frame < last; frame++) {
        for (var channel = 0; channel < channelCount; channel++) {
          final value = view
              .getInt16(
                dataStart + frame * frameBytes + channel * 2,
                Endian.little,
              )
              .abs();
          if (value > peak) peak = value;
        }
      }
      return (peak / 32768).clamp(0.04, 1.0).toDouble();
    }, growable: false);
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.controller,
      builder: (context, _) {
        final controller = widget.controller;
        final pad = widget.controller.selectedPad;
        final sample = controller.sampleFor(pad);
        final loadedDuration = _durationMs;
        final duration = loadedDuration ?? 0;
        final end = sample.endMs ?? duration;

        return StudioCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const Icon(Icons.tune_rounded, color: StudioPalette.accent),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text(
                      'EDITOR DE SAMPLE',
                      style: TextStyle(
                        fontFamily: 'monospace',
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Importar audio al pad',
                    onPressed: _busy ? null : () => _importSample(pad),
                    icon: const Icon(Icons.file_open_outlined),
                  ),
                ],
              ),
              Text(
                '${pad.label} · ${sample.name}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: StudioPalette.textMuted),
              ),
              const SizedBox(height: 14),
              if (loadedDuration == null)
                const LinearProgressIndicator(minHeight: 2)
              else if (duration < 2)
                const Text(
                  'El sample no contiene audio suficiente para editar.',
                  style: TextStyle(color: StudioPalette.error),
                )
              else ...[
                _WaveformPreview(
                  waveform: _waveform,
                  start: sample.startMs,
                  end: end,
                  duration: duration,
                ),
                const SizedBox(height: 12),
                Text(
                  'IN ${_formatMs(sample.startMs)}     OUT ${_formatMs(end)}',
                  style: const TextStyle(
                    fontFamily: 'monospace',
                    fontSize: 11,
                    color: StudioPalette.accentAlt,
                  ),
                ),
                RangeSlider(
                  values: RangeValues(
                    sample.startMs.clamp(0, duration).toDouble(),
                    end.clamp(1, duration).toDouble(),
                  ),
                  min: 0,
                  max: duration.toDouble(),
                  onChanged: (range) {
                    if (range.end <= range.start) return;
                    controller.setPadTrim(
                      pad,
                      startMs: range.start.round(),
                      endMs: range.end.round(),
                    );
                  },
                ),
                Row(
                  children: [
                    const Text('PITCH', style: TextStyle(fontSize: 10)),
                    Expanded(
                      child: Slider(
                        value: sample.pitch,
                        min: 0.5,
                        max: 2,
                        divisions: 30,
                        onChanged: (value) =>
                            controller.setPadPitch(pad, value),
                      ),
                    ),
                    Text(
                      '${sample.pitch.toStringAsFixed(2)}x',
                      style: const TextStyle(fontFamily: 'monospace'),
                    ),
                  ],
                ),
                InputDecorator(
                  decoration: const InputDecoration(
                    labelText: 'Modo de disparo',
                    contentPadding: EdgeInsets.symmetric(horizontal: 14),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<PadPlaybackMode>(
                      value: controller.playbackModeFor(pad.id),
                      isExpanded: true,
                      items: const [
                        DropdownMenuItem(
                          value: PadPlaybackMode.oneShot,
                          child: Text('One-shot · se superpone'),
                        ),
                        DropdownMenuItem(
                          value: PadPlaybackMode.loop,
                          child: Text('Loop · repetir hasta tocar'),
                        ),
                        DropdownMenuItem(
                          value: PadPlaybackMode.retrigger,
                          child: Text('Retrigger · cortar canal anterior'),
                        ),
                      ],
                      onChanged: (mode) {
                        if (mode != null) {
                          controller.setPadPlaybackMode(pad.id, mode);
                        }
                      },
                    ),
                  ),
                ),
              ],
              if (_loadError != null)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    _loadError!,
                    style: const TextStyle(color: StudioPalette.error),
                  ),
                ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () => controller.playPad(pad),
                      icon: const Icon(Icons.play_arrow_rounded),
                      label: const Text('Preescuchar'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton(
                    tooltip: 'Detener voz de este pad',
                    onPressed: () => controller.stopPad(pad.id),
                    icon: const Icon(Icons.stop_rounded),
                  ),
                  IconButton(
                    tooltip: 'Exportar recorte como WAV',
                    onPressed: _busy || loadedDuration == null
                        ? null
                        : () => _exportCrop(pad),
                    icon: const Icon(Icons.ios_share_rounded),
                  ),
                ],
              ),
              if (_busy)
                const Padding(
                  padding: EdgeInsets.only(top: 8),
                  child: LinearProgressIndicator(minHeight: 2),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _WaveformPreview extends StatelessWidget {
  const _WaveformPreview({
    required this.waveform,
    required this.start,
    required this.end,
    required this.duration,
  });

  final List<double> waveform;
  final int start;
  final int end;
  final int duration;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 76,
      child: CustomPaint(
        painter: _WaveformPainter(
          waveform: waveform,
          start: start,
          end: end,
          duration: duration,
        ),
        child: const SizedBox.expand(),
      ),
    );
  }
}

class _WaveformPainter extends CustomPainter {
  const _WaveformPainter({
    required this.waveform,
    required this.start,
    required this.end,
    required this.duration,
  });

  final List<double> waveform;
  final int start;
  final int end;
  final int duration;

  @override
  void paint(Canvas canvas, Size size) {
    final background = Paint()..color = StudioPalette.surfaceRaised;
    final active = Paint()
      ..color = StudioPalette.accent
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    final inactive = Paint()
      ..color = StudioPalette.textDim
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round;
    canvas.drawRRect(
      RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(10)),
      background,
    );

    final count = waveform.isEmpty ? (size.width / 5).floor() : waveform.length;
    for (var index = 0; index < count; index++) {
      final x = (index + 0.5) * size.width / count;
      final amplitude = waveform.isEmpty
          ? 0.18 + ((index * 37 + 13) % 70) / 100
          : waveform[index];
      final half = amplitude * size.height * 0.38;
      final inside =
          duration > 0 &&
          x / size.width >= start / duration &&
          x / size.width <= end / duration;
      canvas.drawLine(
        Offset(x, size.height / 2 - half),
        Offset(x, size.height / 2 + half),
        inside ? active : inactive,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _WaveformPainter oldDelegate) =>
      oldDelegate.waveform != waveform ||
      oldDelegate.start != start ||
      oldDelegate.end != end ||
      oldDelegate.duration != duration;
}
