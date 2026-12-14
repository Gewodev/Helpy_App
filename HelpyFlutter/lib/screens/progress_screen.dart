import 'dart:math' as math;
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/training_set.dart';
import '../providers/app_provider.dart';
import '../theme/app_colors.dart';
import '../widgets/common_widgets.dart';

class ProgressScreen extends StatelessWidget {
  const ProgressScreen({super.key});

  @override
  Widget build(BuildContext context) => SafeArea(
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

class ProgressChartsSection extends StatefulWidget {
  const ProgressChartsSection({super.key});

  @override
  State<ProgressChartsSection> createState() => _ProgressChartsSectionState();
}

class _ProgressChartsSectionState extends State<ProgressChartsSection> {
  int _days = 7;

  @override
  Widget build(BuildContext context) {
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
    final profile = app.profile;
    final text = Theme.of(context).textTheme;
    final weekWorkouts = weeklySessionCount(app.training, now);
    final totalWater = water.reduce((a, b) => a + b);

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
                    Icons.bolt_outlined,
                  ),
                ),
                SizedBox(
                  width: cardW,
                  child: _MiniStat(
                    'Peso e IMC',
                    '${profile.weight.toStringAsFixed(1)} kg · ${profile.bmi.toStringAsFixed(1)}',
                    Icons.monitor_weight_outlined,
                  ),
                ),
                SizedBox(
                  width: cardW,
                  child: _MiniStat(
                    'Fuerza (7 días)',
                    '$weekWorkouts ${weekWorkouts == 1 ? 'sesión' : 'sesiones'}',
                    Icons.fitness_center_rounded,
                  ),
                ),
                SizedBox(
                  width: cardW,
                  child: _MiniStat(
                    'Hidratación',
                    '$totalWater ${totalWater == 1 ? 'vaso' : 'vasos'}',
                    Icons.water_drop_outlined,
                  ),
                ),
              ],
            );
          },
        ),
        const SizedBox(height: 12),
        _ChartCard(
          title: 'Energía diaria',
          icon: Icons.bolt_outlined,
          summary: average == null
              ? 'Todavía no hay alimentos registrados.'
              : '${average.round()} kcal de promedio · ${registered.length} ${registered.length == 1 ? 'día registrado' : 'días registrados'}',
          chart: average == null
              ? null
              : _bars(dates, kcal, accent, 'kcal', goal: app.targetCalories),
        ),
        const SizedBox(height: 12),
        _ChartCard(
          title: 'Peso',
          icon: Icons.monitor_weight_outlined,
          summary:
              '${profile.weight.toStringAsFixed(1)} kg · IMC estimado ${profile.bmi.toStringAsFixed(1)}',
          chart: weights.isEmpty ? null : _weightChart(dates, weights),
          footer: weights.length < 2
              ? Text(
                  'Actualiza tu peso desde Objetivo y medidas para ver la evolución.',
                  style: text.bodyMedium,
                )
              : null,
        ),
        const SizedBox(height: 12),
        _ChartCard(
          title: 'Hidratación',
          icon: Icons.water_drop_outlined,
          summary: water.every((v) => v == 0)
              ? 'Todavía no hay vasos registrados.'
              : '${water.reduce((a, b) => a + b)} vasos en $_days días',
          chart: water.every((v) => v == 0)
              ? null
              : _bars(
                  dates,
                  water,
                  cWater,
                  'vasos',
                  goal: AppProvider.waterGoal,
                ),
        ),
      ],
    );
  }

  FlTitlesData _axis(List<DateTime> dates) => FlTitlesData(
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
            style: const TextStyle(color: inkSoft, fontSize: 11),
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
              style: const TextStyle(color: inkSoft, fontSize: 10),
            ),
          );
        },
      ),
    ),
  );

  FlGridData get _grid => FlGridData(
    drawVerticalLine: false,
    getDrawingHorizontalLine: (_) => const FlLine(color: line, strokeWidth: 1),
  );

  Widget _bars(
    List<DateTime> dates,
    List<int> values,
    Color color,
    String units, {
    required int goal,
  }) {
    final max = math.max(values.reduce(math.max), goal).toDouble();
    return BarChart(
      BarChartData(
        minY: 0,
        maxY: max * 1.18,
        titlesData: _axis(dates),
        gridData: _grid,
        borderData: FlBorderData(show: false),
        extraLinesData: ExtraLinesData(
          horizontalLines: [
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
            getTooltipItem: (group, groupIndex, rod, rodIndex) {
              final day = dates[group.x];
              return BarTooltipItem(
                '${day.day}/${day.month}\n${rod.toY.round()} $units',
                const TextStyle(color: surface, fontWeight: FontWeight.w600),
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
                  color: i == values.length - 1 ? color : fill,
                  borderSide: i == values.length - 1
                      ? BorderSide.none
                      : BorderSide(color: color.withValues(alpha: 0.25)),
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

  Widget _weightChart(List<DateTime> dates, List<FlSpot> weights) => LineChart(
    LineChartData(
      minX: 0,
      maxX: dates.length - 1.0,
      minY: weights.map((v) => v.y).reduce(math.min).floorToDouble() - 1,
      maxY: weights.map((v) => v.y).reduce(math.max).ceilToDouble() + 1,
      titlesData: _axis(dates),
      gridData: _grid,
      borderData: FlBorderData(show: false),
      lineBarsData: [
        LineChartBarData(
          spots: weights,
          color: accent,
          barWidth: 2.5,
          isStrokeCapRound: true,
        ),
      ],
    ),
    duration: const Duration(milliseconds: 160),
  );
}

class _MiniStat extends StatelessWidget {
  const _MiniStat(this.label, this.value, this.icon);

  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) => AppCard(
    padding: const EdgeInsets.all(12),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18, color: accent),
        const SizedBox(height: 6),
        Text(
          value,
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w800,
            fontFeatures: [FontFeature.tabularFigures()],
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: const TextStyle(fontSize: 11.5, color: inkSoft),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ],
    ),
  );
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
  Widget build(BuildContext context) => AppCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 22, color: accent),
            const SizedBox(width: 8),
            Expanded(
              child: Text(title, style: Theme.of(context).textTheme.titleLarge),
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
