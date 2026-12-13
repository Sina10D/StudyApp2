// تم کرمی و نارنجی (روشن) و نسخه‌ی تاریک هم‌رنگش.

import 'package:flutter/material.dart';

ThemeData buildTheme(Brightness brightness) {
  final dark = brightness == Brightness.dark;

  final scheme = ColorScheme.fromSeed(
    seedColor: const Color(0xFFE8833A), // نارنجی
    brightness: brightness,
  ).copyWith(
    // پس‌زمینه‌ی کرمی (روشن) یا قهوه‌ای تیره (تاریک)
    surface: dark ? const Color(0xFF1F1812) : const Color(0xFFFFF4E3),
    // رنگ کارت‌ها
    surfaceContainerLow: dark ? const Color(0xFF2B2219) : const Color(0xFFFFFBF5),
    // رنگ نوار پایین
    surfaceContainer: dark ? const Color(0xFF261E16) : const Color(0xFFFCEBD0),
  );

  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: scheme.surface,
    appBarTheme: AppBarTheme(
      backgroundColor: scheme.surface,
      foregroundColor: scheme.onSurface,
      elevation: 0,
      scrolledUnderElevation: 0,
    ),
  );
}
