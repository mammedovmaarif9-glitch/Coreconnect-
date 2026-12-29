import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AppTheme {
  static const Color primary = Color(0xFF8B5CF6);
  static const Color background = Color(0xFF080B18);
  static const Color surface = Color(0xFF151A2E);
  static const Color textPrimary = Color(0xFFF8FAFC);
  static const Color textSecondary = Color(0xFFADB5CC);

  static final ValueNotifier<int> backgroundIndex = ValueNotifier<int>(0);

  static const List<String> backgroundNames = [
    'Neon Aurora',
    'Cyber Blue',
    'Purple Flow',
  ];

  static const List<List<Color>> backgroundColors = [
    [Color(0xFF080B18), Color(0xFF241044), Color(0xFF101D40)],
    [Color(0xFF050D1C), Color(0xFF063B69), Color(0xFF07172E)],
    [Color(0xFF13091F), Color(0xFF54216E), Color(0xFF24103F)],
  ];

  static Future<void> loadBackground() async {
    final prefs = await SharedPreferences.getInstance();
    backgroundIndex.value = prefs.getInt('app_background') ?? 0;
  }

  static Future<void> setBackground(int index) async {
    if (index < 0 || index >= backgroundNames.length) return;

    backgroundIndex.value = index;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('app_background', index);
  }

  static ThemeData get lightTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: background,
      colorScheme: ColorScheme.fromSeed(
        seedColor: primary,
        brightness: Brightness.dark,
        surface: surface,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        foregroundColor: textPrimary,
        elevation: 0,
        centerTitle: false,
      ),
      cardTheme: CardThemeData(
        color: surface.withValues(alpha: 0.88),
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: Colors.white.withValues(alpha: 0.07)),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: const Color(0xFF202740),
        hintStyle: const TextStyle(color: textSecondary),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide.none,
        ),
      ),
      navigationBarTheme: const NavigationBarThemeData(
        backgroundColor: Color(0xEE101426),
        indicatorColor: Color(0x558B5CF6),
        labelTextStyle: WidgetStatePropertyAll(
          TextStyle(color: textPrimary, fontSize: 11),
        ),
      ),
    );
  }
}
