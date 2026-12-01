class BeatPattern {
  final String id;
  final String name;
  final int bpm;
  final List<int> activeSteps;

  BeatPattern({
    required this.id,
    required this.name,
    required this.bpm,
    required this.activeSteps,
  });

  factory BeatPattern.fromJson(Map<String, dynamic> json) {
    return BeatPattern(
      id: json['id'].toString(),
      name: json['name'] as String? ?? 'Sin título',
      bpm: json['bpm'] as int? ?? 120,
      activeSteps: List<int>.from(json['activeSteps'] ?? const []),
    );
  }

  Map<String, dynamic> toJson() {
    return {'name': name, 'bpm': bpm, 'activeSteps': activeSteps};
  }
}
