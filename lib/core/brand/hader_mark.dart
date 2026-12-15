import 'package:flutter/material.dart';

import '../localization/app_strings.dart';
import '../theme/app_colors.dart';

// From the Hader brand pack (docs/design/hader-pack). Geometry and timings are
// copied as-is; only colors (app tokens) and the name (AppStrings) differ.

/// Hader (حاضر) presence-dot mark. Geometry is a 96x96 canvas, identical to
/// assets/logo/hader-mark-navy.svg. Do NOT edit the numbers; change only colors.
class HaderMarkPainter extends CustomPainter {
  HaderMarkPainter({
    required this.color,
    this.bodyProgress = 1, // 0..1 person circle (scale + fade)
    this.dotProgress = 1, // 0..1 presence dot (elastic pop, can overshoot)
    this.pulseProgress = 0, // 0..1 one-time ring around the dot
  });

  final Color color;
  final double bodyProgress;
  final double dotProgress;
  final double pulseProgress;

  static const Offset _dot = Offset(61, 61);

  static Path bodyPath() => Path()
    ..moveTo(60.85, 49.5)
    ..arcToPoint(
      const Offset(49.5, 60.85),
      radius: const Radius.circular(19),
      largeArc: true,
      clockwise: false,
    )
    ..arcToPoint(
      const Offset(60.85, 49.5),
      radius: const Radius.circular(11.5),
      clockwise: true,
    )
    ..close();

  @override
  void paint(Canvas canvas, Size size) {
    final double s = size.width / 96;
    canvas.save();
    canvas.scale(s);

    // Person circle with the bite, scales about its own centre (43,43).
    final double b = bodyProgress.clamp(0.0, 1.0);
    canvas.save();
    canvas.translate(43, 43);
    canvas.scale(0.8 + 0.2 * b);
    canvas.translate(-43, -43);
    canvas.drawPath(
      bodyPath(),
      Paint()
        ..color = color.withValues(alpha: color.a * b)
        ..isAntiAlias = true,
    );
    canvas.restore();

    // Presence dot.
    if (dotProgress > 0) {
      canvas.drawCircle(
        _dot,
        5.5 * dotProgress.clamp(0.0, 1.4),
        Paint()
          ..color = color
          ..isAntiAlias = true,
      );
    }
    // Soft pulse (one time).
    if (pulseProgress > 0 && pulseProgress < 1) {
      canvas.drawCircle(
        _dot,
        5.5 + 9 * pulseProgress,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = color.withValues(alpha: 0.35 * (1 - pulseProgress)),
      );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(HaderMarkPainter o) =>
      o.color != color ||
      o.bodyProgress != bodyProgress ||
      o.dotProgress != dotProgress ||
      o.pulseProgress != pulseProgress;
}

/// Static mark. [size] is the 96-unit canvas.
class HaderMark extends StatelessWidget {
  const HaderMark({super.key, this.size = 48, this.color = AppColors.onGrad});
  final double size;
  final Color color;
  @override
  Widget build(BuildContext context) => Semantics(
    label: AppStrings.appName,
    image: true,
    child: CustomPaint(
      size: Size.square(size),
      painter: HaderMarkPainter(color: color),
    ),
  );
}

/// Rounded gradient tile (96x96, radius 26 => radius = size * 26/96).
class HaderTile extends StatelessWidget {
  const HaderTile({super.key, this.size = 96, this.white = false, this.shadow});
  final double size;
  final bool white; // true = white tile, navy mark
  final BoxShadow? shadow; // app addition: the hero logo shadow token
  @override
  Widget build(BuildContext context) {
    final AppColors p = context.pal;
    final double r = size * 26 / 96;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(r),
        color: white ? AppColors.onHero : null,
        boxShadow: shadow == null ? null : <BoxShadow>[shadow!],
        gradient: white
            ? null
            : LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: <Color>[p.logoA, p.logoB],
              ),
      ),
      child: HaderMark(
        size: size,
        color: white ? AppColors.heroInk : AppColors.onGrad,
      ),
    );
  }
}

/// Splash: body 0-400ms, dot pop 350-800ms (elastic), pulse 800-1400ms, name
/// fades up.
class HaderSplash extends StatefulWidget {
  const HaderSplash({
    super.key,
    this.onDone,
    required this.name,
    required this.nameAr,
  });
  final VoidCallback? onDone;
  final String name, nameAr;
  @override
  State<HaderSplash> createState() => _HaderSplashState();
}

class _HaderSplashState extends State<HaderSplash>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1500),
  );

  double _seg(double a, double b, Curve cv) =>
      cv.transform(((_c.value * 1500 - a) / (b - a)).clamp(0.0, 1.0));

  @override
  void initState() {
    super.initState();
    _c.forward().whenComplete(() => widget.onDone?.call());
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Respect "remove animations": show the final frame at once.
    final bool reduce = MediaQuery.of(context).disableAnimations;
    if (reduce && !_c.isCompleted) {
      _c.value = 1;
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => widget.onDone?.call(),
      );
    }
    final AppColors p = context.pal;
    return AnimatedBuilder(
      animation: _c,
      builder: (_, _) {
        final double nameT = _seg(900, 1300, Curves.easeOut);
        return Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: p.gradHero,
            ),
          ),
          alignment: Alignment.center,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              SizedBox(
                width: 120,
                height: 120,
                child: CustomPaint(
                  painter: HaderMarkPainter(
                    color: AppColors.onHero,
                    bodyProgress: _seg(0, 400, Curves.easeOutCubic),
                    dotProgress: _seg(350, 800, Curves.elasticOut),
                    pulseProgress: _seg(800, 1400, Curves.easeOut),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Opacity(
                opacity: nameT,
                child: Transform.translate(
                  offset: Offset(0, 8 * (1 - nameT)),
                  child: Column(
                    children: <Widget>[
                      Text(
                        widget.nameAr,
                        style: const TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.w700,
                          color: AppColors.onHero,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        widget.name,
                        style: const TextStyle(
                          fontSize: 16,
                          letterSpacing: 1.2,
                          color: AppColors.onHero2,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
