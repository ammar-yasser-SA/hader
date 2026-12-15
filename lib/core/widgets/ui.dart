import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/app_colors.dart';

/// Shared building blocks of the redesign (docs/design, "Components" boards).

enum Tone { neutral, primary, success, warning, danger, info }

extension ToneColors on AppColors {
  Color fg(Tone t) => switch (t) {
    Tone.neutral => textSecondary,
    Tone.primary => onPrimarySoft,
    Tone.success => success,
    Tone.warning => warning,
    Tone.danger => danger,
    Tone.info => info,
  };

  Color bg(Tone t) => switch (t) {
    Tone.neutral => surfaceAlt,
    Tone.primary => primarySoft,
    Tone.success => successSoft,
    Tone.warning => warningSoft,
    Tone.danger => dangerSoft,
    Tone.info => infoSoft,
  };
}

const EdgeInsets kScreenPadding = EdgeInsets.symmetric(horizontal: 20);

/// White (or charcoal) rounded surface.
class AppCard extends StatelessWidget {
  const AppCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.color,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color? color;

  @override
  Widget build(BuildContext context) => Container(
    padding: padding,
    decoration: context.pal.card(color: color),
    child: child,
  );
}

/// filled = grad + glow; danger = red outline (Reject); dangerSolid = red fill
/// (destructive confirm); white / whiteOutline sit on the hero.
enum ButtonKind {
  filled,
  tonal,
  outline,
  danger,
  dangerSolid,
  white,
  whiteOutline,
}

/// Pill button: filled uses the brand gradient; every kind has a loading state.
class AppButton extends StatelessWidget {
  const AppButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.kind = ButtonKind.filled,
    this.loading = false,
    this.height = 52,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final ButtonKind kind;
  final bool loading;
  final double height;

  @override
  Widget build(BuildContext context) {
    final AppColors p = context.pal;
    final bool enabled = onPressed != null && !loading;
    final (
      Color fg,
      List<Color>? grad,
      Color? bg,
      Color? side,
    ) = switch (kind) {
      _ when onPressed == null && !loading => (
        p.disabledText,
        null,
        p.disabledBg,
        kind == ButtonKind.outline || kind == ButtonKind.danger
            ? p.border
            : null,
      ),
      ButtonKind.filled => (AppColors.onGrad, p.gradPrimary, null, null),
      ButtonKind.tonal => (p.onPrimarySoft, p.gradSoft, null, null),
      ButtonKind.outline => (p.textPrimary, null, p.surface, p.border),
      ButtonKind.danger => (p.danger, null, p.surface, p.danger),
      ButtonKind.dangerSolid => (p.onDanger, null, p.danger, null),
      ButtonKind.white => (AppColors.heroInk, null, AppColors.onHero, null),
      ButtonKind.whiteOutline => (
        AppColors.onHero,
        null,
        p.onHeroChip,
        AppColors.heroBorder,
      ),
    };
    final Widget content = Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: <Widget>[
        if (loading)
          SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(strokeWidth: 2.2, color: fg),
          )
        else if (icon != null)
          Icon(icon, size: 20, color: fg),
        if (loading || icon != null) const SizedBox(width: 8),
        Flexible(
          // Shrink long labels (Arabic) a little instead of cutting them.
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              label,
              maxLines: 1,
              style: TextStyle(
                color: fg,
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
      ],
    );
    return Semantics(
      button: true,
      enabled: enabled,
      child: Container(
        constraints: BoxConstraints(minHeight: height),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(999),
          color: bg,
          gradient: grad == null
              ? null
              : LinearGradient(
                  colors: grad,
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
          border: side == null ? null : Border.all(color: side, width: 1.2),
          boxShadow: !enabled
              ? null
              : switch (kind) {
                  ButtonKind.filled => <BoxShadow>[p.glowShadow],
                  ButtonKind.white => const <BoxShadow>[AppColors.onHeroShadow],
                  _ => null,
                },
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: BorderRadius.circular(999),
            onTap: enabled ? onPressed : null,
            // Gradient items darken by black 20%; flat ones use "press".
            overlayColor: WidgetStatePropertyAll<Color>(
              grad != null && kind == ButtonKind.filled
                  ? AppColors.gradPressed
                  : p.press,
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18),
              child: Center(child: content),
            ),
          ),
        ),
      ),
    );
  }
}

