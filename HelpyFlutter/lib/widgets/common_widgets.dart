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
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final disabled = onPressed == null;
    final bgColor = disabled
        ? c.ink.withValues(alpha: 0.14)
        : (backgroundColor ?? c.accent);
    final fgColor = disabled ? c.inkFaint : (foregroundColor ?? c.onAccent);

    return TactileTap(
      enabled: !disabled,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          boxShadow: [
            if (!disabled && !isDark)
              BoxShadow(
                color: bgColor.withValues(alpha: 0.12),
                blurRadius: 10,
                offset: const Offset(0, 3),
              ),
          ],
        ),
        child: Material(
          color: bgColor,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: isDark && !disabled
                ? BorderSide(color: c.border.withValues(alpha: 0.45), width: 1)
                : BorderSide.none,
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: busy ? null : onPressed,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 52),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 10, 12, 10),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          letterSpacing: -0.1,
                          color: fgColor,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    DecoratedBox(
                      decoration: BoxDecoration(
                        color: fgColor.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: SizedBox.square(
                        dimension: 32,
                        child: Center(
                          child: busy
                              ? SizedBox.square(
                                  dimension: 15,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: fgColor,
                                  ),
                                )
                              : Icon(icon, size: 17, color: fgColor),
                        ),
                      ),
                    ),
                  ],
                ),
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
    final c = HelpyTokens.of(context);
    final t = Theme.of(context).textTheme;
    return Row(
      children: [
        Expanded(
          child: Text(title, style: t.headlineSmall?.copyWith(color: c.ink)),
        ),
        if (action case final widget?)
          widget
        else if (trailing case final label?)
          Text(
            label,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: c.inkSoft,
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

/// Original Helpy wordmark with its smile-shaped y.
class HelpyLogotype extends StatelessWidget {
  final double height;
  const HelpyLogotype({super.key, this.height = 24});

  @override
  Widget build(BuildContext context) {
    final c = HelpyTokens.of(context);
    return Semantics(
      label: 'Helpy',
      child: Image.asset(
        'assets/helpy-logotipo.png',
        width: height * 2,
        height: height,
        cacheWidth: (height * 6).round(),
        fit: BoxFit.contain,
        color: c.ink,
        excludeFromSemantics: true,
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

/// Crisp native protein icon.
class ProteinMeatIcon extends StatelessWidget {
  const ProteinMeatIcon({super.key, this.size = 18, this.color});

  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final tint = color ?? HelpyTokens.of(context).protein;
    return Icon(Icons.egg_alt_rounded, size: size, color: tint);
  }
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
                  fontSize: 12,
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

String formatClock12(DateTime time) {
  final h = time.hour % 12 == 0 ? 12 : time.hour % 12;
  final m = time.minute.toString().padLeft(2, '0');
  final suffix = time.hour >= 12 ? 'PM' : 'AM';
  return '$h:$m $suffix';
}

Color contrastOnColor(Color bg) =>
    bg.computeLuminance() > 0.55 ? const Color(0xFF111113) : Colors.white;

/// Minimalist Cal AI-style vector drumstick icon for Protein.
class MacroDrumstickIcon extends StatelessWidget {
  const MacroDrumstickIcon({super.key, this.size = 18, this.color = cProtein});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: size,
    child: CustomPaint(painter: _MacroDrumstickPainter(color)),
  );
}

class _MacroDrumstickPainter extends CustomPainter {
  const _MacroDrumstickPainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 24.0;
    final fill = Paint()..color = color;
    canvas.save();
    canvas.scale(s);
    // Meat bulb (angled top-right)
    final body = Path()
      ..moveTo(8.5, 11.5)
      ..cubicTo(9.0, 5.5, 15.0, 3.0, 18.8, 6.2)
      ..cubicTo(22.0, 9.0, 20.6, 15.0, 15.2, 16.0)
      ..cubicTo(12.2, 16.6, 10.6, 15.4, 9.6, 14.3)
      ..cubicTo(8.5, 13.2, 8.3, 12.6, 8.5, 11.5)
      ..close();
    canvas.drawPath(body, fill);
    // Bone shaft + dual knuckles
    final bone = Paint()
      ..color = color.withValues(alpha: 0.92)
      ..strokeWidth = 2.6
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(const Offset(10.0, 14.0), const Offset(5.6, 18.4), bone);
    canvas.drawCircle(const Offset(4.4, 17.6), 1.9, fill);
    canvas.drawCircle(const Offset(6.2, 19.6), 1.9, fill);
    // Soft highlight crescent
    final hi = Paint()
      ..color = Colors.white.withValues(alpha: 0.35)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(
      Rect.fromCircle(center: const Offset(15.2, 9.8), radius: 3.1),
      -2.2,
      1.3,
      false,
      hi,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _MacroDrumstickPainter old) =>
      old.color != color;
}

/// Minimalist Cal AI-style vector wheat ear icon for Carbs.
class MacroWheatIcon extends StatelessWidget {
  const MacroWheatIcon({super.key, this.size = 18, this.color = cCarbs});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: size,
    child: CustomPaint(painter: _MacroWheatPainter(color)),
  );
}

class _MacroWheatPainter extends CustomPainter {
  const _MacroWheatPainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 24.0;
    final fill = Paint()..color = color;
    final stem = Paint()
      ..color = color
      ..strokeWidth = 1.9
      ..strokeCap = StrokeCap.round;
    canvas.save();
    canvas.scale(s);
    canvas.drawLine(const Offset(4.5, 19.5), const Offset(18.5, 5.5), stem);
    canvas.save();
    canvas.translate(12, 12);
    canvas.rotate(-math.pi / 4);
    final offsets = [-5.2, -1.5, 2.2];
    for (final oy in offsets) {
      // Left grain
      canvas.save();
      canvas.translate(-2.7, oy);
      canvas.rotate(-0.55);
      canvas.drawOval(
        Rect.fromCenter(center: Offset.zero, width: 2.9, height: 4.8),
        fill,
      );
      canvas.restore();
      // Right grain
      canvas.save();
      canvas.translate(2.7, oy);
      canvas.rotate(0.55);
      canvas.drawOval(
        Rect.fromCenter(center: Offset.zero, width: 2.9, height: 4.8),
        fill,
      );
      canvas.restore();
    }
    // Top kernel
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(0, -8.3), width: 2.9, height: 4.6),
      fill,
    );
    canvas.restore();
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _MacroWheatPainter old) => old.color != color;
}

/// Minimalist Cal AI-style vector avocado icon for Fats.
class MacroAvocadoIcon extends StatelessWidget {
  const MacroAvocadoIcon({super.key, this.size = 18, this.color = cFat});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: size,
    child: CustomPaint(painter: _MacroAvocadoPainter(color)),
  );
}

class _MacroAvocadoPainter extends CustomPainter {
  const _MacroAvocadoPainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 24.0;
    canvas.save();
    canvas.scale(s);
    canvas.translate(12, 12.2);
    canvas.rotate(0.32);
    final outer = Path()
      ..moveTo(0, -8.6)
      ..cubicTo(4.0, -8.6, 7.6, -1.6, 7.6, 3.0)
      ..cubicTo(7.6, 7.2, 4.3, 9.6, 0, 9.6)
      ..cubicTo(-4.3, 9.6, -7.6, 7.2, -7.6, 3.0)
      ..cubicTo(-7.6, -1.6, -4.0, -8.6, 0, -8.6)
      ..close();
    canvas.drawPath(outer, Paint()..color = color);
    final flesh = Path()
      ..moveTo(0, -6.2)
      ..cubicTo(2.9, -6.2, 5.4, -1.0, 5.4, 2.7)
      ..cubicTo(5.4, 5.8, 3.1, 7.4, 0, 7.4)
      ..cubicTo(-3.1, 7.4, -5.4, 5.8, -5.4, 2.7)
      ..cubicTo(-5.4, -1.0, -2.9, -6.2, 0, -6.2)
      ..close();
    canvas.drawPath(
      flesh,
      Paint()..color = Colors.white.withValues(alpha: 0.72),
    );
    canvas.drawCircle(const Offset(0, 3.1), 2.8, Paint()..color = color);
    canvas.drawCircle(
      const Offset(-0.9, 2.2),
      0.8,
      Paint()..color = Colors.white.withValues(alpha: 0.45),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _MacroAvocadoPainter old) => old.color != color;
}

/// Crisp minimalist flame icon for Calories.
class MacroFlameIcon extends StatelessWidget {
  const MacroFlameIcon({super.key, this.size = 20, this.color});

  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final tint = color ?? HelpyTokens.of(context).ink;
    return Icon(Icons.local_fire_department_rounded, size: size, color: tint);
  }
}

