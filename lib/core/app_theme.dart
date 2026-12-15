import 'package:flutter/material.dart';

/// Sistema de diseño y temas visuales folclóricos modernos para Lotería Mexicana.
class AppTheme {
  // Paleta oficial de colores folclóricos mexicanos
  static const Color rosaMexicano = Color(0xFFE4007C);
  static const Color amarilloCempasuchil = Color(0xFFFFB300);
  static const Color verdeBandera = Color(0xFF006847);
  static const Color rojoLindo = Color(0xFFD32F2F);
  static const Color azulAnil = Color(0xFF0D47A1);
  static const Color blancoCremoso = Color(0xFFFFFDF9);
  static const Color fondoClaro = Color(0xFFF7F5F0);
  static const Color fondoOscuro = Color(0xFF1A1A1A);
  static const Color cardOscuro = Color(0xFF262626);
  static const Color doradoPremio = Color(0xFFFFD700);

  static ThemeData get lightTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      primaryColor: rosaMexicano,
      scaffoldBackgroundColor: fondoClaro,
      colorScheme: const ColorScheme.light(
        primary: rosaMexicano,
        secondary: amarilloCempasuchil,
        tertiary: verdeBandera,
        surface: Colors.white,
        onPrimary: Colors.white,
        onSecondary: Colors.black87,
        onSurface: Color(0xFF212121),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: rosaMexicano,
        foregroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        titleTextStyle: TextStyle(
          fontSize: 20,
          fontWeight: FontWeight.bold,
          letterSpacing: 0.5,
          color: Colors.white,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: rosaMexicano,
          foregroundColor: Colors.white,
          elevation: 3,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          textStyle: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            letterSpacing: 0.5,
          ),
        ),
      ),
      cardTheme: CardThemeData(
        color: Colors.white,
        elevation: 4,
        shadowColor: Colors.black.withValues(alpha: 0.08),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
        ),
      ),
    );
  }

  static ThemeData get darkTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      primaryColor: rosaMexicano,
      scaffoldBackgroundColor: fondoOscuro,
      colorScheme: const ColorScheme.dark(
        primary: rosaMexicano,
        secondary: amarilloCempasuchil,
        tertiary: verdeBandera,
        surface: cardOscuro,
        onPrimary: Colors.white,
        onSecondary: Colors.black87,
        onSurface: Colors.white,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: cardOscuro,
        foregroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        titleTextStyle: TextStyle(
          fontSize: 20,
          fontWeight: FontWeight.bold,
          letterSpacing: 0.5,
          color: Colors.white,
        ),
      ),
      cardTheme: CardThemeData(
        color: cardOscuro,
        elevation: 4,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
        ),
      ),
    );
  }
}
