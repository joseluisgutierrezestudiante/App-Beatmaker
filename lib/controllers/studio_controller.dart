import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

import '../audio/audio_engine.dart';
import '../audio/wav_renderer.dart';
import '../models/beat_pattern.dart';
import '../models/pad_bank.dart';
import '../models/pad_playback_mode.dart';
import '../models/pad_sample.dart';
import '../models/pattern_set.dart';
import '../sequencer/sequencer_engine.dart';
import '../services/imported_audio_service.dart';
import '../services/imported_audio_memory_store.dart';
import '../services/imported_audio_store.dart';
import '../services/mixer.dart';
import '../storage/console_store.dart';
import '../storage/pattern_store.dart';
import '../storage/project_store.dart';
import '../storage/session_namespace.dart';

/// Estado del estudio: pads, consola, patrones y persistencia local.
///
/// El audio y el secuenciador son objetos internos; la UI solo llama a los
/// métodos públicos y escucha los cambios con `AnimatedBuilder`.
class StudioController extends ChangeNotifier {
  // Crea el motor y restaura en segundo plano; aquí no se bloquea el primer
  // frame. `dispose` cancela timers y libera audio para no dejar fugas.
  StudioController({String? sessionKey})
    : namespace = safeSessionNamespace(sessionKey),
      _store = PatternStore(namespace: sessionKey),
      _importedStore = ImportedAudioStore(namespace: sessionKey),
      _consoleStore = ConsoleStore(namespace: sessionKey),
      _projectStore = ProjectStore() {
    _set = PatternSet.demo(tracks: trackNames.length, steps: steps);
    _trackSamples = List<String>.from(sampleFiles);
    _audioEngine = AudioEngine();
    _sequencer = SequencerEngine(
      pattern: _set.pattern,
      sampleFiles: _trackSamples,
      audio: _audioEngine,
    );
    _sequencer.completedLoops.addListener(_handleLoopCompleted);

    unawaited(_preloadSamples());
    unawaited(_restorePattern());
    unawaited(_restoreImportedAudio());
    unawaited(_restoreConsole());
  }

  static const int steps = 16;
  static const List<String> trackNames = [
    'Kick',
    'Snare',
    'Hi-Hat',
    'Clap',
    'Tom',
    'Shaker',
  ];
  static const List<String> sampleFiles = [
    'sounds/kick.wav',
    'sounds/snare.wav',
    'sounds/hihat.wav',
    'sounds/clap.wav',
    'sounds/tom.wav',
    'sounds/shaker.wav',
  ];
  static const int _historyLimit = 50;
  static const int maxImportedPatterns = 64;
  static const int maxPatternNameLength = 80;
  static const int maxSessionFileBytes = 50 * 1024 * 1024;

  final String? namespace;

  late PatternSet _set;
  late final AudioEngine _audioEngine;
  late final SequencerEngine _sequencer;
  late final List<String> _trackSamples;

  final PatternStore _store;
  final ImportedAudioStore _importedStore;
  final ConsoleStore _consoleStore;
  final ProjectStore _projectStore;
  final Map<String, PadSample> _padSamples = {};
  final Map<String, MixerChannel> _mixerChannels = {};
  final Map<String, PadPlaybackMode> _padModes = {};
  final List<ImportedAudio?> _trackImports = List<ImportedAudio?>.filled(
    trackNames.length,
    null,
  );
  final List<BeatPattern> _undoHistory = [];
  final List<BeatPattern> _redoHistory = [];
  final ValueNotifier<Duration> _loopPosition = ValueNotifier(Duration.zero);
  Timer? _saveTimer;
  Timer? _importedSaveTimer;
  Timer? _consoleSaveTimer;
  AudioPlayer? _loopPlayer;
  StreamSubscription<PlayerState>? _loopStateSubscription;
  StreamSubscription<Duration>? _loopPositionSubscription;
  ImportedAudio? _loopAudio;
  double _loopVolume = 0.8;
  double _masterVolume = 0.9;
  bool _loopPlaying = false;
  bool _consoleSaving = false;
  String? _selectedPadId;
  bool _disposed = false;