/// Shared centered streak + 7-day weekday indicator pill used across tabs.
class HelpyStreakHeaderPill extends StatelessWidget {
  const HelpyStreakHeaderPill({
    super.key,
    required this.days,
    required this.activeDays,
    this.tooltip,
  });

  final int days;
  final List<bool> activeDays;
  final String? tooltip;

  static ({Color primary, Color fill, Color glow}) _flamePalette(
    int days,
    HelpyTokens c,
  ) {
    if (days >= 90) {
      return (
        primary: const Color(0xFF7C3AED),
        fill: const Color(0xFF8B5CF6),
        glow: const Color(0xFF7C3AED).withValues(alpha: 0.32),
      );
    }
    if (days >= 30) {
      return (
        primary: const Color(0xFF2563EB),
        fill: const Color(0xFF3B82F6),
        glow: const Color(0xFF2563EB).withValues(alpha: 0.30),
      );
    }
    if (days >= 7) {
      return (
        primary: const Color(0xFFEA580C),
        fill: const Color(0xFFEF4444),
        glow: const Color(0xFFEA580C).withValues(alpha: 0.22),
      );
    }
    if (days > 0) {
      return (
        primary: const Color(0xFFD97706),
        fill: const Color(0xFFF59E0B),
        glow: Colors.transparent,
      );
    }
    return (primary: c.inkFaint, fill: c.border, glow: Colors.transparent);
  }

