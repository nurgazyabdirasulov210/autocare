import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../services/local_store.dart';

class ThemeController extends ValueNotifier<ThemeMode> {
  ThemeController(this._store) : super(_readInitial(_store));

  final LocalStore _store;
  static const _key = 'theme_mode';

  static ThemeMode _readInitial(LocalStore store) {
    final saved = store.prefs.getString(_key);
    return saved == 'dark' ? ThemeMode.dark : ThemeMode.light;
  }

  bool get isDark => value == ThemeMode.dark;

  Future<void> toggle() => setDark(!isDark);

  Future<void> setDark(bool dark) async {
    value = dark ? ThemeMode.dark : ThemeMode.light;
    await _store.prefs.setString(_key, dark ? 'dark' : 'light');
  }
}

ThemeData buildTheme(Brightness brightness) {
  final light = brightness == Brightness.light;
  final ink = light ? const Color(0xFF141414) : const Color(0xFFF5F5F7);
  final paper = light ? Colors.white : const Color(0xFF1C1C1E);
  final back = light ? const Color(0xFFF0F0F0) : const Color(0xFF0A0A0C);
  final subtle = light ? const Color(0xFF6B6B70) : const Color(0xFF9A9AA0);
  final scheme = ColorScheme.fromSeed(
    seedColor: const Color(0xFF141414),
    brightness: brightness,
  ).copyWith(
    primary: ink,
    onPrimary: paper,
    surface: paper,
    onSurface: ink,
    onSurfaceVariant: subtle,
    secondaryContainer: light ? const Color(0xFFE5E5EA) : const Color(0xFF2C2C2E),
    onSecondaryContainer: ink,
    surfaceContainerHighest: back,
    outlineVariant: light ? const Color(0xFFE5E5E5) : const Color(0xFF2C2C2E),
  );
  final base = ThemeData(useMaterial3: true, colorScheme: scheme);
  final text = GoogleFonts.interTextTheme(base.textTheme).apply(
    bodyColor: ink,
    displayColor: ink,
  );
  final buttonShape =
      RoundedRectangleBorder(borderRadius: BorderRadius.circular(18));
  final fieldBorder = OutlineInputBorder(
    borderRadius: BorderRadius.circular(18),
    borderSide: BorderSide.none,
  );
  return base.copyWith(
    textTheme: text,
    scaffoldBackgroundColor: back,
    appBarTheme: AppBarTheme(
      backgroundColor: back,
      foregroundColor: ink,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      toolbarHeight: 76,
      titleTextStyle: text.headlineMedium?.copyWith(
        color: ink,
        fontWeight: FontWeight.w600,
      ),
    ),
    cardTheme: CardThemeData(
      color: back,
      elevation: 0,
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: paper,
      indicatorColor:
          light ? const Color(0xFFEAEAEF) : const Color(0xFF2C2C2E),
      elevation: 0,
    ),
    chipTheme: base.chipTheme.copyWith(
      backgroundColor: back,
      selectedColor: ink,
      secondarySelectedColor: ink,
      labelStyle: text.labelLarge?.copyWith(color: ink),
      secondaryLabelStyle: text.labelLarge?.copyWith(color: paper),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      side: BorderSide.none,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: ink,
        foregroundColor: paper,
        minimumSize: const Size.fromHeight(56),
        shape: buttonShape,
        textStyle: text.titleSmall?.copyWith(fontWeight: FontWeight.w600),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: ink,
        minimumSize: const Size.fromHeight(56),
        backgroundColor: back,
        side: BorderSide.none,
        shape: buttonShape,
        textStyle: text.titleSmall?.copyWith(fontWeight: FontWeight.w600),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: back,
      border: fieldBorder,
      enabledBorder: fieldBorder,
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: BorderSide(color: ink, width: 1.5),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
    ),
    dividerTheme: DividerThemeData(
      color: light ? const Color(0xFFE8E8EA) : const Color(0xFF2C2C2E),
      space: 1,
    ),
  );
}