  int _bpm = 90;
  int _currentBank = 0;
  bool _audioReady = false;
  bool _exporting = false;
  bool _liveMode = false;

  List<String> get names => trackNames;
  List<String> get files => _trackSamples;
  List<PadBank> get banks => PadCatalog.banks;
  PatternSet get patternSet => _set;
  BeatPattern get pattern => _set.pattern;
  SequencerEngine get sequencer => _sequencer;
  PadBank get activeBank => banks[_currentBank];
  int get currentBank => _currentBank;
  int get bpm => _bpm;
  double get swing => _sequencer.swing;
  bool get audioReady => _audioReady;
  bool get exporting => _exporting;
  bool get liveMode => _liveMode;
  bool get canUndo => _undoHistory.isNotEmpty;
  bool get canRedo => _redoHistory.isNotEmpty;
  ImportedAudio? get loopAudio => _loopAudio;
  bool get loopPlaying => _loopPlaying;
  double get loopVolume => _loopVolume;
  ValueListenable<Duration> get loopPosition => _loopPosition;
  bool get hasImportedSamples => _trackImports.any((audio) => audio != null);
  double get masterVolume => _masterVolume;
  bool get consoleSaving => _consoleSaving;
  String? get selectedPadId => _selectedPadId;

  PadSound get selectedPad {
    for (final bank in banks) {
      for (final pad in bank.pads) {
        if (pad.id == _selectedPadId) return pad;
      }
    }
    return activeBank.pads.first;
  }

  bool get hasPadSolo => _mixerChannels.values.any((channel) => channel.isSolo);

  ImportedAudio? trackImport(int track) {
    if (track < 0 || track >= _trackImports.length) return null;
    return _trackImports[track];
  }

  PadSample sampleFor(PadSound pad) {
    return _padSamples[pad.id] ??
        PadSample(
          id: pad.id,
          name: pad.label,
          path: pad.file,
          chokeGroup: pad.chokeGroup,
        );
  }

  MixerChannel channelFor(String padId) {
    return _mixerChannels.putIfAbsent(padId, () => MixerChannel(id: padId));
  }

  PadPlaybackMode playbackModeFor(String padId) =>
      _padModes[padId] ?? PadPlaybackMode.oneShot;

  double effectiveGain(String padId) => Mixer.gain(
    channelFor(padId),
    masterVolume: _masterVolume,
    hasSolo: hasPadSolo,
  );

  bool isPadAudible(String padId) =>
      Mixer.isAudible(channelFor(padId), hasSolo: hasPadSolo);

  void selectPad(PadSound pad) {
    if (_selectedPadId == pad.id) return;
    _selectedPadId = pad.id;
    notifyListeners();
  }

  void setMasterVolume(double value) {
    _masterVolume = value.clamp(0.0, 1.0).toDouble();
    _notifyConsole();
  }

  void setPadVolume(String padId, double value) {
    final channel = channelFor(padId)
        .copyWith(volume: value.clamp(0.0, 1.0).toDouble());
    _mixerChannels[padId] = channel;
    _notifyConsole();
  }

  void togglePadMute(String padId) {
    final channel = channelFor(padId);
    _mixerChannels[padId] = channel.copyWith(isMuted: !channel.isMuted);
    _notifyConsole();
  }

  void togglePadSolo(String padId) {
    final channel = channelFor(padId);
    _mixerChannels[padId] = channel.copyWith(isSolo: !channel.isSolo);
    _notifyConsole();
  }

  void clearPadSolo() {
    for (final entry in _mixerChannels.entries) {
      _mixerChannels[entry.key] = entry.value.copyWith(isSolo: false);
    }
    _notifyConsole();
  }

  void setPadPlaybackMode(String padId, PadPlaybackMode mode) {
    if (playbackModeFor(padId) == mode) return;
    unawaited(_audioEngine.stopLoop(padId));
    _padModes[padId] = mode;
    _notifyConsole();
  }

  void setPadPitch(PadSound pad, double pitch) {
    final sample = sampleFor(pad);
    _padSamples[pad.id] = sample.copyWith(
      pitch: pitch.clamp(0.5, 2.0).toDouble(),
    );
    _notifyConsole();
  }

