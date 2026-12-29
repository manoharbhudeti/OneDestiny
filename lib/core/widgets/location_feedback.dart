import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Displays the location confirmation SnackBar styled per active theme:
/// - Light Mode: keeps the existing burgundy/red confirmation styling.
/// - Dark Mode: black background with gold border and gold text.
/// Wrapped in a Builder so active theme changes update styling immediately.
void showLocationUpdatedSnackBar(
  BuildContext context, {
  required String message,
  IconData? icon,
}) {
  final messenger = ScaffoldMessenger.maybeOf(context);
  if (messenger == null) return;

  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        duration: const Duration(seconds: 2),
        backgroundColor: Colors.transparent,
      elevation: 0,
      padding: EdgeInsets.zero,
      behavior: SnackBarBehavior.floating,
      content: Builder(
        builder: (snackContext) {
          final isDark = Theme.of(snackContext).brightness == Brightness.dark;
          final bgColor =
              isDark ? Colors.black : AppColors.darkPrimaryBurgundy;
          final textColor = isDark ? AppColors.accentGold : Colors.white;

          return Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              color: bgColor,
              borderRadius: BorderRadius.circular(12),
              border: isDark
                  ? Border.all(color: AppColors.accentGold, width: 1.4)
                  : null,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: isDark ? 0.55 : 0.2),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Row(
              children: [
                if (icon != null) ...[
                  Icon(icon, color: AppColors.accentGold, size: 20),
                  const SizedBox(width: 10),
                ],
                Expanded(
                  child: Text(
                    message,
                    style: TextStyle(
                      color: textColor,
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    ),
  );
}
