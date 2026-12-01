class PadSample {
  const PadSample({
    required this.id,
    required this.name,
    required this.path,
    this.startMs = 0,
    this.endMs,
    this.pitch = 1.0,
    this.chokeGroup,
  })  : assert(startMs >= 0),
        assert(endMs == null || endMs > startMs),
        assert(pitch >= 0.5 && pitch <= 2.0);

  final String id;
  final String name;
  final String path;
  final int startMs;
  final int? endMs;

  // 1.0 = velocidad original; 0.5 = media velocidad (un octave down).
  final double pitch;
  final String? chokeGroup;

  PadSample copyWith({
    String? id,
    String? name,
    String? path,
    int? startMs,
    int? endMs,
    double? pitch,
    String? chokeGroup,
    bool clearEndMs = false,
    bool clearChokeGroup = false,
  }) {
    return PadSample(
      id: id ?? this.id,
      name: name ?? this.name,
      path: path ?? this.path,
      startMs: startMs ?? this.startMs,
      endMs: clearEndMs ? null : endMs ?? this.endMs,
      pitch: pitch ?? this.pitch,
      chokeGroup:
          clearChokeGroup ? null : chokeGroup ?? this.chokeGroup,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'path': path,
    'startMs': startMs,
    'pitch': pitch,
    if (endMs != null) 'endMs': endMs,
    if (chokeGroup != null) 'chokeGroup': chokeGroup,
  };

  factory PadSample.fromJson(Object? value) {
    final json = _asJsonMap(value, 'sample');
    final startMs = _integer(json['startMs'] ?? 0, 'startMs');
    final endValue = json['endMs'];
    final endMs = endValue == null ? null : _integer(endValue, 'endMs');
    final pitchValue = json['pitch'];
    final pitch = pitchValue == null
        ? 1.0
        : _double(pitchValue, 'pitch').clamp(0.5, 2.0);

    if (startMs < 0 || (endMs != null && endMs <= startMs)) {
      throw const FormatException('Rango de recorte de sample inválido.');
    }

    return PadSample(
      id: _string(json['id'], 'id'),
      name: _string(json['name'], 'name'),
      path: _string(json['path'], 'path'),
      startMs: startMs,
      endMs: endMs,
      pitch: pitch,
      chokeGroup: json['chokeGroup'] == null
          ? null
          : _string(json['chokeGroup'], 'chokeGroup'),
    );
  }
}

Map<String, dynamic> _asJsonMap(Object? value, String field) {
  if (value is! Map) {
    throw FormatException('El campo "$field" debe ser un objeto.');
  }
  return Map<String, dynamic>.from(value);
}

String _string(Object? value, String field) {
  if (value is! String || value.isEmpty) {
    throw FormatException('El campo "$field" debe ser texto no vacío.');
  }
  return value;
}

int _integer(Object? value, String field) {
  if (value is! int) {
    throw FormatException('El campo "$field" debe ser un entero.');
  }
  return value;
}

double _double(Object? value, String field) {
  if (value is num) return value.toDouble();
  throw FormatException('El campo "$field" debe ser un número.');
}