  void setPadTrim(PadSound pad, {required int startMs, int? endMs}) {
    if (startMs < 0 || (endMs != null && endMs <= startMs)) return;
    _padSamples[pad.id] = sampleFor(pad)
        .copyWith(startMs: startMs, endMs: endMs, clearEndMs: endMs == null);
    _notifyConsole();
  }

  Future<void> assignRecordingToPad(
    PadSound pad, {
    required String path,
    required String name,
  }) async {
    await _audioEngine.preload([path]);
    if (_disposed) return;

    _padSamples[pad.id] = sampleFor(pad).copyWith(
      path: path,
      name: name,
      startMs: 0,
      pitch: 1.0,
      clearEndMs: true,
    );
    _selectedPadId = pad.id;
    _notifyConsole();
  }

  Future<void> clearPadSample(PadSound pad) async {
    _padSamples.remove(pad.id);
    _padModes.remove(pad.id);
    unawaited(_audioEngine.stopLoop(pad.id));
    _notifyConsole();
  }

  void stopPad(String padId) => unawaited(_audioEngine.stopLoop(padId));

  Map<String, dynamic> projectPayload() => {
    'pattern': sessionJson(),
    'pads': {
      for (final entry in _padSamples.entries) entry.key: entry.value.toJson(),
    },
    'modes': {
      for (final entry in _padModes.entries) entry.key: entry.value.name,
    },
    'mixer': {
      for (final entry in _mixerChannels.entries)
        entry.key: entry.value.toJson(),
    },
    'masterVolume': _masterVolume,
  };

  Future<void> saveProject(String name) async {
    _consoleSaving = true;
    notifyListeners();
    final normalizedName = name.trim().isEmpty
        ? 'Sesión sin nombre'
        : name.trim();
    try {
      await _projectStore.save(
        '${namespace ?? 'default'}:${normalizedName.toLowerCase()}',
        normalizedName,
        projectPayload(),
      );
    } finally {
      _consoleSaving = false;
      if (!_disposed) notifyListeners();
    }
  }

  Future<List<ProjectRecord>> listProjects() async {
    final prefix = '${namespace ?? 'default'}:';
    return (await _projectStore.list())
        .where((project) => project.id.startsWith(prefix))
        .toList(growable: false);
  }

  Future<ProjectRecord?> loadProject(String id) async {
    final projects = await listProjects();
    for (final project in projects) {
      if (project.id != id) continue;
      final payload = project.payload;
      final pattern = payload['pattern'];
      if (pattern is Map) {
        applySession(Map<String, dynamic>.from(pattern));
      }
      _restoreConsolePayload(payload);
      return project;
    }
    return null;
  }

  void _restoreConsolePayload(Map<String, dynamic> payload) {
    final pads = payload['pads'];
    if (pads is Map) {
      _padSamples.clear();
      for (final entry in pads.entries) {
        if (entry.key is! String) continue;
        try {
          final sample = PadSample.fromJson(entry.value);
          if (ImportedAudioMemoryStore.isMemoryPath(sample.path) &&
              !ImportedAudioMemoryStore.exists(sample.path)) {
            continue;
          }
          _padSamples[entry.key] = sample;
        } on FormatException {
          continue;
        }
      }
    }

    final modes = payload['modes'];
    if (modes is Map) {
      _padModes.clear();
      for (final entry in modes.entries) {
        if (entry.key is String && entry.value is String) {
          _padModes[entry.key] = PadPlaybackMode.values.firstWhere(
            (mode) => mode.name == entry.value,
            orElse: () => PadPlaybackMode.oneShot,
          );
        }
      }
    }

    final mixer = payload['mixer'];
    if (mixer is Map) {
      _mixerChannels.clear();
      for (final entry in mixer.entries) {
        if (entry.key is String) {
          _mixerChannels[entry.key] = MixerChannel.fromJson(entry.value);
        }
      }
    }

    final master = payload['masterVolume'];
    if (master is num) {
      _masterVolume = master.toDouble().clamp(0.0, 1.0).toDouble();
    }
    _notifyConsole();
  }

  void _notifyConsole() {
    if (_disposed) return;
    _scheduleConsoleSave();
    _scheduleSave();
    notifyListeners();
  }

