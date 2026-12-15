import 'dart:async';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/brand/hader_mark.dart';
import '../../../core/data/admin_store.dart';
import '../../../core/localization/app_strings.dart';
import '../../../core/navigation/app_routes.dart';
import 'login_screen.dart' show adminModeKey, rememberMeKey;

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  // Completes when the brand animation ends (or at once with reduced motion).
  final Completer<void> _animationDone = Completer<void>();

  @override
  void initState() {
    super.initState();
    _routeAfterSplash();
  }

  Future<void> _routeAfterSplash() async {
    EmployeeRecord? me;
    bool adminMode = false;
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      if (prefs.getBool(rememberMeKey) ?? true) {
        me = await AdminStore.instance.restoreSession();
        adminMode =
            (prefs.getBool(adminModeKey) ?? false) && me?.isAdmin == true;
      } else {
        await AdminStore.instance.signOut();
      }
    } catch (_) {
      me = null; // Offline or failed restore: fall back to the welcome screen.
    }
    await _animationDone.future;
    if (!mounted) return;
    Navigator.of(context).pushReplacementNamed(
      me == null
          ? AppRoutes.welcome
          : (adminMode ? AppRoutes.admin : AppRoutes.attendance),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SizedBox.expand(
        child: HaderSplash(
          name: AppStrings.brandEn,
          nameAr: AppStrings.brandAr,
          onDone: () {
            if (!_animationDone.isCompleted) _animationDone.complete();
          },
        ),
      ),
    );
  }
}
