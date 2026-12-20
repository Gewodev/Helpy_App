import 'dart:math' as math;
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/training_set.dart';
import '../providers/app_provider.dart';
import '../theme/app_colors.dart';
import '../widgets/common_widgets.dart';

class ProgressScreen extends StatelessWidget {
  const ProgressScreen({super.key, this.embedded = false});

  final bool embedded;

  @override
  Widget build(BuildContext context) {
    if (embedded) return const ProgressChartsSection();
    return SafeArea(
      child: ResponsiveBody(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 32),
          children: const [
            PageTitle('Progreso'),
            SizedBox(height: 18),
            ProgressChartsSection(),
          ],
        ),
      ),
    );
  }
}

class ProgressChartsSection extends StatefulWidget {
  const ProgressChartsSection({super.key});

  @override
  State<ProgressChartsSection> createState() => _ProgressChartsSectionState();
}

class _ProgressChartsSectionState extends State<ProgressChartsSection> {
  int _days = 7;

  @override
  Widget build(BuildContext context) {
    final c = HelpyTokens.of(context);
    final app = context.watch<AppProvider>();
    final now = DateTime.now();
    final dates = List.generate(
      _days,
      (i) => DateTime(now.year, now.month, now.day - _days + i + 1),
    );
    final kcal = dates.map(app.caloriesForDay).toList();
    final water = dates.map(app.waterForDay).toList();
    final registered = dates
        .where((day) => app.logsForDay(day).isNotEmpty)
        .toList();
    final average = registered.isEmpty
        ? null
        : registered.map(app.caloriesForDay).reduce((a, b) => a + b) /
              registered.length;
    final perDay = <int, double>{
      for (final entry in app.weightHistory)
        if (!entry.date.isBefore(dates.first))
          AppProvider.dayKey(entry.date): entry.weight,
    };
    final weights = [
      for (var i = 0; i < dates.length; i++)
        if (perDay[AppProvider.dayKey(dates[i])] case final weight?)
          FlSpot(i.toDouble(), weight),
    ];
    final heightPerDay = {
      for (final entry in app.heightHistory)
        AppProvider.dayKey(entry.date): entry.height,
    };
    final heights = [
      for (var i = 0; i < dates.length; i++)
        if (heightPerDay[AppProvider.dayKey(dates[i])] case final height?)
          FlSpot(i.toDouble(), height),
    ];
    final profile = app.profile;
    final text = Theme.of(context).textTheme;
    final weekWorkouts = weeklySessionCount(app.training, now);
    final totalWater = water.reduce((a, b) => a + b);
    final checkIn = app.computeAdaptiveCheckIn(now: now);
    final muscleSets = <({String label, int sets, Color color})>[
      for (final m in [
        (label: 'Pecho', m: Muscle.chest),
        (label: 'Espalda', m: Muscle.upperBack),
        (label: 'Pierna', m: Muscle.quads),
        (label: 'Hombros', m: Muscle.shoulders),
        (label: 'Core', m: Muscle.core),
      ])
        (
          label: m.label,
          sets: weeklyMuscleSummary(
            m.m,
            app.training,
            now: now,
            profile: profile,
          ).weeklySets,
          color: c.accent,
        ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Últimos $_days días', style: text.bodyMedium),
        const SizedBox(height: 10),
        SegmentedButton<int>(
          showSelectedIcon: false,
          segments: const [
            ButtonSegment(value: 7, label: Text('7 días')),
            ButtonSegment(value: 30, label: Text('30 días')),
          ],
          selected: {_days},
          onSelectionChanged: (values) => setState(() => _days = values.single),
        ),
        const SizedBox(height: 12),
        LayoutBuilder(
          builder: (context, box) {
            final twoCols = box.maxWidth >= 280;
            final cardW = twoCols ? (box.maxWidth - 10) / 2 : box.maxWidth;
            return Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                SizedBox(
                  width: cardW,
                  child: _MiniStat(
                    'Promedio diario',
                    average == null ? '—' : '${average.round()} kcal',
                    Icons.local_fire_department_rounded,
                    accent: c.carbs,
                  ),
                ),
                SizedBox(
                  width: cardW,
                  child: _MiniStat(
                    profile.isTeenPlan ? 'Peso y estatura' : 'Peso e IMC',
                    '${profile.weight.toStringAsFixed(1)} kg · '
                    '${profile.isTeenPlan ? '${profile.height.round()} cm' : profile.bmi.toStringAsFixed(1)}',
                    Icons.scale_rounded,
                    accent: c.accent,
                  ),
                ),
                SizedBox(
                  width: cardW,
                  child: _MiniStat(
                    'Fuerza (7 días)',
                    '$weekWorkouts ${weekWorkouts == 1 ? 'sesión' : 'sesiones'}',
                    Icons.fitness_center_rounded,
                    accent: c.steps,
                  ),
                ),
                SizedBox(
                  width: cardW,
                  child: _MiniStat(
                    'Hidratación',
                    '$totalWater ${totalWater == 1 ? 'vaso' : 'vasos'}',
                    Icons.water_drop_rounded,
                    accent: c.water,
                  ),
                ),
              ],
            );
          },
        ),
        if (checkIn != null) ...[
          const SizedBox(height: 12),
          AppCard(
            color: c.tint,
            borderColor: c.accent.withValues(alpha: 0.35),
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Icon(Icons.auto_graph_rounded, color: c.accent, size: 20),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Check-in adaptativo',
                        style: text.titleSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    PillBadge(
                      label: '${checkIn.estimatedTdeeKcal} kcal TDEE',
                      background: c.surface,
                      foreground: c.accent,
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  checkIn.explanation,
                  style: text.bodySmall?.copyWith(
                    color: c.inkSoft,
                    height: 1.4,
                  ),
                ),
                if (checkIn.adjustmentKcal.abs() >= 40) ...[
                  const SizedBox(height: 10),
                  FilledButton.icon(
                    onPressed: () async {
                      final nextKcal = checkIn.suggestedGoalKcal;
                      final macros = profile.macrosForDiet(
                        app.dietType,
                        caloriesOverride: nextKcal,
                      );
                      await app.saveNutritionPlan(
                        dietType: app.dietType,
                        customCalories: nextKcal,
                        customProtein: macros.protein,
                        customCarbs: macros.carbs,
                        customFat: macros.fat,
                      );
                      if (context.mounted) {
                        showToast(
                          context,
                          'Meta ajustada a $nextKcal kcal según tu progreso real.',
                        );
                      }
                    },
                    icon: const Icon(Icons.check_rounded, size: 18),
                    label: Text(
                      'Aplicar ajuste (${checkIn.adjustmentKcal > 0 ? '+' : ''}${checkIn.adjustmentKcal} kcal)',
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
        const SizedBox(height: 12),
        _ChartCard(
          title: 'Energía diaria',
          icon: Icons.local_fire_department_rounded,
          summary: average == null
              ? 'Todavía no hay alimentos registrados.'
              : '${average.round()} kcal de promedio · ${registered.length} ${registered.length == 1 ? 'día registrado' : 'días registrados'}',
          chart: average == null
              ? null
              : _bars(
                  c,
                  dates,
                  kcal,
                  c.carbs,
                  'kcal',
                  goal: app.targetCalories,
                ),
        ),
        const SizedBox(height: 12),
        _ChartCard(
          title: 'Peso',
          icon: Icons.scale_rounded,
          summary:
              '${profile.weight.toStringAsFixed(1)} kg'
              '${profile.isTeenPlan ? '' : ' · IMC estimado ${profile.bmi.toStringAsFixed(1)}'}',
          chart: weights.isEmpty ? null : _measureChart(c, dates, weights),
          footer: weights.length < 2
              ? Text(
                  'Actualiza tu peso desde Objetivo y medidas para ver la evolución.',
                  style: text.bodyMedium,
                )
              : null,
        ),
        const SizedBox(height: 12),
        _ChartCard(
          title: 'Estatura',
          icon: Icons.height_rounded,
          summary: '${profile.height.round()} cm',
          chart: heights.isEmpty ? null : _measureChart(c, dates, heights),
        ),
        const SizedBox(height: 12),
        _ChartCard(
          title: 'Volumen semanal por músculo',
          icon: Icons.fitness_center_rounded,
          summary:
              '$weekWorkouts ${weekWorkouts == 1 ? 'sesión' : 'sesiones'} en los últimos 7 días',
          chart: null,
          footer: Column(
            children: [
              for (final row in muscleSets) ...[
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 68,
                        child: Text(
                          row.label,
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: c.ink,
                          ),
                        ),
                      ),
                      Expanded(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(999),
                          child: LinearProgressIndicator(
                            value: (row.sets / 14).clamp(0.0, 1.0),
                            minHeight: 8,
                            backgroundColor: c.tint,
                            valueColor: AlwaysStoppedAnimation<Color>(
                              row.sets >= 10 ? c.success : row.color,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      SizedBox(
                        width: 48,
                        child: Text(
                          '${row.sets} ser',
                          textAlign: TextAlign.right,
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: c.inkSoft,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 12),
        _ChartCard(
          title: 'Hidratación',
          icon: Icons.water_drop_rounded,
          summary: water.every((v) => v == 0)
              ? 'Todavía no hay vasos registrados.'
              : '${water.reduce((a, b) => a + b)} vasos en $_days días',
          chart: water.every((v) => v == 0)
              ? null
              : _bars(
                  c,
                  dates,
                  water,
                  c.water,
                  'vasos',
                  goal: AppProvider.waterGoal,
                ),
        ),
      ],
    );
  }

  FlTitlesData _axis(HelpyTokens c, List<DateTime> dates) => FlTitlesData(
    topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
    rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
    leftTitles: AxisTitles(
      sideTitles: SideTitles(
        showTitles: true,
        maxIncluded: false,
        reservedSize: 46,
        getTitlesWidget: (value, meta) => Padding(
          padding: const EdgeInsets.only(right: 5),
          child: Text(
            value.round().toString(),
            style: TextStyle(color: c.inkSoft, fontSize: 11),
          ),
        ),
      ),
    ),
    bottomTitles: AxisTitles(
      sideTitles: SideTitles(
        showTitles: true,
        reservedSize: 26,
        interval: 1,
        getTitlesWidget: (value, meta) {
          final index = value.round();
          final isLabel = dates.length == 7
              ? index.isEven
              : [0, 7, 14, 21, 29].contains(index);
          if (value != index ||
              index < 0 ||
              index >= dates.length ||
              !isLabel) {
            return const SizedBox.shrink();
          }
          final day = dates[index];
          return Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(
              '${day.day}/${day.month}',
              style: TextStyle(color: c.inkSoft, fontSize: 10),
            ),
          );
        },
      ),
    ),
  );

  FlGridData _grid(HelpyTokens c) => FlGridData(
    drawVerticalLine: false,
    getDrawingHorizontalLine: (_) => FlLine(color: c.border, strokeWidth: 1),
  );

  Widget _bars(
    HelpyTokens c,
    List<DateTime> dates,
    List<int> values,
    Color color,
    String units, {
    required int goal,
  }) {
    final max = math.max(1, math.max(values.reduce(math.max), goal)).toDouble();
    return BarChart(
      BarChartData(
        minY: 0,
        maxY: max * 1.18,
        titlesData: _axis(c, dates),
        gridData: _grid(c),
        borderData: FlBorderData(show: false),
        extraLinesData: ExtraLinesData(
          horizontalLines: [
            if (goal > 0)
              HorizontalLine(
                y: goal.toDouble(),
                color: color.withValues(alpha: .45),
                strokeWidth: 1,
                dashArray: [4, 4],
              ),
          ],
        ),
        barTouchData: BarTouchData(
          touchTooltipData: BarTouchTooltipData(
            getTooltipColor: (_) => c.heroBg,
            getTooltipItem: (group, groupIndex, rod, rodIndex) {
              final day = dates[group.x];
              return BarTooltipItem(
                '${day.day}/${day.month}\n${rod.toY.round()} $units',
                TextStyle(color: c.heroInk, fontWeight: FontWeight.w600),
              );
            },
            fitInsideHorizontally: true,
            fitInsideVertically: true,
          ),
        ),
        barGroups: [
          for (var i = 0; i < values.length; i++)
            BarChartGroupData(
              x: i,
              barRods: [
                BarChartRodData(
                  toY: values[i].toDouble(),
                  width: dates.length == 7 ? 16 : 4,
                  color: i == values.length - 1 ? color : c.tint,
                  borderSide: i == values.length - 1
                      ? BorderSide.none
                      : BorderSide(color: color.withValues(alpha: 0.28)),
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(4),
                  ),
                ),
              ],
            ),
        ],
      ),
      duration: const Duration(milliseconds: 160),
    );
  }

  Widget _measureChart(
    HelpyTokens c,
    List<DateTime> dates,
    List<FlSpot> measures,
  ) {
    // Compute 7-point moving average curve to smooth daily water fluctuations.
    final smoothed = <FlSpot>[];
    for (var i = 0; i < measures.length; i++) {
      final start = math.max(0, i - 6);
      var sum = 0.0;
      for (var j = start; j <= i; j++) {
        sum += measures[j].y;
      }
      smoothed.add(FlSpot(measures[i].x, sum / (i - start + 1)));
    }
    return RepaintBoundary(
      child: LineChart(
        LineChartData(
          minX: 0,
          maxX: dates.length - 1.0,
          minY: measures.map((v) => v.y).reduce(math.min).floorToDouble() - 1,
          maxY: measures.map((v) => v.y).reduce(math.max).ceilToDouble() + 1,
          titlesData: _axis(c, dates),
          gridData: _grid(c),
          borderData: FlBorderData(show: false),
          lineBarsData: [
            LineChartBarData(
              spots: measures,
              color: c.accent.withValues(alpha: 0.45),
              barWidth: 2,
              isStrokeCapRound: true,
              dotData: const FlDotData(show: true),
              belowBarData: BarAreaData(
                show: true,
                color: c.lime.withValues(alpha: 0.09),
              ),
            ),
            if (smoothed.length >= 2)
              LineChartBarData(
                spots: smoothed,
                color: c.accent,
                barWidth: 2.8,
                isCurved: true,
                isStrokeCapRound: true,
                dotData: const FlDotData(show: false),
              ),
          ],
        ),
        duration: const Duration(milliseconds: 160),
      ),
    );
  }
}

class _MiniStat extends StatelessWidget {
  const _MiniStat(this.label, this.value, this.icon, {this.accent});

  final String label;
  final String value;
  final IconData icon;
  final Color? accent;

  @override
  Widget build(BuildContext context) {
    final c = HelpyTokens.of(context);
    final tone = accent ?? c.accent;
    return AppCard(
      borderRadius: 18,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          DecoratedBox(
            decoration: BoxDecoration(
              color: tone.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Padding(
              padding: const EdgeInsets.all(7),
              child: Icon(icon, size: 17, color: tone),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            value,
            style: TextStyle(
              fontSize: 15.5,
              fontWeight: FontWeight.w800,
              color: c.ink,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: c.inkSoft,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}

class _ChartCard extends StatelessWidget {
  const _ChartCard({
    required this.title,
    required this.icon,
    required this.summary,
    this.chart,
    this.footer,
  });
  final String title;
  final IconData icon;
  final String summary;
  final Widget? chart;
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    final c = HelpyTokens.of(context);
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 22, color: c.accent),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(summary),
          if (chart case final visual?) ...[
            const SizedBox(height: 16),
            SizedBox(height: 155, width: double.infinity, child: visual),
          ],
          if (footer case final note?) ...[const SizedBox(height: 8), note],
        ],
      ),
    );
  }
}