  @override
  Widget build(BuildContext context) {
    final c = HelpyTokens.of(context);
    final palette = _flamePalette(days, c);
    final dots = List<bool>.generate(
      7,
      (i) => i < activeDays.length && activeDays[i],
    );
    final hasGlow = days >= 7;
    final content = DecoratedBox(
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: days >= 30
              ? palette.primary.withValues(alpha: 0.38)
              : c.border,
        ),
        boxShadow: hasGlow
            ? [
                BoxShadow(
                  color: palette.glow,
                  blurRadius: days >= 30 ? 10 : 6,
                  offset: const Offset(0, 1),
                ),
              ]
            : null,
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7.5),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.local_fire_department_rounded,
                size: 16,
                color: palette.primary,
              ),
              const SizedBox(width: 5),
              Text(
                '$days',
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 13.5,
                  fontWeight: FontWeight.w800,
                  color: days > 0 ? palette.primary : c.ink,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              const SizedBox(width: 11),
              for (var i = 0; i < dots.length; i++)
                AnimatedContainer(
                  duration: const Duration(milliseconds: 240),
                  curve: Curves.easeOutCubic,
                  width: 14,
                  height: 8,
                  margin: EdgeInsets.only(right: i < 6 ? 4 : 0),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(999),
                    color: dots[i] ? palette.fill : c.tint,
                    border: Border.all(
                      color: dots[i] ? palette.fill : c.border,
                      width: 0.9,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
    return Semantics(
      label: tooltip ?? 'Racha actual: $days días',
      child: tooltip == null
          ? content
          : Tooltip(message: tooltip, child: content),
    );
  }
}

/// Official-style geometric Health Connect four-color heart mark.
class HealthConnectMark extends StatelessWidget {
  const HealthConnectMark({super.key, this.size = 28});
  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: size,
      child: CustomPaint(painter: _HealthConnectMarkPainter()),
    );
  }
}

