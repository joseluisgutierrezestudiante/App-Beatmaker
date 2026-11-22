import 'dart:async';

import 'package:flutter/foundation.dart';

import '../audio/audio_engine.dart';
import '../audio/wav_renderer.dart';
import '../models/beat_pattern.dart';
import '../models/pad_bank.dart';
import '../models/pattern_set.dart';
import '../sequencer/sequencer_engine.dart';
import '../storage/pattern_store.dart';

class StudioController extends ChangeNotifier {
  StudioController() {
    _set = PatternSet.demo(tracks: trackNames.length, steps: steps);
    _audioEngine = AudioEngine();
    _sequencer = SequencerEngine(
      pattern: _set.pattern,
      sampleFiles: sampleFiles,
      audio: _audioEngine,
    );
    _sequencer.completedLoops.addListener(_handleLoopCompleted);

    unawaited(_preloadSamples());
    unawaited(_restorePattern());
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

  late PatternSet _set;
  late final AudioEngine _audioEngine;
  late final SequencerEngine _sequencer;

  final PatternStore _store = PatternStore();
  final List<BeatPattern> _undoHistory = [];
  final List<BeatPattern> _redoHistory = [];
  Timer? _saveTimer;
  bool _disposed = false;

  int _bpm = 120;
  int _currentBank = 0;
  bool _audioReady = false;
  bool _exporting = false;
  bool _liveMode = false;

  List<String> get names => trackNames;
  List<String> get files => sampleFiles;
  List<PadBank> get banks => PadCatalog.banks;
  PatternSet get patternSet => _set;
  BeatPattern get pattern => _set.pattern;
  SequencerEngine get sequencer => _sequencer;
  PadBank get activeBank => banks[_currentBank];
  int get currentBank => _currentBank;
  int get bpm => _bpm;
  bool get audioReady => _audioReady;
  bool get exporting => _exporting;
  bool get liveMode => _liveMode;
  bool get canUndo => _undoHistory.isNotEmpty;
  bool get canRedo => _redoHistory.isNotEmpty;

  Future<void> _preloadSamples() async {
    final files = <String>{
      ...sampleFiles,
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

  void playPad(PadSound pad) {
    unawaited(_audioEngine.play(pad.file, chokeGroup: pad.chokeGroup));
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
    final restored = PatternSet.fromJson(
      data,
      tracks: trackNames.length,
      steps: steps,
    );
    final savedBpm = data['bpm'];

    _set = restored;
    _clearHistory();
    if (savedBpm is int) {
      _bpm = savedBpm.clamp(60, 200).toInt();
    }
    _sequencer.usePattern(pattern);
    _sequencer.setBpm(_bpm);
    notifyListeners();
  }

  Map<String, dynamic> sessionJson() {
    return _set.toJson(bpm: _bpm, trackNames: trackNames, sampleFiles: files);
  }

  Future<void> saveSession() => _store.save(sessionJson());

  Future<RenderedAudio> renderAudio() {
    return WavRenderer().render(
      pattern: pattern,
      sampleFiles: files,
      bpm: _bpm,
      isAudible: _sequencer.isAudible,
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
    _saveTimer?.cancel();
    _sequencer.completedLoops.removeListener(_handleLoopCompleted);
    unawaited(saveSession());
    _sequencer.dispose();
    unawaited(_audioEngine.dispose());
    super.dispose();
  }
}
