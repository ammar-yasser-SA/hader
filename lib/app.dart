import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'core/localization/app_language_controller.dart';
import 'core/navigation/app_routes.dart';
import 'core/theme/app_colors.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/app_theme_controller.dart';
import 'features/admin/view/admin_screen.dart';
import 'features/attendance/view/attendance_screen.dart';
import 'features/auth/view/login_screen.dart';
import 'features/auth/view/splash_screen.dart';
import 'features/auth/view/welcome_screen.dart';

class AttendanceApp extends StatelessWidget {
  const AttendanceApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<AppLanguageMode>(
      valueListenable: AppLanguageController.instance.modeListenable,
      builder: (BuildContext context, AppLanguageMode languageMode, _) {
        return ValueListenableBuilder<ThemeMode>(
          valueListenable: AppThemeController.instance.themeModeListenable,
          builder: (BuildContext context, ThemeMode mode, _) {
            final Locale resolvedLocale = AppLanguageController.instance
                .resolveLocale(
                  WidgetsBinding.instance.platformDispatcher.locale,
                );
            return MaterialApp(
              debugShowCheckedModeBanner: false,
              locale: resolvedLocale,
              supportedLocales: const <Locale>[Locale('ar'), Locale('en')],
              localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
                GlobalMaterialLocalizations.delegate,
                GlobalWidgetsLocalizations.delegate,
                GlobalCupertinoLocalizations.delegate,
              ],
              themeMode: mode,
              builder: (BuildContext context, Widget? child) =>
                  AnnotatedRegion<SystemUiOverlayStyle>(
                    value: mode == ThemeMode.dark
                        ? SystemUiOverlayStyle.light
                        : SystemUiOverlayStyle.dark,
                    child: child!,
                  ),
              theme: buildAppTheme(
                AppColors.light,
                arabic: resolvedLocale.languageCode == 'ar',
              ),
              darkTheme: buildAppTheme(
                AppColors.dark,
                arabic: resolvedLocale.languageCode == 'ar',
              ),
              initialRoute: AppRoutes.splash,
              routes: <String, WidgetBuilder>{
                AppRoutes.splash: (_) => const SplashScreen(),
                AppRoutes.welcome: (_) => const WelcomeScreen(),
                AppRoutes.login: (_) => const LoginScreen(),
                AppRoutes.attendance: (_) => const AttendanceScreen(),
                AppRoutes.admin: (_) => const AdminScreen(),
              },
            );
          },
        );
      },
    );
  }
}
