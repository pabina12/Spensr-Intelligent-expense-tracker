import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:spensr/theme/app_colors.dart';
import 'package:spensr/theme/app_theme.dart';

class AppThemeManager extends ChangeNotifier {
  bool _isDark = true;

  bool get isDark => _isDark;

  AppColors get colors => _isDark ? AppColors.dark() : AppColors.light();

  ThemeData get theme => _isDark
      ? AppTheme.dark(AppColors.dark())
      : AppTheme.light(AppColors.light());

  // ── Load saved preference ──────────────────────────────────────────────────
  Future<void> loadTheme() async {
    final prefs = await SharedPreferences.getInstance();
    _isDark = prefs.getBool('isDarkMode') ?? true;
    notifyListeners();
  }

  // ── Toggle and persist ─────────────────────────────────────────────────────
  Future<void> toggleTheme() async {
    _isDark = !_isDark;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('isDarkMode', _isDark);
    notifyListeners();
  }
}