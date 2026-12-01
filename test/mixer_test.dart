import 'package:flutter_test/flutter_test.dart';

import 'package:beatmaker/services/mixer.dart';

void main() {
  test('combines channel and master gain without mutating channel volume', () {
    const channel = MixerChannel(id: 'kick', volume: 0.6);

    expect(
      Mixer.gain(channel, masterVolume: 0.5, hasSolo: false),
      closeTo(0.3, 0.0001),
    );
    expect(channel.copyWith(isMuted: true).volume, 0.6);
  });

  test('mute wins over solo and solo excludes non-solo channels', () {
    const mutedSolo = MixerChannel(
      id: 'muted-solo',
      volume: 0.8,
      isMuted: true,
      isSolo: true,
    );
    const other = MixerChannel(id: 'other', volume: 1);
    const solo = MixerChannel(id: 'solo', volume: 0.4, isSolo: true);

    expect(Mixer.gain(mutedSolo, masterVolume: 1, hasSolo: true), 0);
    expect(Mixer.gain(other, masterVolume: 1, hasSolo: true), 0);
    expect(Mixer.gain(solo, masterVolume: 0.5, hasSolo: true), 0.2);
  });
}
