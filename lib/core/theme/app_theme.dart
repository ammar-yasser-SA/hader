import 'package:flutter/material.dart';

import 'app_colors.dart';

/// Material 3 theme built from [AppColors]; Arabic gets IBM Plex Sans Arabic.
ThemeData buildAppTheme(AppColors p, {required bool arabic}) {
  final ColorScheme scheme =
      ColorScheme.fromSeed(
        seedColor: p.primary,
        brightness: p.isDark ? Brightness.dark : Brightness.light,
      ).copyWith(
        primary: p.primary,
        onPrimary: p.onPrimary,
        surface: p.surface,
        onSurface: p.textPrimary,
        error: p.danger,
        outline: p.border,
      );
  final RoundedRectangleBorder pill = const RoundedRectangleBorder(
    borderRadius: BorderRadius.all(Radius.circular(999)),
  );
  const Size buttonSize = Size(48, 52);
  const TextStyle buttonText = TextStyle(
    fontSize: 16,
    fontWeight: FontWeight.w600,
  );
  OutlineInputBorder box(Color c, [double w = 1]) => OutlineInputBorder(
    borderRadius: BorderRadius.circular(12),
    borderSide: BorderSide(color: c, width: w),
  );

  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    brightness: scheme.brightness,
    scaffoldBackgroundColor: p.background,
    fontFamily: arabic ? 'PlexArabic' : 'Inter',
    fontFamilyFallback: arabic
        ? const <String>['Inter']
        : const <String>['PlexArabic'],
    extensions: <ThemeExtension<dynamic>>[p],
    textTheme: Typography.material2021().black
        .apply(bodyColor: p.textPrimary, displayColor: p.textPrimary)
        .copyWith(
          bodyMedium: TextStyle(
            fontSize: 15,
            height: 22 / 15,
            color: p.textPrimary,
          ),
        ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: buttonSize,
        shape: pill,
        textStyle: buttonText,
        backgroundColor: p.primary,
        foregroundColor: p.onPrimary,
        disabledBackgroundColor: p.disabledBg,
        disabledForegroundColor: p.disabledText,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: buttonSize,
        shape: pill,
        textStyle: buttonText,
        foregroundColor: p.textPrimary,
        side: BorderSide(color: p.border),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        minimumSize: const Size(48, 48),
        shape: pill,
        textStyle: buttonText,
        foregroundColor: p.primary,
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: p.surface,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      hintStyle: TextStyle(color: p.textSecondary),
      prefixIconColor: p.textSecondary,
      suffixIconColor: p.textSecondary,
      border: box(p.borderStrong),
      enabledBorder: box(p.borderStrong),
      focusedBorder: box(p.primary, 2),
      errorBorder: box(p.danger, 1.5),
      focusedErrorBorder: box(p.danger, 1.5),
      disabledBorder: box(p.border),
      errorStyle: TextStyle(color: p.danger, fontSize: 12.5),
    ),
    checkboxTheme: CheckboxThemeData(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(5)),
      side: BorderSide(color: p.borderStrong, width: 1.6),
    ),
    switchTheme: SwitchThemeData(
      thumbIcon: WidgetStateProperty.resolveWith(
        (Set<WidgetState> s) => s.contains(WidgetState.selected)
            ? const Icon(Icons.check_rounded, size: 16)
            : null,
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: p.surface,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: p.surface,
      surfaceTintColor: Colors.transparent,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
    ),
    snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
    progressIndicatorTheme: ProgressIndicatorThemeData(color: p.primary),
    dividerTheme: DividerThemeData(color: p.border, space: 1, thickness: 1),
  );
}
