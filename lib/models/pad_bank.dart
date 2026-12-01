import 'package:flutter/material.dart';

import '../ui/studio_palette.dart';

class PadSound {
  const PadSound(
    this.label,
    this.file,
    this.accent, {
    required this.id,
    this.chokeGroup,
  });

  final String label;
  final String file;
  final Color accent;
  final String id;
  final String? chokeGroup;
}

class PadBank {
  const PadBank({required this.name, required this.accent, required this.pads});

  final String name;
  final Color accent;
  final List<PadSound> pads;
}

class PadCatalog {
  const PadCatalog._();

  static final List<PadBank> banks = [
    _makeHipHopBank(),
    _makeBank('Banco 2', StudioPalette.bankAccents[1], 1, const [
      ('Bass', 'sounds/kick.wav'),
      ('Snap', 'sounds/snare.wav'),
      ('Open Hat', 'sounds/hihat.wav'),
      ('Clave', 'sounds/clap.wav'),
      ('Low Tom', 'sounds/tom.wav'),
      ('Shaker 3', 'sounds/shaker.wav'),
      ('Conga', 'sounds/tom.wav'),
      ('Rim', 'sounds/clap.wav'),
      ('Cowbell', 'sounds/hihat.wav'),
      ('Click', 'sounds/hihat.wav'),
      ('Tumba', 'sounds/tom.wav'),
      ('Maraca', 'sounds/shaker.wav'),
      ('Sub', 'sounds/kick.wav'),
      ('Snare Rim', 'sounds/snare.wav'),
      ('Hat Tight', 'sounds/hihat.wav'),
      ('Shaker 4', 'sounds/shaker.wav'),
    ]),
    _makeBank('Banco 3', StudioPalette.bankAccents[2], 2, const [
      ('Boom', 'sounds/kick.wav'),
      ('Crack', 'sounds/snare.wav'),
      ('Thick Hat', 'sounds/hihat.wav'),
      ('Smack', 'sounds/clap.wav'),
      ('Floor Tom', 'sounds/tom.wav'),
      ('Sand', 'sounds/shaker.wav'),
      ('Perc 2', 'sounds/tom.wav'),
      ('Tick 2', 'sounds/hihat.wav'),
      ('Deep', 'sounds/kick.wav'),
      ('Tight', 'sounds/snare.wav'),
      ('Air', 'sounds/hihat.wav'),
      ('Clap 3', 'sounds/clap.wav'),
      ('Tom Low', 'sounds/tom.wav'),
      ('Shaker 5', 'sounds/shaker.wav'),
      ('Kick 4', 'sounds/kick.wav'),
      ('Snare 4', 'sounds/snare.wav'),
    ]),
    _makeBank('Banco 4', StudioPalette.bankAccents[3], 3, const [
      ('Drop', 'sounds/kick.wav'),
      ('Zap', 'sounds/snare.wav'),
      ('Tss', 'sounds/hihat.wav'),
      ('Slap', 'sounds/clap.wav'),
      ('Boom 2', 'sounds/tom.wav'),
      ('Rattle', 'sounds/shaker.wav'),
      ('Low', 'sounds/kick.wav'),
      ('Snap 2', 'sounds/snare.wav'),
      ('Hat FX', 'sounds/hihat.wav'),
      ('Clap FX', 'sounds/clap.wav'),
      ('Tom FX', 'sounds/tom.wav'),
      ('Shaker FX', 'sounds/shaker.wav'),
      ('Sub Drop', 'sounds/kick.wav'),
      ('Snare FX', 'sounds/snare.wav'),
      ('Shaker 6', 'sounds/shaker.wav'),
      ('Click 2', 'sounds/hihat.wav'),
    ]),
    _makeBank('Banco 5', StudioPalette.bankAccents[4], 4, const [
      ('Sub 808', 'sounds/kick.wav'),
      ('Punch', 'sounds/kick.wav'),
      ('Deep Kick', 'sounds/kick.wav'),
      ('Low Kick', 'sounds/kick.wav'),
      ('Snare 808', 'sounds/snare.wav'),
      ('Clap 808', 'sounds/clap.wav'),
      ('Closed Hat', 'sounds/hihat.wav'),
      ('Open Hat', 'sounds/hihat.wav'),
      ('Cowbell', 'sounds/clap.wav'),
      ('Rim 808', 'sounds/clap.wav'),
      ('Low Tom', 'sounds/tom.wav'),
      ('Mid Tom', 'sounds/tom.wav'),
      ('High Tom', 'sounds/tom.wav'),
      ('Shaker 808', 'sounds/shaker.wav'),
      ('Cabasa', 'sounds/shaker.wav'),
      ('Blip', 'sounds/hihat.wav'),
    ]),
    _makeBank('Banco 6', StudioPalette.bankAccents[5], 5, const [
      ('Conga High', 'sounds/tom.wav'),
      ('Conga Low', 'sounds/tom.wav'),
      ('Timbale', 'sounds/snare.wav'),
      ('Bongo', 'sounds/tom.wav'),
      ('Clave 2', 'sounds/clap.wav'),
      ('Campana', 'sounds/hihat.wav'),
      ('Guiro', 'sounds/shaker.wav'),
      ('Maracas', 'sounds/shaker.wav'),
      ('Pandeo', 'sounds/snare.wav'),
      ('Cajon', 'sounds/kick.wav'),
      ('Djembe', 'sounds/tom.wav'),
      ('Shaker 7', 'sounds/shaker.wav'),
      ('Hat 7', 'sounds/hihat.wav'),
      ('Rim 7', 'sounds/clap.wav'),
      ('Tick 3', 'sounds/hihat.wav'),
      ('Snap 3', 'sounds/snare.wav'),
    ]),
    _makeBank('Banco 7', StudioPalette.bankAccents[6], 6, const [
      ('Bass Kick', 'sounds/kick.wav'),
      ('Bass Sub', 'sounds/kick.wav'),
      ('Bass Pluck', 'sounds/tom.wav'),
      ('Bass Stab', 'sounds/tom.wav'),
      ('Bass Snap', 'sounds/snare.wav'),
      ('Bass Clap', 'sounds/clap.wav'),
      ('Bass Hat', 'sounds/hihat.wav'),
      ('Bass Tick', 'sounds/hihat.wav'),
      ('Bass Low', 'sounds/kick.wav'),
      ('Bass Mid', 'sounds/tom.wav'),
      ('Bass High', 'sounds/tom.wav'),
      ('Bass Shaker', 'sounds/shaker.wav'),
      ('Bass FX', 'sounds/shaker.wav'),
      ('Bass Rim', 'sounds/clap.wav'),
      ('Bass Hat 2', 'sounds/hihat.wav'),
      ('Bass End', 'sounds/kick.wav'),
    ]),
    _makeBank('Banco 8', StudioPalette.bankAccents[7], 7, const [
      ('Laser', 'sounds/hihat.wav'),
      ('Zap 2', 'sounds/snare.wav'),
      ('Riser', 'sounds/shaker.wav'),
      ('Fall', 'sounds/shaker.wav'),
      ('Noise', 'sounds/hihat.wav'),
      ('Sweep', 'sounds/hihat.wav'),
      ('Impact', 'sounds/kick.wav'),
      ('Boom 3', 'sounds/kick.wav'),
      ('Blip 2', 'sounds/hihat.wav'),
      ('Ping', 'sounds/hihat.wav'),
      ('Glitch', 'sounds/clap.wav'),
      ('Static', 'sounds/shaker.wav'),
      ('Reverse', 'sounds/snare.wav'),
      ('Hit', 'sounds/clap.wav'),
      ('Whoosh', 'sounds/shaker.wav'),
      ('End FX', 'sounds/tom.wav'),
    ]),
  ];

