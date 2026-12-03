import 'package:flutter/material.dart';

ThemeData galleryTheme(Brightness brightness) {
  final light = brightness == Brightness.light;
  final colors = ColorScheme.fromSeed(
    seedColor: const Color(0xff126157),
    brightness: brightness,
    primary: light ? const Color(0xff10584f) : const Color(0xff8ed7c3),
    surface: light ? const Color(0xfffaf8f2) : const Color(0xff131c1b),
  );
  final base = ThemeData(colorScheme: colors);
  final text = base.textTheme;
  return base.copyWith(
    scaffoldBackgroundColor: colors.surface,
    textTheme: text.copyWith(
      headlineLarge: text.headlineLarge?.copyWith(fontFamily: 'serif'),
      headlineMedium: text.headlineMedium?.copyWith(fontFamily: 'serif'),
      headlineSmall: text.headlineSmall?.copyWith(fontFamily: 'serif'),
    ),
    navigationBarTheme: NavigationBarThemeData(
      height: 68,
      backgroundColor: colors.surfaceContainerLow,
      indicatorColor: colors.primaryContainer,
    ),
    inputDecorationTheme: InputDecorationThemeData(
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
    ),
  );
}
