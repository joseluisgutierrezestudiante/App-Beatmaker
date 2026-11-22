import 'beat_pattern.dart';

class PatternSlot {
  PatternSlot({required this.name, required this.pattern});

  String name;
  BeatPattern pattern;
}

class PatternSet {
  PatternSet({required this.slots, this.current = 0, this.songMode = false});

  factory PatternSet.demo({required int tracks, required int steps}) {
    return PatternSet(
      slots: [
        PatternSlot(
          name: 'Patrón 1',
          pattern: BeatPattern(tracks: tracks, steps: steps)..loadDemo(),
        ),
      ],
    );
  }

  factory PatternSet.fromJson(
    Map<String, dynamic> json, {
    required int tracks,
    required int steps,
  }) {
    final entries = json['patterns'];

    if (entries is List) {
      final slots = <PatternSlot>[];

      for (var index = 0; index < entries.length; index++) {
        final entry = entries[index];
        if (entry is! Map) continue;

        final name = entry['name'];
        final patternJson = entry['pattern'];

        slots.add(
          PatternSlot(
            name: name is String && name.trim().isNotEmpty
                ? name
                : 'Patrón ${index + 1}',
            pattern: patternJson is Map
                ? BeatPattern.fromJson(Map<String, dynamic>.from(patternJson))
                : BeatPattern(tracks: tracks, steps: steps),
          ),
        );
      }

      if (slots.isNotEmpty) {
        final savedCurrent = json['current'];
        return PatternSet(
          slots: slots,
          current: savedCurrent is int
              ? savedCurrent.clamp(0, slots.length - 1).toInt()
              : 0,
          songMode: json['songMode'] == true,
        );
      }
    }

    final legacy = BeatPattern.fromJson(json);

    return PatternSet(
      slots: [
        PatternSlot(
          name: 'Patrón 1',
          pattern: legacy.trackCount > 0
              ? legacy
              : BeatPattern(tracks: tracks, steps: steps),
        ),
      ],
    );
  }

  final List<PatternSlot> slots;
  int current;
  bool songMode;

  PatternSlot get active => slots[current];

  BeatPattern get pattern => active.pattern;

  int get nextIndex => (current + 1) % slots.length;

  void add({required int tracks, required int steps}) {
    slots.add(
      PatternSlot(
        name: 'Patrón ${slots.length + 1}',
        pattern: BeatPattern(tracks: tracks, steps: steps),
      ),
    );
    current = slots.length - 1;
  }

  void removeAt(int index) {
    if (slots.length <= 1) return;

    slots.removeAt(index);
    if (current >= slots.length) current = slots.length - 1;
  }

  void rename(int index, String name) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return;

    slots[index].name = trimmed;
  }

  Map<String, dynamic> toJson({
    required int bpm,
    List<String>? trackNames,
    List<String>? sampleFiles,
  }) {
    return {
      'version': 2,
      'bpm': bpm,
      'songMode': songMode,
      'current': current,
      'patterns': [
        for (final slot in slots)
          {
            'name': slot.name,
            'pattern': slot.pattern.toJson(
              bpm: bpm,
              trackNames: trackNames,
              sampleFiles: sampleFiles,
            ),
          },
      ],
    };
  }
}
