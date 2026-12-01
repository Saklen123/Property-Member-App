import 'package:flutter/material.dart';

class AppColors {
  AppColors._();

  // ===== Primary — Navy Blue (From Logo) =====
  static const Color primary = Color(0xFF0A1E45); // Deep Navy
  static const Color primaryDark =
      Color(0xFF05132B); // Darker Navy (for AppBar/Gradients)
  static const Color primaryLight =
      Color(0xFF2A4B8C); // Lighter Navy for highlights

  // ===== Accent — Golden Mustard (From Logo "MEMBER" tag) =====
  static const Color accent = Color(0xFFD99B3A);
  static const Color accentLight = Color(0xFFF2C879);

  // ===== Neutral =====
  static const Color background = Color(0xFFF6F7FB); // Soft off-white
  static const Color surface = Colors.white;
  static const Color white = Colors.white;
  static const Color black = Color(0xFF0F172A);
  static const Color grey = Color(0xFF64748B);
  static const Color lightGrey = Color(0xFFE2E8F0);

  static const Color authBrand = primary;
  static const Color authBrandDark = primaryDark;
  static const Color authBrandLight = primaryTint;

  // ===== Status =====
  static const Color error = Color(0xFFDC2626);
  static const Color success = Color(0xFF16A34A);

  // ===== Tints (Soft backgrounds for icons/chips) =====
  static const Color primaryTint = Color(0xFFEBF0F7); // Soft navy tint
  static const Color primaryTintStrong = Color(0xFFD0DEF0);
  static const Color amberTint = Color(0xFFFEF3C7); // For warnings/pending
  static const Color redTint = Color(0xFFFEE2E2); // For errors/violations
  static const Color greenTint = Color(0xFFDCFCE7); // For success/completed
  static const Color blueTint = Color(0xFFE0F2FE); // For info/requests
  static const Color purpleTint = Color(0xFFF3E8FF); // For visitors
  static const Color slateTint = Color(0xFFF1F5F9); // For neutral

  // ===== Icon accent colors =====
  static const Color iconAmber = Color(0xFFF59E0B);
  static const Color iconRed = Color(0xFFDC2626);
  static const Color iconBlue = Color(0xFF0EA5E9);
  static const Color iconPurple = Color(0xFF7C3AED);
  static const Color iconGreen = Color(0xFF16A34A);
  static const Color iconSlate = Color(0xFF64748B);

  // ===== Gradients (Navy to Dark Navy) =====
  static const LinearGradient headerGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF153470), Color(0xFF0A1E45)], // Lighter navy to Deep navy
  );

  static const LinearGradient buttonGradient = LinearGradient(
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
    colors: [Color(0xFF0A1E45), Color(0xFF05132B)],
  );

  // Optional: Gradient matching the golden accent for special buttons
  static const LinearGradient accentGradient = LinearGradient(
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
    colors: [Color(0xFFF2C879), Color(0xFFD99B3A)],
  );
}