/// Small status pill: always icon + word, never color alone.
class StatusBadge extends StatelessWidget {
  const StatusBadge({
    super.key,
    required this.label,
    required this.icon,
    this.tone = Tone.neutral,
  });

  final String label;
  final IconData icon;
  final Tone tone;

  @override
  Widget build(BuildContext context) {
    final AppColors p = context.pal;
    final Color fg = tone == Tone.neutral ? p.textPrimary : p.fg(tone);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: p.bg(tone),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(icon, size: 14, color: fg),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              color: fg,
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

/// Error / success / warning / info message: icon, bold title, one line of help.
class MessageBanner extends StatelessWidget {
  const MessageBanner({
    super.key,
    required this.tone,
    required this.title,
    this.body,
    this.icon,
    this.actionLabel,
    this.onAction,
  });

  final Tone tone;
  final String title;
  final String? body;
  final IconData? icon;
  final String? actionLabel;
  final VoidCallback? onAction;

  static IconData iconFor(Tone t) => switch (t) {
    Tone.danger => Icons.cancel_outlined,
    Tone.success => Icons.check_circle_outline_rounded,
    Tone.warning => Icons.warning_amber_rounded,
    _ => Icons.info_outline_rounded,
  };

  @override
  Widget build(BuildContext context) {
    final AppColors p = context.pal;
    final Color fg = tone == Tone.danger ? p.danger : p.textPrimary;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(
        color: p.bg(tone),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(icon ?? iconFor(tone), size: 20, color: p.fg(tone)),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  title,
                  style: TextStyle(
                    color: fg,
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (body != null) ...<Widget>[
                  const SizedBox(height: 2),
                  Text(
                    body!,
                    style: TextStyle(color: p.textPrimary, fontSize: 13.5),
                  ),
                ],
                if (actionLabel != null)
                  Align(
                    alignment: AlignmentDirectional.center,
                    child: TextButton(
                      onPressed: onAction,
                      child: Text(actionLabel!),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Floating message at the bottom of the screen, same look as [MessageBanner].
void showAppSnack(
  BuildContext context, {
  required Tone tone,
  required String title,
  String? body,
}) {
  final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
  messenger.hideCurrentSnackBar();
  messenger.showSnackBar(
    SnackBar(
      elevation: 0,
      backgroundColor: Colors.transparent,
      padding: EdgeInsets.zero,
      duration: const Duration(seconds: 3),
      content: Material(
        elevation: 6,
        borderRadius: BorderRadius.circular(14),
        color: context.pal.surface,
        child: MessageBanner(tone: tone, title: title, body: body),
      ),
    ),
  );
}

/// Count tile: icon chip, word, big number. Only errors use a red tile.
class StatTile extends StatelessWidget {
  const StatTile({
    super.key,
    required this.label,
    required this.value,
    required this.icon,
    this.tone = Tone.neutral,
    this.highlight = false,
  });

  final String label;
  final String value;
  final IconData icon;
  final Tone tone;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    final AppColors p = context.pal;
    final Color fg = highlight ? p.fg(tone) : p.textPrimary;
    return Semantics(
      label: '$label $value',
      excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 10),
        decoration: BoxDecoration(
          color: highlight ? p.bg(tone) : p.surfaceAlt,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Container(
              width: 28,
              height: 28,
              decoration: BoxDecoration(
                color: p.surface,
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 16, color: fg),
            ),
            const SizedBox(height: 8),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: fg,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              value,
              style: TextStyle(
                color: fg,
                fontSize: 26,
                fontWeight: FontWeight.w700,
                height: 1.1,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Row of equal [StatTile]s.
class StatRow extends StatelessWidget {
  const StatRow({super.key, required this.tiles});

  final List<StatTile> tiles;

  @override
  Widget build(BuildContext context) => Row(
    children: <Widget>[
      for (int i = 0; i < tiles.length; i++) ...<Widget>[
        if (i > 0) const SizedBox(width: 10),
        Expanded(child: tiles[i]),
      ],
    ],
  );
}

/// Hero header (spec section 4): 150 degree gradient, bottom radius 36,
/// two decor circles that mirror in RTL.
class HeroBox extends StatelessWidget {
  const HeroBox({
    super.key,
    required this.child,
    this.admin = false,
    this.radius = const BorderRadius.vertical(bottom: Radius.circular(36)),
    this.padding = const EdgeInsets.fromLTRB(24, 16, 24, 24),
  });

  final Widget child;
  final bool admin;
  final BorderRadius radius;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final AppColors p = context.pal;
    // White status bar icons while a dark hero sits under them.
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: ClipRRect(
        borderRadius: radius,
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              // CSS 150deg.
              begin: const Alignment(-0.5, -0.866),
              end: const Alignment(0.5, 0.866),
              colors: admin ? p.gradHeroAdmin : p.gradHero,
              stops: <double>[0, p.heroMid, 1],
            ),
          ),
          child: Stack(
            children: <Widget>[
              PositionedDirectional(
                top: -70,
                end: -50,
                child: _circle(210, AppColors.heroDecor1),
              ),
              PositionedDirectional(
                bottom: -90,
                start: -60,
                child: _circle(190, AppColors.heroDecor2),
              ),
              Padding(padding: padding, child: child),
            ],
          ),
        ),
      ),
    );
  }

  Widget _circle(double size, Color color) => IgnorePointer(
    child: ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(shape: BoxShape.circle, color: color),
      ),
    ),
  );
}

/// Round 48 px icon button for use on the hero.
class HeroIconButton extends StatelessWidget {
  const HeroIconButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: tooltip,
    onPressed: onPressed,
    icon: Icon(icon),
    color: AppColors.onHero,
    iconSize: 22,
    style: IconButton.styleFrom(
      minimumSize: const Size(48, 48),
      backgroundColor: context.pal.onHeroChip,
    ),
  );
}

/// Gradient circle with the first letter of a name.
class InitialAvatar extends StatelessWidget {
  const InitialAvatar({
    super.key,
    required this.name,
    this.size = 44,
    this.onHero = false,
  });

  final String name;
  final double size;
  final bool onHero;

  @override
  Widget build(BuildContext context) {
    final AppColors p = context.pal;
    final String letter = name.trim().isEmpty
        ? '?'
        : name.trim().substring(0, 1).toUpperCase();
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: onHero ? null : p.grad,
          color: onHero ? p.onHeroChip : null,
          border: onHero
              ? Border.all(color: AppColors.onHero2, width: 2)
              : null,
        ),
        child: Text(
          letter,
          style: TextStyle(
            color: AppColors.onGrad,
            fontSize: size * 0.42,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

/// Label above a 56 px field, error shown as icon + words.
class LabeledField extends StatelessWidget {
  const LabeledField({
    super.key,
    this.label,
    required this.controller,
    this.hint,
    this.icon,
    this.errorText,
    this.helper,
    this.keyboardType,
    this.textInputAction,
    this.obscure = false,
    this.onToggleObscure,
    this.maxLines = 1,
    this.maxLength,
    this.onChanged,
    this.onSubmitted,
    this.autofillHints,
  });

  final String? label;
  final TextEditingController controller;
  final String? hint;
  final IconData? icon;
  final String? errorText;
  final String? helper;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final bool obscure;
  final VoidCallback? onToggleObscure;
  final int maxLines;
  final int? maxLength;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final Iterable<String>? autofillHints;

  @override
  Widget build(BuildContext context) {
    final AppColors p = context.pal;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        if (label != null) ...<Widget>[
          Text(
            label!,
            style: TextStyle(
              color: p.textPrimary,
              fontSize: 13.5,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 6),
        ],
        TextField(
          controller: controller,
          keyboardType: keyboardType,
          textInputAction: textInputAction,
          obscureText: obscure,
          maxLines: maxLines,
          minLines: maxLines > 1 ? maxLines : null,
          maxLength: maxLength,
          onChanged: onChanged,
          onSubmitted: onSubmitted,
          autofillHints: autofillHints,
          decoration: InputDecoration(
            hintText: hint,
            prefixIcon: icon == null
                ? null
                : Icon(
                    icon,
                    size: 20,
                    color: errorText == null ? null : p.danger,
                  ),
            errorText: errorText == null ? null : '',
            errorStyle: const TextStyle(height: 0, fontSize: 0),
            suffixIcon: onToggleObscure == null
                ? null
                : IconButton(
                    tooltip: obscure ? 'Show' : 'Hide',
                    onPressed: onToggleObscure,
                    icon: Icon(
                      obscure
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined,
                    ),
                  ),
          ),
        ),
        if (errorText != null)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Row(
              children: <Widget>[
                Icon(Icons.warning_amber_rounded, size: 16, color: p.danger),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    errorText!,
                    style: TextStyle(
                      color: p.danger,
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          )
        else if (helper != null)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(
              helper!,
              style: TextStyle(color: p.textSecondary, fontSize: 12.5),
            ),
          ),
      ],
    );
  }
}

/// App dialog: optional icon tile, title, subtitle, body and actions.
Future<T?> showAppDialog<T>(
  BuildContext context, {
  required WidgetBuilder builder,
  bool dismissible = true,
}) {
  return showDialog<T>(
    context: context,
    barrierDismissible: dismissible,
    builder: (BuildContext ctx) => Directionality(
      textDirection: Directionality.of(context),
      child: builder(ctx),
    ),
  );
}

class AppDialogFrame extends StatelessWidget {
  const AppDialogFrame({
    super.key,
    required this.title,
    required this.actions,
    this.icon,
    this.subtitle,
    this.body,
  });

  final IconData? icon;
  final String title;
  final String? subtitle;
  final Widget? body;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final AppColors p = context.pal;
    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 24, 24, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                if (icon != null) ...<Widget>[
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(14),
                      gradient: p.grad,
                      boxShadow: <BoxShadow>[p.glowShadow],
                    ),
                    child: Icon(icon, color: AppColors.onGrad, size: 22),
                  ),
                  const SizedBox(width: 12),
                ],
                Expanded(
                  child: Text(
                    title,
                    style: TextStyle(
                      color: p.textPrimary,
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            if (subtitle != null) ...<Widget>[
              const SizedBox(height: 8),
              Text(
                subtitle!,
                style: TextStyle(color: p.textSecondary, fontSize: 14.5),
              ),
            ],
            if (body != null) ...<Widget>[const SizedBox(height: 16), body!],
            const SizedBox(height: 12),
            Wrap(
              alignment: WrapAlignment.end,
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: actions,
            ),
          ],
        ),
      ),
    );
  }
}

/// Yes/no question in the app dialog style. [danger] turns confirm red.
Future<bool> confirmDialog(
  BuildContext context, {
  required String title,
  required String body,
  required String confirm,
  required String cancel,
  bool danger = false,
}) async {
  final bool? ok = await showAppDialog<bool>(
    context,
    builder: (BuildContext ctx) {
      return AppDialogFrame(
        title: title,
        subtitle: body,
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(cancel),
          ),
          SizedBox(
            width: 140,
            child: AppButton(
              label: confirm,
              height: 48,
              kind: danger ? ButtonKind.dangerSolid : ButtonKind.filled,
              onPressed: () => Navigator.of(ctx).pop(true),
            ),
          ),
        ],
      );
    },
  );
  return ok ?? false;
}

/// Section heading with an optional trailing widget.
class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key, this.trailing});

  final String text;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Row(
    children: <Widget>[
      Expanded(
        child: Text(
          text,
          style: TextStyle(
            color: context.pal.textPrimary,
            fontSize: 17,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      ?trailing,
    ],
  );
}

/// Centered empty state with an icon circle.
class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.body,
  });

  final IconData icon;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final AppColors p = context.pal;
    return AppCard(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
      child: Column(
        children: <Widget>[
          Container(
            width: 60,
            height: 60,
            decoration: BoxDecoration(
              color: p.primarySoft,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: p.primary, size: 28),
          ),
          const SizedBox(height: 12),
          Text(
            title,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: p.textPrimary,
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            body,
            textAlign: TextAlign.center,
            style: TextStyle(color: p.textSecondary, fontSize: 14),
          ),
        ],
      ),
    );
  }
}
