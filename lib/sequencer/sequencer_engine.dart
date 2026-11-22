import 'dart:async';

import 'package:flutter/foundation.dart';

import '../audio/audio_engine.dart';
import '../models/beat_pattern.dart';

class SequencerEngine {
  SequencerEngine({
    required this.pattern,
    required this.sampleFiles,
    required this.audio,
  }) : _muted = List.filled(pattern.trackCount, false),
       _soloed = List.filled(pattern.trackCount, false);

  BeatPattern pattern;
  final List<String> sampleFiles;
  final AudioEngine audio;

  final ValueNotifier<bool> playing = ValueNotifier<bool>(false);
  final ValueNotifier<int> currentStep = ValueNotifier<int>(-1);
  final ValueNotifier<int> completedLoops = ValueNotifier<int>(0);

  final List<bool> _muted;
  final List<bool> _soloed;

  final Stopwatch _clock = Stopwatch();
  Timer? _timer;
  Duration _nextTickAt = Duration.zero;
  int _nextStep = 0;
  int _bpm = 120;

  int get bpm => _bpm;
  bool get isPlaying => playing.value;
  bool get hasSolo => _soloed.contains(true);

  Duration get _stepDuration =>
      Duration(microseconds: (60000000 / _bpm / 4).round());

  bool isMuted(int track) => _muted[track];

  bool isSoloed(int track) => _soloed[track];

  bool isAudible(int track) {
    if (_muted[track]) return false;
    if (hasSolo) return _soloed[track];
    return true;
  }

  void togglePlay() {
    if (isPlaying) {
      stop();
    } else {
      start();
    }
  }

  void start() {
    if (isPlaying) return;

    playing.value = true;
    currentStep.value = -1;
    _nextStep = 0;
    _nextTickAt = Duration.zero;
    _clock
      ..reset()
      ..start();
    _scheduleNextTick();
  }

  void stop() {
    _timer?.cancel();
    _timer = null;
    _clock.stop();
    playing.value = false;
    currentStep.value = -1;
  }

  void setBpm(int value) {
    _bpm = value.clamp(60, 200);
    if (!isPlaying) return;

    _nextTickAt = _stepDuration;
    _clock
      ..reset()
      ..start();
    _scheduleNextTick();
  }

  void toggleMute(int track) {
    _muted[track] = !_muted[track];
  }

  void toggleSolo(int track) {
    _soloed[track] = !_soloed[track];
  }

  void usePattern(BeatPattern next) {
    pattern = next;
  }

  void _scheduleNextTick() {
    _timer?.cancel();

    final now = _clock.elapsed;
    var delay = _nextTickAt - now;

    if (delay < -_stepDuration) {
      final missedSteps = -delay.inMicroseconds ~/ _stepDuration.inMicroseconds;
      _nextStep = (_nextStep + missedSteps) % pattern.steps;
      _nextTickAt += _stepDuration * missedSteps;
      delay = _nextTickAt - now;
    }

    _timer = Timer(delay.isNegative ? Duration.zero : delay, _onTick);
  }

  void _onTick() {
    if (!isPlaying) return;

    _emitStep(_nextStep);
    _nextStep = (_nextStep + 1) % pattern.steps;
    if (_nextStep == 0) completedLoops.value++;
    _nextTickAt += _stepDuration;
    _scheduleNextTick();
  }

  void _emitStep(int step) {
    currentStep.value = step;

    for (var track = 0; track < pattern.trackCount; track++) {
      if (!isAudible(track)) continue;

      final velocity = pattern.velocity(track, step);
      if (velocity > 0) {
        unawaited(audio.play(sampleFiles[track], volume: velocity));
      }
    }
  }

  void dispose() {
    _timer?.cancel();
    _timer = null;
    _clock.stop();
    currentStep.dispose();
    playing.dispose();
    completedLoops.dispose();
  }
}
