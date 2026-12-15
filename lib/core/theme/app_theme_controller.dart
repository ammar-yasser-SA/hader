import 'package:flutter/material.dart';

class AppThemeController {
  AppThemeController._();

  static final AppThemeController instance = AppThemeController._();

  final ValueNotifier<ThemeMode> _themeMode = ValueNotifier<ThemeMode>(
    ThemeMode.light,
  );

  ValueNotifier<ThemeMode> get themeModeListenable => _themeMode;

  ThemeMode get mode => _themeMode.value;

  bool get isDark => _themeMode.value == ThemeMode.dark;

  void toggle() {
    _themeMode.value = isDark ? ThemeMode.light : ThemeMode.dark;
  }
}
