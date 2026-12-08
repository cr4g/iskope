// Owner: Member B
import 'package:flutter/material.dart';

/// Shared colors and ThemeData for Iskope.
class AppTheme {
  AppTheme._();

  /// PUP maroon and gold.
  static const Color maroon = Color(0xFF7B1113);
  static const Color gold = Color(0xFFF2B705);

  /// Used for "eligible / still possible" accents.
  static const Color eligible = Color(0xFF2E7D32);

  /// Used for "dropped / not eligible" accents.
  static const Color dropped = Color(0xFFB0B0B0);

  static ThemeData get light {
    final scheme = ColorScheme.fromSeed(
      seedColor: maroon,
      primary: maroon,
      secondary: gold,
    );
    return ThemeData(
      colorScheme: scheme,
      useMaterial3: true,
      scaffoldBackgroundColor: scheme.surface,
      appBarTheme: AppBarTheme(
        backgroundColor: maroon,
        foregroundColor: Colors.white,
        centerTitle: false,
      ),
      cardTheme: const CardThemeData(
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(12)),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(0, 48),
          shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.all(Radius.circular(12)),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(0, 48),
          shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.all(Radius.circular(12)),
          ),
        ),
      ),
      inputDecorationTheme: const InputDecorationTheme(
        border: OutlineInputBorder(
          borderRadius: BorderRadius.all(Radius.circular(12)),
        ),
      ),
    );
  }
}
