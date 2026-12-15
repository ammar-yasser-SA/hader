import 'package:flutter/material.dart';

/// Every color of the app, from PG-Sign-complete-design-spec.pdf (pages 1, 4-6).
/// Widgets read it with `context.pal` and never write a color literal.
@immutable
class AppColors extends ThemeExtension<AppColors> {
  const AppColors({
    required this.isDark,
    required this.background,
    required this.surface,
    required this.surfaceAlt,
    required this.border,
    required this.borderStrong,
    required this.textPrimary,
    required this.textSecondary,
    required this.primary,
    required this.onPrimary,
    required this.primarySoft,
    required this.onPrimarySoft,
    required this.brand,
    required this.success,
    required this.successSoft,
    required this.warning,
    required this.warningSoft,
    required this.danger,
    required this.dangerSoft,
    required this.onDanger,
    required this.info,
    required this.infoSoft,
    required this.disabledBg,
    required this.disabledText,
    required this.scrim,
    required this.press,
    required this.gradPrimary,
    required this.gradSoft,
    required this.gradHero,
    required this.gradHeroAdmin,
    required this.gradProgress,
    required this.heroMid,
    required this.glow,
    required this.glowBlur,
    required this.onHeroChip,
    required this.logoA,
    required this.logoB,
    required this.shadowLg,
  });

  final bool isDark;
  final Color background;
  final Color surface;
  final Color surfaceAlt;
  final Color border;
  final Color borderStrong;
  final Color textPrimary;
  final Color textSecondary;
  final Color primary;
  final Color onPrimary;
  final Color primarySoft;
  final Color onPrimarySoft;
  final Color brand;
  final Color success;
  final Color successSoft;
  final Color warning;
  final Color warningSoft;
  final Color danger;
  final Color dangerSoft;
  final Color onDanger;
  final Color info;
  final Color infoSoft;
  final Color disabledBg;
  final Color disabledText;
  final Color scrim;

  /// State layer on surfaces (outline / tonal / text buttons, tiles).
  final Color press;
  final List<Color> gradPrimary;
  final List<Color> gradSoft;
  final List<Color> gradHero;
  final List<Color> gradHeroAdmin;
  final List<Color> gradProgress;

  /// Middle stop of the hero gradients (0.55 light, 0.5 dark).
  final double heroMid;

  /// Glow under gradient items: blur 20 light, 24 dark, offset (0, 8).
  final Color glow;
  final double glowBlur;

  /// Glass fill of chips and round buttons on the hero.
  final Color onHeroChip;

  /// Gradient logo tile ends.
  final Color logoA;
  final Color logoB;

  /// Dialog / floating surface shadow.
  final BoxShadow shadowLg;

  // Same in both themes.
  static const Color onHero = Color(0xFFFFFFFF);
  static const Color onHero2 = Color(0xF0FFFFFF); // white 94%
  static const Color onGrad = Color(0xFFFFFFFF);
  static const Color heroInk = Color(0xFF14338F);
  static const Color heroDecor1 = Color(0x17FFFFFF); // white 9%
  static const Color heroDecor2 = Color(0x0FFFFFFF); // white 6%
  static const Color heroBorder = Color(0x66FFFFFF); // white 40%
  static const Color gradPressed = Color(0x33000000); // black 20%
  static const BoxShadow onHeroShadow = BoxShadow(
    color: Color(0x38000000),
    blurRadius: 20,
    offset: Offset(0, 8),
  );
  static const BoxShadow logoShadowLg = BoxShadow(
    color: Color(0x47000000),
    blurRadius: 40,
    offset: Offset(0, 16),
  );
  static const BoxShadow logoShadowSm = BoxShadow(
    color: Color(0x40000000),
    blurRadius: 24,
    offset: Offset(0, 10),
  );

