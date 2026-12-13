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
  const FillScroll({super.key, required this.child, this.padding = const EdgeInsets.all(24)});

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, c) => SingleChildScrollView(
          padding: padding,
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: math.max(0, c.maxHeight - padding.vertical)),
            child: IntrinsicHeight(child: child),
          ),
        ),
      );
}

/// Flat card with hairline border.
class AppCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final Color? color;
  const AppCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(18),
    this.onTap,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(18),
      side: const BorderSide(color: line),
    );
    return Material(
      color: color ?? surface,
      shape: shape,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(padding: padding, child: child),
      ),
    );
  }
}

class SectionLabel extends StatelessWidget {
  final String text;
  final Widget? trailing;
  const SectionLabel(this.text, {super.key, this.trailing});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(4, 0, 4, 10),
        child: Row(
          children: [
            Expanded(
              child: Text(text.toUpperCase(), style: Theme.of(context).textTheme.labelSmall),
            ),
            ?trailing,
          ],
        ),
      );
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
                const SizedBox(height: 2),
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

/// Small round icon button with a subtle fill.
class RoundIconButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onTap;
  final String? tooltip;
  final double size;
  const RoundIconButton(
      {super.key, required this.icon, this.onTap, this.tooltip, this.size = 40});

  @override
  Widget build(BuildContext context) => Tooltip(
        message: tooltip ?? '',
        child: Material(
          color: fill,
          shape: const CircleBorder(),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: SizedBox(
              width: size,
              height: size,
              child: Icon(icon, size: size * 0.48, color: onTap == null ? inkFaint : ink),
            ),
          ),
        ),
      );
}

/// Progress ring that animates smoothly from its previous value.
class ProgressRing extends StatelessWidget {
  final double progress;
  final double size;
  final double stroke;
  final Color color;
  final Widget? child;
  const ProgressRing({
    super.key,
    required this.progress,
    this.size = 96,
    this.stroke = 8,
    this.color = ink,
    this.child,
  });

  @override
  Widget build(BuildContext context) => SizedBox.square(
        dimension: size,
        child: RepaintBoundary(
          child: TweenAnimationBuilder<double>(
            tween: Tween(end: progress.isFinite ? progress.clamp(0.0, 1.0) : 0.0),
            duration: const Duration(milliseconds: 650),
            curve: Curves.easeOutCubic,
            builder: (context, v, c) => CustomPaint(
              painter: _RingPainter(v, stroke, color),
              child: c,
            ),
            child: child == null ? null : Center(child: child),
          ),
        ),
      );
}

class _RingPainter extends CustomPainter {
  final double v;
  final double stroke;
  final Color color;
  _RingPainter(this.v, this.stroke, this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = (size.shortestSide - stroke) / 2;
    final base = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..color = color.withValues(alpha: 0.12);
    canvas.drawCircle(c, r, base);
    if (v <= 0) return;
    canvas.drawArc(
      Rect.fromCircle(center: c, radius: r),
      -math.pi / 2,
      2 * math.pi * v,
      false,
      base
        ..color = color
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(_RingPainter o) => o.v != v || o.color != color || o.stroke != stroke;
}

/// Thin animated progress bar.
class ThinBar extends StatelessWidget {
  final double value;
  final Color color;
  const ThinBar({super.key, required this.value, required this.color});

  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: BorderRadius.circular(4),
        child: TweenAnimationBuilder<double>(
          tween: Tween(end: value.isFinite ? value.clamp(0.0, 1.0) : 0.0),
          duration: const Duration(milliseconds: 500),
          curve: Curves.easeOutCubic,
          builder: (_, v, _) => LinearProgressIndicator(
            value: v,
            minHeight: 4,
            color: color,
            backgroundColor: color.withValues(alpha: 0.12),
          ),
        ),
      );
}

/// Macro summary used on Home: label, value / goal and a thin bar.
class MacroStat extends StatelessWidget {
  final String label;
  final int value;
  final int goal;
  final Color color;
  const MacroStat(
      {super.key,
      required this.label,
      required this.value,
      required this.goal,
      required this.color});

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(fontSize: 12, color: inkSoft)),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text.rich(TextSpan(children: [
              TextSpan(
                  text: '$value',
                  style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: ink)),
              TextSpan(
                  text: ' / ${goal}g', style: const TextStyle(fontSize: 12, color: inkFaint)),
            ])),
          ),
          const SizedBox(height: 8),
          ThinBar(value: goal == 0 ? 0 : value / goal, color: color),
        ],
      );
}

/// Compact macro value pill used in result/detail sheets.
class MacroPill extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  const MacroPill({super.key, required this.label, required this.value, required this.color});

  @override
  Widget build(BuildContext context) => Expanded(
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
          decoration: BoxDecoration(
            color: surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: line),
          ),
          child: Column(
            children: [
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(value,
                    style:
                        TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: color)),
              ),
              const SizedBox(height: 2),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(label, style: const TextStyle(fontSize: 11, color: inkSoft)),
              ),
            ],
          ),
        ),
      );
}

/// Row of 4 macro pills with even spacing.
class MacroPillRow extends StatelessWidget {
  final int kcal, p, c, f;
  const MacroPillRow(
      {super.key, required this.kcal, required this.p, required this.c, required this.f});

