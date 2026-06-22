import 'package:flutter/material.dart';

final class AppColors {
  const AppColors._();

  static const primary = Color(0xFF2563EB);
  static const primaryDark = Color(0xFF1E3A8A);
  static const primarySoft = Color(0xFFDBEAFE);
  static const primaryMuted = Color(0xFF93C5FD);

  static const secondary = Color(0xFF0F766E);
  static const secondarySoft = Color(0xFFCCFBF1);
  static const accent = Color(0xFFF59E0B);
  static const accentSoft = Color(0xFFFEF3C7);

  static const background = Color(0xFFF6F8FB);
  static const surface = Colors.white;
  static const surfaceMuted = Color(0xFFF1F5F9);
  static const surfaceElevated = Color(0xFFFFFFFF);
  static const textPrimary = Color(0xFF111827);
  static const textMuted = Color(0xFF374151);
  static const textSecondary = Color(0xFF4B5563);
  static const textTertiary = Color(0xFF64748B);
  static const border = Color(0xFFE5E7EB);
  static const shadow = Color(0x14111827);
  static const primaryShadow = Color(0x332563EB);

  static const income = Color(0xFF059669);
  static const incomeSoft = Color(0xFFD1FAE5);
  static const expense = Color(0xFFE11D48);
  static const expenseSoft = Color(0xFFFFE4E6);
  static const transfer = Color(0xFF7C3AED);
  static const transferSoft = Color(0xFFEDE9FE);
  static const warning = accent;
  static const warningSoft = accentSoft;
  static const error = Color(0xFFDC2626);
  static const errorSoft = Color(0xFFFEE2E2);
}

@immutable
final class AppThemeColors extends ThemeExtension<AppThemeColors> {
  const AppThemeColors({
    required this.primary,
    required this.primarySoft,
    required this.primaryShadow,
    required this.background,
    required this.surface,
    required this.surfaceMuted,
    required this.textPrimary,
    required this.textMuted,
    required this.textSecondary,
    required this.textTertiary,
    required this.border,
    required this.shadow,
    required this.income,
    required this.expense,
    required this.transfer,
  });

  final Color primary;
  final Color primarySoft;
  final Color primaryShadow;
  final Color background;
  final Color surface;
  final Color surfaceMuted;
  final Color textPrimary;
  final Color textMuted;
  final Color textSecondary;
  final Color textTertiary;
  final Color border;
  final Color shadow;
  final Color income;
  final Color expense;
  final Color transfer;

  static const light = AppThemeColors(
    primary: AppColors.primary,
    primarySoft: AppColors.primarySoft,
    primaryShadow: AppColors.primaryShadow,
    background: AppColors.background,
    surface: AppColors.surface,
    surfaceMuted: AppColors.surfaceMuted,
    textPrimary: AppColors.textPrimary,
    textMuted: AppColors.textMuted,
    textSecondary: AppColors.textSecondary,
    textTertiary: AppColors.textTertiary,
    border: AppColors.border,
    shadow: AppColors.shadow,
    income: AppColors.income,
    expense: AppColors.expense,
    transfer: AppColors.transfer,
  );

  static const dark = AppThemeColors(
    primary: Color(0xFF60A5FA),
    primarySoft: Color(0xFF1E3A5F),
    primaryShadow: Color(0x4D2563EB),
    background: Color(0xFF0F172A),
    surface: Color(0xFF111827),
    surfaceMuted: Color(0xFF1F2937),
    textPrimary: Color(0xFFF8FAFC),
    textMuted: Color(0xFFE5E7EB),
    textSecondary: Color(0xFFCBD5E1),
    textTertiary: Color(0xFF94A3B8),
    border: Color(0xFF334155),
    shadow: Color(0x66000000),
    income: Color(0xFF34D399),
    expense: Color(0xFFFB7185),
    transfer: Color(0xFFA78BFA),
  );

  @override
  AppThemeColors copyWith({
    Color? primary,
    Color? primarySoft,
    Color? primaryShadow,
    Color? background,
    Color? surface,
    Color? surfaceMuted,
    Color? textPrimary,
    Color? textMuted,
    Color? textSecondary,
    Color? textTertiary,
    Color? border,
    Color? shadow,
    Color? income,
    Color? expense,
    Color? transfer,
  }) {
    return AppThemeColors(
      primary: primary ?? this.primary,
      primarySoft: primarySoft ?? this.primarySoft,
      primaryShadow: primaryShadow ?? this.primaryShadow,
      background: background ?? this.background,
      surface: surface ?? this.surface,
      surfaceMuted: surfaceMuted ?? this.surfaceMuted,
      textPrimary: textPrimary ?? this.textPrimary,
      textMuted: textMuted ?? this.textMuted,
      textSecondary: textSecondary ?? this.textSecondary,
      textTertiary: textTertiary ?? this.textTertiary,
      border: border ?? this.border,
      shadow: shadow ?? this.shadow,
      income: income ?? this.income,
      expense: expense ?? this.expense,
      transfer: transfer ?? this.transfer,
    );
  }

  @override
  AppThemeColors lerp(ThemeExtension<AppThemeColors>? other, double t) {
    if (other is! AppThemeColors) {
      return this;
    }

    return AppThemeColors(
      primary: Color.lerp(primary, other.primary, t)!,
      primarySoft: Color.lerp(primarySoft, other.primarySoft, t)!,
      primaryShadow: Color.lerp(primaryShadow, other.primaryShadow, t)!,
      background: Color.lerp(background, other.background, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      surfaceMuted: Color.lerp(surfaceMuted, other.surfaceMuted, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textMuted: Color.lerp(textMuted, other.textMuted, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      textTertiary: Color.lerp(textTertiary, other.textTertiary, t)!,
      border: Color.lerp(border, other.border, t)!,
      shadow: Color.lerp(shadow, other.shadow, t)!,
      income: Color.lerp(income, other.income, t)!,
      expense: Color.lerp(expense, other.expense, t)!,
      transfer: Color.lerp(transfer, other.transfer, t)!,
    );
  }
}

extension AppThemeColorsX on BuildContext {
  AppThemeColors get appColors =>
      Theme.of(this).extension<AppThemeColors>() ?? AppThemeColors.light;
}