class _HealthConnectMarkPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    // Official Google Health Connect 4-color intertwined rounded heart ribbon
    // tilted at 45°, built from capsule arms with crisp over/under weave.
    final sw = s * 0.19;
    Paint ribbon(Color color) => Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = sw
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    const red = Color(0xFFEA4335);
    const yellow = Color(0xFFFBBC04);
    const green = Color(0xFF34A853);
    const blue = Color(0xFF4285F4);

    // Coordinates form a symmetric heart: two rounded top arches meeting at
    // (0.50, 0.39) descending into a clean bottom apex at (0.50, 0.80).
    final leftArch = Path()
      ..moveTo(s * 0.21, s * 0.48)
      ..arcToPoint(
        Offset(s * 0.42, s * 0.26),
        radius: Radius.circular(s * 0.155),
        clockwise: true,
      )
      ..lineTo(s * 0.50, s * 0.34);
    final yellowLeg = Path()
      ..moveTo(s * 0.21, s * 0.48)
      ..lineTo(s * 0.38, s * 0.66);
    final greenLeg = Path()
      ..moveTo(s * 0.38, s * 0.66)
      ..lineTo(s * 0.50, s * 0.78)
      ..lineTo(s * 0.62, s * 0.66);
    final blueLeg = Path()
      ..moveTo(s * 0.79, s * 0.48)
      ..lineTo(s * 0.62, s * 0.66);
    final rightArch = Path()
      ..moveTo(s * 0.50, s * 0.34)
      ..lineTo(s * 0.58, s * 0.26)
      ..arcToPoint(
        Offset(s * 0.79, s * 0.48),
        radius: Radius.circular(s * 0.155),
        clockwise: true,
      );
    // Inner crossing loop (blue diving left-down, red crossing over right-down).
    final innerBlue = Path()
      ..moveTo(s * 0.50, s * 0.34)
      ..lineTo(s * 0.34, s * 0.50);
    final innerRed = Path()
      ..moveTo(s * 0.50, s * 0.34)
      ..lineTo(s * 0.66, s * 0.50);

    // Paint back-to-front so weave overlaps read sharply even at 16–26 dp.
    canvas.drawPath(yellowLeg, ribbon(yellow));
    canvas.drawPath(greenLeg, ribbon(green));
    canvas.drawPath(blueLeg, ribbon(blue));
    canvas.drawPath(innerBlue, ribbon(blue));
    canvas.drawPath(leftArch, ribbon(red));
    canvas.drawPath(innerRed, ribbon(red));
    canvas.drawPath(rightArch, ribbon(blue));
    // Clean yellow shoulder over red at the upper-left curve.
    canvas.drawLine(
      Offset(s * 0.21, s * 0.48),
      Offset(s * 0.28, s * 0.55),
      ribbon(yellow),
    );
    // Re-tip blue crest at top-center crossing over inner red arm.
    canvas.drawLine(
      Offset(s * 0.50, s * 0.34),
      Offset(s * 0.58, s * 0.26),
      ribbon(blue),
    );
    // Re-tip red upper-center crossing cleanly.
    canvas.drawLine(
      Offset(s * 0.42, s * 0.26),
      Offset(s * 0.50, s * 0.34),
      ribbon(red),
    );
    // Crisp green apex point.
    canvas.drawLine(
      Offset(s * 0.42, s * 0.70),
      Offset(s * 0.50, s * 0.78),
      ribbon(green),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Shared clean confirmation dialog with balanced Cancel / Confirm buttons.
Future<bool?> showHelpyConfirmDialog(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
  String cancelLabel = 'Cancelar',
  bool destructive = false,
  IconData? icon,
}) {
  return showDialog<bool>(
    context: context,
    builder: (dialog) {
      final c = HelpyTokens.of(dialog);
      final tone = destructive ? c.danger : c.accent;
      return AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        contentPadding: const EdgeInsets.fromLTRB(22, 22, 22, 18),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (icon != null) ...[
              Align(
                alignment: Alignment.centerLeft,
                child: Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: tone.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: Icon(icon, size: 22, color: tone),
                ),
              ),
              const SizedBox(height: 14),
            ],
            Text(
              title,
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 18,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.3,
                color: c.ink,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              message,
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 13.5,
                height: 1.42,
                color: c.inkSoft,
              ),
            ),
            const SizedBox(height: 20),
            Builder(
              builder: (btnCtx) {
                final cancelBtn = OutlinedButton(
                  onPressed: () => Navigator.pop(dialog, false),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 48),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 13,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    side: BorderSide(color: c.border),
                    foregroundColor: c.ink,
                  ),
                  child: Text(cancelLabel, textAlign: TextAlign.center),
                );
                final confirmBtn = FilledButton(
                  onPressed: () => Navigator.pop(dialog, true),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(0, 48),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 13,
                    ),
                    backgroundColor: destructive ? c.danger : c.accent,
                    foregroundColor: destructive ? Colors.white : c.onAccent,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: Text(confirmLabel, textAlign: TextAlign.center),
                );
                final stack =
                    MediaQuery.sizeOf(btnCtx).width < 360 ||
                    MediaQuery.textScalerOf(btnCtx).scale(14) > 17 ||
                    (cancelLabel.length + confirmLabel.length > 22);
                if (stack) {
                  return Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      confirmBtn,
                      const SizedBox(height: 10),
                      cancelBtn,
                    ],
                  );
                }
                return Row(
                  children: [
                    Expanded(child: cancelBtn),
                    const SizedBox(width: 10),
                    Expanded(child: confirmBtn),
                  ],
                );
              },
            ),
          ],
        ),
      );
    },
  );
}

