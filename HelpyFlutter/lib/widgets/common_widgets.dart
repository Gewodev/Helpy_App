import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

/// Max content width so layouts don't stretch on tablets / landscape.
const double kMaxContentWidth = 560;

/// Centers content and limits its width. Use as the body of every screen.
class ResponsiveBody extends StatelessWidget {
  final Widget child;
  const ResponsiveBody({super.key, required this.child});

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.topCenter,
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: kMaxContentWidth),
      child: child,
    ),
  );
}

/// Scrollable page that still lets content push a bottom element down when
/// there is room (no overflow on small screens / keyboard open / landscape).
class FillScroll extends StatelessWidget {
  final Widget child;
  final EdgeInsets padding;
  const FillScroll({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(24),
  });

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, c) => SingleChildScrollView(
      padding: padding,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          minHeight: math.max(0, c.maxHeight - padding.vertical),
        ),
        child: IntrinsicHeight(child: child),
      ),
    ),
  );
}

/// Subtle tactile scale feedback that never blocks child tap handlers.
class TactileTap extends StatefulWidget {
  const TactileTap({super.key, required this.child, this.enabled = true});

  final Widget child;
  final bool enabled;

  @override
  State<TactileTap> createState() => _TactileTapState();
}

class _TactileTapState extends State<TactileTap> {
  bool _pressed = false;

  void _setPressed(bool value) {
    if (!widget.enabled || _pressed == value) return;
    setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) => Listener(
    behavior: HitTestBehavior.translucent,
    onPointerDown: (_) => _setPressed(true),
    onPointerUp: (_) => _setPressed(false),
    onPointerCancel: (_) => _setPressed(false),
    child: AnimatedScale(
      scale: widget.enabled && _pressed ? 0.982 : 1.0,
      duration: const Duration(milliseconds: 110),
      curve: Curves.easeOutCubic,
      child: widget.child,
    ),
  );
}

/// Elevated-flat card with hairline border and Helpy rounded corners.
class AppCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final Color? color;
  final Color? borderColor;
  final double borderRadius;
  final bool elevated;

  const AppCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.onTap,
    this.color,
    this.borderColor,
    this.borderRadius = 20,
    this.elevated = false,
  });

  @override
  Widget build(BuildContext context) {
    final c = HelpyTokens.of(context);
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(borderRadius),
      side: BorderSide(color: borderColor ?? c.border),
    );
    final card = Material(
      color: color ?? c.surface,
      shape: shape,
      clipBehavior: Clip.antiAlias,
      child: onTap == null
          ? Padding(padding: padding, child: child)
          : InkWell(
              onTap: onTap,
              child: Padding(padding: padding, child: child),
            ),
    );
    return onTap == null ? card : TactileTap(child: card);
  }
}

/// Architectural Apple flat inset container with crisp hairline borders (zero gradients).
class BezelCard extends StatelessWidget {
  const BezelCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(18),
    this.color,
    this.outerColor,
    this.outerBorderColor,
    this.innerBorderColor,
    this.outerRadius = 24,
    this.onTap,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color? color;
  final Color? outerColor;
  final Color? outerBorderColor;
  final Color? innerBorderColor;
  final double outerRadius;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = HelpyTokens.of(context);
    final innerRadius = math.max(8.0, outerRadius - 4);
    final coreShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(innerRadius),
      side: BorderSide(color: innerBorderColor ?? c.border),
    );
    final innerBody = Padding(padding: padding, child: child);
    final core = Material(
      color: color ?? c.surface,
      shape: coreShape,
      clipBehavior: Clip.antiAlias,
      child: onTap == null
          ? innerBody
          : InkWell(onTap: onTap, child: innerBody),
    );
    final framed = DecoratedBox(
      decoration: BoxDecoration(
        color: outerColor ?? c.bezelOuter,
        borderRadius: BorderRadius.circular(outerRadius),
        border: Border.all(color: outerBorderColor ?? c.border),
      ),
      child: Padding(padding: const EdgeInsets.all(4), child: core),
    );
    return onTap == null ? framed : TactileTap(child: framed);
  }
}

/// Executive pill CTA with Button-in-Button trailing circular icon disc.
class ActionPillButton extends StatelessWidget {
  const ActionPillButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon = Icons.arrow_forward_rounded,
    this.busy = false,
    this.backgroundColor,
    this.foregroundColor,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData icon;
  final bool busy;
  final Color? backgroundColor;
  final Color? foregroundColor;

