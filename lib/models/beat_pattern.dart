class BeatPattern {
  BeatPattern({required int tracks, required this.steps})
    : _velocity = List.generate(tracks, (_) => List.filled(steps, 0.0));

  static const double normalVelocity = 0.75;
  static const double accentVelocity = 1.0;

  factory BeatPattern.fromJson(Map<String, dynamic> json) {
    final stepCount = json['stepCount'] as int? ?? 16;

    final velocities = json['velocity'];
    if (velocities is List) {
      final rows = [
        for (final row in velocities)
          if (row is List) [for (final value in row) _clampVelocity(value)],
      ];
      final pattern = BeatPattern(tracks: rows.length, steps: stepCount);

      for (var track = 0; track < rows.length; track++) {
        for (
          var step = 0;
          step < rows[track].length && step < stepCount;
          step++
        ) {
          pattern.setVelocity(track, step, rows[track][step]);
        }
      }

      return pattern;
    }

    final matrix = json['matrix'];
    if (matrix is List) {
      final rows = [
        for (final row in matrix)
          if (row is List) [for (final value in row) value == true],
      ];
      final pattern = BeatPattern(tracks: rows.length, steps: stepCount);

      for (var track = 0; track < rows.length; track++) {
        for (
          var step = 0;
          step < rows[track].length && step < stepCount;
          step++
        ) {
          pattern.setStep(track, step, rows[track][step]);
        }
      }

      return pattern;
    }

    final tracks = json['tracks'];
    if (tracks is List) {
      final pattern = BeatPattern(tracks: tracks.length, steps: stepCount);

      for (var track = 0; track < tracks.length; track++) {
        final trackJson = tracks[track];
        if (trackJson is! Map) continue;

        final steps = trackJson['steps'];
        if (steps is! List) continue;

        for (var step = 0; step < steps.length && step < stepCount; step++) {
          pattern.setStep(track, step, steps[step] == true);
        }
      }

      return pattern;
    }

    return BeatPattern(tracks: 0, steps: stepCount);
  }

  final int steps;
  final List<List<double>> _velocity;

  int get trackCount => _velocity.length;

  bool isActive(int track, int step) => _velocity[track][step] > 0;

  bool isAccented(int track, int step) =>
      _velocity[track][step] >= accentVelocity;

  double velocity(int track, int step) => _velocity[track][step];

  void toggle(int track, int step) {
    _velocity[track][step] = isActive(track, step) ? 0.0 : normalVelocity;
  }

  void toggleAccent(int track, int step) {
    final current = _velocity[track][step];
    if (current <= 0) {
      _velocity[track][step] = accentVelocity;
    } else if (current >= accentVelocity) {
      _velocity[track][step] = normalVelocity;
    } else {
      _velocity[track][step] = accentVelocity;
    }
  }

  void setStep(int track, int step, bool active) {
    _velocity[track][step] = active ? normalVelocity : 0.0;
  }

  void setVelocity(int track, int step, double value) {
    _velocity[track][step] = _clampVelocity(value);
  }

  void clear() {
    for (final row in _velocity) {
      row.fillRange(0, steps, 0.0);
    }
  }

  void loadDemo() {
    clear();

    const demo = <List<int>>[
      [0, 3, 8, 10, 14],
      [4, 12],
      [0, 2, 4, 6, 8, 10, 12, 14],
      [4, 12],
      [7, 15],
      [1, 5, 9, 13],
    ];

    for (var track = 0; track < demo.length && track < trackCount; track++) {
      for (final step in demo[track]) {
        if (step < steps) {
          _velocity[track][step] = step % 4 == 0
              ? accentVelocity
              : normalVelocity;
        }
      }
    }
  }

  Map<String, dynamic> toJson({
    int bpm = 120,
    List<String>? trackNames,
    List<String>? sampleFiles,
  }) {
    return {
      'bpm': bpm,
      'stepCount': steps,
      'matrix': [
        for (final row in _velocity) [for (final value in row) value > 0],
      ],
      'velocity': [for (final row in _velocity) List<double>.from(row)],
      'tracks': [
        for (var track = 0; track < trackCount; track++)
          {
            'index': track,
            if (trackNames != null && track < trackNames.length)
              'name': trackNames[track],
            if (sampleFiles != null && track < sampleFiles.length)
              'sample': sampleFiles[track],
          },
      ],
    };
  }

  static double _clampVelocity(Object? value) {
    final number = value is num ? value.toDouble() : 0.0;
    return number.clamp(0.0, 1.0).toDouble();
  }
}
