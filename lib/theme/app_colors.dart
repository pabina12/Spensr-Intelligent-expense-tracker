import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:spensr/theme/app_theme_manager.dart';

class AppColors {
  final Color backgroundColor;
  final Color primaryText;
  final Color orangeText;
  final Color primary;
  final Color solidBlack;
  final Color imageBackground;
  final Color onboardingBackground;
  final Color containerBG;
  final Color tileBG;
  final Color disabledText;
  final Color barchartBG;
  final Color transactionPage;
  final Color containerBG2;
  final Color secondaryBG;
  final Color premiumGreen;
  final Color premiumYellow;
  final Color premiumPurple;
  final Color primaryGrey;
  final Color secondaryGrey;
  final Color brownishYellow;
  final Color yellow;
  final Color disabled;
  final Color cardBackground;
  final Color subtitleText;
  final Color divider;
  final Color inputFill;
  final Color navBarBackground;
  final Color authCardBackground;
  final Color expenseColor;
  final Color incomeColor;
  final Color chartPink;
  final Color chartOrange;
  final Color chartGreen;
  final bool isDark;

  AppColors({
    required this.backgroundColor,
    required this.primaryText,
    required this.primary,
    required this.solidBlack,
    required this.imageBackground,
    required this.onboardingBackground,
    required this.containerBG,
    required this.tileBG,
    required this.disabledText,
    required this.barchartBG,
    required this.transactionPage,
    required this.containerBG2,
    required this.orangeText,
    required this.premiumGreen,
    required this.premiumYellow,
    required this.premiumPurple,
    required this.primaryGrey,
    required this.secondaryBG,
    required this.secondaryGrey,
    required this.brownishYellow,
    required this.yellow,
    required this.disabled,
    required this.cardBackground,
    required this.subtitleText,
    required this.divider,
    required this.inputFill,
    required this.navBarBackground,
    required this.authCardBackground,
    required this.expenseColor,
    required this.incomeColor,
    required this.chartPink,
    required this.chartOrange,
    required this.chartGreen,
    required this.isDark,
  });

  List<BoxShadow> get cardShadow => isDark
      ? const []
      : [
          BoxShadow(
            color: const Color(0xFF1E88E5).withOpacity(0.08),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ];

  BoxDecoration cardDecoration({double radius = 16, Color? color}) =>
      BoxDecoration(
        color: color ?? cardBackground,
        borderRadius: BorderRadius.circular(radius),
        boxShadow: cardShadow,
        border: isDark
            ? Border.all(color: divider.withOpacity(0.5), width: 1)
            : null,
      );

  // ── DARK THEME (Figma) ─────────────────────────────────────────────────────
  static AppColors dark() {
    return AppColors(
      isDark: true,
      backgroundColor: const Color(0xFF071126),
      primaryText: const Color(0xFFFFFFFF),
      primary: const Color(0xFF29B6F6),
      solidBlack: const Color(0xFF000000),
      imageBackground: const Color(0xFF0A1633),
      onboardingBackground: const Color(0xFF071126),
      containerBG: const Color(0xFF0A1633),
      tileBG: const Color(0xFF12203D),
      disabledText: const Color(0xFF94A3B8),
      barchartBG: const Color(0xFF1A2550),
      transactionPage: const Color(0xFF0A1633),
      containerBG2: const Color(0xFF1A2550),
      orangeText: const Color(0xFFFF9800),
      premiumGreen: const Color(0xFF4CAF50),
      premiumYellow: const Color(0xFFFFC107),
      premiumPurple: const Color(0xFFAB47BC),
      primaryGrey: const Color(0xFF94A3B8),
      secondaryBG: const Color(0xFF0A1633),
      secondaryGrey: const Color(0xFFCBD5E1),
      brownishYellow: const Color(0xFFB38A3E),
      yellow: const Color(0xFFFFD54F),
      disabled: const Color(0xFF334155),
      cardBackground: const Color(0xFF0A1633),
      subtitleText: const Color(0xFF94A3B8),
      divider: const Color(0xFF1E3A5F),
      inputFill: const Color(0xFF12203D),
      navBarBackground: const Color(0xFF1A2F4D),
      authCardBackground: const Color(0xFF0A1633),
      expenseColor: const Color(0xFFEF5350),
      incomeColor: const Color(0xFF66BB6A),
      chartPink: const Color(0xFFEC407A),
      chartOrange: const Color(0xFFFF7043),
      chartGreen: const Color(0xFF66BB6A),
    );
  }

  // ── LIGHT THEME (Figma) ────────────────────────────────────────────────────
  static AppColors light() {
    return AppColors(
      isDark: false,
      backgroundColor: const Color(0xFFF0F4FF),
      primaryText: const Color(0xFF1A1D23),
      primary: const Color(0xFF1E88E5),
      solidBlack: const Color(0xFF000000),
      imageBackground: const Color(0xFFFFFFFF),
      onboardingBackground: const Color(0xFFF0F4FF),
      containerBG: const Color(0xFFFFFFFF),
      tileBG: const Color(0xFFEEF2FF),
      disabledText: const Color(0xFF6B7280),
      barchartBG: const Color(0xFFE3F2FD),
      transactionPage: const Color(0xFFF8FAFF),
      containerBG2: const Color(0xFFE5E7EB),
      orangeText: const Color(0xFFF57C00),
      premiumGreen: const Color(0xFF43A047),
      premiumYellow: const Color(0xFFFFB300),
      premiumPurple: const Color(0xFF8E24AA),
      primaryGrey: const Color(0xFF6B7280),
      secondaryBG: const Color(0xFFEEF2FF),
      secondaryGrey: const Color(0xFF374151),
      brownishYellow: const Color(0xFFB38A3E),
      yellow: const Color(0xFFFFCA28),
      disabled: const Color(0xFFD1D5DB),
      cardBackground: const Color(0xFFFFFFFF),
      subtitleText: const Color(0xFF6B7280),
      divider: const Color(0xFFE5E7EB),
      inputFill: const Color(0xFFF5F7FF),
      navBarBackground: const Color(0xFFFFFFFF),
      authCardBackground: const Color(0xFFFFFFFF),
      expenseColor: const Color(0xFFE53935),
      incomeColor: const Color(0xFF43A047),
      chartPink: const Color(0xFFD81B60),
      chartOrange: const Color(0xFFE64A19),
      chartGreen: const Color(0xFF388E3C),
    );
  }

  static AppColors data() => dark();

  static AppColors of(BuildContext context) =>
      Provider.of<AppThemeManager>(context, listen: false).colors;
}
