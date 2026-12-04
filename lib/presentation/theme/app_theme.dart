import 'package:flutter/material.dart';

/// Paleta pérola do app.
abstract final class PearlPalette {
  static const ivory = Color(0xFFFBF8F1);
  static const pearlGray = Color(0xFFE6E3DC);
  static const softGold = Color(0xFFB8963E);
  static const deepGold = Color(0xFF6E5516);
  static const ink = Color(0xFF2B2822);
}

/// Tema claro central do app.
abstract final class AppTheme {
  static ThemeData light() {
    final scheme =
        ColorScheme.fromSeed(
          seedColor: PearlPalette.softGold,
          brightness: Brightness.light,
        ).copyWith(
          surface: PearlPalette.ivory,
          onSurface: PearlPalette.ink,
          primary: PearlPalette.deepGold,
          onPrimary: PearlPalette.ivory,
          secondary: PearlPalette.softGold,
          surfaceContainerHighest: PearlPalette.pearlGray,
        );
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: PearlPalette.ivory,
      appBarTheme: const AppBarTheme(
        backgroundColor: PearlPalette.ivory,
        foregroundColor: PearlPalette.ink,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
    );
  }
}
