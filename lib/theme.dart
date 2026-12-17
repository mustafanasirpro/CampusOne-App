import 'package:material_ui/material_ui.dart';

// One small file holds all the app colors.
const wine = Color(0xFF862E2D);
const olive = Color(0xFF50553D);
const cream = Color(0xFFF8F4E9);

ThemeData campusTheme() {
  final colors = ColorScheme.fromSeed(
    seedColor: wine,
    surface: cream,
  );
  return ThemeData(
    useMaterial3: true,
    colorScheme: colors,
    scaffoldBackgroundColor: cream,
    appBarTheme: const AppBarTheme(
      backgroundColor: cream,
      foregroundColor: olive,
      centerTitle: false,
    ),
    inputDecorationTheme: InputDecorationTheme(
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: wine,
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 18),
      ),
    ),
    cardTheme: CardThemeData(
      color: Colors.white,
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
    ),
  );
}