  static PadBank _makeHipHopBank() {
    // Los WAV disponibles son placeholders para el bajo, el rim y los chops.
    // TODO: sustituirlos por samples dedicados cuando se incorporen al proyecto.
    const sounds = [
      ('KICK', 'sounds/kick.wav', null),
      ('SNARE', 'sounds/snare.wav', null),
      ('CLAP', 'sounds/clap.wav', null),
      ('CLOSED HH', 'sounds/hihat.wav', 'hat'),
      ('OPEN HH', 'sounds/hihat.wav', 'hat'),
      ('RIM', 'sounds/snare.wav', null),
      ('SUB BASS', 'sounds/kick.wav', null),
      ('PERC', 'sounds/tom.wav', null),
      ('CHOP 1', 'sounds/kick.wav', 'chops'),
      ('CHOP 2', 'sounds/snare.wav', 'chops'),
      ('CHOP 3', 'sounds/clap.wav', 'chops'),
      ('CHOP 4', 'sounds/hihat.wav', 'chops'),
      ('CHOP 5', 'sounds/tom.wav', 'chops'),
      ('CHOP 6', 'sounds/shaker.wav', 'chops'),
      ('CHOP 7', 'sounds/snare.wav', 'chops'),
      ('CHOP 8', 'sounds/clap.wav', 'chops'),
    ];

    return PadBank(
      name: 'Banco 1',
      accent: StudioPalette.bankAccents[0],
      pads: [
        for (var index = 0; index < sounds.length; index++)
          PadSound(
            sounds[index].$1,
            sounds[index].$2,
            StudioPalette.trackAccents[index %
                StudioPalette.trackAccents.length],
            id: 'bank-0-pad-$index',
            chokeGroup: sounds[index].$3,
          ),
      ],
    );
  }

  static PadBank _makeBank(
    String name,
    Color accent,
    int bankIndex,
    List<(String, String)> sounds,
  ) {
    return PadBank(
      name: name,
      accent: accent,
      pads: [
        for (var index = 0; index < sounds.length; index++)
          PadSound(
            sounds[index].$1,
            sounds[index].$2,
            StudioPalette.trackAccents[index %
                StudioPalette.trackAccents.length],
            id: 'bank-$bankIndex-pad-$index',
            chokeGroup: sounds[index].$1.toLowerCase().contains('hat')
                ? 'hat'
                : null,
          ),
      ],
    );
  }
}
