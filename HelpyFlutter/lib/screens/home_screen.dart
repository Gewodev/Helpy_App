import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/food_log.dart';
import '../providers/app_provider.dart';
import '../services/health_service.dart';
import '../theme/app_colors.dart';
import '../widgets/common_widgets.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({
    super.key,
    required this.day,
    required this.today,
    required this.onDateChanged,
    this.onOpenHabits,
    this.onOpenFocus,
  });

  final DateTime day;
  final DateTime today;
  final ValueChanged<DateTime> onDateChanged;
  final VoidCallback? onOpenHabits;
  final VoidCallback? onOpenFocus;

  Future<void> _changeWater(BuildContext context, bool add) async {
    final provider = context.read<AppProvider>();
    try {
      await (add ? provider.addWater(day) : provider.removeLastWater(day));
    } catch (_) {
      if (context.mounted) {
        showToast(context, 'No se pudo guardar el agua.', error: true);
      }
    }
  }

  Future<void> _delete(BuildContext context, FoodLog food) async {
    final provider = context.read<AppProvider>();
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: const Text('Quitar alimento'),
        content: Text(food.name),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog, false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialog, true),
            child: const Text('Quitar'),
          ),
        ],
      ),
    );
    if (confirm != true) return;
    try {
      await provider.deleteFood(food.id!);
    } catch (_) {
      if (context.mounted) {
        showToast(context, 'No se pudo quitar el alimento.', error: true);
      }
    }
  }

  void _openFoodDetail(BuildContext context, FoodLog food) {
    showModalBottomSheet<void>(
      context: context,
      builder: (sheet) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 6, 22, 22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(food.name, style: Theme.of(sheet).textTheme.titleLarge),
              const SizedBox(height: 6),
              Text(
                '${food.calories} kcal · ${formatHourMinute(DateTime.fromMillisecondsSinceEpoch(food.timestamp))}',
                style: Theme.of(sheet).textTheme.bodyMedium,
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: _MacroChipBox('Proteínas', food.protein, cProtein),
                  ),
                  const SizedBox(width: 8),
                  Expanded(child: _MacroChipBox('Carbos', food.carbs, cCarbs)),
                  const SizedBox(width: 8),
                  Expanded(child: _MacroChipBox('Grasas', food.fat, cFat)),
                ],
              ),
              if (food.id != null) ...[
                const SizedBox(height: 16),
                OutlinedButton.icon(
                  onPressed: () {
                    Navigator.pop(sheet);
                    _delete(context, food);
                  },
                  icon: const Icon(Icons.delete_outline_rounded, color: danger),
                  label: const Text(
                    'Quitar alimento',
                    style: TextStyle(color: danger),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppProvider>();
    final logs = app.logsForDay(day);
    final kcal = logs.fold(0, (total, food) => total + food.calories);
    final protein = logs.fold(0, (total, food) => total + food.protein);
    final carbs = logs.fold(0, (total, food) => total + food.carbs);
    final fat = logs.fold(0, (total, food) => total + food.fat);
    final water = app.waterForDay(day);
    final isToday = isSameDay(day, today);
    final oldest = DateTime(2000);
    final remaining = app.targetCalories - kcal;
    final date = '${day.day} de ${kSpanishMonths[day.month - 1]}';
    final streak = app.activityStreakDays(today);
    final habitsTotal = app.habits.length;
    final habitsDone = app.habitsDoneCountOn(day);
    final focusMinutes = app.focusMinutesForDay(day);
    final text = Theme.of(context).textTheme;
    final textScale = MediaQuery.textScalerOf(context).scale(14) / 14;

    return SafeArea(
      child: ResponsiveBody(
        child: RefreshIndicator(
          onRefresh: () async {
            try {
              await app.refreshAll(day: day);
            } catch (_) {
              if (context.mounted) {
                showToast(
                  context,
                  'No se pudo actualizar el diario.',
                  error: true,
                );
              }
            }
          },
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 32),
            children: [
              Row(
                children: [
                  const HelpyLogotype(height: 22),
                  const Spacer(),
                  PillBadge(
                    label: streak > 0 ? '$streak d' : 'Inicio',
                    icon: Icons.local_fire_department_rounded,
                    background: fill,
                    foreground: accent,
                  ),
                  if (onOpenFocus != null) ...[
                    const SizedBox(width: 4),
                    IconButton(
                      tooltip: 'Modo concentración',
                      visualDensity: VisualDensity.compact,
                      onPressed: onOpenFocus,
                      icon: const Icon(Icons.spa_outlined, color: accent),
                    ),
                  ],
                  IconButton(
                    tooltip: 'Elegir fecha',
                    visualDensity: VisualDensity.compact,
                    icon: const Icon(Icons.calendar_month_outlined),
                    onPressed: () async {
                      final picked = await showDatePicker(
                        context: context,
                        initialDate: day,
                        firstDate: oldest,
                        lastDate: today,
                      );
                      if (context.mounted && picked != null) {
                        onDateChanged(picked);
                      }
                    },
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                isToday ? 'Hoy · $date' : date,
                style: text.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 10),
              _DayStrip(
                day: day,
                today: today,
                oldest: oldest,
                progressFor: (date) {
                  if (app.targetCalories <= 0) return 0;
                  return (app.caloriesForDay(date) / app.targetCalories).clamp(
                    0.0,
                    1.0,
                  );
                },
                hasActivity: (date) =>
                    app.logsForDay(date).isNotEmpty ||
                    app.waterForDay(date) > 0,
                onChanged: onDateChanged,
              ),
              const SizedBox(height: 16),
              _CalorieHeroCard(
                calories: kcal,
                goal: app.targetCalories,
                difference: remaining,
              ),
              const SizedBox(height: 12),
              LayoutBuilder(
                builder: (context, constraints) {
                  final compactRow =
                      constraints.maxWidth >= 290 && textScale <= 1.25;
                  final cards = [
                    _MacroCircleCard(
                      label: 'Proteínas',
                      consumed: protein,
                      goal: app.proteinGoal,
                      color: cProtein,
                      icon: Icons.bolt_rounded,
                    ),
                    _MacroCircleCard(
                      label: 'Carbos',
                      consumed: carbs,
                      goal: app.carbsGoal,
                      color: cCarbs,
                      icon: Icons.grain_rounded,
                    ),
                    _MacroCircleCard(
                      label: 'Grasas',
                      consumed: fat,
                      goal: app.fatGoal,
                      color: cFat,
                      icon: Icons.water_drop_outlined,
                    ),
                  ];
                  if (compactRow) {
                    return Row(
                      children: [
                        for (var i = 0; i < cards.length; i++) ...[
                          if (i > 0) const SizedBox(width: 10),
                          Expanded(child: cards[i]),
                        ],
                      ],
                    );
                  }
                  final twoCols = constraints.maxWidth >= 280;
                  final cardWidth = twoCols
                      ? (constraints.maxWidth - 10) / 2
                      : constraints.maxWidth;
                  return Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      for (final card in cards)
                        SizedBox(width: cardWidth, child: card),
                    ],
                  );
                },
              ),
              const SizedBox(height: 12),
              LayoutBuilder(
                builder: (context, constraints) {
                  final sideBySide =
                      constraints.maxWidth >= 295 && textScale <= 1.25;
                  final stepsCard = _StepsBentoCard(
                    isToday: isToday,
                    reading: app.steps,
                    loading: app.stepsLoading,
                    onConnect: () => app.syncSteps(requestPermission: true),
                    onRefresh: app.syncSteps,
                  );
                  final waterCard = _WaterBentoCard(
                    water: water,
                    goal: AppProvider.waterGoal,
                    onAdd: () => _changeWater(context, true),
                    onRemove: water == 0
                        ? null
                        : () => _changeWater(context, false),
                  );
                  if (sideBySide) {
                    return IntrinsicHeight(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(child: stepsCard),
                          const SizedBox(width: 10),
                          Expanded(child: waterCard),
                        ],
                      ),
                    );
                  }
                  return Column(
                    children: [
                      stepsCard,
                      const SizedBox(height: 10),
                      waterCard,
                    ],
                  );
                },
              ),
              const SizedBox(height: 12),
              _HabitsFocusStrip(
                habitsDone: habitsDone,
                habitsTotal: habitsTotal,
                focusMinutes: focusMinutes,
                onTapHabits: onOpenHabits,
                onTapFocus: onOpenFocus,
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(child: Text('Comidas', style: text.headlineSmall)),
                  if (logs.isNotEmpty)
                    PillBadge(
                      label:
                          '${logs.length} ${logs.length == 1 ? 'registro' : 'registros'}',
                    ),
                ],
              ),
              const SizedBox(height: 10),
              if (logs.isEmpty)
                AppCard(
                  color: surface,
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Todavía no hay comidas para este día.',
                        style: text.titleMedium,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Toca el botón central + para fotografiar, escanear o buscar un alimento.',
                        style: text.bodyMedium,
                      ),
                    ],
                  ),
                ),
              for (final food in logs) ...[
                _DiaryFoodCard(
                  key: ValueKey(food.id),
                  food: food,
                  onTap: () => _openFoodDetail(context, food),
                  onDelete: food.id == null
                      ? null
                      : () => _delete(context, food),
                ),
                const SizedBox(height: 10),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _CalorieHeroCard extends StatelessWidget {
  const _CalorieHeroCard({
    required this.calories,
    required this.goal,
    required this.difference,
  });

  final int calories;
  final int goal;
  final int difference;

  @override
  Widget build(BuildContext context) {
    final ratio = goal <= 0 ? 0.0 : (calories / goal).clamp(0.0, 1.0);
    final percent = (ratio * 100).round();
    final over = difference < 0;
    return AppCard(
      color: surface,
      elevated: true,
      padding: const EdgeInsets.all(20),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  over ? 'Por encima de tu meta' : 'Calorías restantes',
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: inkSoft,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${difference.abs()}',
                  style: TextStyle(
                    color: over ? danger : ink,
                    fontSize: 44,
                    height: 1.02,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -1.8,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 10,
                  runSpacing: 4,
                  children: [
                    Text(
                      '$calories consumidas',
                      style: const TextStyle(
                        color: inkSoft,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                    Text(
                      'Meta $goal kcal',
                      style: const TextStyle(
                        color: inkFaint,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          CircularProgressRing(
            progress: ratio,
            size: 92,
            strokeWidth: 9.5,
            color: over ? danger : accent,
            trackColor: fill,
            semanticsLabel: 'Progreso diario de calorías',
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.local_fire_department_rounded,
                      size: 21,
                      color: over ? danger : accent,
                    ),
                    Text(
                      '$percent%',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: ink,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MacroCircleCard extends StatelessWidget {
  const _MacroCircleCard({
    required this.label,
    required this.consumed,
    required this.goal,
    required this.color,
    required this.icon,
  });

  final String label;
  final int consumed;
  final int goal;
  final Color color;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final ratio = goal <= 0 ? 0.0 : (consumed / goal).clamp(0.0, 1.0);
    final diff = goal - consumed;
    final over = diff < 0;
    return AppCard(
      elevated: true,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 14),
      child: Column(
        children: [
          Text(
            '${diff.abs()}g',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: over ? danger : ink,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: 2),
          Text(
            over ? '$label extra' : '$label rest.',
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: inkSoft,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 10),
          CircularProgressRing(
            progress: ratio,
            size: 50,
            strokeWidth: 5.5,
            color: over ? danger : color,
            trackColor: color.withValues(alpha: 0.14),
            child: Icon(icon, size: 17, color: over ? danger : color),
          ),
          const SizedBox(height: 8),
          Text(
            '$consumed / ${goal}g',
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: inkFaint,
              fontFeatures: [FontFeature.tabularFigures()],
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}

class _StepsBentoCard extends StatelessWidget {
  const _StepsBentoCard({
    required this.isToday,
    required this.reading,
    required this.loading,
    required this.onConnect,
    required this.onRefresh,
  });

  final bool isToday;
  final StepsReading reading;
  final bool loading;
  final VoidCallback onConnect;
  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context) {
    final isIos = Theme.of(context).platform == TargetPlatform.iOS;
    final healthName = isIos ? 'Apple Salud' : 'Health Connect';
    final count = reading.status == StepsStatus.ok ? reading.steps : 0;
    final progress = (count / 10000).clamp(0.0, 1.0);

    return AppCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Pasos',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                ),
              ),
              if (loading)
                const SizedBox.square(
                  dimension: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    semanticsLabel: 'Consultando pasos',
                  ),
                )
              else if (isToday)
                InkWell(
                  borderRadius: BorderRadius.circular(999),
                  onTap:
                      reading.status == StepsStatus.ok ||
                          (reading.status == StepsStatus.noData && !isIos)
                      ? onRefresh
                      : onConnect,
                  child: Tooltip(
                    message: reading.status == StepsStatus.ok
                        ? 'Actualizar pasos'
                        : 'Conectar pasos',
                    child: Padding(
                      padding: const EdgeInsets.all(4),
                      child: Icon(
                        reading.status == StepsStatus.ok
                            ? Icons.refresh_rounded
                            : Icons.link_rounded,
                        size: 18,
                        color: accent,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              CircularProgressRing(
                progress: progress,
                size: 40,
                strokeWidth: 4.5,
                color: cSteps,
                trackColor: fill,
                child: const Icon(
                  Icons.directions_walk_rounded,
                  size: 17,
                  color: cSteps,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      reading.status == StepsStatus.ok ? '$count' : '—',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                    Text(
                      switch (reading.status) {
                        StepsStatus.ok => healthName,
                        StepsStatus.noData => 'Sin mediciones',
                        StepsStatus.unavailable => 'No disponible',
                        _ => 'Conectar $healthName',
                      },
                      style: const TextStyle(fontSize: 11.5, color: inkSoft),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _WaterBentoCard extends StatelessWidget {
  const _WaterBentoCard({
    required this.water,
    required this.goal,
    required this.onAdd,
    required this.onRemove,
  });

  final int water;
  final int goal;
  final VoidCallback onAdd;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    final progress = goal <= 0 ? 0.0 : (water / goal).clamp(0.0, 1.0);
    return AppCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Agua',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                ),
              ),
              CircularProgressRing(
                progress: progress,
                size: 28,
                strokeWidth: 3.5,
                color: cWater,
                trackColor: cWater.withValues(alpha: 0.14),
                child: const Icon(
                  Icons.water_drop_rounded,
                  size: 13,
                  color: cWater,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            '$water de $goal vasos',
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              fontFeatures: [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: onRemove,
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 34),
                    padding: EdgeInsets.zero,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: const Tooltip(
                    message: 'Quitar vaso',
                    child: Icon(Icons.remove_rounded, size: 18),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: FilledButton(
                  onPressed: onAdd,
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(0, 34),
                    padding: EdgeInsets.zero,
                    backgroundColor: cWater,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: const Tooltip(
                    message: 'Agregar vaso',
                    child: Icon(Icons.add_rounded, size: 18),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _HabitsFocusStrip extends StatelessWidget {
  const _HabitsFocusStrip({
    required this.habitsDone,
    required this.habitsTotal,
    required this.focusMinutes,
    this.onTapHabits,
    this.onTapFocus,
  });

  final int habitsDone;
  final int habitsTotal;
  final int focusMinutes;
  final VoidCallback? onTapHabits;
  final VoidCallback? onTapFocus;

  @override
  Widget build(BuildContext context) => AppCard(
    color: fill,
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
    onTap: onTapHabits,
    child: Row(
      children: [
        const Icon(Icons.check_circle_outline_rounded, color: accent, size: 20),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                habitsTotal == 0
                    ? 'Rutina y hábitos diarios'
                    : '$habitsDone de $habitsTotal hábitos hoy',
                style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                focusMinutes == 0
                    ? 'Inicia un bloque de concentración serena'
                    : '$focusMinutes min enfocados hoy',
                style: const TextStyle(fontSize: 12, color: inkSoft),
              ),
            ],
          ),
        ),
        if (onTapFocus != null)
          TextButton(
            onPressed: onTapFocus,
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              minimumSize: Size.zero,
            ),
            child: const Text('Enfoque'),
          ),
      ],
    ),
  );
}

class _DiaryFoodCard extends StatefulWidget {
  const _DiaryFoodCard({
    super.key,
    required this.food,
    required this.onTap,
    this.onDelete,
  });

  final FoodLog food;
  final VoidCallback onTap;
  final VoidCallback? onDelete;

  @override
  State<_DiaryFoodCard> createState() => _DiaryFoodCardState();
}

class _DiaryFoodCardState extends State<_DiaryFoodCard> {
  Future<Uint8List?>? _photo;

  @override
  void initState() {
    super.initState();
    _loadPhoto();
  }

  @override
  void didUpdateWidget(covariant _DiaryFoodCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.food.id != widget.food.id ||
        oldWidget.food.hasPhoto != widget.food.hasPhoto) {
      _loadPhoto();
    }
  }

  void _loadPhoto() {
    final id = widget.food.id;
    _photo = widget.food.hasPhoto && id != null
        ? context.read<AppProvider>().foodPhoto(id)
        : null;
  }

  @override
  Widget build(BuildContext context) {
    final food = widget.food;
    final text = Theme.of(context).textTheme;
    const fallback = ColoredBox(
      color: fill,
      child: Icon(Icons.restaurant_rounded, color: accent, size: 22),
    );
    final timeLabel = formatHourMinute(
      DateTime.fromMillisecondsSinceEpoch(food.timestamp),
    );

    return AppCard(
      onTap: widget.onTap,
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: SizedBox.square(
              dimension: 62,
              child: _photo == null
                  ? fallback
                  : FutureBuilder<Uint8List?>(
                      future: _photo,
                      builder: (_, snapshot) => snapshot.data == null
                          ? fallback
                          : Image.memory(
                              snapshot.data!,
                              fit: BoxFit.cover,
                              cacheWidth: 180,
                              gaplessPlayback: true,
                              semanticLabel: 'Foto de ${food.name}',
                              errorBuilder: (_, _, _) => fallback,
                            ),
                    ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        food.name,
                        style: text.titleMedium,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      timeLabel,
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: inkFaint,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    PillBadge(
                      label: '${food.calories} kcal',
                      icon: Icons.local_fire_department_rounded,
                    ),
                    Text(
                      'P ${food.protein}g · C ${food.carbs}g · G ${food.fat}g',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: inkSoft,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          if (widget.onDelete != null)
            PopupMenuButton<String>(
              tooltip: 'Opciones para ${food.name}',
              onSelected: (_) => widget.onDelete!(),
              itemBuilder: (_) => const [
                PopupMenuItem(value: 'delete', child: Text('Quitar alimento')),
              ],
            ),
        ],
      ),
    );
  }
}

class _MacroChipBox extends StatelessWidget {
  const _MacroChipBox(this.label, this.grams, this.color);

  final String label;
  final int grams;
  final Color color;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: fill,
      borderRadius: BorderRadius.circular(14),
    ),
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
      child: Column(
        children: [
          Text(
            '${grams}g',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: color,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: 2),
          Text(label, style: const TextStyle(fontSize: 11.5, color: inkSoft)),
        ],
      ),
    ),
  );
}

class _DayStrip extends StatelessWidget {
  const _DayStrip({
    required this.day,
    required this.today,
    required this.oldest,
    required this.progressFor,
    required this.hasActivity,
    required this.onChanged,
  });

  final DateTime day;
  final DateTime today;
  final DateTime oldest;
  final double Function(DateTime) progressFor;
  final bool Function(DateTime) hasActivity;
  final ValueChanged<DateTime> onChanged;

  @override
  Widget build(BuildContext context) {
    const labels = ['L', 'M', 'X', 'J', 'V', 'S', 'D'];
    final weekEnd = today.difference(day).inDays < 7 ? today : day;
    final dates = List.generate(
      7,
      (i) => DateTime(weekEnd.year, weekEnd.month, weekEnd.day - 6 + i),
    );
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = ((constraints.maxWidth - 36) / 7).clamp(40.0, 74.0);
        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          reverse: true,
          child: Row(
            spacing: 6,
            children: [
              for (final date in dates) ...[
                Semantics(
                  selected: isSameDay(day, date),
                  child: Material(
                    color: isSameDay(day, date) ? accent : surface,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                      side: BorderSide(
                        color: isSameDay(day, date) ? accent : line,
                      ),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      onTap: date.isBefore(oldest)
                          ? null
                          : () => onChanged(date),
                      child: SizedBox(
                        width: width,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 7),
                          child: Column(
                            children: [
                              Text(
                                labels[date.weekday - 1],
                                style: TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w700,
                                  color: isSameDay(day, date)
                                      ? surface.withValues(alpha: 0.8)
                                      : inkSoft,
                                ),
                              ),
                              const SizedBox(height: 4),
                              CircularProgressRing(
                                progress: progressFor(date),
                                size: 32,
                                strokeWidth: 2.5,
                                color: isSameDay(day, date) ? lime : accent,
                                trackColor: isSameDay(day, date)
                                    ? surface.withValues(alpha: 0.2)
                                    : hasActivity(date)
                                    ? fill
                                    : line.withValues(alpha: 0.45),
                                child: Padding(
                                  padding: const EdgeInsets.all(5),
                                  child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: Text(
                                      '${date.day}',
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w800,
                                        color: isSameDay(day, date)
                                            ? surface
                                            : ink,
                                        fontFeatures: const [
                                          FontFeature.tabularFigures(),
                                        ],
                                      ),
                                    ),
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
              ],
            ],
          ),
        );
      },
    );
  }
}
