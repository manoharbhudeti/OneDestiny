import 'package:flutter/material.dart';
import 'app_colors.dart';

class AppTheme {
  /// Compact bottom clearance above system gesture bars / home indicators without
  /// stacking extra margin on top of full SafeArea padding.
  static double compactFooterBottomInset(
    BuildContext context, {
    double minGap = 6.0,
  }) {
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    if (bottomInset <= 0) return minGap;
    if (bottomInset <= 36) {
      return (bottomInset * 0.5).clamp(8.0, 18.0);
    }
    return bottomInset + 4.0;
  }

  static ThemeData lightThemeWithPrimary(Color primaryColor) {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      scaffoldBackgroundColor: AppColors.lightBackground,
      colorScheme: ColorScheme.light(
        primary: primaryColor,
        secondary: AppColors.accentGold,
        surface: AppColors.lightSurface,
        onSurface: AppColors.lightTextPrimary,
        outline: AppColors.lightBorder,
      ),
      dividerColor: AppColors.lightDivider,
      cardColor: AppColors.warmIvory,
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        iconTheme: IconThemeData(color: AppColors.lightTextPrimary),
      ),
    );
  }

  static ThemeData get lightTheme => lightThemeWithPrimary(AppColors.primaryBurgundy);

  static ThemeData get darkTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: AppColors.darkBackground,
      colorScheme: const ColorScheme.dark(
        primary: AppColors.accentGold,
        secondary: AppColors.accentGold,
        surface: AppColors.darkSurface,
        onSurface: AppColors.darkTextPrimary,
        outline: AppColors.darkBorder,
      ),
      dividerColor: AppColors.darkBorder,
      cardColor: AppColors.darkCardBg,
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        iconTheme: IconThemeData(color: AppColors.darkTextPrimary),
      ),
    );
  }
}
