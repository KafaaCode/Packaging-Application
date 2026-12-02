import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Inter type scale from the style guide (Cairo is used for Arabic).
class AppTypography {
  static TextTheme textTheme(bool arabic, Color color) {
    TextStyle s(double size, FontWeight w, double h) {
      final base = TextStyle(fontSize: size, fontWeight: w, height: h, color: color);
      return arabic ? GoogleFonts.cairo(textStyle: base) : GoogleFonts.inter(textStyle: base);
    }

    return TextTheme(
      displayLarge: s(34, FontWeight.w700, 1.1), // H1
      displayMedium: s(28, FontWeight.w600, 1.1), // H2
      displaySmall: s(22, FontWeight.w500, 1.1), // H3
      titleLarge: s(22, FontWeight.w500, 1.1),
      titleMedium: s(17, FontWeight.w500, 1.1), // B1
      titleSmall: s(15, FontWeight.w500, 1.1), // B2
      bodyLarge: s(17, FontWeight.w400, 1.4), // P4
      bodyMedium: s(15, FontWeight.w400, 1.4), // P5
      bodySmall: s(13, FontWeight.w400, 1.4), // P6
      labelLarge: s(15, FontWeight.w600, 1.1),
      labelMedium: s(13, FontWeight.w500, 1.1), // B3
      labelSmall: s(11, FontWeight.w500, 1.1), // B4
    );
  }
}
