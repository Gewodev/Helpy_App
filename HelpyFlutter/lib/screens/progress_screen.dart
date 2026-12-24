import 'dart:async';
import 'dart:math' as math;
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/training_set.dart';
import '../models/user_profile.dart';
import '../providers/app_provider.dart';
import '../theme/app_colors.dart';
import '../widgets/common_widgets.dart';
import '../widgets/weight_sheet.dart';

class ProgressScreen extends StatelessWidget {
  const ProgressScreen({super.key, this.embedded = false});

  final bool embedded;

  @override
  Widget build(BuildContext context) => embedded
      ? const ProgressChartsSection()
      : const Scaffold(
          body: HelpyScrollPage(
            title: 'Progreso',
            children: [ProgressChartsSection()],
          ),
        );
}

const _periods = {7: '7 días', 30: '30 días', 90: '3 meses', 180: '6 meses'};

class ProgressChartsSection extends StatefulWidget {
  const ProgressChartsSection({super.key});

  @override
  State<ProgressChartsSection> createState() => _ProgressChartsSectionState();
}

class _ProgressChartsSectionState extends State<ProgressChartsSection> {
  int _days = 7;
  Map<int, int> _olderCalories = const {};
  Map<int, int> _olderWater = const {};

  Future<void> _setPeriod(int days) async {
    setState(() => _days = days);
    if (days <= AppProvider.historyDays) return;
    final now = DateTime.now();
    try {
      final older = await context.read<AppProvider>().loadOlderTotals(
        DateTime(now.year, now.month, now.day - days + 1),
      );
      // Solo vale la respuesta del periodo que sigue elegido.
      if (!mounted || _days != days) return;
      setState(() {
        _olderCalories = older.calories;
        _olderWater = older.water;
      });
    } catch (_) {
      if (mounted && _days == days) {
        // 30 días siempre están en memoria: así no salen ceros falsos.
        setState(() => _days = 30);
        showToast(
          context,
          'No se pudo cargar tu historial completo.',
          error: true,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = HelpyTokens.of(context);
    final app = context.watch<AppProvider>();
    final profile = app.profile;
    final now = DateTime.now();
    final dates = List.generate(
      _days,
      (i) => DateTime(now.year, now.month, now.day - _days + i + 1),
    );
    final firstRecent = DateTime(
      now.year,
      now.month,
      now.day - AppProvider.historyDays + 1,
    );
    bool recent(DateTime day) => !day.isBefore(firstRecent);

    final calories = [
      for (final day in dates)
        recent(day)
            ? app.caloriesForDay(day)
            : _olderCalories[AppProvider.dayKey(day)] ?? 0,
    ];
    final water = [
      for (final day in dates)
        recent(day)
            ? app.waterMlForDay(day)
            : (_olderWater[AppProvider.dayKey(day)] ?? 0) *
                  AppProvider.waterStepMl,
    ];
    final checkIn = app.computeAdaptiveCheckIn(now: now);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        HelpySegmented<int>(
          options: _periods,
          value: _days,
          onChanged: _setPeriod,
        ),
        const SizedBox(height: 14),
        Reveal(
          order: 1,
          child: _WeightProgress(app: app, dates: dates, period: _days),
        ),
        const SizedBox(height: 12),
        Reveal(
          order: 2,
          child: _DailyTotals(
            title: 'Energía diaria',
            icon: Icons.local_fire_department_rounded,
            color: c.carbs,
            dates: dates,
            values: calories,
            goal: app.targetCalories,
            unit: 'kcal',
            goalPhrase: (diff) => diff.abs() < app.targetCalories * 0.03
                ? 'En tu meta de ${app.targetCalories} kcal'
                : '${diff.abs()} kcal ${diff < 0 ? 'bajo' : 'sobre'} tu meta de ${app.targetCalories}',
            empty: 'Registra tus comidas para ver aquí tu promedio.',
          ),
        ),
        if (checkIn != null) ...[
          const SizedBox(height: 12),
          _CheckInCard(app: app, checkIn: checkIn),
        ],
        const SizedBox(height: 12),
        Reveal(
          order: 3,
          child: _DailyTotals(
            title: 'Hidratación',
            icon: Icons.water_drop_rounded,
            color: c.water,
            dates: dates,
            values: water,
            goal: AppProvider.waterGoalMl,
            unit: 'ml',
            goalPhrase: (diff) => diff >= 0
                ? 'Cumples tu meta de ${AppProvider.waterGoalMl} ml'
                : '${diff.abs()} ml bajo tu meta de ${AppProvider.waterGoalMl}',
            empty: 'Registra tu agua en Diario para ver aquí tu promedio.',
          ),
        ),
        const SizedBox(height: 12),
        _TrainingCard(app: app, now: now),
        if (profile.shouldShowHeightTracking) ...[
          const SizedBox(height: 12),
          _HeightCard(app: app, dates: dates),
        ],
      ],
    );
  }
}

/// Encabezado común: símbolo, título, cifra principal y una frase de contexto.
class _CardHeader extends StatelessWidget {
  const _CardHeader({
    required this.icon,
    required this.color,
    required this.title,
    required this.value,
    this.unit = '',
    this.note,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String value;
  final String unit;
  final String? note;

  @override
  Widget build(BuildContext context) {
    final c = HelpyTokens.of(context);
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Icon(icon, size: 19, color: color),
            const SizedBox(width: 7),
            Expanded(child: Text(title, style: text.titleMedium)),
          ],
        ),
        const SizedBox(height: 10),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                value,
                style: text.headlineLarge?.copyWith(
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              if (unit.isNotEmpty)
                Text(
                  ' $unit',
                  style: text.titleMedium?.copyWith(color: c.inkSoft),
                ),
            ],
          ),
        ),
        if (note case final value?) ...[
          const SizedBox(height: 2),
          Text(value, style: text.bodyMedium),
        ],
      ],
    );
  }
}

