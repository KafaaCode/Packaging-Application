import 'package:flutter/material.dart';

/// Brand palette from the Frip Trading style guide.
class AppColors {
  static const primary = Color(0xFF70B9BE);
  static const textDark = Color(0xFF1D1E20);
  static const textGrey = Color(0xFF8F959E);
  static const surfaceLight = Color(0xFFF5F6FA);
  static const white = Color(0xFFFFFFFF);
  static const dark1 = Color(0xFF1B262C);
  static const dark2 = Color(0xFF222E34);
  static const dark3 = Color(0xFF29363D);
  static const lightAlt = Color(0xFFF5F8FB);
  static const danger = Color(0xFFE5484D);
  static const success = Color(0xFF1F8A4C);
  static const primaryDark = Color(0xFF3F9EA5);
  static const pageLight = Color(0xFFF6F8FB);
  static const borderLight = Color(0xFFE9ECF2);

  static const gradPrimary = [Color(0xFF86CBD0), Color(0xFF3F9EA5)];

  // Order status badge colors: (background, foreground)
  static (Color, Color) status(String s) => switch (s) {
        'pending' || 'open' || 'unpaid' => (const Color(0xFFFFF4D6), const Color(0xFFB7791F)),
        'delivered' || 'answered' || 'paid' => (const Color(0xFFDDF5E3), const Color(0xFF1F8A4C)),
        'completed' => (const Color(0xFFE5E7FF), const Color(0xFF4F46E5)),
        'processing' => (const Color(0xFFD9F1F2), const Color(0xFF2F8A90)),
        'cancelled' => (const Color(0xFFFDE2E2), const Color(0xFFC53030)),
        _ => (const Color(0xFFEDEFF3), const Color(0xFF5C6370)),
      };

  // Dashboard stat-card gradients
  static const gradCategories = [Color(0xFF8ED1D5), Color(0xFF3F9EA5)];
  static const gradProducts = [Color(0xFF8E9BFF), Color(0xFF5465E8)];
}
