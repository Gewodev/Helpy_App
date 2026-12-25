import 'dart:math' as math;
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../models/habit.dart';
import '../theme/app_colors.dart';
import 'common_widgets.dart';

const kWeekdayInitials = ['L', 'M', 'X', 'J', 'V', 'S', 'D'];
const _weekdayNames = [
  'lunes',
  'martes',
  'miércoles',
  'jueves',
  'viernes',
  'sábado',
  'domingo',
];

/// "jueves, 24 de diciembre".
String formatLongDay(DateTime day) =>
    '${_weekdayNames[day.weekday - 1]}, ${day.day} de ${kSpanishMonths[day.month - 1]}';

/// "21:00" guardado se muestra como "9:00 PM", igual que en el diario.
String formatClockLabel(String clock) {
  final parts = clock.split(':');
  return formatClock12(
    DateTime(
      2024,
      1,
      1,
      int.tryParse(parts.first) ?? 0,
      parts.length > 1 ? int.tryParse(parts[1]) ?? 0 : 0,
    ),
  );
}

/// Símbolo blanco sobre el color del hábito.
class HabitTile extends StatelessWidget {
  const HabitTile({
    super.key,
    required this.iconKey,
    required this.color,
    this.size = 40,
  });

  final String iconKey;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) => AnimatedContainer(
    duration: HelpyMotion.of(context, HelpyMotion.standard),
    curve: HelpyMotion.easeOut,
    width: size,
    height: size,
    decoration: ShapeDecoration(
      color: color,
      shape: AppRadius.shape(size * 0.28),
    ),
    child: AnimatedSwitcher(
      duration: HelpyMotion.of(context, HelpyMotion.quick),
      child: Icon(
        habitIconForKey(iconKey),
        key: ValueKey(iconKey),
        size: size * 0.54,
        color: Colors.white,
      ),
    ),
  );
}

/// Círculo de completar, como en Recordatorios. 44 pt de toque.
class HabitCheck extends StatelessWidget {
  const HabitCheck({
    super.key,
    required this.done,
    required this.color,
    required this.tooltip,
    required this.onTap,
  });

