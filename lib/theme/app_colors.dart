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
  });

  // ── DARK THEME ──────────────────────────────────────────────────────────────
  static AppColors dark() {
    return AppColors(
      backgroundColor:      const Color(0xFF0D0F12),
      primaryText:          const Color(0xFFFFFFFF),
      primary:              const Color(0xFF6366F1),
      solidBlack:           const Color(0xFF000000),
      imageBackground:      const Color(0xFF1A1D23),
      onboardingBackground: const Color(0xFF11151C),
      containerBG:          const Color(0xFF1A1D23),
      tileBG:               const Color(0xFF1E222A),
      disabledText:         const Color(0xFFB3B6C2),
      barchartBG:           const Color(0xFF252B36),
      transactionPage:      const Color(0xFF161A20),
      containerBG2:         const Color(0xFF2A2F3C),
      orangeText:           const Color(0xFFF97316),
      premiumGreen:         const Color(0xFF10B981),
      premiumYellow:        const Color(0xFFFACC15),
      premiumPurple:        const Color(0xFF8B5CF6),
      primaryGrey:          const Color(0xFF9CA3AF),
      secondaryBG:          const Color(0xFF12151B),
      secondaryGrey:        const Color(0xFFD1D5DB),
      brownishYellow:       const Color(0xFFB38A3E),
      yellow:               const Color(0xFFFFD85F),
      disabled:             const Color(0xFF3A3F47),
      cardBackground:       const Color(0xFF1E222A),
      subtitleText:         const Color(0xFF9CA3AF),
      divider:              const Color(0xFF2A2F3C),
      inputFill:            const Color(0xFF1A1D23),
    );
  }

  // ── LIGHT THEME ─────────────────────────────────────────────────────────────
  static AppColors light() {
    return AppColors(
      backgroundColor:      const Color(0xFFF4F6FB),
      primaryText:          const Color(0xFF1A1D23),
      primary:              const Color(0xFF6366F1),
      solidBlack:           const Color(0xFF000000),
      imageBackground:      const Color(0xFFFFFFFF),
      onboardingBackground: const Color(0xFFF0F2FF),
      containerBG:          const Color(0xFFFFFFFF),
      tileBG:               const Color(0xFFF0F2FF),
      disabledText:         const Color(0xFF6B7280),
      barchartBG:           const Color(0xFFE8EAFF),
      transactionPage:      const Color(0xFFF8F9FF),
      containerBG2:         const Color(0xFFE5E7EB),
      orangeText:           const Color(0xFFF97316),
      premiumGreen:         const Color(0xFF10B981),
      premiumYellow:        const Color(0xFFFACC15),
      premiumPurple:        const Color(0xFF8B5CF6),
      primaryGrey:          const Color(0xFF6B7280),
      secondaryBG:          const Color(0xFFEEF0F8),
      secondaryGrey:        const Color(0xFF374151),
      brownishYellow:       const Color(0xFFB38A3E),
      yellow:               const Color(0xFFFFD85F),
      disabled:             const Color(0xFFD1D5DB),
      cardBackground:       const Color(0xFFFFFFFF),
      subtitleText:         const Color(0xFF6B7280),
      divider:              const Color(0xFFE5E7EB),
      inputFill:            const Color(0xFFF9FAFB),
    );
  }

  // ── Legacy alias so existing code doesn't break ───────────────────────────
  static AppColors data() => dark();

  static AppColors of(BuildContext context) =>
      Provider.of<AppThemeManager>(context, listen: false).colors;
}