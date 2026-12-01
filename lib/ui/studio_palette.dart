import 'package:flutter/material.dart';

class StudioPalette {
  const StudioPalette._();

  // Chasis grafito azulado (base de la Opción 2).
  static const Color canvas = Color(0xFF121417);
  static const Color canvasDeep = Color(0xFF0D1013);
  static const Color surface = Color(0xFF1B1F24);
  static const Color surfaceRaised = Color(0xFF222830);
  static const Color surfaceHigh = Color(0xFF2A323B);
  static const Color border = Color(0xFF303943);
  static const Color borderStrong = Color(0xFF46515D);
  static const Color textPrimary = Color(0xFFF4F7FA);
  static const Color textMuted = Color(0xFFADB7C2);
  static const Color textDim = Color(0xFF74808D);

  // Acento cobalto (Opción 2) + activos ácido (Opción 3).
  static const Color accent = Color(0xFF3D8BFF);
  static const Color accentDeep = Color(0xFF2563EB);
  static const Color accentAlt = Color(0xFF8AE9FF);
  static const Color accentSoft = Color(0xFF0F1D2E);
  static const Color acid = Color(0xFFB6FF3B);
  static const Color acidSoft = Color(0xFF1B2A12);
  static const Color techBlue = Color(0xFF8AE9FF);
  static const Color techBlueSoft = Color(0xFF0C2230);

  static const Color playhead = Color(0xFFF2FFF4);
  static const Color playing = acid;
  static const Color mute = Color(0xFFFFB84D);
  static const Color solo = techBlue;
  static const Color stepIdle = Color(0xFF1A2029);
  static const Color stepQuarter = Color(0xFF232D3A);
  static const Color error = Color(0xFFFF5C7A);
  static const Color errorSoft = Color(0xFF2A1118);
  static const Color errorText = Color(0xFFFFB3C0);

  // Gradientes de chasis y pantalla.
  static const List<Color> panelGradient = [
    Color(0xFF1B222C),
    Color(0xFF12161D),
  ];
  static const List<Color> displayGradient = [
    Color(0xFF0A0D12),
    Color(0xFF10151D),
  ];
  static const List<Color> accentGradient = [
    Color(0xFF5AA6FF),
    Color(0xFF3D8BFF),
  ];
  static const List<Color> acidGradient = [
    Color(0xFFD6FF7A),
    Color(0xFFB6FF3B),
  ];

  // Colores por categoría de pad (mismo orden que las 6 pistas).
  static const Color categoryKick = Color(0xFFFF6B8A);
  static const Color categorySnare = Color(0xFFFFB84D);
  static const Color categoryHat = Color(0xFF8AE9FF);
  static const Color categoryClap = Color(0xFFB18CFF);
  static const Color categoryTom = Color(0xFF2EE6C8);
  static const Color categoryShaker = Color(0xFFFFD166);
  static const Color categorySample = Color(0xFFB6FF3B);

  // 8 bancos A–H: mezcla cobalto/ácido con acentos fríos y cálidos.
  static const List<Color> bankAccents = [
    Color(0xFF3D8BFF),
    Color(0xFF2EE6C8),
    Color(0xFF8AE9FF),
    Color(0xFFB6FF3B),
    Color(0xFFB18CFF),
    Color(0xFFFFB84D),
    Color(0xFFFF6B8A),
    Color(0xFF6EE7A8),
  ];

  // 6 pistas del secuenciador con el color de su categoría.
  static const List<Color> trackAccents = [
    categoryKick,
    categorySnare,
    categoryHat,
    categoryClap,
    categoryTom,
    categoryShaker,
    categorySample,
    Color(0xFFE45CFF),
  ];

  static Color padAccentFor(String file) {
    final name = file.toLowerCase();
    if (name.contains('kick')) return categoryKick;
    if (name.contains('snare')) return categorySnare;
    if (name.contains('hihat') || name.contains('hat')) return categoryHat;
    if (name.contains('clap')) return categoryClap;
    if (name.contains('tom')) return categoryTom;
    if (name.contains('shaker')) return categoryShaker;
    return categorySample;
  }
}
