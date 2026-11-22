import 'package:flutter/material.dart';

import 'studio_palette.dart';

class StudioTheme {
  const StudioTheme._();

  static ThemeData get data {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: const ColorScheme.dark(
        primary: StudioPalette.accent,
        onPrimary: Colors.white,
        secondary: StudioPalette.accentAlt,
        onSecondary: Colors.white,
        surface: StudioPalette.surface,
        onSurface: StudioPalette.textPrimary,
        error: Color(0xFFFF6B6B),
        onError: Colors.black,
      ),
      scaffoldBackgroundColor: StudioPalette.canvasDeep,
      dividerColor: StudioPalette.border,
      textTheme: const TextTheme(
        headlineMedium: TextStyle(
          fontSize: 28,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.5,
          color: StudioPalette.textPrimary,
        ),
        titleLarge: TextStyle(
          fontSize: 20,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.2,
          color: StudioPalette.textPrimary,
        ),
        bodyMedium: TextStyle(fontSize: 13, color: StudioPalette.textMuted),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: StudioPalette.surfaceRaised,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 18,
          vertical: 18,
        ),
        labelStyle: const TextStyle(
          color: StudioPalette.textMuted,
          fontSize: 13,
        ),
        hintStyle: const TextStyle(color: StudioPalette.textDim, fontSize: 14),
        prefixIconColor: StudioPalette.textMuted,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: StudioPalette.accent, width: 1.4),
        ),
      ),
      sliderTheme: const SliderThemeData(
        activeTrackColor: StudioPalette.accent,
        inactiveTrackColor: StudioPalette.surfaceHigh,
        thumbColor: Colors.white,
        overlayColor: Color(0x33E8392F),
        trackHeight: 3,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: StudioPalette.accent,
          foregroundColor: Colors.white,
          elevation: 0,
          minimumSize: const Size(0, 52),
          textStyle: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.2,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(999),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: StudioPalette.textPrimary,
          minimumSize: const Size(0, 48),
          side: const BorderSide(color: StudioPalette.borderStrong),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(999),
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: StudioPalette.accent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(999),
          ),
        ),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: const WidgetStatePropertyAll(Colors.white),
        trackColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? StudioPalette.accent
              : StudioPalette.surfaceHigh,
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: StudioPalette.surfaceHigh,
        contentTextStyle: const TextStyle(color: StudioPalette.textPrimary),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    );
  }
}
