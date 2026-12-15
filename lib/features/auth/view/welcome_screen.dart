import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';

import '../../../core/localization/app_strings.dart';
import '../../../core/navigation/app_routes.dart';
import '../../../core/brand/hader_mark.dart';
import '../../../core/widgets/ui.dart';

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: HeroBox(
        radius: BorderRadius.zero,
        padding: EdgeInsets.zero,
        child: SizedBox.expand(
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 16, 24, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  const Spacer(flex: 3),
                  const Center(
                    child: HaderTile(
                      size: 96,
                      white: true,
                      shadow: AppColors.logoShadowLg,
                    ),
                  ),
                  const SizedBox(height: 24),
                  Text(
                    AppStrings.appName,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: AppColors.onHero,
                      fontSize: 34,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    AppStrings.slogan,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: AppColors.onHero,
                      fontSize: 17,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    AppStrings.tagline,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: AppColors.onHero2,
                      fontSize: 16,
                      height: 1.45,
                    ),
                  ),
                  const Spacer(flex: 4),
                  AppButton(
                    label: AppStrings.signIn,
                    icon: Icons.login_rounded,
                    kind: ButtonKind.white,
                    height: 56,
                    onPressed: () => Navigator.of(
                      context,
                    ).pushReplacementNamed(AppRoutes.login),
                  ),
                  const SizedBox(height: 12),
                  AppButton(
                    label: AppStrings.adminSignIn,
                    icon: Icons.shield_outlined,
                    kind: ButtonKind.whiteOutline,
                    height: 56,
                    // true = admin login: only admin accounts get in.
                    onPressed: () => Navigator.of(
                      context,
                    ).pushReplacementNamed(AppRoutes.login, arguments: true),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    AppStrings.adminsUseSecond,
                    textAlign: TextAlign.center,
                    style: TextStyle(color: AppColors.onHero2, fontSize: 13),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