  Future<void> _restoreConsole() async {
    final data = await _consoleStore.load();
    if (data == null || _disposed) return;
    _restoreConsolePayload(data);
  }

  Future<void> _saveConsole() {
    final payload = projectPayload()..remove('pattern');
    return _consoleStore.save(payload);
  }

  void _scheduleConsoleSave() {
    _consoleSaveTimer?.cancel();
    _consoleSaveTimer = Timer(const Duration(milliseconds: 300), () {
      if (_disposed) return;
      unawaited(_saveConsole());
    });
  }

  Future<void> _preloadSamples() async {
    final files = <String>{
      ..._trackSamples,
      for (final bank in banks)
        for (final pad in bank.pads) pad.file,
    };

    await _audioEngine.preload(files);

    if (_disposed) return;
    _audioReady = _audioEngine.isReady;
    notifyListeners();
  }

  Future<void> _restorePattern() async {
    final data = await _store.load();
    if (data == null || _disposed) return;
    applySession(data);
  }

  Future<void> _restoreImportedAudio() async {
    final data = await _importedStore.load();
    if (data == null || _disposed) return;

    var changed = false;
    final tracks = data['tracks'];
    if (tracks is Map) {
      for (var track = 0; track < _trackSamples.length; track++) {
        final audio = ImportedAudio.fromJson(tracks['$track']);
        if (audio == null) continue;
        if (!ImportedAudioService.exists(audio)) {
          changed = true;
          continue;
        }
        _trackImports[track] = audio;
        _trackSamples[track] = audio.wavPath;
      }
    }

    final loop = ImportedAudio.fromJson(data['loop']);
    if (loop != null) {
      if (ImportedAudioService.exists(loop)) {
        _loopAudio = loop;
      } else {
        changed = true;
      }
    }

    final volume = data['loopVolume'];
    if (volume is num) {
      _loopVolume = volume.toDouble().clamp(0.0, 1.0);
    }

    if (_disposed) return;
    notifyListeners();

    final imported = [
      for (final audio in _trackImports)
        if (audio != null) audio.wavPath,
    ];
    if (imported.isNotEmpty) {
      await _audioEngine.preload(imported);
    }

    if (changed) {
      await _persistImportedAudio();
    }
  }

  Future<void> _persistImportedAudio() async {
    final payload = <String, dynamic>{
      'tracks': <String, dynamic>{
        for (var track = 0; track < _trackImports.length; track++)
          if (_trackImports[track] != null)
            '$track': _trackImports[track]!.toJson(),
      },
      if (_loopAudio != null) 'loop': _loopAudio!.toJson(),
      'loopVolume': _loopVolume,
    };
    await _importedStore.save(payload);
  }

  void _scheduleImportedSave() {
    _importedSaveTimer?.cancel();
    _importedSaveTimer = Timer(const Duration(milliseconds: 300), () {
      if (_disposed) return;
      unawaited(_persistImportedAudio());
    });
  }

  void playPad(PadSound pad) {
    _selectedPadId = pad.id;
    final gain = effectiveGain(pad.id);
    if (gain <= 0) return;

    final sample = sampleFor(pad);
    unawaited(
      _audioEngine.playSample(
        sample.path,
        volume: gain,
        chokeGroup: sample.chokeGroup,
        mode: playbackModeFor(pad.id),
        startMs: sample.startMs,
        endMs: sample.endMs,
        pitch: sample.pitch,
        channel: pad.id,
      ),
    );
  }

  void previewImported(ImportedAudio audio) {
    unawaited(_audioEngine.play(audio.wavPath));
  }

  Future<void> assignTrackSample(int track, ImportedAudio audio) async {
    if (track < 0 || track >= _trackSamples.length) return;

    final previous = _trackImports[track];
    _trackImports[track] = audio;
    _trackSamples[track] = audio.wavPath;
    await _audioEngine.preload([audio.wavPath]);

    if (_disposed) return;
    notifyListeners();
    await _persistImportedAudio();

    if (previous != null && previous.wavPath != audio.wavPath) {
      await _audioEngine.release(previous.wavPath);
      await ImportedAudioService.delete(previous);
    }
  }