  final bool done;
  final Color color;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = HelpyTokens.of(context);
    return Semantics(
      button: true,
      checked: done,
      child: Tooltip(
        message: tooltip,
        child: TactileTap(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onTap,
            child: SizedBox.square(
              dimension: 48,
              child: Center(
                child: AnimatedContainer(
                  duration: HelpyMotion.of(context, HelpyMotion.quick),
                  curve: HelpyMotion.easeOut,
                  width: 30,
                  height: 30,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: done ? color : color.withValues(alpha: 0),
                    border: Border.all(
                      color: done ? color : c.inkFaint.withValues(alpha: 0.5),
                      width: 1.8,
                    ),
                  ),
                  child: AnimatedScale(
                    scale: done ? 1 : 0.4,
                    duration: HelpyMotion.of(context, HelpyMotion.standard),
                    curve: Curves.easeOutBack,
                    child: AnimatedOpacity(
                      opacity: done ? 1 : 0,
                      duration: HelpyMotion.of(context, HelpyMotion.press),
                      child: const Icon(
                        CupertinoIcons.checkmark_alt,
                        size: 19,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Anillo partido en un tramo por hábito. Cada tramo toma su color al cumplirse.
class HabitRing extends StatelessWidget {
  const HabitRing({
    super.key,
    required this.segments,
    this.size = 104,
    this.stroke = 12,
    this.child,
  });

  final List<({Color color, bool done})> segments;
  final double size;
  final double stroke;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final c = HelpyTokens.of(context);
    return SizedBox.square(
      dimension: size,
      child: TweenAnimationBuilder<double>(
        // La clave reinicia el barrido solo si cambia cuántos hábitos hay.
        key: ValueKey(segments.length),
        tween: Tween(begin: 0, end: 1),
        duration: HelpyMotion.of(context, HelpyMotion.data),
        curve: HelpyMotion.easeOut,
        builder: (_, sweep, child) => TweenAnimationBuilder<List<double>>(
          tween: _FillTween(
            end: [for (final s in segments) s.done ? 1.0 : 0.0],
          ),
          duration: HelpyMotion.of(context, const Duration(milliseconds: 420)),
          curve: HelpyMotion.easeOut,
          builder: (_, fills, child) => CustomPaint(
            painter: _SegmentPainter(
              colors: [for (final s in segments) s.color],
              fills: fills,
              track: c.tint,
              stroke: stroke,
              sweep: sweep,
            ),
            child: child,
          ),
          child: child,
        ),
        child: Center(child: child),
      ),
    );
  }
}

class _FillTween extends Tween<List<double>> {
  _FillTween({required List<double> end}) : super(end: end);

  @override
  List<double> lerp(double t) => [
    for (var i = 0; i < end!.length; i++)
      (begin != null && i < begin!.length ? begin![i] : 0) +
          (end![i] - (begin != null && i < begin!.length ? begin![i] : 0)) * t,
  ];
}

class _SegmentPainter extends CustomPainter {
  const _SegmentPainter({
    required this.colors,
    required this.fills,
    required this.track,
    required this.stroke,
    required this.sweep,
  });

  final List<Color> colors;
  final List<double> fills;
  final Color track;
  final double stroke;
  final double sweep;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = (Offset.zero & size).deflate(stroke / 2);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = stroke;
    final n = colors.length;
    if (n < 2) {
      canvas.drawOval(rect, paint..color = track);
      if (n == 1 && fills.first > 0) {
        canvas.drawArc(
          rect,
          -math.pi / 2,
          2 * math.pi * fills.first * sweep,
          false,
          paint..color = colors.first,
        );
      }
      return;
    }
    // Las puntas redondas ocupan medio trazo a cada lado del tramo.
    final cap = stroke / (rect.width / 2);
    final gap = cap + (n > 12 ? 0.05 : 0.09);
    final step = 2 * math.pi / n;
    final length = math.max(step - gap, 0.02);
    for (var i = 0; i < n; i++) {
      final start = -math.pi / 2 + step * i + gap / 2;
      canvas.drawArc(rect, start, length * sweep, false, paint..color = track);
      final fill = fills.length > i ? fills[i] : 0.0;
      if (fill > 0) {
        canvas.drawArc(
          rect,
          start,
          length * fill * sweep,
          false,
          paint..color = colors[i],
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _SegmentPainter old) =>
      old.sweep != sweep ||
      old.track != track ||
      old.stroke != stroke ||
      !_same(old.fills, fills) ||
      !_same(old.colors, colors);

  static bool _same(List<Object> a, List<Object> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}

/// Cifra con su nombre debajo, en columnas iguales.
class HabitStats extends StatelessWidget {
  const HabitStats(this.items, {super.key});

  final List<({String value, String label})> items;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final c = HelpyTokens.of(context);
    return IntrinsicHeight(
      child: Row(
        children: [
          for (final (i, item) in items.indexed) ...[
            if (i > 0) VerticalDivider(width: 21, color: c.border),
            Expanded(
              child: MergeSemantics(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: LetterReveal(
                        item.value,
                        maxLines: 1,
                        style: text.headlineSmall?.copyWith(
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(item.label, style: text.bodySmall),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Semanas en columnas, de lunes a domingo, con la intensidad de cada día.
class HabitHeatmap extends StatelessWidget {
  const HabitHeatmap({
    super.key,
    required this.today,
    required this.ratioOf,
    required this.color,
  });

  final DateTime today;

  /// Parte cumplida del día, o `null` si ese día no se pedía nada.
  final double? Function(DateTime day) ratioOf;
  final Color color;

  static const _labels = 18.0;
  static const _gap = 4.0;

  @override
  Widget build(BuildContext context) {
    final c = HelpyTokens.of(context);
    final text = Theme.of(context).textTheme;
    return LayoutBuilder(
      builder: (context, box) {
        final room = box.maxWidth - _labels;
        final weeks = (room / 19).floor().clamp(6, 26);
        final cell = (room - _gap * (weeks - 1)) / weeks;
        final monday = DateTime(
          today.year,
          today.month,
          today.day - today.weekday + 1,
        );
        final first = DateTime(
          monday.year,
          monday.month,
          monday.day - 7 * (weeks - 1),
        );
        final height = cell * 7 + _gap * 6;
        final style = text.labelSmall!.copyWith(fontSize: 11, height: 1);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              height: 18,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  for (final (week, name) in _months(first, weeks))
                    Positioned(
                      left: _labels + week * (cell + _gap),
                      child: Text(
                        name,
                        textScaler: TextScaler.noScaling,
                        style: style,
                      ),
                    ),
                ],
              ),
            ),
            SizedBox(
              height: height,
              child: Row(
                children: [
                  SizedBox(
                    width: _labels,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        for (var i = 0; i < 7; i++)
                          SizedBox(
                            height: cell,
                            child: Align(
                              alignment: Alignment.centerLeft,
                              child: Text(
                                i.isEven ? kWeekdayInitials[i] : '',
                                textScaler: TextScaler.noScaling,
                                style: style,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: CustomPaint(
                      size: Size(room, height),
                      painter: _HeatmapPainter(
                        ratios: [
                          for (var i = 0; i < weeks * 7; i++)
                            switch (DateTime(
                              first.year,
                              first.month,
                              first.day + i,
                            )) {
                              final day when day.isAfter(today) => -1,
                              final day => ratioOf(day) ?? 0,
                            },
                        ],
                        cell: cell,
                        gap: _gap,
                        color: color,
                        track: c.tint,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  /// Nombre de mes sobre la primera semana que empieza en él.
  static Iterable<(int, String)> _months(DateTime first, int weeks) sync* {
    var last = -9;
    var month = first.month;
    for (var w = 0; w < weeks; w++) {
      final day = DateTime(first.year, first.month, first.day + w * 7);
      if (w > 0 && day.month == month) continue;
      month = day.month;
      if (w - last < 3 || w > weeks - 2) continue;
      last = w;
      yield (w, kSpanishMonths[month - 1].substring(0, 3));
    }
  }
}

class _HeatmapPainter extends CustomPainter {
  const _HeatmapPainter({
    required this.ratios,
    required this.cell,
    required this.gap,
    required this.color,
    required this.track,
  });

  final List<double> ratios;
  final double cell;
  final double gap;
  final Color color;
  final Color track;

  @override
  void paint(Canvas canvas, Size size) {
    final radius = Radius.circular(cell * 0.28);
    for (var i = 0; i < ratios.length; i++) {
      final ratio = ratios[i];
      if (ratio < 0) continue;
      final rect = Rect.fromLTWH(
        (i ~/ 7) * (cell + gap),
        (i % 7) * (cell + gap),
        cell,
        cell,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, radius),
        Paint()
          ..color = ratio == 0
              ? track
              : Color.lerp(track, color, 0.3 + 0.7 * ratio)!,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _HeatmapPainter old) =>
      old.color != color ||
      old.track != track ||
      old.cell != cell ||
      !_SegmentPainter._same(old.ratios, ratios);
}
