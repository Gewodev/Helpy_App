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

    final goalWeight = profile.targetWeight;
    final weightPct = goalWeight == null
        ? 0.0
        : (profile.weight == goalWeight
              ? 1.0
              : (1.0 -
                        ((profile.weight - goalWeight).abs() /
                            math.max(10.0, profile.weight * 0.2)))
                    .clamp(0.05, 1.0));
    final streak = app.activityStreakDays(now);
    final avgDeltaPct = (average == null || app.targetCalories <= 0)
        ? null
        : (((average - app.targetCalories) / app.targetCalories) * 100).round();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Image #11 top 2-card row: Your Weight + Day Streak
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: Material(
                  color: c.surface,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                    side: BorderSide(color: c.border),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(14, 14, 14, 10),
                          child: Column(
                            children: [
                              Text(
                                'Tu Peso',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: c.inkSoft,
                                ),
                              ),
                              const SizedBox(height: 4),
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  '${profile.weight.toStringAsFixed(1)} kg',
                                  style: TextStyle(
                                    fontFamily: 'Inter',
                                    fontSize: 22,
                                    fontWeight: FontWeight.w800,
                                    color: c.ink,
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(height: 8),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(999),
                                child: LinearProgressIndicator(
                                  value: goalWeight == null ? 0.5 : weightPct,
                                  minHeight: 5,
                                  backgroundColor: c.tint,
                                  color: c.accent,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                goalWeight == null
                                    ? 'Mantenimiento'
                                    : 'Meta ${goalWeight.toStringAsFixed(1)} kg',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: c.inkSoft,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      InkWell(
                        onTap: () => _openLogWeightDialog(context, app),
                        child: Container(
                          color: c.accent,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 9,
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Flexible(
                                child: Text(
                                  'Registrar peso',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w800,
                                    color: c.onAccent,
                                  ),
                                ),
                              ),
                              Icon(
                                Icons.arrow_forward_rounded,
                                size: 14,
                                color: c.onAccent,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: AppCard(
                  borderRadius: 20,
                  padding: const EdgeInsets.fromLTRB(12, 14, 12, 12),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.local_fire_department_rounded,
                            size: 32,
                            color: c.carbs,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            '$streak',
                            style: TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 28,
                              fontWeight: FontWeight.w800,
                              color: c.ink,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        streak == 1 ? 'Día de racha' : 'Días de racha',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w800,
                          color: c.carbs,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          for (var i = 6; i >= 0; i--)
                            Builder(
                              builder: (_) {
                                final d = DateTime(
                                  now.year,
                                  now.month,
                                  now.day - i,
                                );
                                final hit =
                                    app.logsForDay(d).isNotEmpty ||
                                    app.waterForDay(d) > 0;
                                const letters = [
                                  'L',
                                  'M',
                                  'X',
                                  'J',
                                  'V',
                                  'S',
                                  'D',
                                ];
                                return Column(
                                  children: [
                                    Text(
                                      letters[d.weekday - 1],
                                      style: TextStyle(
                                        fontSize: 9.5,
                                        fontWeight: FontWeight.w700,
                                        color: c.inkFaint,
                                      ),
                                    ),
                                    const SizedBox(height: 3),
                                    Container(
                                      width: 14,
                                      height: 14,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: hit ? c.carbs : c.tint,
                                      ),
                                      child: hit
                                          ? const Icon(
                                              Icons.check_rounded,
                                              size: 9,
                                              color: Colors.white,
                                            )
                                          : null,
                                    ),
                                  ],
                                );
                              },
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        // Image #11: Weight Progress card with % pill + range tabs + consistency banner
        AppCard(
          borderRadius: 22,
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Progreso de peso',
                      style: text.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  if (goalWeight != null)
                    PillBadge(
                      icon: Icons.flag_outlined,
                      label: '${(weightPct * 100).round()}% de meta',
                      background: c.tint,
                      foreground: c.inkSoft,
                    ),
                ],
              ),
              const SizedBox(height: 12),
              if (weights.isNotEmpty)
                SizedBox(height: 165, child: _measureChart(c, dates, weights))
              else
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 18),
                  child: Text(
                    'Registra al menos 2 pesos para ver tu curva.',
                    textAlign: TextAlign.center,
                    style: text.bodyMedium?.copyWith(color: c.inkSoft),
                  ),
                ),
              const SizedBox(height: 12),
              Row(
                children: [
                  for (final opt in const [
                    (days: 7, label: '7D'),
                    (days: 30, label: '30D'),
                    (days: 90, label: '3M'),
                    (days: 180, label: '6M'),
                  ]) ...[
                    if (opt.days != 7) const SizedBox(width: 6),
                    Expanded(
                      child: Material(
                        color: _days == opt.days ? c.surface : c.tint,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                          side: BorderSide(
                            color: _days == opt.days
                                ? c.border
                                : Colors.transparent,
                          ),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: InkWell(
                          onTap: () => setState(() => _days = opt.days),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 7),
                            child: Text(
                              opt.label,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: _days == opt.days
                                    ? FontWeight.w800
                                    : FontWeight.w600,
                                color: _days == opt.days ? c.ink : c.inkSoft,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: c.success.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  registered.length >= 3
                      ? '¡Buen trabajo! La constancia marca la diferencia.'
                      : 'Registra tus días para activar tu curva de tendencia.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: c.success,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        // Image #11: Daily Average Calories card
        AppCard(
          borderRadius: 20,
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Promedio calórico diario',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: c.inkSoft,
                ),
              ),
              const SizedBox(height: 4),
              Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Text(
                    average == null ? '—' : '${average.round()}',
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 28,
                      fontWeight: FontWeight.w800,
                      color: c.ink,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                  if (average != null) ...[
                    const SizedBox(width: 5),
                    Text(
                      'kcal',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: c.inkSoft,
                      ),
                    ),
                  ],
                  if (avgDeltaPct != null) ...[
                    const SizedBox(width: 10),
                    Text(
                      '${avgDeltaPct > 0 ? '↑' : '↓'} ${avgDeltaPct.abs()}% vs meta',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: avgDeltaPct.abs() <= 10 ? c.success : c.carbs,
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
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
        ),
        if (profile.shouldShowHeightTracking) ...[
          const SizedBox(height: 12),
          _ChartCard(
            title: 'Estatura',
            icon: Icons.height_rounded,
            summary: '${profile.height.round()} cm',
            chart: heights.isEmpty ? null : _measureChart(c, dates, heights),
          ),
        ],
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

  Future<void> _openLogWeightDialog(
    BuildContext context,
    AppProvider app,
  ) async {
    final ctrl = TextEditingController(
      text: app.profile.weight.toStringAsFixed(1),
    );
    var pickedDate = DateTime.now();
    final saved = await showDialog<({double weight, DateTime date})>(
      context: context,
      builder: (dialog) => StatefulBuilder(
        builder: (ctx, setDialog) => AlertDialog(
          title: const Text('Registrar peso'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextField(
                controller: ctrl,
                autofocus: true,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: const InputDecoration(
                  labelText: 'Peso actual (kg)',
                ),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: () async {
                  final now = DateTime.now();
                  final next = await showDatePicker(
                    context: ctx,
                    initialDate: pickedDate,
                    firstDate: DateTime(now.year - 2),
                    lastDate: now,
                  );
                  if (next != null) {
                    setDialog(
                      () => pickedDate = DateTime(
                        next.year,
                        next.month,
                        next.day,
                        12,
                      ),
                    );
                  }
                },
                icon: const Icon(Icons.calendar_today_outlined, size: 16),
                label: Text(
                  '${pickedDate.day.toString().padLeft(2, '0')}/${pickedDate.month.toString().padLeft(2, '0')}/${pickedDate.year}',
                ),
              ),
            ],
          ),
          actionsPadding: const EdgeInsets.fromLTRB(20, 0, 20, 18),
          actions: [
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(dialog),
                    child: const Text('Cancelar'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton(
                    onPressed: () {
                      final val = double.tryParse(
                        ctrl.text.trim().replaceAll(',', '.'),
                      );
                      if (val == null ||
                          !val.isFinite ||
                          val < 30 ||
                          val > 250) {
                        return;
                      }
                      Navigator.pop(dialog, (weight: val, date: pickedDate));
                    },
                    child: const Text('Guardar'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
    ctrl.dispose();
    if (saved != null && context.mounted) {
      await app.logBodyMetrics(
        weight: saved.weight,
        height: app.profile.height,
        date: saved.date,
      );
      if (context.mounted) {
        showToast(
          context,
          'Peso registrado: ${saved.weight.toStringAsFixed(1)} kg.',
        );
      }
    }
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
          final step = dates.length <= 7
              ? 2
              : (dates.length / 4).floor().clamp(1, 60);
          final isLabel =
              index == 0 ||
              index == dates.length - 1 ||
              (index % step == 0 && (dates.length - 1 - index) >= step ~/ 2);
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
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      child: Row(
        children: [
          DecoratedBox(
            decoration: BoxDecoration(
              color: tone.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Padding(
              padding: const EdgeInsets.all(9),
              child: Icon(icon, size: 19, color: tone),
            ),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    value,
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.3,
                      color: c.ink,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                    maxLines: 1,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  label,
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: c.inkSoft,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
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