  Future<void> clearTrackSample(int track) async {
    if (track < 0 || track >= _trackSamples.length) return;

    final previous = _trackImports[track];
    _trackImports[track] = null;
    _trackSamples[track] = sampleFiles[track];
    notifyListeners();
    await _persistImportedAudio();

    if (previous != null) {
      await _audioEngine.release(previous.wavPath);
      await ImportedAudioService.delete(previous);
    }
  }

  Future<void> setLoopAudio(ImportedAudio audio) async {
    final previous = _loopAudio;
    await _disposeLoopPlayer();
    if (_disposed) return;
    _loopAudio = audio;
    _loopPosition.value = Duration.zero;

    notifyListeners();
    await _persistImportedAudio();

    if (previous != null && previous.wavPath != audio.wavPath) {
      await ImportedAudioService.delete(previous);
    }
  }

  Future<void> clearLoopAudio() async {
    final previous = _loopAudio;
    await _disposeLoopPlayer();
    if (_disposed) return;
    _loopAudio = null;
    _loopPosition.value = Duration.zero;

    notifyListeners();
    await _persistImportedAudio();

    if (previous != null) {
      await ImportedAudioService.delete(previous);
    }
  }

  Future<void> toggleLoopPlayback() async {
    final audio = _loopAudio;
    if (audio == null) return;

    final player = await _ensureLoopPlayer(audio);
    if (player == null || _disposed) return;

    if (_loopPlaying) {
      await player.pause();
      if (_disposed) return;
      _loopPlaying = false;
    } else {
      await player.resume();
      if (_disposed) return;
      _loopPlaying = true;
    }
    notifyListeners();
  }

  void setLoopVolume(double value) {
    _loopVolume = value.clamp(0.0, 1.0);
    final player = _loopPlayer;
    if (player != null) {
      unawaited(player.setVolume(_loopVolume));
    }
    notifyListeners();
    _scheduleImportedSave();
  }

  Future<AudioPlayer?> _ensureLoopPlayer(ImportedAudio audio) async {
    final existing = _loopPlayer;
    if (existing != null) return existing;

    AudioPlayer? created;
    try {
      final player = AudioPlayer();
      created = player;
      await player.setReleaseMode(ReleaseMode.loop);
      await player.setVolume(_loopVolume);
      await player.setSource(_audioEngine.sourceFor(audio.playbackPath));
      if (_disposed) {
        await player.dispose();
        return null;
      }
      final stateSubscription = player.onPlayerStateChanged.listen((state) {
        if (_disposed) return;
        final playing = state == PlayerState.playing;
        if (_loopPlaying == playing) return;
        _loopPlaying = playing;
        notifyListeners();
      });
      final positionSubscription = player.onPositionChanged.listen((position) {
        if (_disposed) return;
        _loopPosition.value = position;
      });

      if (_disposed) {
        await stateSubscription.cancel();
        await positionSubscription.cancel();
        await player.dispose();
        return null;
      }

      _loopPlayer = player;
      _loopStateSubscription = stateSubscription;
      _loopPositionSubscription = positionSubscription;

      return player;
    } catch (error) {
      await created?.dispose();
      debugPrint('No se pudo preparar el loop: $error');
      return null;
    }
  }

  Future<void> _disposeLoopPlayer() async {
    await _loopStateSubscription?.cancel();
    _loopStateSubscription = null;
    await _loopPositionSubscription?.cancel();
    _loopPositionSubscription = null;

    final player = _loopPlayer;
    _loopPlayer = null;
    _loopPlaying = false;
    if (player == null) return;

    try {
      await player.stop();
    } catch (_) {
      // El reproductor pudo haber sido liberado por la plataforma.
    }
    await player.dispose();
  }

  void setCurrentBank(int index) {
    if (index < 0 || index >= banks.length || index == _currentBank) return;
    _currentBank = index;
    notifyListeners();
  }

  void togglePlay() {
    _sequencer.togglePlay();
    notifyListeners();
  }

  void stop() {
    _sequencer.stop();
    notifyListeners();
  }

  void setBpm(double value) {
    _bpm = value.round();
    _sequencer.setBpm(_bpm);
    _scheduleSave();
    notifyListeners();
  }

