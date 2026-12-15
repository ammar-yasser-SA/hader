import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum AppLanguageMode { device, arabic, english }

class AppLanguageController {
  AppLanguageController._();

  static const String _prefsKey = 'app_language_mode';
  static final AppLanguageController instance = AppLanguageController._();

  final ValueNotifier<AppLanguageMode> _modeNotifier =
      ValueNotifier<AppLanguageMode>(AppLanguageMode.device);

  ValueNotifier<AppLanguageMode> get modeListenable => _modeNotifier;
  AppLanguageMode get mode => _modeNotifier.value;

  Future<void> initialize() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final String? saved = prefs.getString(_prefsKey);
    _modeNotifier.value = _parse(saved);
  }

  Future<void> setMode(AppLanguageMode next) async {
    if (_modeNotifier.value == next) {
      return;
    }
    _modeNotifier.value = next;
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefsKey, next.name);
  }

  Locale resolveLocale([Locale? deviceLocale]) {
    switch (_modeNotifier.value) {
      case AppLanguageMode.arabic:
        return const Locale('ar');
      case AppLanguageMode.english:
        return const Locale('en');
      case AppLanguageMode.device:
        final String code = (deviceLocale ?? _deviceLocale()).languageCode
            .toLowerCase();
        if (code == 'ar') {
          return const Locale('ar');
        }
        if (code == 'en') {
          return const Locale('en');
        }
        return const Locale('en');
    }
  }

  bool get isArabic => resolveLocale().languageCode == 'ar';

  Locale _deviceLocale() {
    return WidgetsBinding.instance.platformDispatcher.locale;
  }

  AppLanguageMode _parse(String? value) {
    switch (value) {
      case 'arabic':
        return AppLanguageMode.arabic;
      case 'english':
        return AppLanguageMode.english;
      case 'device':
      default:
        return AppLanguageMode.device;
    }
  }
}
