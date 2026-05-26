import 'package:flutter/material.dart';
import 'package:spensr/theme/app_colors.dart';

class AppTheme {
  static ThemeData dark(AppColors c) => _build(c, Brightness.dark);

  static ThemeData light(AppColors c) => _build(c, Brightness.light);

  static ThemeData _build(AppColors c, Brightness brightness) {
    return ThemeData(
      brightness: brightness,
      fontFamily: 'Poppins',
      scaffoldBackgroundColor: c.backgroundColor,
      primaryColor: c.primary,
      colorScheme: brightness == Brightness.dark
          ? ColorScheme.dark(
              primary: c.primary,
              surface: c.containerBG,
              onSurface: c.primaryText,
            )
          : ColorScheme.light(
              primary: c.primary,
              surface: c.containerBG,
              onSurface: c.primaryText,
            ),
      cardColor: c.cardBackground,
      dividerColor: c.divider,
      appBarTheme: AppBarTheme(
        backgroundColor: c.backgroundColor,
        foregroundColor: c.primaryText,
        elevation: 0,
        centerTitle: true,
      ),
      bottomNavigationBarTheme: BottomNavigationBarThemeData(
        backgroundColor: c.navBarBackground,
        selectedItemColor: c.primary,
        unselectedItemColor: c.disabledText,
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: c.primary,
        foregroundColor: Colors.white,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: c.primary,
          foregroundColor: Colors.white,
          elevation: c.isDark ? 0 : 2,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 24),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: c.inputFill,
        hintStyle: TextStyle(color: c.subtitleText),
        labelStyle: TextStyle(color: c.subtitleText),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: c.divider),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: c.primary, width: 1.5),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: c.divider),
        ),
      ),
      textTheme: TextTheme(
        bodyLarge: TextStyle(color: c.primaryText),
        bodyMedium: TextStyle(color: c.primaryText),
        titleLarge: TextStyle(
          color: c.primaryText,
          fontWeight: FontWeight.bold,
        ),
        titleMedium: TextStyle(color: c.primaryText),
        labelSmall: TextStyle(color: c.subtitleText),
      ),
    );
  }
}