  @override
  Widget build(BuildContext context) {
    final c = HelpyTokens.of(context);
    final disabled = onPressed == null;
    final bgColor = disabled
        ? c.ink.withValues(alpha: 0.14)
        : (backgroundColor ?? c.accent);
    final fgColor = disabled ? c.inkFaint : (foregroundColor ?? c.onAccent);

    return TactileTap(
      enabled: !disabled,
      child: Material(
        color: bgColor,
        shape: const StadiumBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: busy ? null : onPressed,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 54),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(22, 10, 10, 10),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      label,
                      style: TextStyle(
                        fontFamily: 'Manrope',
                        fontSize: 15.5,
                        fontWeight: FontWeight.w700,
                        color: fgColor,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      color: fgColor.withValues(alpha: 0.14),
                      shape: BoxShape.circle,
                    ),
                    child: SizedBox.square(
                      dimension: 34,
                      child: Center(
                        child: busy
                            ? SizedBox.square(
                                dimension: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: fgColor,
                                ),
                              )
                            : Icon(icon, size: 18, color: fgColor),
                      ),
                    ),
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

/// Consistent editorial section header with optional count or trailing action.
class SectionHeader extends StatelessWidget {
  const SectionHeader(this.title, {super.key, this.trailing, this.action});

  final String title;
  final String? trailing;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Row(
      children: [
        Expanded(child: Text(title, style: t.headlineSmall)),
        if (action case final widget?)
          widget
        else if (trailing case final label?)
          Text(
            label,
            style: t.bodyMedium?.copyWith(
              fontWeight: FontWeight.w600,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
      ],
    );
  }
}

/// Clean hairline-separated grouped container adhering to Helpy card tokens.
class GroupedSurface extends StatelessWidget {
  const GroupedSurface({
    super.key,
    required this.children,
    this.color,
    this.borderColor,
    this.borderRadius = 20,
    this.elevated = false,
  });

  final List<Widget> children;
  final Color? color;
  final Color? borderColor;
  final double borderRadius;
  final bool elevated;

  @override
  Widget build(BuildContext context) {
    final c = HelpyTokens.of(context);
    return AppCard(
      color: color ?? c.surface,
      borderColor: borderColor ?? c.border,
      borderRadius: borderRadius,
      elevated: elevated,
      padding: EdgeInsets.zero,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0)
              Divider(
                height: 1,
                indent: 16,
                endIndent: 16,
                color: c.border.withValues(alpha: 0.75),
              ),
            children[i],
          ],
        ],
      ),
    );
  }
}

class PageTitle extends StatelessWidget {
  final String title;
  final String? subtitle;
  final Widget? trailing;
  const PageTitle(this.title, {super.key, this.subtitle, this.trailing});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: t.headlineLarge),
              if (subtitle != null) ...[
                const SizedBox(height: 3),
                Text(subtitle!, style: t.bodyMedium),
              ],
            ],
          ),
        ),
        ?trailing,
      ],
    );
  }
}

void showToast(BuildContext context, String message, {bool error = false}) {
  final c = HelpyTokens.of(context);
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: TextStyle(color: error ? Colors.white : c.onAccent),
        ),
        backgroundColor: error ? c.danger : c.accent,
        duration: const Duration(seconds: 3),
      ),
    );
}

/// Transparent sculptural interlocking Helpy monogram, preserving two-tone depth in Dark Mode.
class LogoMark extends StatelessWidget {
  final double size;
  const LogoMark({super.key, this.size = 48});

  static const _darkInvertMatrix = ColorFilter.matrix(<double>[
    -1,
    0,
    0,
    0,
    265,
    0,
    -1,
    0,
    0,
    267,
    0,
    0,
    -1,
    0,
    272,
    0,
    0,
    0,
    1,
    0,
  ]);

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final img = Image.asset(
      'assets/helpy-mark.png',
      width: size,
      height: size,
      filterQuality: FilterQuality.high,
      excludeFromSemantics: true,
    );
    if (!isDark) return img;
    return ColorFiltered(colorFilter: _darkInvertMatrix, child: img);
  }
}

/// Sculptural Helpy brand lockup pairing our interlocking monogram with crisp Manrope typography.
class HelpyLogotype extends StatelessWidget {
  final double height;
  const HelpyLogotype({super.key, this.height = 24});