  static const AppColors light = AppColors(
    isDark: false,
    background: Color(0xFFF4F7FD),
    surface: Color(0xFFFFFFFF),
    surfaceAlt: Color(0xFFE9EFFB),
    border: Color(0xFFD5DEF1),
    borderStrong: Color(0xFF74839F),
    textPrimary: Color(0xFF0E1730),
    textSecondary: Color(0xFF475572),
    primary: Color(0xFF1D4ED8),
    onPrimary: Color(0xFFFFFFFF),
    primarySoft: Color(0xFFE3ECFF),
    onPrimarySoft: Color(0xFF12308F),
    brand: Color(0xFF2563EB),
    success: Color(0xFF157A36),
    successSoft: Color(0xFFE0F2E6),
    warning: Color(0xFF8A5300),
    warningSoft: Color(0xFFFFEFCF),
    danger: Color(0xFFB3261E),
    dangerSoft: Color(0xFFFCE6E4),
    onDanger: Color(0xFFFFFFFF),
    info: Color(0xFF1D5FA8),
    infoSoft: Color(0xFFE2EDF9),
    disabledBg: Color(0xFFE3E8F2),
    disabledText: Color(0xFF6D7890),
    scrim: Color(0x850A140E),
    press: Color(0x1A0E1730),
    gradPrimary: <Color>[Color(0xFF14338F), Color(0xFF2563EB)],
    gradSoft: <Color>[Color(0xFFE6EEFF), Color(0xFFCFDDFF)],
    gradHero: <Color>[Color(0xFF0B1F5C), Color(0xFF1737A0), Color(0xFF2563EB)],
    gradHeroAdmin: <Color>[
      Color(0xFF071443),
      Color(0xFF0F2A7A),
      Color(0xFF1D4ED8),
    ],
    gradProgress: <Color>[Color(0xFF1D4ED8), Color(0xFF60A5FA)],
    heroMid: 0.55,
    glow: Color(0x522563EB),
    glowBlur: 20,
    onHeroChip: Color(0x2EFFFFFF),
    logoA: Color(0xFF14338F),
    logoB: Color(0xFF3B82F6),
    shadowLg: BoxShadow(
      color: Color(0x2E0E1730),
      blurRadius: 28,
      offset: Offset(0, 8),
    ),
  );

  static const AppColors dark = AppColors(
    isDark: true,
    background: Color(0xFF0B0D12),
    surface: Color(0xFF17191F),
    surfaceAlt: Color(0xFF20232A),
    border: Color(0xFF2A2D36),
    borderStrong: Color(0xFF7A8190),
    textPrimary: Color(0xFFF3F5F9),
    textSecondary: Color(0xFF9CA3B0),
    primary: Color(0xFF5B94FF),
    onPrimary: Color(0xFF06122B),
    primarySoft: Color(0xFF14213D),
    onPrimarySoft: Color(0xFFBCD2FF),
    brand: Color(0xFF2F6BF0),
    success: Color(0xFF4FD67A),
    successSoft: Color(0xFF16331F),
    warning: Color(0xFFF2B84B),
    warningSoft: Color(0xFF3A2C0E),
    danger: Color(0xFFFF8F86),
    dangerSoft: Color(0xFF3F1C1A),
    onDanger: Color(0xFF2A0907),
    info: Color(0xFF86BDF5),
    infoSoft: Color(0xFF152B42),
    disabledBg: Color(0xFF20232A),
    disabledText: Color(0xFF7A8190),
    scrim: Color(0xA3000000),
    press: Color(0x1FFFFFFF),
    gradPrimary: <Color>[Color(0xFF1A4FD8), Color(0xFF2F6BF0)],
    gradSoft: <Color>[Color(0xFF14213D), Color(0xFF1B2B52)],
    gradHero: <Color>[Color(0xFF0E1424), Color(0xFF11204A), Color(0xFF2358D6)],
    gradHeroAdmin: <Color>[
      Color(0xFF080A10),
      Color(0xFF0C1530),
      Color(0xFF1B46B8),
    ],
    gradProgress: <Color>[Color(0xFF2F6BF0), Color(0xFF7BA8FF)],
    heroMid: 0.5,
    glow: Color(0x612F6BF0),
    glowBlur: 24,
    onHeroChip: Color(0x29FFFFFF),
    logoA: Color(0xFF1A4FD8),
    logoB: Color(0xFF4C86FF),
    shadowLg: BoxShadow(
      color: Color(0xA6000000),
      blurRadius: 30,
      offset: Offset(0, 10),
    ),
  );

  /// The glow token as a shadow, for gradient items that are enabled.
  BoxShadow get glowShadow =>
      BoxShadow(color: glow, blurRadius: glowBlur, offset: const Offset(0, 8));

  /// Card look: soft shadow in light mode, 1 px border in dark mode.
  BoxDecoration card({double radius = 20, Color? color}) => BoxDecoration(
    color: color ?? surface,
    borderRadius: BorderRadius.circular(radius),
    border: isDark ? Border.all(color: border) : null,
    boxShadow: isDark
        ? null
        : const <BoxShadow>[
            BoxShadow(
              color: Color(0x0F0E1730),
              blurRadius: 2,
              offset: Offset(0, 1),
            ),
            BoxShadow(
              color: Color(0x0D0E1730),
              blurRadius: 16,
              offset: Offset(0, 6),
            ),
          ],
  );

  /// 135deg brand gradient (buttons, avatars, active nav, icon tiles).
  LinearGradient get grad => LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: gradPrimary,
  );

  /// 135deg soft gradient (tonal buttons, "needs review" card).
  LinearGradient get soft => LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: gradSoft,
  );

  @override
  AppColors copyWith() => this;

  @override
  AppColors lerp(AppColors? other, double t) =>
      t < 0.5 ? this : (other ?? this);
}

extension AppColorsX on BuildContext {
  AppColors get pal => Theme.of(this).extension<AppColors>()!;
}
