import 'package:flutter/material.dart';

import 'studio_palette.dart';

/// Acabado de hardware oscuro con alto contraste y acento azul de estudio.
class MpcPalette {
  const MpcPalette._();

  static const Color chassis = StudioPalette.canvas;
  static const Color chassisDeep = StudioPalette.canvasDeep;
  static const Color panel = StudioPalette.surface;
  static const Color panelRaised = Color(0xFF232A31);
  static const Color border = StudioPalette.border;
  static const Color borderStrong = StudioPalette.borderStrong;

  static const Color cream = StudioPalette.textPrimary;
  static const Color creamDim = StudioPalette.textMuted;
  static const Color creamDeep = StudioPalette.textDim;

  static const Color lcd = Color(0xFF0C1420);
  static const Color lcdDeep = Color(0xFF080D14);
  static const Color lcdText = Color(0xFF8FC3FF);
  static const Color lcdDim = Color(0xFF5E7897);
  static const Color amber = StudioPalette.accent;
  static const Color amberDeep = StudioPalette.accentDeep;
  static const Color red = Color(0xFFFF4D5A);
  static const Color green = Color(0xFF37D6A0);

  static const Color padTop = StudioPalette.borderStrong;
  static const Color padBottom = StudioPalette.surface;
  static const Color padPressed = Color(0xFF263B55);

  static const List<Color> padLeds = [
    StudioPalette.accent,
    Color(0xFF54B6FF),
    Color(0xFF8FC3FF),
    Color(0xFF2EE6C8),
    Color(0xFFB18CFF),
    Color(0xFFFF4D5A),
  ];

  static Color padLedFor(int index) => padLeds[index % padLeds.length];
}
