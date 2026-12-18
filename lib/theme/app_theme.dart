import 'package:material_ui/material_ui.dart';

/// Application color tokens and ThemeData for AcaResto.
class AppTheme {
  AppTheme._();

  // Brand palette — Warm Culinary Luxury
  static const Color primary = Color(0xFFE06D3B); // Terracotta Saffron
  static const Color primaryDark = Color(0xFFC45424);
  static const Color secondary = Color(0xFF2E7D5B); // Deep Sage / Emerald
  static const Color accentGold = Color(0xFFD99B26);
  static const Color info = Color(0xFF3B82F6);
  static const Color danger = Color(0xFFDC3545);
  static const Color purple = Color(0xFF8B5CF6);

  // Dark surfaces
  static const Color darkBg = Color(0xFF121110);
  static const Color darkSurface = Color(0xFF1B1917);
  static const Color darkCard = Color(0xFF24211E);
  static const Color darkBorder = Color(0xFF332F2B);

  // Light surfaces
  static const Color lightBg = Color(0xFFF7F4EF);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightCard = Color(0xFFFFFFFF);
  static const Color lightBorder = Color(0xFFE7E0D6);

  static ThemeData lightTheme() {
    final base = ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      colorScheme: ColorScheme.fromSeed(
        seedColor: primary,
        brightness: Brightness.light,
        primary: primary,
        secondary: secondary,
        surface: lightSurface,
        error: danger,
      ),
      scaffoldBackgroundColor: lightBg,
    );

    return base.copyWith(
      cardTheme: CardThemeData(
        color: lightCard,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: lightBorder),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: lightSurface,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: lightBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: lightBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: primary, width: 1.5),
        ),
      ),
      dividerColor: lightBorder,
    );
  }

  static ThemeData darkTheme() {
    final base = ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: ColorScheme.fromSeed(
        seedColor: primary,
        brightness: Brightness.dark,
        primary: primary,
        secondary: secondary,
        surface: darkSurface,
        error: danger,
      ),
      scaffoldBackgroundColor: darkBg,
    );

    return base.copyWith(
      cardTheme: CardThemeData(
        color: darkCard,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: darkBorder),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: darkCard,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: darkBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: darkBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: primary, width: 1.5),
        ),
      ),
      dividerColor: darkBorder,
    );
  }
}

/// Formats an integer amount into Indonesian Rupiah, e.g. `Rp 85.000`.
String formatIdr(int amount) {
  final isNegative = amount < 0;
  final digits = amount.abs().toString();
  final buffer = StringBuffer();
  for (int i = 0; i < digits.length; i++) {
    final reverseIndex = digits.length - i;
    buffer.write(digits[i]);
    if (reverseIndex > 1 && reverseIndex % 3 == 1) {
      buffer.write('.');
    }
  }
  return '${isNegative ? '-' : ''}Rp ${buffer.toString()}';
}