  @override
  Widget build(BuildContext context) => Row(
        children: [
          MacroPill(label: 'kcal', value: '$kcal', color: ink),
          const SizedBox(width: 8),
          MacroPill(label: 'Proteína', value: '${p}g', color: cProtein),
          const SizedBox(width: 8),
          MacroPill(label: 'Carbs', value: '${c}g', color: cCarbs),
          const SizedBox(width: 8),
          MacroPill(label: 'Grasa', value: '${f}g', color: cFat),
        ],
      );
}

/// Portion stepper (0.5 increments).
class PortionStepper extends StatelessWidget {
  final double value;
  final ValueChanged<double> onChanged;
  final String label;
  const PortionStepper(
      {super.key, required this.value, required this.onChanged, this.label = 'Porciones'});

  @override
  Widget build(BuildContext context) => AppCard(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: Row(
          children: [
            Expanded(child: Text(label, style: Theme.of(context).textTheme.titleMedium)),
            RoundIconButton(
              icon: Icons.remove,
              size: 36,
              onTap: value > 0.5 ? () => onChanged(value - 0.5) : null,
            ),
            SizedBox(
              width: 52,
              child: Text(
                value.toStringAsFixed(1),
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
              ),
            ),
            RoundIconButton(
              icon: Icons.add,
              size: 36,
              onTap: value < 10 ? () => onChanged(value + 0.5) : null,
            ),
          ],
        ),
      );
}

/// Food row in the daily log.
class FoodTile extends StatelessWidget {
  final String name;
  final int kcal, p, c, f;
  final VoidCallback? onDelete;
  const FoodTile({
    super.key,
    required this.name,
    required this.kcal,
    required this.p,
    required this.c,
    required this.f,
    this.onDelete,
  });

  @override
  Widget build(BuildContext context) => AppCard(
        padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 4),
                  Text('P ${p}g · C ${c}g · G ${f}g',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 12, color: inkSoft)),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Text('$kcal kcal',
                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
            if (onDelete != null)
              IconButton(
                onPressed: onDelete,
                tooltip: 'Eliminar',
                visualDensity: VisualDensity.compact,
                icon: const Icon(Icons.close_rounded, size: 18, color: inkFaint),
              ),
          ],
        ),
      );
}

/// Single-select list of options (goal, activity…).
class OptionTile extends StatelessWidget {
  final String title;
  final String? subtitle;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;
  const OptionTile({
    super.key,
    required this.title,
    this.subtitle,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) => AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        decoration: BoxDecoration(
          color: surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: selected ? ink : line, width: selected ? 1.4 : 1),
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Icon(icon, color: selected ? ink : inkFaint, size: 22),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(title, style: Theme.of(context).textTheme.titleMedium),
                        if (subtitle != null) ...[
                          const SizedBox(height: 2),
                          Text(subtitle!, style: const TextStyle(fontSize: 13, color: inkSoft)),
                        ],
                      ],
                    ),
                  ),
                  Icon(
                    selected ? Icons.check_circle_rounded : Icons.circle_outlined,
                    color: selected ? ink : line,
                    size: 22,
                  ),
                ],
              ),
            ),
          ),
        ),
      );
}

/// Key/value row for settings-like lists.
class InfoRow extends StatelessWidget {
  final String title;
  final String value;
  final IconData? icon;
  final VoidCallback? onTap;
  final Color? valueColor;
  const InfoRow(
      {super.key,
      required this.title,
      required this.value,
      this.icon,
      this.onTap,
      this.valueColor});

  @override
  Widget build(BuildContext context) => InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
              if (icon != null) ...[
                Icon(icon, size: 20, color: inkSoft),
                const SizedBox(width: 14),
              ],
              Expanded(child: Text(title, style: const TextStyle(fontSize: 15))),
              const SizedBox(width: 12),
              Flexible(
                child: Text(
                  value,
                  textAlign: TextAlign.end,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 14, color: valueColor ?? inkSoft),
                ),
              ),
              if (onTap != null) ...[
                const SizedBox(width: 6),
                const Icon(Icons.chevron_right_rounded, size: 18, color: inkFaint),
              ],
            ],
          ),
        ),
      );
}

/// Groups [InfoRow]s inside one card with hairline dividers.
class InfoGroup extends StatelessWidget {
  final List<Widget> children;
  const InfoGroup({super.key, required this.children});

  @override
  Widget build(BuildContext context) => AppCard(
        padding: EdgeInsets.zero,
        child: Column(
          children: [
            for (var i = 0; i < children.length; i++) ...[
              if (i > 0) const Divider(indent: 16, endIndent: 16),
              children[i],
            ],
          ],
        ),
      );
}

void showToast(BuildContext context, String message, {bool error = false}) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(
      content: Text(message),
      backgroundColor: error ? danger : ink,
      duration: const Duration(seconds: 3),
    ));
}

/// App logo mark: minimal monochrome tile.
class LogoMark extends StatelessWidget {
  final double size;
  const LogoMark({super.key, this.size = 72});

  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(color: ink, borderRadius: BorderRadius.circular(size * 0.28)),
        child: Icon(Icons.eco_rounded, color: surface, size: size * 0.5),
      );
}

const kSpanishMonths = [
  'enero', 'febrero', 'marzo', 'abril', 'mayo', 'junio',
  'julio', 'agosto', 'septiembre', 'octubre', 'noviembre', 'diciembre'
];
const kSpanishWeekdaysShort = ['Lun', 'Mar', 'Mié', 'Jue', 'Vie', 'Sáb', 'Dom'];

bool isSameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;
