import 'package:flutter/material.dart';

import '../core/constants/app_colors.dart';
import '../core/constants/app_ui.dart';

/// The parent app's "Peacock" theme (teal buttons with cream text, cream
/// cards with a hairline border, 10px controls), with controls 56 px tall
/// for one-handed use on the bus. Light only.
class AppTheme {
  AppTheme._();

  static OutlineInputBorder _border(Color c, [double w = 1]) => OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppUi.controlRadius),
        borderSide: BorderSide(color: c, width: w),
      );

  static WidgetStateProperty<BorderSide?> _focus(BorderSide rest) => WidgetStateProperty.resolveWith(
      (s) => s.contains(WidgetState.focused) ? const BorderSide(color: AppColors.gold, width: 2) : rest);

  static ThemeData get light {
    final base = AppFonts.textTheme();
    TextStyle t(TextStyle? b, double size, FontWeight w, Color c) =>
        (b ?? const TextStyle()).merge(AppFonts.body(size: size, weight: w, color: c));
    final solid = ElevatedButton.styleFrom(
      backgroundColor: AppColors.primary,
      foregroundColor: AppColors.onPrimary,
      disabledBackgroundColor: AppColors.line,
      disabledForegroundColor: AppColors.ink3,
      elevation: 0,
      minimumSize: const Size(0, AppUi.tap),
      padding: const EdgeInsets.symmetric(horizontal: 20),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppUi.controlRadius)),
      textStyle: AppFonts.body(size: 16, weight: FontWeight.w700),
    ).copyWith(side: _focus(BorderSide.none));
    final outline = OutlinedButton.styleFrom(
      foregroundColor: AppColors.primaryDark,
      backgroundColor: AppColors.card,
      minimumSize: const Size(0, AppUi.tap),
      padding: const EdgeInsets.symmetric(horizontal: 20),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppUi.controlRadius)),
      textStyle: AppFonts.body(size: 16, weight: FontWeight.w700),
    ).copyWith(side: _focus(const BorderSide(color: AppColors.fieldBorder)));
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      primaryColor: AppColors.primary,
      scaffoldBackgroundColor: AppColors.paper,
      canvasColor: AppColors.card,
      colorScheme: ColorScheme.fromSeed(
        seedColor: AppColors.primary,
        primary: AppColors.primary,
        onPrimary: AppColors.onPrimary,
        secondary: AppColors.gold,
        onSecondary: AppColors.goldInk,
        surface: AppColors.card,
        onSurface: AppColors.ink,
        error: AppColors.error,
      ),
      textTheme: base.copyWith(
        headlineMedium: t(base.headlineMedium, 22, FontWeight.w700, AppColors.ink),
        titleLarge: t(base.titleLarge, 18, FontWeight.w700, AppColors.ink),
        titleMedium: t(base.titleMedium, 16, FontWeight.w700, AppColors.ink),
        bodyLarge: t(base.bodyLarge, 16, FontWeight.w500, AppColors.ink),
        bodyMedium: t(base.bodyMedium, 15, FontWeight.w500, AppColors.ink2),
        bodySmall: t(base.bodySmall, 13, FontWeight.w500, AppColors.ink3),
        labelLarge: t(base.labelLarge, 14, FontWeight.w700, AppColors.ink),
      ),
      appBarTheme: AppBarTheme(
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        backgroundColor: AppColors.paper,
        surfaceTintColor: AppColors.paper,
        foregroundColor: AppColors.ink,
        titleTextStyle: AppFonts.heading(size: 21, color: AppColors.ink),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(style: solid),
      filledButtonTheme: FilledButtonThemeData(style: solid),
      outlinedButtonTheme: OutlinedButtonThemeData(style: outline),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.primary,
          minimumSize: const Size(0, 48),
          textStyle: AppFonts.body(size: 15, weight: FontWeight.w700),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.fieldBg,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
        border: _border(AppColors.fieldBorder),
        enabledBorder: _border(AppColors.fieldBorder),
        disabledBorder: _border(AppColors.line),
        focusedBorder: _border(AppColors.primary, 2),
        errorBorder: _border(AppColors.error),
        focusedErrorBorder: _border(AppColors.error, 2),
        hintStyle: AppFonts.body(size: 16, color: AppColors.ink3),
        labelStyle: AppFonts.body(size: 15, weight: FontWeight.w700, color: AppColors.ink2),
        floatingLabelStyle: AppFonts.body(size: 15, weight: FontWeight.w700, color: AppColors.primary),
        errorStyle: AppFonts.body(size: 13, weight: FontWeight.w600, color: AppColors.error),
        prefixIconColor: AppColors.ink3,
        suffixIconColor: AppColors.ink3,
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? AppColors.onPrimary : AppColors.card),
        trackColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? AppColors.primary : const Color(0xFFD8CFBC)),
        trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        margin: EdgeInsets.zero,
        color: AppColors.card,
        surfaceTintColor: AppColors.card,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppUi.radius),
          side: const BorderSide(color: AppColors.line),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        height: 68,
        backgroundColor: AppColors.card,
        indicatorColor: AppColors.primarySoft,
        labelTextStyle: WidgetStatePropertyAll(AppFonts.body(size: 13, weight: FontWeight.w700, color: AppColors.ink2)),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.ink,
        contentTextStyle: AppFonts.body(size: 15, color: AppColors.onPrimary),
      ),
      dividerTheme: const DividerThemeData(color: AppColors.line2, thickness: 1, space: 1),
    );
  }
}
