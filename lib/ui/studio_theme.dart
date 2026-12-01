import 'package:flutter/material.dart';

import 'studio_palette.dart';

class StudioTheme {
  const StudioTheme._();

  static ThemeData get data {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: const ColorScheme.dark(
        primary: StudioPalette.accentDeep,
        onPrimary: Colors.white,
        secondary: StudioPalette.acid,
        onSecondary: StudioPalette.canvasDeep,
        tertiary: StudioPalette.techBlue,
        onTertiary: StudioPalette.canvasDeep,
        surface: StudioPalette.surface,
        onSurface: StudioPalette.textPrimary,
        error: StudioPalette.error,
        onError: StudioPalette.canvasDeep,
      ),
      scaffoldBackgroundColor: StudioPalette.canvasDeep,
      dividerColor: StudioPalette.border,
      iconTheme: const IconThemeData(color: StudioPalette.textMuted),
      dividerTheme: const DividerThemeData(
        color: StudioPalette.border,
        thickness: 1,
        space: 1,
      ),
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
      sliderTheme: SliderThemeData(
        activeTrackColor: StudioPalette.accent,
        inactiveTrackColor: StudioPalette.surfaceHigh,
        thumbColor: StudioPalette.textPrimary,
        overlayColor: StudioPalette.accent.withValues(alpha: 0.2),
        trackHeight: 3,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: StudioPalette.accentDeep,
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
          foregroundColor: StudioPalette.accentAlt,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(999),
          ),
        ),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? StudioPalette.canvasDeep
              : StudioPalette.textMuted,
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? StudioPalette.acid
              : StudioPalette.surfaceHigh,
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        height: 68,
        elevation: 0,
        backgroundColor: StudioPalette.canvasDeep,
        surfaceTintColor: Colors.transparent,
        indicatorColor: StudioPalette.accentSoft,
        iconTheme: WidgetStateProperty.resolveWith(
          (states) => IconThemeData(
            color: states.contains(WidgetState.selected)
                ? StudioPalette.accentAlt
                : StudioPalette.textMuted,
          ),
        ),
        labelTextStyle: WidgetStateProperty.resolveWith(
          (states) => TextStyle(
            fontSize: 11,
            letterSpacing: 0.4,
            fontWeight: states.contains(WidgetState.selected)
                ? FontWeight.w700
                : FontWeight.w500,
            color: states.contains(WidgetState.selected)
                ? StudioPalette.textPrimary
                : StudioPalette.textMuted,
          ),
        ),
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: StudioPalette.accent,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: StudioPalette.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: StudioPalette.accentAlt,
        selectionColor: StudioPalette.accent.withValues(alpha: 0.3),
        selectionHandleColor: StudioPalette.accent,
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