  void setSwing(double value) {
    _sequencer.setSwing(value);
    notifyListeners();
  }

  void toggleStep(int row, int step) {
    _recordHistory();
    pattern.toggle(row, step);
    _afterEdit();
  }

  void toggleAccent(int row, int step) {
    _recordHistory();
    pattern.toggleAccent(row, step);
    _afterEdit();
  }

  void toggleMute(int row) {
    _sequencer.toggleMute(row);
    notifyListeners();
  }

  void toggleSolo(int row) {
    _sequencer.toggleSolo(row);
    notifyListeners();
  }

  void clearPattern() {
    _recordHistory();
    pattern.clear();
    _afterEdit();
  }

  void loadDemo() {
    _recordHistory();
    pattern.loadDemo();
    _afterEdit();
  }

  void toggleAllMute() {
    final mute = List.generate(
      pattern.trackCount,
      _sequencer.isMuted,
    ).any((isMuted) => !isMuted);

    for (var track = 0; track < pattern.trackCount; track++) {
      if (_sequencer.isMuted(track) != mute) {
        _sequencer.toggleMute(track);
      }
    }
    notifyListeners();
  }

  void clearSolo() {
    for (var track = 0; track < pattern.trackCount; track++) {
      if (_sequencer.isSoloed(track)) {
        _sequencer.toggleSolo(track);
      }
    }
    notifyListeners();
  }

  void toggleLiveMode() {
    _liveMode = !_liveMode;
    notifyListeners();
  }

  void setExporting(bool value) {
    _exporting = value;
    notifyListeners();
  }

  void undo() {
    if (_undoHistory.isEmpty) return;

    _redoHistory.add(BeatPattern.fromJson(pattern.toJson()));
    _set.active.pattern = _undoHistory.removeLast();
    _sequencer.usePattern(pattern);
    _afterEdit();
  }

  void redo() {
    if (_redoHistory.isEmpty) return;

    _undoHistory.add(BeatPattern.fromJson(pattern.toJson()));
    _set.active.pattern = _redoHistory.removeLast();
    _sequencer.usePattern(pattern);
    _afterEdit();
  }

  void selectPattern(int index) {
    if (index < 0 || index >= _set.slots.length || index == _set.current) {
      return;
    }

    _set.current = index;
    _clearHistory();
    _sequencer.usePattern(pattern);
    _afterEdit();
  }

  void addPattern() {
    _set.add(tracks: trackNames.length, steps: steps);
    _clearHistory();
    _sequencer.usePattern(pattern);
    _afterEdit();
  }

  void toggleSongMode(bool value) {
    _set.songMode = value;
    _scheduleSave();
    notifyListeners();
  }

  void renamePattern(int index, String name) {
    _set.rename(index, name);
    _scheduleSave();
    notifyListeners();
  }

  bool deletePattern(int index) {
    if (_set.slots.length <= 1) return false;

    _set.removeAt(index);
    _clearHistory();
    _sequencer.usePattern(pattern);
    _afterEdit();
    return true;
  }

  void applySession(Map<String, dynamic> data) {
    final sanitized = _sanitizeSession(data);
    final restored = PatternSet.fromJson(
      sanitized,
      tracks: trackNames.length,
      steps: steps,
    );
    final savedBpm = sanitized['bpm'];

    _set = restored;
    _clearHistory();
    if (savedBpm is int) {
      _bpm = savedBpm.clamp(60, 200).toInt();
    }
    _sequencer.usePattern(pattern);
    _sequencer.setBpm(_bpm);
    notifyListeners();
  }

  Map<String, dynamic> _sanitizeSession(Map<String, dynamic> data) {
    final sanitized = <String, dynamic>{};

    final patterns = data['patterns'];
    if (patterns is List) {
      sanitized['patterns'] = [
        for (var index = 0; index < patterns.length; index++)
          if (index < maxImportedPatterns)
            _sanitizePatternEntry(patterns[index]),
      ];
    } else {
      sanitized.addAll(_sanitizePattern(data));
    }

    final bpm = data['bpm'];
    if (bpm is int) sanitized['bpm'] = bpm;
    final current = data['current'];
    if (current is int) sanitized['current'] = current;
    sanitized['songMode'] = data['songMode'] == true;

    return sanitized;
  }

