import 'package:flutter/material.dart';

/// FIT School "Peacock" palette -- the same colours as the desktop app and the
/// parent app (ONGC_Pubilc_School_mobileapp lib/core/constants/app_colors.dart):
/// deep teal primary, marigold accent, warm paper surfaces, coral errors.
/// Light only, like the desktop and the parent app.
class AppColors {
  AppColors._();

  static const Color ink = Color(0xFF17232B); // main text, headings
  static const Color ink2 = Color(0xFF4A5A63); // labels, secondary text
  static const Color ink3 = Color(0xFF8A979D); // hints, placeholders
  static const Color paper = Color(0xFFF5F1E8); // page background
  static const Color card = Color(0xFFFFFDF8); // cards, sheets, dialogs
  static const Color sunken = Color(0xFFFBF8F0); // inset areas
  static const Color segmentBg = Color(0xFFF3EDE0); // tab / segment track
  static const Color line = Color(0xFFE6DFCF); // card borders
  static const Color line2 = Color(0xFFEFE9DC); // row dividers
  static const Color fieldBorder = Color(0xFFDDD4C1);
  static const Color fieldBg = Color(0xFFFFFEFB);

  static const Color primary = Color(0xFF0F6B63);
  static const Color primaryDark = Color(0xFF0A4D47);
  static const Color primarySoft = Color(0xFFE1F0EC);
  static const Color primaryTint = Color(0xFFF1F8F6);
  static const Color primaryLine = Color(0xFFBFDDD7);
  static const Color onPrimary = Color(0xFFFFF7E6);
  static const Color onPrimaryMuted = Color(0xFFA9D2CC);

  static const Color gold = Color(0xFFF0A43A); // marigold accent (never small text)
  static const Color goldDark = Color(0xFFB7701A);
  static const Color goldSoft = Color(0xFFFDF0DA);
  static const Color goldLine = Color(0xFFEFCF96);
  static const Color goldInk = Color(0xFF7A4A0E);

  static const Color coral = Color(0xFFC8453A);
  static const Color coralBg = Color(0xFFFBE6E2);
  static const Color coralInk = Color(0xFF8E2B22);
  static const Color error = coral;

  static const Color purple = Color(0xFF6B4FA0);
  static const Color purpleBg = Color(0xFFEEE8F7);
  static const Color blue = Color(0xFF2F7FB5);
  static const Color blueBg = Color(0xFFE3EFF8);
  static const Color sideBg = Color(0xFF0C2D2A); // dark teal (splash, hero)
}