  @override
  Widget build(BuildContext context) {
    final c = HelpyTokens.of(context);
    return Semantics(
      label: 'Helpy',
      child: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerLeft,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            LogoMark(size: height * 1.15),
            const SizedBox(width: 8),
            Text(
              'Helpy',
              style: TextStyle(
                fontFamily: 'Manrope',
                fontSize: height * 0.88,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.7,
                height: 1.0,
                color: c.ink,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Sculptural compact monogram emblem matching the Apple Graphite identity.
class HelpySmileMark extends StatelessWidget {
  const HelpySmileMark({super.key, this.size = 22, this.color});

  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) => LogoMark(size: size);
}

/// Minimalist Apple-crafted meat / chicken drumstick protein icon.
class ProteinMeatIcon extends StatelessWidget {
  const ProteinMeatIcon({super.key, this.size = 18, this.color});

  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final tint = color ?? HelpyTokens.of(context).protein;
    return SizedBox.square(
      dimension: size,
      child: CustomPaint(painter: _ProteinDrumstickPainter(tint)),
    );
  }
}

class _ProteinDrumstickPainter extends CustomPainter {
  const _ProteinDrumstickPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final s = math.min(size.width, size.height);
    final fill = Paint()
      ..color = color
      ..style = PaintingStyle.fill;
    final boneFill = Paint()
      ..color = color.withValues(alpha: 0.72)
      ..style = PaintingStyle.fill;
    final boneStroke = Paint()
      ..color = color.withValues(alpha: 0.72)
      ..strokeWidth = s * 0.14
      ..strokeCap = StrokeCap.round;

    // Clean short bone stem + crisp double condyle ends bottom-left.
    canvas.drawLine(
      Offset(s * 0.43, s * 0.57),
      Offset(s * 0.23, s * 0.77),
      boneStroke,
    );
    canvas.drawCircle(Offset(s * 0.18, s * 0.74), s * 0.085, boneFill);
    canvas.drawCircle(Offset(s * 0.26, s * 0.82), s * 0.085, boneFill);

    // Tapered minimal drumstick meat silhouette angled cleanly top-right.
    final meat = Path()
      ..moveTo(s * 0.38, s * 0.54)
      ..cubicTo(s * 0.27, s * 0.39, s * 0.39, s * 0.14, s * 0.65, s * 0.14)
      ..cubicTo(s * 0.83, s * 0.14, s * 0.90, s * 0.29, s * 0.84, s * 0.48)
      ..cubicTo(s * 0.77, s * 0.65, s * 0.53, s * 0.70, s * 0.38, s * 0.54)
      ..close();
    canvas.drawPath(meat, fill);

    // Subtle Apple-style highlight crescent for legibility at 14-22 dp.
    final sheen = Paint()
      ..color = Colors.white.withValues(alpha: 0.48)
      ..style = PaintingStyle.stroke
      ..strokeWidth = s * 0.075
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(
      Rect.fromLTWH(s * 0.48, s * 0.21, s * 0.28, s * 0.24),
      -math.pi * 0.82,
      math.pi * 0.48,
      false,
      sheen,
    );
  }

  @override
  bool shouldRepaint(covariant _ProteinDrumstickPainter oldDelegate) =>
      oldDelegate.color != color;
}

/// Animated circular progress ring with rounded stroke caps.
class CircularProgressRing extends StatelessWidget {
  const CircularProgressRing({
    super.key,
    required this.progress,
    required this.size,
    required this.strokeWidth,
    required this.color,
    this.trackColor,
    this.child,
    this.semanticsLabel,
  });

  final double progress;
  final double size;
  final double strokeWidth;
  final Color color;
  final Color? trackColor;
  final Widget? child;
  final String? semanticsLabel;

  @override
  Widget build(BuildContext context) {
    final c = HelpyTokens.of(context);
    final clamped = progress.isFinite ? progress.clamp(0.0, 1.0) : 0.0;
    return Semantics(
      label: semanticsLabel,
      value: '${(clamped * 100).round()}%',
      child: SizedBox(
        width: size,
        height: size,
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: clamped, end: clamped),
          duration: const Duration(milliseconds: 360),
          curve: Curves.easeOutQuart,
          builder: (context, animatedProgress, childWidget) => CustomPaint(
            painter: _RingPainter(
              progress: animatedProgress,
              strokeWidth: strokeWidth,
              color: color,
              trackColor: trackColor ?? c.tint,
            ),
            child: Center(child: childWidget),
          ),
          child: child,
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  const _RingPainter({
    required this.progress,
    required this.strokeWidth,
    required this.color,
    required this.trackColor,
  });

  final double progress;
  final double strokeWidth;
  final Color color;
  final Color trackColor;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (math.min(size.width, size.height) - strokeWidth) / 2;
    if (radius <= 0) return;
    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;
    canvas.drawCircle(center, radius, trackPaint);

    if (progress <= 0) return;
    final sweep = 2 * math.pi * progress;
    final progressPaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      sweep,
      false,
      progressPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _RingPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.strokeWidth != strokeWidth ||
      oldDelegate.color != color ||
      oldDelegate.trackColor != trackColor;
}

class PillBadge extends StatelessWidget {
  const PillBadge({
    super.key,
    required this.label,
    this.icon,
    this.background,
    this.foreground,
    this.borderColor,
  });

  final String label;
  final IconData? icon;
  final Color? background;
  final Color? foreground;
  final Color? borderColor;

  @override
  Widget build(BuildContext context) {
    final c = HelpyTokens.of(context);
    final fg = foreground ?? c.ink;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: background ?? c.tint,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: borderColor ?? c.border),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4.5),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 13.5, color: fg),
              const SizedBox(width: 4),
            ],
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: fg,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

const kSpanishMonths = [
  'enero',
  'febrero',
  'marzo',
  'abril',
  'mayo',
  'junio',
  'julio',
  'agosto',
  'septiembre',
  'octubre',
  'noviembre',
  'diciembre',
];

bool isSameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

String formatHourMinute(DateTime time) =>
    '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