class _EmptyNote extends StatelessWidget {
  const _EmptyNote(this.message);

  final String message;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 14),
    child: Text(
      message,
      textAlign: TextAlign.center,
      style: Theme.of(context).textTheme.bodyMedium,
    ),
  );
}

class _WeightProgress extends StatelessWidget {
  const _WeightProgress({
    required this.app,
    required this.dates,
    required this.period,
  });

  final AppProvider app;
  final List<DateTime> dates;
  final int period;

  @override
  Widget build(BuildContext context) {
    final c = HelpyTokens.of(context);
    final text = Theme.of(context).textTheme;
    final profile = app.profile;
    final spots = _measures(dates, [
      for (final e in app.weightHistory) (date: e.date, value: e.weight),
    ]);
    final change = spots.length < 2 ? null : spots.last.y - spots.first.y;
    final target = profile.targetWeight;
    final gap = target == null ? null : profile.weight - target;

    return AppCard(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _CardHeader(
            icon: Icons.monitor_weight_rounded,
            color: c.accent,
            title: 'Peso',
            value: formatKg(profile.weight).replaceAll(' kg', ''),
            unit: 'kg',
            note: change == null
                ? null
                : change.abs() < 0.05
                ? 'Sin cambios en ${_periods[period]}'
                : '${change < 0 ? 'Bajaste' : 'Subiste'} ${formatKg(change.abs())} en ${_periods[period]}',
          ),
          if (change == null)
            const _EmptyNote(
              'Con dos registros en este periodo verás tu curva.',
            )
          else ...[
            const SizedBox(height: 16),
            SizedBox(
              height: 168,
              child: _MeasureChart(
                dates: dates,
                spots: spots,
                unit: 'kg',
                semantics:
                    'Peso, de ${formatKg(spots.first.y)} a ${formatKg(spots.last.y)}',
              ),
            ),
          ],
          if (gap != null || !profile.isTeenPlan) ...[
            const SizedBox(height: 14),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                if (gap != null)
                  Flexible(
                    child: Text(
                      gap.abs() < 0.05
                          ? 'Estás en tu meta'
                          : 'Meta ${formatKg(target!)} · faltan ${formatKg(gap.abs())}',
                      style: text.bodyMedium,
                    ),
                  ),
                if (!profile.isTeenPlan) ...[
                  if (gap != null) const SizedBox(width: 12),
                  Text(
                    'IMC ${profile.bmi.toStringAsFixed(1).replaceAll('.', ',')}',
                    style: text.bodyMedium,
                  ),
                ],
              ],
            ),
          ],
          const SizedBox(height: 14),
          OutlinedButton(
            onPressed: () => showWeightSheet(context, app),
            child: const Text('Registrar peso'),
          ),
        ],
      ),
    );
  }
}

