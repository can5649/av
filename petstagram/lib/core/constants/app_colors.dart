import 'package:flutter/material.dart';

class AppColors {
  static const Color primary = Color(0xFFFF6B6B);
  static const Color primaryLight = Color(0xFFFF8E8E);
  static const Color primaryDark = Color(0xFFE84040);

  static const Color secondary = Color(0xFFFFB347);
  static const Color secondaryLight = Color(0xFFFFCC80);

  static const Color background = Color(0xFFFAFAFA);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceVariant = Color(0xFFF5F5F5);

  static const Color textPrimary = Color(0xFF1A1A2E);
  static const Color textSecondary = Color(0xFF6B7280);
  static const Color textHint = Color(0xFFB0B7C3);

  static const Color border = Color(0xFFE5E7EB);
  static const Color divider = Color(0xFFF3F4F6);

  static const Color success = Color(0xFF10B981);
  static const Color error = Color(0xFFEF4444);
  static const Color warning = Color(0xFFF59E0B);

  static const Color catOrange = Color(0xFFFF8C42);
  static const Color dogBrown = Color(0xFF8B5E3C);
  static const Color birdBlue = Color(0xFF4ECDC4);
  static const Color rabbitPink = Color(0xFFFF6B9D);

  static const LinearGradient primaryGradient = LinearGradient(
    colors: [primary, secondaryLight],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient storyGradient = LinearGradient(
    colors: [Color(0xFFFF6B6B), Color(0xFFFFB347), Color(0xFFFF6B9D)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
}
