import 'dart:math' as math;
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:path_drawing/path_drawing.dart';
import '../theme/app_colors.dart';
import 'motion.dart';

export 'ios_widgets.dart';
export 'motion.dart';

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
      scale: widget.enabled && _pressed ? 0.97 : 1.0,
      duration: HelpyMotion.press,
      curve: HelpyMotion.easeOut,
      child: widget.child,
    ),
  );
}

/// Tarjeta opaca de esquina continua. Sin borde: la separa el fondo agrupado.
class AppCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final Color? color;

  /// Solo para marcar un estado (selección, aviso). Por defecto no hay borde.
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
    this.borderRadius = AppRadius.lg,
    this.elevated = false,
  });

  @override
  Widget build(BuildContext context) {
    final c = HelpyTokens.of(context);
    final outline = borderColor;
    final card = Material(
      color: color ?? c.surface,
      elevation: elevated ? 10 : 0,
      shadowColor: Colors.black.withValues(alpha: 0.24),
      shape: AppRadius.shape(
        borderRadius,
        side: outline == null || outline == c.border
            ? BorderSide.none
            : BorderSide(color: outline),
      ),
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

/// Tarjeta principal de una pantalla. Igual que [AppCard], con más aire.
class BezelCard extends StatelessWidget {
  const BezelCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(20),
    this.color,
    this.outerColor,
    this.outerBorderColor,
    this.innerBorderColor,
    this.outerRadius = AppRadius.xl,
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
  Widget build(BuildContext context) => AppCard(
    padding: padding,
    color: color ?? HelpyTokens.of(context).surface,
    borderRadius: outerRadius,
    onTap: onTap,
    child: child,
  );
}

/// Botón principal de iOS: cápsula a todo el ancho con la etiqueta centrada.
class ActionPillButton extends StatelessWidget {
  const ActionPillButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.busy = false,
    this.backgroundColor,
    this.foregroundColor,
  });

  final String label;
  final VoidCallback? onPressed;

  /// Símbolo opcional delante de la etiqueta.
  final IconData? icon;
  final bool busy;
  final Color? backgroundColor;
  final Color? foregroundColor;

  @override
  Widget build(BuildContext context) {
    final c = HelpyTokens.of(context);
    final disabled = onPressed == null && !busy;
    final bg = disabled ? c.tint : (backgroundColor ?? c.accent);
    final fg = disabled ? c.inkFaint : (foregroundColor ?? c.onAccent);
    final tap = busy || onPressed == null
        ? null
        : () {
            HapticFeedback.lightImpact();
            onPressed!();
          };

    return Semantics(
      button: true,
      enabled: tap != null,
      child: TactileTap(
        enabled: tap != null,
        child: Material(
          color: bg,
          shape: const StadiumBorder(),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: tap,
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                minHeight: 54,
                minWidth: double.infinity,
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 22,
                  vertical: 10,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (busy) ...[
                      CupertinoActivityIndicator(color: fg, radius: 9),
                      const SizedBox(width: 10),
                    ] else if (icon != null) ...[
                      Icon(icon, size: 19, color: fg),
                      const SizedBox(width: 8),
                    ],
                    Flexible(
                      child: Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(
                          context,
                        ).textTheme.titleLarge?.copyWith(color: fg),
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

/// Título de sección con contador o acción al final.
class SectionHeader extends StatelessWidget {
  const SectionHeader(this.title, {super.key, this.trailing, this.action});

  final String title;
  final String? trailing;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              header: true,
              child: LetterReveal(title, style: t.headlineSmall),
            ),
          ),
          if (action case final widget?)
            widget
          else if (trailing case final label?)
            Text(
              label,
              style: t.bodyMedium?.copyWith(
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
        ],
      ),
    );
  }
}

/// Lista agrupada de iOS: una sola superficie y separadores con sangría.
class GroupedSurface extends StatelessWidget {
  const GroupedSurface({
    super.key,
    required this.children,
    this.color,
    this.borderColor,
    this.borderRadius = AppRadius.lg,
    this.elevated = false,
    this.dividerIndent = 16,
  });

  final List<Widget> children;
  final Color? color;
  final Color? borderColor;
  final double borderRadius;
  final bool elevated;

  /// Usa 60 cuando las filas llevan icono, para alinear con el texto.
  final double dividerIndent;

  @override
  Widget build(BuildContext context) {
    final c = HelpyTokens.of(context);
    return AppCard(
      color: color,
      borderColor: borderColor,
      borderRadius: borderRadius,
      elevated: elevated,
      padding: EdgeInsets.zero,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0)
              Divider(height: 0.7, indent: dividerIndent, color: c.border),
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
              LetterReveal(title, style: t.headlineLarge),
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
  final isDark = Theme.of(context).brightness == Brightness.dark;
  final c = HelpyTokens.of(context);
  if (error) HapticFeedback.heavyImpact();
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        content: Row(
          children: [
            Icon(
              error
                  ? CupertinoIcons.exclamationmark_circle_fill
                  : CupertinoIcons.checkmark_circle_fill,
              size: 21,
              color: error ? const Color(0xFFFF6961) : const Color(0xFF30D158),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(message, style: const TextStyle(color: Colors.white)),
            ),
          ],
        ),
        backgroundColor: isDark ? c.tint : const Color(0xFF1C1C1E),
        duration: Duration(seconds: error ? 4 : 3),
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
          tween: Tween(begin: 0, end: clamped),
          duration: HelpyMotion.reduced(context)
              ? Duration.zero
              : HelpyMotion.data,
          curve: HelpyMotion.easeOut,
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
        border: borderColor == null || borderColor == c.border
            ? null
            : Border.all(color: borderColor!),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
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
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  letterSpacing: -0.05,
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

/// Racha y últimos siete días. Va centrada en la barra de las pestañas.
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

  @override
  Widget build(BuildContext context) {
    final c = HelpyTokens.of(context);
    final flame = days > 0 ? c.carbs : c.inkFaint;
    final dots = List<bool>.generate(
      7,
      (i) => i < activeDays.length && activeDays[i],
    );
    final content = DecoratedBox(
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(999),
      ),
      child: SizedBox(
        height: 38,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(CupertinoIcons.flame_fill, size: 16, color: flame),
                const SizedBox(width: 5),
                Text(
                  '$days',
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                const SizedBox(width: 10),
                for (var i = 0; i < dots.length; i++)
                  AnimatedContainer(
                    duration: HelpyMotion.standard,
                    curve: HelpyMotion.easeOut,
                    width: 7,
                    height: 7,
                    margin: EdgeInsets.only(right: i < 6 ? 5 : 0),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: dots[i] ? c.carbs : c.border,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
    return Semantics(
      label: tooltip ?? 'Racha actual: $days días',
      excludeSemantics: true,
      child: tooltip == null
          ? content
          : Tooltip(
              message: tooltip,
              excludeFromSemantics: true,
              child: content,
            ),
    );
  }
}

/// Logotipo oficial de Health Connect sobre su fondo blanco de icono.
///
/// Trazados de `health_connect_logo.xml` (Android Open Source Project,
/// packages/modules/HealthFitness, licencia Apache 2.0), sin modificar.
class HealthConnectMark extends StatelessWidget {
  const HealthConnectMark({super.key, this.size = 30});
  final double size;

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Health Connect',
    image: true,
    child: SizedBox.square(
      dimension: size,
      child: DecoratedBox(
        decoration: ShapeDecoration(
          color: Colors.white,
          shape: AppRadius.shape(
            size * 0.27,
            side: Theme.of(context).brightness == Brightness.light
                ? BorderSide(color: HelpyTokens.of(context).border, width: 0.8)
                : BorderSide.none,
          ),
        ),
        child: const CustomPaint(painter: _HealthConnectMarkPainter()),
      ),
    ),
  );
}

/// Origen de los datos de salud: Apple Salud en iPhone, Health Connect en
/// Android.
class HealthSourceMark extends StatelessWidget {
  const HealthSourceMark({super.key, this.size = 30, required this.isIos});

  final double size;
  final bool isIos;

  @override
  Widget build(BuildContext context) => isIos
      ? DecoratedBox(
          decoration: ShapeDecoration(
            color: Colors.white,
            shape: AppRadius.shape(
              size * 0.27,
              side: BorderSide(color: HelpyTokens.of(context).border),
            ),
          ),
          child: SizedBox.square(
            dimension: size,
            child: Icon(
              CupertinoIcons.heart_fill,
              size: size * 0.6,
              color: const Color(0xFFFF2D55),
            ),
          ),
        )
      : HealthConnectMark(size: size);
}

class _HealthConnectMarkPainter extends CustomPainter {
  const _HealthConnectMarkPainter();

  static final _navy = parseSvgPathData(
    'M96,163c-13,0 -26.1,-4.9 -36,-14.8l-33,-32.8c-9.6,-9.6 -15,-22.3 '
    '-15,-35.8s5.3,-26.3 15,-35.8c19.8,-19.7 52.1,-19.7 72,0L82,60.8c-10.5,'
    '-10.4 -27.7,-10.4 -38.2,0c-5.1,5 -7.9,11.7 -7.9,18.8s2.8,13.8 7.9,'
    '18.8l33.1,32.8c10.5,10.4 27.7,10.4 38.2,0l16.9,17C122.1,158.1 109,163 '
    '96,163z',
  );
  static final _blue =
      parseSvgPathData(
        'M96,163c-13,0 -26.1,-4.9 -36,-14.8l0,0c-9.6,-9.6 -15,-22.3 '
        '-15,-35.8s5.3,-26.3 15,-35.8l33,-32.8c19.8,-19.7 52.1,-19.7 72,'
        '0c9.6,9.6 15,22.3 15,35.8s-5.3,26.3 -15,35.8L132,148.2C122.1,158.1 '
        '109,163 96,163zM129.1,53c-6.9,0 -13.8,2.6 -19.1,7.8L76.9,93.6c-5.1,'
        '5 -7.9,11.7 -7.9,18.8c0,7.1 2.8,13.8 7.9,18.8l0,0c10.5,10.4 27.7,'
        '10.4 38.2,0l33.1,-32.8c5.1,-5 7.9,-11.7 7.9,-18.8s-2.8,-13.8 -7.9,'
        '-18.8C142.9,55.6 136,53 129.1,53z',
      )..addOval(
        Rect.fromCenter(
          center: const Offset(128.2, 80.6),
          width: 38,
          height: 37.8,
        ),
      );

  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..translate(size.width * 0.13, size.height * 0.13)
      ..scale(size.width * 0.74 / 192)
      ..drawPath(_navy, Paint()..color = const Color(0xFF003144))
      ..drawPath(_blue, Paint()..color = const Color(0xFF4285F4));
  }

  @override
  bool shouldRepaint(covariant _HealthConnectMarkPainter old) => false;
}

/// Alerta de iOS con dos acciones. Devuelve `true` al confirmar.
Future<bool?> showHelpyConfirmDialog(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
  String cancelLabel = 'Cancelar',
  bool destructive = false,
  IconData? icon,
}) => showDialog<bool>(
  context: context,
  builder: (dialog) {
    final c = HelpyTokens.of(dialog);
    final text = Theme.of(dialog).textTheme;
    return Dialog(
      constraints: const BoxConstraints(maxWidth: 340),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 18),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(title, textAlign: TextAlign.center, style: text.titleLarge),
            const SizedBox(height: 6),
            Text(message, textAlign: TextAlign.center, style: text.bodyMedium),
            const SizedBox(height: 20),
            FilledButton(
              onPressed: () => Navigator.pop(dialog, true),
              style: FilledButton.styleFrom(
                minimumSize: const Size(0, 48),
                backgroundColor: destructive ? c.danger : null,
                foregroundColor: destructive ? Colors.white : null,
              ),
              child: Text(confirmLabel, textAlign: TextAlign.center),
            ),
            const SizedBox(height: 8),
            OutlinedButton(
              onPressed: () => Navigator.pop(dialog, false),
              style: OutlinedButton.styleFrom(minimumSize: const Size(0, 48)),
              child: Text(cancelLabel, textAlign: TextAlign.center),
            ),
          ],
        ),
      ),
    );
  },
);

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