class _HeightCard extends StatelessWidget {
  const _HeightCard({required this.app, required this.dates});

  final AppProvider app;
  final List<DateTime> dates;

  @override
  Widget build(BuildContext context) {
    final spots = _measures(dates, [
      for (final e in app.heightHistory) (date: e.date, value: e.height),
    ]);
    return AppCard(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _CardHeader(
            icon: Icons.height_rounded,
            color: HelpyTokens.of(context).accent,
            title: 'Estatura',
            value: '${app.profile.height.round()}',
            unit: 'cm',
          ),
          if (spots.length < 2)
            const _EmptyNote(
              'Con dos registros en este periodo verás tu curva.',
            )
          else ...[
            const SizedBox(height: 16),
            SizedBox(
              height: 150,
              child: _MeasureChart(
                dates: dates,
                spots: spots,
                unit: 'cm',
                semantics:
                    'Estatura, de ${spots.first.y.round()} a ${spots.last.y.round()} centímetros',
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Promedio diario con barras. Más de un mes se agrupa por semanas: 180 barras
/// de un día no se pueden leer en un teléfono.
class _DailyTotals extends StatelessWidget {
  const _DailyTotals({
    required this.title,
    required this.icon,
    required this.color,
    required this.dates,
    required this.values,
    required this.goal,
    required this.unit,
    required this.goalPhrase,
    required this.empty,
  });

  final String title;
  final IconData icon;
  final Color color;
  final List<DateTime> dates;
  final List<int> values;
  final int goal;
  final String unit;
  final String Function(int difference) goalPhrase;
  final String empty;

  @override
  Widget build(BuildContext context) {
    final c = HelpyTokens.of(context);
    final text = Theme.of(context).textTheme;
    final logged = values.where((v) => v > 0).toList();
    if (logged.isEmpty) {
      return AppCard(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(icon, size: 19, color: color),
                const SizedBox(width: 7),
                Expanded(child: Text(title, style: text.titleMedium)),
              ],
            ),
            _EmptyNote(empty),
          ],
        ),
      );
    }
    int mean(Iterable<int> list) =>
        list.isEmpty ? 0 : (list.reduce((a, b) => a + b) / list.length).round();
    final average = mean(logged);
    final weekly = dates.length > 31;
    final bars = <({DateTime from, DateTime to, int value})>[];
    if (weekly) {
      // Las semanas se cuentan hacia atrás desde hoy.
      for (var end = dates.length; end > 0; end -= 7) {
        final start = math.max(0, end - 7);
        bars.insert(0, (
          from: dates[start],
          to: dates[end - 1],
          value: mean(values.sublist(start, end).where((v) => v > 0)),
        ));
      }
    } else {
      for (var i = 0; i < dates.length; i++) {
        bars.add((from: dates[i], to: dates[i], value: values[i]));
      }
    }

    return AppCard(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _CardHeader(
            icon: icon,
            color: color,
            title: title,
            value: _grouped(average),
            unit: '$unit al día',
            note: goalPhrase(average - goal),
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 158,
            child: Semantics(
              label:
                  '$title: promedio de $average $unit al día en ${logged.length} días registrados',
              child: ExcludeSemantics(
                child: _BarsChart(
                  bars: bars,
                  color: color,
                  goal: goal,
                  unit: unit,
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            '${logged.length} de ${dates.length} días registrados${weekly ? ' · promedio por semana' : ''}',
            style: text.bodySmall?.copyWith(color: c.inkFaint),
          ),
        ],
      ),
    );
  }
}

class _CheckInCard extends StatefulWidget {
  const _CheckInCard({required this.app, required this.checkIn});

  final AppProvider app;
  final AdaptiveCheckIn checkIn;

  @override
  State<_CheckInCard> createState() => _CheckInCardState();
}

class _CheckInCardState extends State<_CheckInCard> {
  bool _saving = false;

  Future<void> _apply() async {
    final app = widget.app;
    final next = widget.checkIn.suggestedGoalKcal;
    final macros = app.profile.macrosForDiet(
      app.dietType,
      caloriesOverride: next,
    );
    setState(() => _saving = true);
    try {
      await app.saveNutritionPlan(
        dietType: app.dietType,
        customCalories: next,
        customProtein: macros.protein,
        customCarbs: macros.carbs,
        customFat: macros.fat,
      );
      if (mounted) showToast(context, 'Tu nueva meta es de $next kcal.');
    } catch (_) {
      if (mounted) {
        showToast(context, 'No se pudo cambiar la meta.', error: true);
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final checkIn = widget.checkIn;
    final adjust = checkIn.adjustmentKcal.abs() >= 40;
    return AppCard(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _CardHeader(
            icon: Icons.insights_rounded,
            color: HelpyTokens.of(context).success,
            title: 'Tu gasto real',
            value: _grouped(checkIn.estimatedTdeeKcal),
            unit: 'kcal al día',
            note: checkIn.explanation,
          ),
          if (adjust) ...[
            const SizedBox(height: 14),
            FilledButton(
              onPressed: _saving ? null : _apply,
              child: Text(
                'Cambiar mi meta a ${checkIn.suggestedGoalKcal} kcal',
                textAlign: TextAlign.center,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _TrainingCard extends StatelessWidget {
  const _TrainingCard({required this.app, required this.now});

  final AppProvider app;
  final DateTime now;

  static const _groups = [
    (label: 'Pecho', muscle: Muscle.chest),
    (label: 'Espalda', muscle: Muscle.upperBack),
    (label: 'Piernas', muscle: Muscle.quads),
    (label: 'Hombros', muscle: Muscle.shoulders),
    (label: 'Abdomen', muscle: Muscle.core),
  ];

  /// Series semanales a partir de las que un músculo tiene volumen suficiente.
  static const _enough = 10;

  @override
  Widget build(BuildContext context) {
    final c = HelpyTokens.of(context);
    final text = Theme.of(context).textTheme;
    final sessions = weeklySessionCount(app.training, now);
    final rows = [
      for (final group in _groups)
        (
          label: group.label,
          sets: weeklyMuscleSummary(
            group.muscle,
            app.training,
            now: now,
            profile: app.profile,
          ).weeklySets,
        ),
    ];
    final scale = math.max(14, rows.map((r) => r.sets).reduce(math.max));

    return AppCard(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _CardHeader(
            icon: Icons.fitness_center_rounded,
            color: c.accent,
            title: 'Entrenamiento',
            value: '$sessions',
            unit: sessions == 1 ? 'sesión' : 'sesiones',
            note: 'En los últimos 7 días',
          ),
          const SizedBox(height: 16),
          for (final row in rows)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(child: Text(row.label, style: text.bodyMedium)),
                      if (row.sets >= _enough) ...[
                        Icon(
                          CupertinoIcons.checkmark_circle_fill,
                          size: 15,
                          color: c.success,
                        ),
                        const SizedBox(width: 5),
                      ],
                      Text(
                        '${row.sets} ${row.sets == 1 ? 'serie' : 'series'}',
                        style: text.labelLarge?.copyWith(
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  TweenAnimationBuilder<double>(
                    tween: Tween(end: row.sets / scale),
                    duration: HelpyMotion.of(context, HelpyMotion.data),
                    curve: HelpyMotion.easeOut,
                    builder: (_, value, _) => LinearProgressIndicator(
                      value: value,
                      minHeight: 6,
                      borderRadius: BorderRadius.circular(3),
                      backgroundColor: c.tint,
                      color: row.sets >= _enough ? c.success : c.accent,
                    ),
                  ),
                ],
              ),
            ),
          Text(
            'Con $_enough series por semana un músculo ya tiene volumen suficiente.',
            style: text.bodySmall,
          ),
        ],
      ),
    );
  }
}

String _grouped(int value) => value < 10000
    ? '$value'
    : '${value ~/ 1000}\u202F${(value % 1000).toString().padLeft(3, '0')}';

/// Última medida de cada día dentro del periodo; x es la posición del día.
List<FlSpot> _measures(
  List<DateTime> dates,
  List<({DateTime date, double value})> history,
) {
  final perDay = {
    for (final entry in history) AppProvider.dayKey(entry.date): entry.value,
  };
  return [
    for (final (i, day) in dates.indexed)
      if (perDay[AppProvider.dayKey(day)] case final value?)
        FlSpot(i.toDouble(), value),
  ];
}

const _months = [
  'ene',
  'feb',
  'mar',
  'abr',
  'may',
  'jun',
  'jul',
  'ago',
  'sep',
  'oct',
  'nov',
  'dic',
];

const _weekdays = ['L', 'M', 'X', 'J', 'V', 'S', 'D'];

String _shortDate(DateTime day) => '${day.day} ${_months[day.month - 1]}';

/// Paso de eje redondo (1, 2, 5 × 10ⁿ) para unas tres líneas.
double _niceStep(double range) {
  final raw = range / 3;
  final power = math.pow(10, (math.log(raw) / math.ln10).floor()).toDouble();
  final unit = raw / power;
  return (unit <= 1
          ? 1
          : unit <= 2
          ? 2
          : unit <= 5
          ? 5
          : 10) *
      power;
}

FlTitlesData _axes(
  BuildContext context, {
  required int count,
  required DateTime Function(int) dateAt,
  required double step,
  required double minY,
  required double maxY,
}) {
  final style = Theme.of(context).textTheme.labelSmall?.copyWith(
    color: HelpyTokens.of(context).inkFaint,
    fontFeatures: const [FontFeature.tabularFigures()],
  );
  const hidden = AxisTitles(sideTitles: SideTitles(showTitles: false));
  final every = count <= 7 ? 1 : (count / 4).ceil();
  return FlTitlesData(
    topTitles: hidden,
    leftTitles: hidden,
    rightTitles: AxisTitles(
      sideTitles: SideTitles(
        showTitles: true,
        reservedSize: 42,
        interval: step,
        getTitlesWidget: (value, meta) =>
            value > maxY - step * 0.2 || value < minY - 0.001
            ? const SizedBox.shrink()
            : Padding(
                padding: const EdgeInsets.only(left: 8),
                child: Text(
                  step < 1
                      ? value.toStringAsFixed(1).replaceAll('.', ',')
                      : '${value.round()}',
                  maxLines: 1,
                  softWrap: false,
                  textScaler: TextScaler.noScaling,
                  style: style,
                ),
              ),
      ),
    ),
    bottomTitles: AxisTitles(
      sideTitles: SideTitles(
        showTitles: true,
        reservedSize: 24,
        interval: 1,
        getTitlesWidget: (value, meta) {
          final i = value.round();
          // Se cuenta desde el final para que hoy siempre lleve etiqueta.
          if (value != i ||
              i < 0 ||
              i >= count ||
              (count - 1 - i) % every != 0) {
            return const SizedBox.shrink();
          }
          final day = dateAt(i);
          return SideTitleWidget(
            meta: meta,
            fitInside: SideTitleFitInsideData.fromTitleMeta(
              meta,
              distanceFromEdge: 0,
            ),
            child: Text(
              count <= 7 ? _weekdays[day.weekday - 1] : _shortDate(day),
              textScaler: TextScaler.noScaling,
              style: style,
            ),
          );
        },
      ),
    ),
  );
}

FlGridData _grid(HelpyTokens c, double step) => FlGridData(
  drawVerticalLine: false,
  horizontalInterval: step,
  getDrawingHorizontalLine: (_) => FlLine(color: c.border, strokeWidth: 0.7),
);

class _BarsChart extends StatelessWidget {
  const _BarsChart({
    required this.bars,
    required this.color,
    required this.goal,
    required this.unit,
  });

  final List<({DateTime from, DateTime to, int value})> bars;
  final Color color;
  final int goal;
  final String unit;

  @override
  Widget build(BuildContext context) {
    final c = HelpyTokens.of(context);
    final text = Theme.of(context).textTheme;
    final top = math
        .max(1, math.max(bars.map((b) => b.value).reduce(math.max), goal))
        .toDouble();
    final step = _niceStep(top);
    final maxY = ((top / step).ceil() + 0.3) * step;
    final clearGoal = bars.every((b) => b.value < goal);
    return LayoutBuilder(
      builder: (context, box) {
        final slot = (box.maxWidth - 42) / bars.length;
        final width = (slot * 0.62).clamp(2.0, 22.0);
        return BarChart(
          BarChartData(
            minY: 0,
            maxY: maxY,
            alignment: BarChartAlignment.spaceAround,
            titlesData: _axes(
              context,
              count: bars.length,
              dateAt: (i) => bars[i].to,
              step: step,
              minY: 0,
              maxY: maxY,
            ),
            gridData: _grid(c, step),
            borderData: FlBorderData(show: false),
            extraLinesData: ExtraLinesData(
              extraLinesOnTop: true,
              horizontalLines: [
                if (goal > 0)
                  HorizontalLine(
                    y: goal.toDouble(),
                    color: c.inkSoft,
                    strokeWidth: 1.2,
                    dashArray: [6, 4],
                    // La meta ya está escrita arriba; sobre las barras estorba.
                    label: HorizontalLineLabel(
                      show: clearGoal,
                      alignment: Alignment.topLeft,
                      padding: const EdgeInsets.only(bottom: 3),
                      style: text.labelSmall?.copyWith(color: c.inkSoft),
                      labelResolver: (_) => 'Meta ${_grouped(goal)}',
                    ),
                  ),
              ],
            ),
            barTouchData: BarTouchData(
              touchExtraThreshold: const EdgeInsets.symmetric(
                horizontal: 6,
                vertical: 40,
              ),
              touchTooltipData: BarTouchTooltipData(
                getTooltipColor: (_) => c.accent,
                tooltipRoundedRadius: 10,
                fitInsideHorizontally: true,
                fitInsideVertically: true,
                getTooltipItem: (group, _, rod, _) {
                  final bar = bars[group.x];
                  final when = bar.from == bar.to
                      ? _shortDate(bar.to)
                      : '${_shortDate(bar.from)} a ${_shortDate(bar.to)}';
                  return BarTooltipItem(
                    '${_grouped(bar.value)} $unit\n',
                    text.labelLarge!.copyWith(color: c.onAccent),
                    children: [
                      TextSpan(
                        text: when,
                        style: text.labelSmall?.copyWith(
                          color: c.onAccent.withValues(alpha: 0.72),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
            barGroups: [
              for (final (i, bar) in bars.indexed)
                BarChartGroupData(
                  x: i,
                  barRods: [
                    BarChartRodData(
                      toY: bar.value.toDouble(),
                      width: width,
                      color: color,
                      borderRadius: BorderRadius.vertical(
                        top: Radius.circular(math.min(5, width / 2)),
                      ),
                    ),
                  ],
                ),
            ],
          ),
          duration: HelpyMotion.of(context, HelpyMotion.standard),
          curve: HelpyMotion.easeOut,
        );
      },
    );
  }
}

/// Puntos: cada registro. Línea: promedio de los siete días previos, que
/// suaviza los cambios de agua de un día a otro.
class _MeasureChart extends StatelessWidget {
  const _MeasureChart({
    required this.dates,
    required this.spots,
    required this.unit,
    required this.semantics,
  });

  final List<DateTime> dates;
  final List<FlSpot> spots;
  final String unit;
  final String semantics;

  @override
  Widget build(BuildContext context) {
    final c = HelpyTokens.of(context);
    final text = Theme.of(context).textTheme;
    final trend = [
      for (final spot in spots)
        () {
          final window = spots.where((s) => s.x <= spot.x && s.x > spot.x - 7);
          return FlSpot(
            spot.x,
            window.map((s) => s.y).reduce((a, b) => a + b) / window.length,
          );
        }(),
    ];
    final low = spots.map((s) => s.y).reduce(math.min);
    final high = spots.map((s) => s.y).reduce(math.max);
    final step = _niceStep(math.max(1.5, high - low));
    final minY = (low / step).floor() * step;
    final maxY = ((high / step).ceil() + 0.4) * step;

    return Semantics(
      label: semantics,
      child: ExcludeSemantics(
        child: LineChart(
          LineChartData(
            minX: 0,
            maxX: dates.length - 1.0,
            minY: minY - step * 0.2,
            maxY: maxY,
            titlesData: _axes(
              context,
              count: dates.length,
              dateAt: (i) => dates[i],
              step: step,
              minY: minY,
              maxY: maxY,
            ),
            gridData: _grid(c, step),
            borderData: FlBorderData(show: false),
            lineTouchData: LineTouchData(
              touchSpotThreshold: 24,
              getTouchedSpotIndicator: (bar, indexes) => [
                for (final _ in indexes)
                  TouchedSpotIndicatorData(
                    FlLine(color: c.inkFaint, strokeWidth: 1),
                    FlDotData(
                      getDotPainter: (_, _, _, _) => FlDotCirclePainter(
                        radius: 5,
                        color: c.accent,
                        strokeWidth: 2,
                        strokeColor: c.surface,
                      ),
                    ),
                  ),
              ],
              touchTooltipData: LineTouchTooltipData(
                getTooltipColor: (_) => c.accent,
                tooltipRoundedRadius: 10,
                fitInsideHorizontally: true,
                fitInsideVertically: true,
                getTooltipItems: (touched) => [
                  for (final spot in touched)
                    // La tendencia comparte día con el registro: basta una.
                    spot.barIndex == 0
                        ? LineTooltipItem(
                            '${spot.y.toStringAsFixed(1).replaceAll('.', ',')} $unit\n',
                            text.labelLarge!.copyWith(color: c.onAccent),
                            children: [
                              TextSpan(
                                text: _shortDate(dates[spot.x.round()]),
                                style: text.labelSmall?.copyWith(
                                  color: c.onAccent.withValues(alpha: 0.72),
                                ),
                              ),
                            ],
                          )
                        : null,
                ],
              ),
            ),
            lineBarsData: [
              LineChartBarData(
                spots: spots,
                color: Colors.transparent,
                barWidth: 0,
                dotData: FlDotData(
                  getDotPainter: (_, _, _, i) => FlDotCirclePainter(
                    radius: i == spots.length - 1 ? 4.5 : 3,
                    color: i == spots.length - 1
                        ? c.accent
                        : c.inkFaint.withValues(alpha: 0.7),
                    strokeWidth: 2,
                    strokeColor: c.surface,
                  ),
                ),
              ),
              LineChartBarData(
                spots: trend,
                color: c.accent,
                barWidth: 2.2,
                isStrokeCapRound: true,
                isStrokeJoinRound: true,
                dotData: const FlDotData(show: false),
                belowBarData: BarAreaData(
                  show: true,
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      c.accent.withValues(alpha: 0.10),
                      c.accent.withValues(alpha: 0),
                    ],
                  ),
                ),
              ),
            ],
          ),
          duration: HelpyMotion.of(context, HelpyMotion.standard),
          curve: HelpyMotion.easeOut,
        ),
      ),
    );
  }
}
