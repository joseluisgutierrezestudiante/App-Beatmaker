import 'dart:math' as math;

/// Estado de un canal de la consola. `volume` se conserva siempre: mute/solo
/// no lo sobrescriben, solo cambian la ganancia efectiva.
class MixerChannel {
  const MixerChannel({
    required this.id,
    this.volume = 1.0,
    this.isMuted = false,
    this.isSolo = false,
  });

  final String id;
  final double volume;
  final bool isMuted;
  final bool isSolo;

  MixerChannel copyWith({
    double? volume,
    bool? isMuted,
    bool? isSolo,
  }) {
    return MixerChannel(
      id: id,
      volume: volume ?? this.volume,
      isMuted: isMuted ?? this.isMuted,
      isSolo: isSolo ?? this.isSolo,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'volume': volume,
    'isMuted': isMuted,
    'isSolo': isSolo,
  };

  factory MixerChannel.fromJson(Object? value) {
    if (value is! Map) {
      return const MixerChannel(id: 'unknown');
    }
    final id = value['id'];
    final volume = value['volume'];
    return MixerChannel(
      id: id is String && id.isNotEmpty ? id : 'unknown',
      volume: volume is num
          ? math.min(1.0, math.max(0.0, volume.toDouble()))
          : 1.0,
      isMuted: value['isMuted'] == true,
      isSolo: value['isSolo'] == true,
    );
  }
}

/// Cálculo puro de la consola: mute > solo > volumen de canal > master.
class Mixer {
  const Mixer._();

  static bool anySolo(Iterable<MixerChannel> channels) =>
      channels.any((channel) => channel.isSolo);

  static bool isAudible(
    MixerChannel channel, {
    required bool hasSolo,
  }) {
    if (channel.isMuted) return false;
    if (hasSolo && !channel.isSolo) return false;
    return true;
  }

  static double gain(
    MixerChannel channel, {
    required double masterVolume,
    required bool hasSolo,
  }) {
    if (!isAudible(channel, hasSolo: hasSolo)) return 0.0;
    final master = math.min(1.0, math.max(0.0, masterVolume));
    final volume = math.min(1.0, math.max(0.0, channel.volume));
    return volume * master;
  }
}
