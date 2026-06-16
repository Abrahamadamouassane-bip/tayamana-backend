import 'package:flutter/material.dart';

class AppColors {
  AppColors._();

  static const primary    = Color(0xFF1E5AAB);
  static const primaryDark = Color(0xFF163F7A);
  static const accent     = Color(0xFF4CAF50);
  static const warning    = Color(0xFFF59E0B);
  static const error      = Color(0xFFEF4444);
  static const info       = Color(0xFF3B82F6);

  static const bg         = Color(0xFFF5F7FA);
  static const surface    = Color(0xFFFFFFFF);
  static const border     = Color(0xFFE2E8F0);

  static const textPrimary   = Color(0xFF1A202C);
  static const textSecondary = Color(0xFF64748B);
  static const textHint      = Color(0xFFB0BAC9);

  static const adminGradient = LinearGradient(
    begin: Alignment.topLeft,
    end:   Alignment.bottomRight,
    colors: [Color(0xFF1E5AAB), Color(0xFF2D7DD2)],
  );
  static const teacherGradient = LinearGradient(
    begin: Alignment.topLeft,
    end:   Alignment.bottomRight,
    colors: [Color(0xFF059669), Color(0xFF10B981)],
  );
  static const parentGradient = LinearGradient(
    begin: Alignment.topLeft,
    end:   Alignment.bottomRight,
    colors: [Color(0xFF7C3AED), Color(0xFF9F67FF)],
  );
  static const studentGradient = LinearGradient(
    begin: Alignment.topLeft,
    end:   Alignment.bottomRight,
    colors: [Color(0xFFD97706), Color(0xFFF59E0B)],
  );
}
