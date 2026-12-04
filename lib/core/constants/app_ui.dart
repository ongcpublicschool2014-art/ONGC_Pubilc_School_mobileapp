import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'app_colors.dart';

/// Sizes of the crew app. Drivers use it one-handed, often outdoors: every
/// control is at least [tap] tall and numbers use large, tabular figures.
class AppUi {
  AppUi._();

  static const double tap = 56; // the smallest tap target
  static const double controlRadius = 10; // buttons, inputs (as the desktop)
  static const double radius = 14; // cards
  static const double pad = 16; // screen padding
  static const double gap = 12; // between blocks
}

/// The parent app's typefaces: Fraunces for headings, Plus Jakarta Sans for
/// everything else. Tests switch [useGoogleFonts] off (no network there).
class AppFonts {
  AppFonts._();

  static bool useGoogleFonts = true;
  static const List<FontFeature> _figures = [FontFeature('lnum'), FontFeature.tabularFigures()];

  static TextStyle heading({double? size, FontWeight weight = FontWeight.w600, Color color = AppColors.ink, double? height}) =>
      useGoogleFonts
          ? GoogleFonts.fraunces(fontSize: size, fontWeight: weight, color: color, height: height, fontFeatures: _figures)
          : TextStyle(fontSize: size, fontWeight: weight, color: color, height: height, fontFeatures: _figures);

  static TextStyle body({double? size, FontWeight weight = FontWeight.w500, Color color = AppColors.ink, double? height, double? letterSpacing}) =>
      useGoogleFonts
          ? GoogleFonts.plusJakartaSans(
              fontSize: size, fontWeight: weight, color: color, height: height, letterSpacing: letterSpacing, fontFeatures: _figures)
          : TextStyle(fontSize: size, fontWeight: weight, color: color, height: height, letterSpacing: letterSpacing, fontFeatures: _figures);

  static TextTheme textTheme() => useGoogleFonts ? GoogleFonts.plusJakartaSansTextTheme() : const TextTheme();
}
