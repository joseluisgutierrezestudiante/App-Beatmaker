import 'dart:async';
import 'dart:io';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

import '../services/audio_recorder_service.dart';
import '../services/recordings_store.dart';

enum RecordingStatus { idle, recording, saving }

class RecordingController extends ChangeNotifier {
  RecordingController({AudioRecorderService? recorder, RecordingsStore? store})
    : _recorder = recorder ?? AudioRecorderService(),
      _store = store ?? RecordingsStore() {
    _completeSubscription = _player.onPlayerComplete.listen((_) {
      _playingPath = null;
      _notify();
    });
  }

  static const Duration maxDuration = Duration(seconds: 60);

  final AudioRecorderService _recorder;
  final RecordingsStore _store;
  final AudioPlayer _player = AudioPlayer();
  late final StreamSubscription<void> _completeSubscription;

  Timer? _ticker;
  DateTime? _startedAt;
  String? _temporaryPath;
  String? _playingPath;
  RecordingStatus _status = RecordingStatus.idle;
  Duration _elapsed = Duration.zero;
  String? _message;
  bool _messageIsError = false;
  bool _loading = false;
  bool _disposed = false;
  List<RecordedSample> _samples = const [];

  RecordingStatus get status => _status;
  Duration get elapsed => _elapsed;
  String? get message => _message;
  bool get messageIsError => _messageIsError;
  bool get loading => _loading;
  List<RecordedSample> get samples => List.unmodifiable(_samples);
  bool get isRecording => _status == RecordingStatus.recording;
  bool get isSaving => _status == RecordingStatus.saving;
  String? get playingPath => _playingPath;
  bool get isAvailable => !kIsWeb;

  Future<void> load() async {
    if (!isAvailable) {
      _samples = const [];
      _loading = false;
      _notify();
      return;
    }

    _loading = true;
    _notify();
    await _refreshSamples();
    _loading = false;
    _notify();
  }

  Future<bool> startRecording() async {
    if (!isAvailable) {
      _setMessage(
        'La grabación de muestras no está disponible en el navegador.',
        isError: true,
      );
      return false;
    }
    if (_status != RecordingStatus.idle) return false;

    _setMessage(null);
    try {
      if (!await _recorder.hasPermission()) {
        _setMessage(
          'Concede el permiso de micrófono para grabar muestras.',
          isError: true,
        );
        return false;
      }

      await _stopPlayback();
      final path = await _store.newTemporaryPath();
      await _recorder.start(path);

      _temporaryPath = path;
      _startedAt = DateTime.now();
      _elapsed = Duration.zero;
      _status = RecordingStatus.recording;
      _ticker = Timer.periodic(const Duration(milliseconds: 200), (_) {
        final startedAt = _startedAt;
        if (startedAt == null) return;
        _elapsed = DateTime.now().difference(startedAt);
        if (_elapsed >= maxDuration) {
          unawaited(stopAndSave());
        }
        _notify();
      });
      _notify();
      return true;
    } catch (error) {
      debugPrint('No se pudo iniciar la grabación: $error');
      _status = RecordingStatus.idle;
      _setMessage('No se pudo iniciar la grabación.', isError: true);
      return false;
    }
  }

  Future<void> stopAndSave() async {
    if (_status != RecordingStatus.recording) return;

    _stopTicker();
    _status = RecordingStatus.saving;
    _notify();

    try {
      final recordedPath = await _recorder.stop();
      final temporaryPath = recordedPath ?? _temporaryPath;
      _temporaryPath = null;

      if (temporaryPath == null) {
        _setMessage('No se pudo guardar la grabación.', isError: true);
      } else {
        final sample = await _store.saveTemporary(temporaryPath);
        await _refreshSamples();
        _setMessage(
          'Grabación guardada: ${sample.label} (${sample.sizeLabel}).',
        );
      }
    } catch (error) {
      debugPrint('No se pudo guardar la grabación: $error');
      _setMessage('No se pudo guardar la grabación.', isError: true);
    } finally {
      _status = RecordingStatus.idle;
      _startedAt = null;
      _elapsed = Duration.zero;
      _notify();
    }
  }

  Future<void> togglePlayback(RecordedSample sample) async {
    try {
      if (_playingPath == sample.path) {
        await _stopPlayback();
        return;
      }

      await _stopPlayback();
      _playingPath = sample.path;
      _setMessage(null);
      await _player.play(DeviceFileSource(sample.path));
      _notify();
    } catch (error) {
      debugPrint('No se pudo reproducir la grabación: $error');
      _playingPath = null;
      _setMessage('No se pudo reproducir la grabación.', isError: true);
    }
  }

  Future<void> stopPlayback() => _stopPlayback();

  Future<void> delete(RecordedSample sample) async {
    if (_playingPath == sample.path) {
      await _stopPlayback();
    }

    try {
      await _store.delete(sample);
      await _refreshSamples();
      _setMessage('Grabación borrada: ${sample.label}.');
    } catch (error) {
      debugPrint('No se pudo borrar la grabación: $error');
      _setMessage('No se pudo borrar la grabación.', isError: true);
    }
  }

  void clearMessage() => _setMessage(null);

  Future<void> _refreshSamples() async {
    try {
      _samples = await _store.list();
    } catch (error) {
      debugPrint('No se pudieron listar las grabaciones: $error');
      _samples = const [];
      _message = 'No se pudieron cargar las grabaciones guardadas.';
      _messageIsError = true;
    }
  }

  Future<void> _stopPlayback() async {
    if (_playingPath == null) return;
    _playingPath = null;
    try {
      await _player.stop();
    } catch (error) {
      debugPrint('No se pudo detener la reproducción: $error');
    }
    _notify();
  }

  void _stopTicker() {
    _ticker?.cancel();
    _ticker = null;
  }

  void _setMessage(String? message, {bool isError = false}) {
    _message = message;
    _messageIsError = isError;
    _notify();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    if (_disposed) return;
    _disposed = true;
    _stopTicker();
    final temporaryPath = _temporaryPath;
    _temporaryPath = null;
    if (_status == RecordingStatus.recording) {
      unawaited(_discard(temporaryPath));
    }
    unawaited(_completeSubscription.cancel());
    unawaited(_player.dispose());
    unawaited(_recorder.dispose());
    super.dispose();
  }

  Future<void> _discard(String? temporaryPath) async {
    try {
      await _recorder.stop();
      if (temporaryPath != null) {
        final file = File(temporaryPath);
        if (await file.exists()) {
          await file.delete();
        }
      }
    } catch (error) {
      debugPrint('No se pudo descartar la grabación: $error');
    }
  }
}
