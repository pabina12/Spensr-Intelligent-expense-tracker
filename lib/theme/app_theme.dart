import 'package:flutter/material.dart';
import 'package:spensr/theme/app_colors.dart';

class AppTheme {
  static ThemeData dark(AppColors c) {
    return ThemeData(
      brightness: Brightness.dark,
      fontFamily: 'Poppins',
      scaffoldBackgroundColor: c.backgroundColor,
      primaryColor: c.primary,
      colorScheme: ColorScheme.dark(
        primary: c.primary,
        surface: c.containerBG,
        onSurface: c.primaryText,
      ),
      cardColor: c.cardBackground,
      dividerColor: c.divider,
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: c.inputFill,
        hintStyle: TextStyle(color: c.subtitleText),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: c.containerBG2),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: c.primary, width: 1.5),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: c.containerBG2),
        ),
      ),
      textTheme: TextTheme(
        bodyLarge:  TextStyle(color: c.primaryText),
        bodyMedium: TextStyle(color: c.primaryText),
        titleLarge: TextStyle(color: c.primaryText, fontWeight: FontWeight.bold),
        titleMedium: TextStyle(color: c.primaryText),
        labelSmall: TextStyle(color: c.subtitleText),
      ),
    );
  }

  static ThemeData light(AppColors c) {
    return ThemeData(
      brightness: Brightness.light,
      fontFamily: 'Poppins',
      scaffoldBackgroundColor: c.backgroundColor,
      primaryColor: c.primary,
      colorScheme: ColorScheme.light(
        primary: c.primary,
        surface: c.containerBG,
        onSurface: c.primaryText,
      ),
      cardColor: c.cardBackground,
      dividerColor: c.divider,
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: c.inputFill,
        hintStyle: TextStyle(color: c.subtitleText),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: c.containerBG2),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: c.primary, width: 1.5),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: c.containerBG2),
        ),
      ),
      textTheme: TextTheme(
        bodyLarge:  TextStyle(color: c.primaryText),
        bodyMedium: TextStyle(color: c.primaryText),
        titleLarge: TextStyle(color: c.primaryText, fontWeight: FontWeight.bold),
        titleMedium: TextStyle(color: c.primaryText),
        labelSmall: TextStyle(color: c.subtitleText),
      ),
    );
  }
}