/// Shared subtle editorial backdrop rings + progression bars (~5% opacity).
class HelpySubtleAuthBackdrop extends StatelessWidget {
  const HelpySubtleAuthBackdrop({super.key});

  @override
  Widget build(BuildContext context) {
    final c = HelpyTokens.of(context);
    return IgnorePointer(
      child: CustomPaint(
        painter: _HelpyAuthBackdropPainter(
          accent: c.accent,
          carbs: c.carbs,
          protein: c.protein,
        ),
      ),
    );
  }
}

class _HelpyAuthBackdropPainter extends CustomPainter {
  const _HelpyAuthBackdropPainter({
    required this.accent,
    required this.carbs,
    required this.protein,
  });

  final Color accent;
  final Color carbs;
  final Color protein;

  @override
  void paint(Canvas canvas, Size size) {
    final ringPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 14
      ..strokeCap = StrokeCap.round
      ..color = accent.withValues(alpha: 0.05);
    canvas.drawArc(
      Rect.fromCircle(
        center: Offset(size.width * 0.92, size.height * 0.14),
        radius: 90,
      ),
      -math.pi / 2,
      math.pi * 1.45,
      false,
      ringPaint,
    );
    canvas.drawArc(
      Rect.fromCircle(
        center: Offset(size.width * 0.08, size.height * 0.88),
        radius: 108,
      ),
      math.pi * 0.2,
      math.pi * 1.2,
      false,
      ringPaint..color = carbs.withValues(alpha: 0.048),
    );
    canvas.drawCircle(
      Offset(size.width * 0.14, size.height * 0.22),
      42,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..color = protein.withValues(alpha: 0.07),
    );
    final barPaint = Paint()..color = accent.withValues(alpha: 0.042);
    const heights = [26.0, 42.0, 34.0, 58.0, 48.0, 70.0];
    final startX = size.width - 130.0;
    final baseY = size.height - 20.0;
    for (var i = 0; i < heights.length; i++) {
      final r = RRect.fromRectAndRadius(
        Rect.fromLTWH(startX + i * 18.0, baseY - heights[i], 10, heights[i]),
        const Radius.circular(5),
      );
      canvas.drawRRect(r, barPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _HelpyAuthBackdropPainter oldDelegate) =>
      oldDelegate.accent != accent ||
      oldDelegate.carbs != carbs ||
      oldDelegate.protein != protein;
}