  Map<String, dynamic> _sanitizePatternEntry(Object? entry) {
    if (entry is! Map) {
      return <String, dynamic>{'pattern': _sanitizePattern(null)};
    }

    final result = <String, dynamic>{
      'pattern': _sanitizePattern(entry['pattern']),
    };
    final name = entry['name'];
    if (name is String && name.trim().isNotEmpty) {
      final trimmed = name.trim();
      result['name'] = trimmed.length > maxPatternNameLength
          ? trimmed.substring(0, maxPatternNameLength)
          : trimmed;
    }
    return result;
  }

  Map<String, dynamic> _sanitizePattern(Object? raw) {
    final result = <String, dynamic>{'stepCount': steps};
    if (raw is! Map) return result;

    final velocity = raw['velocity'];
    if (velocity is List) {
      result['velocity'] = [
        for (final row in velocity.take(trackNames.length))
          if (row is List) row.take(steps).toList(growable: false),
      ];
    }

    final matrix = raw['matrix'];
    if (matrix is List) {
      result['matrix'] = [
        for (final row in matrix.take(trackNames.length))
          if (row is List) row.take(steps).toList(growable: false),
      ];
    }

    final tracks = raw['tracks'];
    if (tracks is List) {
      result['tracks'] = [
        for (final track in tracks.take(trackNames.length))
          if (track is Map)
            <String, dynamic>{
              if (track['index'] is int) 'index': track['index'],
              if (track['steps'] is List)
                'steps': (track['steps'] as List)
                    .take(steps)
                    .toList(growable: false),
            },
      ];
    }

    return result;
  }

  Map<String, dynamic> sessionJson({bool includeSamplePaths = true}) {
    return _set.toJson(
      bpm: _bpm,
      trackNames: trackNames,
      sampleFiles: includeSamplePaths ? files : null,
    );
  }

  Future<void> saveSession() => _store.save(sessionJson());

  Future<RenderedAudio> renderAudio() {
    return WavRenderer().render(
      pattern: pattern,
      sampleFiles: files,
      bpm: _bpm,
      isAudible: _sequencer.isAudible,
      backgroundLoopPath: _loopAudio?.wavPath,
      backgroundLoopVolume: _loopVolume,
    );
  }

  String exportFileName() {
    final slug = _set.active.name
        .trim()
        .replaceAll(RegExp(r'[^A-Za-z0-9]+'), '-')
        .replaceAll(RegExp(r'^-+|-+$'), '')
        .toLowerCase();

    return 'monolito-${slug.isEmpty ? 'beat' : slug}-$_bpm-bpm';
  }

  void _afterEdit() {
    _scheduleSave();
    notifyListeners();
  }

  void _recordHistory() {
    _undoHistory.add(BeatPattern.fromJson(pattern.toJson()));
    if (_undoHistory.length > _historyLimit) {
      _undoHistory.removeAt(0);
    }
    _redoHistory.clear();
  }

  void _clearHistory() {
    _undoHistory.clear();
    _redoHistory.clear();
  }

  void _scheduleSave() {
    _saveTimer?.cancel();
    _saveTimer = Timer(const Duration(milliseconds: 300), () {
      if (_disposed) return;
      unawaited(saveSession());
    });
  }

  void _handleLoopCompleted() {
    if (!_set.songMode || _set.slots.length < 2 || !_sequencer.isPlaying) {
      return;
    }

    selectPattern(_set.nextIndex);
  }

  @override
  void dispose() {
    if (_disposed) return;
    _disposed = true;
    // Orden importante: primero se detienen timers y el secuenciador, luego se
    // libera el audio. Persistir al final evita guardar un estado a medias.

    _saveTimer?.cancel();
    _importedSaveTimer?.cancel();
    _consoleSaveTimer?.cancel();
    _sequencer.completedLoops.removeListener(_handleLoopCompleted);
    unawaited(saveSession());
    unawaited(_disposeLoopPlayer());
    _sequencer.dispose();
    unawaited(_audioEngine.dispose());
    _loopPosition.dispose();
    super.dispose();
  }
}
