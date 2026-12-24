import 'dart:math' as math;
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/food_log.dart';
import '../providers/app_provider.dart';
import '../services/health_service.dart';
import '../theme/app_colors.dart';
import '../widgets/common_widgets.dart';
import 'search_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({
    super.key,
    required this.day,
    required this.today,
    required this.onDateChanged,
  });

  final DateTime day;
  final DateTime today;
  final ValueChanged<DateTime> onDateChanged;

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
    final c = HelpyTokens.of(context);
    var multiplier = 1.0;
    var saving = false;
    final slot = mealSlotFor(food.mealType);

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (sheet) => StatefulBuilder(
        builder: (sheetCtx, setSheetState) {
          final scaledKcal = (food.calories * multiplier).round();
          final scaledP = (food.protein * multiplier).round();
          final scaledC = (food.carbs * multiplier).round();
          final scaledF = (food.fat * multiplier).round();
          final changed = (multiplier - 1.0).abs() > 0.01;
          final multText = multiplier == multiplier.roundToDouble()
              ? '${multiplier.round()}×'
              : '${multiplier.toStringAsFixed(2).replaceFirst(RegExp(r'0$'), '').replaceAll('.', ',')}×';

          return SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(22, 6, 22, 22),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              food.name,
                              style: Theme.of(sheetCtx).textTheme.titleLarge,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '$scaledKcal kcal · ${slot.label} · ${formatHourMinute(DateTime.fromMillisecondsSinceEpoch(food.timestamp))}',
                              style: Theme.of(sheetCtx).textTheme.bodyMedium,
                            ),
                          ],
                        ),
                      ),
                      if (food.id != null) ...[
                        const SizedBox(width: 8),
                        DecoratedBox(
                          decoration: BoxDecoration(
                            color: c.tint,
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(color: c.border),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                tooltip: 'Reducir porción',
                                visualDensity: VisualDensity.compact,
                                onPressed: saving || multiplier <= 0.5
                                    ? null
                                    : () => setSheetState(
                                        () => multiplier = (multiplier - 0.25)
                                            .clamp(0.5, 3.0),
                                      ),
                                icon: const Icon(Icons.remove_rounded, size: 18),
                              ),
                              Text(
                                multText,
                                style: TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 13.5,
                                  color: c.ink,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                              ),
                              IconButton(
                                tooltip: 'Aumentar porción',
                                visualDensity: VisualDensity.compact,
                                onPressed: saving || multiplier >= 3.0
                                    ? null
                                    : () => setSheetState(
                                        () => multiplier = (multiplier + 0.25)
                                            .clamp(0.5, 3.0),
                                      ),
                                icon: const Icon(Icons.add_rounded, size: 18),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: _MacroChipBox('Proteínas', scaledP, c.protein),
                      ),
                      const SizedBox(width: 8),
                      Expanded(child: _MacroChipBox('Carbos', scaledC, c.carbs)),
                      const SizedBox(width: 8),
                      Expanded(child: _MacroChipBox('Grasas', scaledF, c.fat)),
                    ],
                  ),
                  if (food.id != null) ...[
                    const SizedBox(height: 16),
                    if (changed) ...[
                      ActionPillButton(
                        label: saving ? 'Guardando…' : 'Guardar porción',
                        onPressed: saving
                            ? null
                            : () async {
                                setSheetState(() => saving = true);
                                try {
                                  await context.read<AppProvider>().updateFood(
                                    food.copyWith(
                                      calories: scaledKcal,
                                      protein: scaledP,
                                      carbs: scaledC,
                                      fat: scaledF,
                                    ),
                                  );
                                  if (sheetCtx.mounted) Navigator.pop(sheetCtx);
                                  if (context.mounted) {
                                    showToast(
                                      context,
                                      'Porción actualizada.',
                                    );
                                  }
                                } catch (_) {
                                  if (sheetCtx.mounted) {
                                    setSheetState(() => saving = false);
                                  }
                                  if (context.mounted) {
                                    showToast(
                                      context,
                                      'No se pudo actualizar el registro.',
                                      error: true,
                                    );
                                  }
                                }
                              },
                      ),
                      const SizedBox(height: 8),
                    ],
                    OutlinedButton.icon(
                      onPressed: saving
                          ? null
                          : () {
                              Navigator.pop(sheetCtx);
                              _delete(context, food);
                            },
                      icon: Icon(Icons.delete_outline_rounded, color: c.danger),
                      label: Text(
                        'Quitar alimento',
                        style: TextStyle(color: c.danger),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = HelpyTokens.of(context);
    final app = context.watch<AppProvider>();
    final logs = app.logsForDay(day);
    final kcal = logs.fold(0, (total, food) => total + food.calories);
    final protein = logs.fold(0, (total, food) => total + food.protein);
    final carbs = logs.fold(0, (total, food) => total + food.carbs);
    final fat = logs.fold(0, (total, food) => total + food.fat);
    final water = app.waterForDay(day);
    final burned = app.burnedCaloriesForDay(day);
    final effectiveGoal = app.effectiveCalorieGoalForDay(day);
    final isToday = isSameDay(day, today);
    final oldest = DateTime(2000);
    final remaining = effectiveGoal - kcal;
    final shortMonth = kSpanishMonths[day.month - 1].substring(0, 3);
    final compactDate = isToday
        ? 'Hoy · ${day.day} $shortMonth'
        : '${day.day} $shortMonth';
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
                  const SizedBox(width: 8),
                  Expanded(
                    child: Align(
                      alignment: Alignment.centerRight,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerRight,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            DecoratedBox(
                              decoration: BoxDecoration(
                                color: c.tint,
                                borderRadius: BorderRadius.circular(999),
                                border: Border.all(color: c.border),
                              ),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 5,
                                ),
                                child: Text(
                                  compactDate,
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                    color: c.ink,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            _StreakPill(days: app.activityStreakDays(today)),
                            const SizedBox(width: 6),
                            Material(
                              color: c.surface,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                                side: BorderSide(color: c.border),
                              ),
                              clipBehavior: Clip.antiAlias,
                              child: IconButton(
                                tooltip: 'Elegir fecha',
                                constraints: const BoxConstraints.tightFor(
                                  width: 40,
                                  height: 40,
                                ),
                                padding: EdgeInsets.zero,
                                icon: Icon(
                                  Icons.calendar_today_outlined,
                                  size: 18,
                                  color: c.ink,
                                ),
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
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              _DayStrip(
                day: day,
                today: today,
                oldest: oldest,
                hasActivity: (date) =>
                    app.logsForDay(date).isNotEmpty ||
                    app.waterForDay(date) > 0,
                onChanged: onDateChanged,
              ),
              const SizedBox(height: 14),
              RepaintBoundary(
                child: _CalorieHeroCard(
                  calories: kcal,
                  goal: effectiveGoal,
                  burned: burned,
                  difference: remaining,
                ),
              ),
              const SizedBox(height: 12),
              LayoutBuilder(
                builder: (context, constraints) {
                  final compactRow =
                      constraints.maxWidth >= 285 && textScale <= 1.25;
                  final cards = [
                    _MacroCard(
                      label: 'Proteínas',
                      consumed: protein,
                      goal: app.proteinGoal,
                      color: c.protein,
                      icon: Icons.bolt_rounded,
                      iconWidget: ProteinMeatIcon(size: 18, color: c.protein),
                    ),
                    _MacroCard(
                      label: 'Carbos',
                      consumed: carbs,
                      goal: app.carbsGoal,
                      color: c.carbs,
                      icon: Icons.grain_rounded,
                    ),
                    _MacroCard(
                      label: 'Grasas',
                      consumed: fat,
                      goal: app.fatGoal,
                      color: c.fat,
                      icon: Icons.water_drop_outlined,
                    ),
                  ];
                  if (compactRow) {
                    return IntrinsicHeight(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          for (var i = 0; i < cards.length; i++) ...[
                            if (i > 0) const SizedBox(width: 8),
                            Expanded(child: cards[i]),
                          ],
                        ],
                      ),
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
              const SizedBox(height: 20),
              SectionHeader(
                isToday ? 'Comidas de hoy' : 'Comidas',
                trailing: logs.isEmpty
                    ? null
                    : '${logs.length} ${logs.length == 1 ? 'registro' : 'registros'}',
              ),
              const SizedBox(height: 10),
              if (logs.isEmpty)
                AppCard(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 16,
                  ),
                  child: Row(
                    children: [
                      DecoratedBox(
                        decoration: BoxDecoration(
                          color: c.tint,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(10),
                          child: Icon(
                            Icons.restaurant_menu_rounded,
                            size: 20,
                            color: c.accent,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Sin registros aún. Pulsa + para añadir una comida.',
                          style: text.bodyMedium?.copyWith(color: c.inkSoft),
                        ),
                      ),
                      const SizedBox(width: 8),
                      OutlinedButton.icon(
                        onPressed: () => Navigator.of(context).push<bool>(
                          MaterialPageRoute(
                            builder: (_) => SearchScreen(day: day),
                          ),
                        ),
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(0, 36),
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                        ),
                        icon: const Icon(Icons.add_rounded, size: 17),
                        label: const Text('Añadir'),
                      ),
                    ],
                  ),
                )
              else
                GroupedSurface(
                  children: [
                    for (final food in logs)
                      RepaintBoundary(
                        child: _DiaryFoodCard(
                          key: ValueKey(food.id),
                          food: food,
                          onTap: () => _openFoodDetail(context, food),
                          onDelete: food.id == null
                              ? null
                              : () => _delete(context, food),
                        ),
                      ),
                  ],
                ),
              const SizedBox(height: 20),
              const SectionHeader('Hidratación y pasos'),
              const SizedBox(height: 10),
              LayoutBuilder(
                builder: (context, constraints) {
                  final sideBySide =
                      constraints.maxWidth >= 295 && textScale <= 1.25;
                  final waterCard = _WaterBentoCard(
                    water: water,
                    goal: AppProvider.waterGoal,
                    onAdd: () => _changeWater(context, true),
                    onRemove: water == 0
                        ? null
                        : () => _changeWater(context, false),
                  );
                  final stepsCard = _StepsBentoCard(
                    isToday: isToday,
                    reading: app.steps,
                    loading: app.stepsLoading,
                    onConnect: () => app.syncSteps(requestPermission: true),
                    onRefresh: app.syncSteps,
                  );
                  if (sideBySide) {
                    return IntrinsicHeight(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(child: waterCard),
                          const SizedBox(width: 10),
                          Expanded(child: stepsCard),
                        ],
                      ),
                    );
                  }
                  return Column(
                    children: [
                      waterCard,
                      const SizedBox(height: 10),
                      stepsCard,
                    ],
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StreakPill extends StatelessWidget {
  const _StreakPill({required this.days});

  final int days;

  @override
  Widget build(BuildContext context) {
    final c = HelpyTokens.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: c.border),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.local_fire_department_rounded,
              size: 16,
              color: c.warning,
            ),
            const SizedBox(width: 4),
            Text(
              '$days',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w800,
                color: c.ink,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CalorieHeroCard extends StatelessWidget {
  const _CalorieHeroCard({
    required this.calories,
    required this.goal,
    required this.burned,
    required this.difference,
  });

  final int calories;
  final int goal;
  final int burned;
  final int difference;

  @override
  Widget build(BuildContext context) {
    final c = HelpyTokens.of(context);
    final ratio = goal <= 0 ? 0.0 : (calories / goal).clamp(0.0, 1.0);
    final percent = (ratio * 100).round();
    final over = difference < 0;
    final ringColor = over ? c.danger : c.heroInk;

    return BezelCard(
      outerColor: c.bezelOuter,
      outerBorderColor: c.border,
      color: c.heroBg,
      innerBorderColor: c.heroBorder,
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      over ? 'Exceso calórico' : 'Calorías restantes',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        color: c.heroInk.withValues(alpha: 0.78),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        Flexible(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: Text(
                              '${difference.abs()}',
                              style: TextStyle(
                                color: c.heroInk,
                                fontSize: 48,
                                height: 1.0,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -2.0,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          'kcal',
                          style: TextStyle(
                            color: c.heroInk.withValues(alpha: 0.72),
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      burned > 0
                          ? '$calories consumidas · +$burned quema · meta $goal'
                          : '$calories de $goal kcal',
                      style: TextStyle(
                        color: c.heroInk.withValues(alpha: 0.72),
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 14),
              CircularProgressRing(
                progress: ratio,
                size: 82,
                strokeWidth: 7.5,
                color: ringColor,
                trackColor: c.heroInk.withValues(alpha: 0.12),
                semanticsLabel: 'Progreso diario de calorías',
                child: Padding(
                  padding: const EdgeInsets.all(10),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.local_fire_department_rounded,
                        size: 20,
                        color: over ? c.danger : c.heroInk,
                      ),
                      Text(
                        '$percent%',
                        style: TextStyle(
                          color: c.heroInk,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w800,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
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

class _MacroCard extends StatelessWidget {
  const _MacroCard({
    required this.label,
    required this.consumed,
    required this.goal,
    required this.color,
    required this.icon,
    this.iconWidget,
  });

  final String label;
  final int consumed;
  final int goal;
  final Color color;
  final IconData icon;
  final Widget? iconWidget;

  @override
  Widget build(BuildContext context) {
    final c = HelpyTokens.of(context);
    final ratio = goal <= 0 ? 0.0 : (consumed / goal).clamp(0.0, 1.0);
    return AppCard(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 14),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            children: [
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  '${consumed}g',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: c.ink,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
              const SizedBox(height: 1),
              Text(
                'de $goal g',
                style: TextStyle(
                  fontSize: 11,
                  color: c.inkFaint,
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
          const SizedBox(height: 10),
          CircularProgressRing(
            progress: ratio,
            size: 46,
            strokeWidth: 5,
            color: color,
            trackColor: color.withValues(alpha: 0.14),
            semanticsLabel: '$label $consumed de $goal gramos',
            child: iconWidget ?? Icon(icon, size: 17, color: color),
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
    final c = HelpyTokens.of(context);
    final isIos = Theme.of(context).platform == TargetPlatform.iOS;
    final healthName = isIos ? 'Apple Salud' : 'Health Connect';
    final count = reading.status == StepsStatus.ok ? reading.steps : 0;
    final progress = (count / 10000).clamp(0.0, 1.0);
    final stepKcal =
        reading.status == StepsStatus.ok && reading.activeCalories > 0
        ? reading.activeCalories
        : (count * 0.04).round();
    final canRefresh =
        reading.status == StepsStatus.ok ||
        (reading.status == StepsStatus.noData && !isIos);

    return AppCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Pasos',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: c.ink,
                  ),
                ),
              ),
              CircularProgressRing(
                progress: progress,
                size: 28,
                strokeWidth: 3.5,
                color: c.steps,
                trackColor: c.steps.withValues(alpha: 0.16),
                child: Icon(
                  Icons.directions_walk_rounded,
                  size: 13,
                  color: c.steps,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                reading.status == StepsStatus.ok ? '$count' : '0',
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: c.ink,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              const SizedBox(height: 2),
              Text(
                '~$stepKcal kcal activas · meta 10k',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: c.inkFaint,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 5,
              backgroundColor: c.tint,
              valueColor: AlwaysStoppedAnimation<Color>(c.steps),
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: !isToday || loading
                  ? null
                  : (canRefresh ? onRefresh : onConnect),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(0, 34),
                padding: const EdgeInsets.symmetric(horizontal: 8),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              icon: loading
                  ? const SizedBox.square(
                      dimension: 14,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        semanticsLabel: 'Consultando pasos',
                      ),
                    )
                  : Icon(
                      reading.status == StepsStatus.ok
                          ? Icons.refresh_rounded
                          : Icons.link_rounded,
                      size: 15,
                    ),
              label: Text(
                reading.status == StepsStatus.ok
                    ? 'Sincronizado'
                    : switch (reading.status) {
                        StepsStatus.noData => 'Actualizar',
                        StepsStatus.unavailable => 'No disponible',
                        _ => healthName,
                      },
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 12),
              ),
            ),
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
    final c = HelpyTokens.of(context);
    final progress = goal <= 0 ? 0.0 : (water / goal).clamp(0.0, 1.0);
    final waveFill = water == 0 ? 0.0 : progress.clamp(0.16, 1.0);
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    return AppCard(
      padding: EdgeInsets.zero,
      child: Stack(
        children: [
          Positioned.fill(
            child: TweenAnimationBuilder<double>(
              tween: Tween<double>(end: waveFill),
              duration: Duration(milliseconds: disableAnimations ? 0 : 420),
              curve: Curves.easeOutCubic,
              builder: (_, fill, _) => CustomPaint(
                painter: _LiquidWaterPainter(fill: fill, color: c.water),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Agua',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: c.ink,
                        ),
                      ),
                    ),
                    CircularProgressRing(
                      progress: progress,
                      size: 28,
                      strokeWidth: 3.5,
                      color: c.water,
                      trackColor: c.water.withValues(alpha: 0.16),
                      child: Icon(
                        Icons.water_drop_rounded,
                        size: 13,
                        color: c.water,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  '$water de $goal vasos',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: c.ink,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  '${water * 250} / ${goal * 250} ml',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: c.inkSoft,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                const SizedBox(height: 10),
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
                          backgroundColor: c.water,
                          foregroundColor: Colors.white,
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
          ),
        ],
      ),
    );
  }
}

class _LiquidWaterPainter extends CustomPainter {
  const _LiquidWaterPainter({required this.fill, required this.color});

  final double fill;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    if (fill <= 0.005) return;
    final clamped = fill.clamp(0.0, 1.0);
    final levelY = size.height * (1.0 - (clamped * 0.78));
    final waveAmp = 3.2 * (1.0 - (clamped - 0.5).abs()).clamp(0.3, 1.0);

    final path = Path()..moveTo(0, levelY);
    for (double x = 0; x <= size.width; x += 6) {
      final y =
          levelY +
          math.sin((x / size.width) * math.pi * 2.2 + clamped * 4) * waveAmp;
      path.lineTo(x, y);
    }
    path
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();

    canvas.drawPath(path, Paint()..color = color.withValues(alpha: 0.13));

    final crest = Path()..moveTo(0, levelY);
    for (double x = 0; x <= size.width; x += 6) {
      final y =
          levelY +
          math.sin((x / size.width) * math.pi * 2.2 + clamped * 4) * waveAmp;
      crest.lineTo(x, y);
    }
    canvas.drawPath(
      crest,
      Paint()
        ..color = color.withValues(alpha: 0.42)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6,
    );
  }

  @override
  bool shouldRepaint(covariant _LiquidWaterPainter oldDelegate) =>
      oldDelegate.fill != fill || oldDelegate.color != color;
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
    final c = HelpyTokens.of(context);
    final food = widget.food;
    final text = Theme.of(context).textTheme;
    final fallback = ColoredBox(
      color: c.tint,
      child: Icon(Icons.restaurant_rounded, color: c.accent, size: 22),
    );
    final timeLabel = formatHourMinute(
      DateTime.fromMillisecondsSinceEpoch(food.timestamp),
    );
    final slot = mealSlotFor(food.mealType);

    return InkWell(
      onTap: widget.onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 8, 12),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: SizedBox.square(
                dimension: 52,
                child: _photo == null
                    ? fallback
                    : FutureBuilder<Uint8List?>(
                        future: _photo,
                        builder: (_, snapshot) => snapshot.data == null
                            ? fallback
                            : Image.memory(
                                snapshot.data!,
                                fit: BoxFit.cover,
                                cacheWidth: 160,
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
                  Text(
                    food.name,
                    style: text.titleMedium,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Wrap(
                    spacing: 6,
                    runSpacing: 3,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      PillBadge(
                        label: slot.label,
                        background: c.tint,
                        foreground: c.accent,
                        borderColor: c.border,
                      ),
                      Text(
                        timeLabel,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: c.inkSoft,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Wrap(
                    spacing: 10,
                    runSpacing: 2,
                    children: [
                      _MacroMiniDot('P', food.protein, c.protein, c.inkSoft),
                      _MacroMiniDot('C', food.carbs, c.carbs, c.inkSoft),
                      _MacroMiniDot('G', food.fat, c.fat, c.inkSoft),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  '${food.calories}',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: c.ink,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                Text(
                  'kcal',
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w600,
                    color: c.inkSoft,
                  ),
                ),
              ],
            ),
            if (widget.onDelete != null)
              PopupMenuButton<String>(
                tooltip: 'Opciones para ${food.name}',
                onSelected: (_) => widget.onDelete!(),
                itemBuilder: (_) => const [
                  PopupMenuItem(
                    value: 'delete',
                    child: Text('Quitar alimento'),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

class _MacroMiniDot extends StatelessWidget {
  const _MacroMiniDot(this.label, this.grams, this.color, this.textColor);

  final String label;
  final int grams;
  final Color color;
  final Color textColor;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      SizedBox.square(
        dimension: 6,
        child: DecoratedBox(
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
      ),
      const SizedBox(width: 4),
      Text(
        '$label ${grams}g',
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: textColor,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
    ],
  );
}

class _MacroChipBox extends StatelessWidget {
  const _MacroChipBox(this.label, this.grams, this.color);

  final String label;
  final int grams;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final c = HelpyTokens.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: c.tint,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: c.border),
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
            Text(label, style: TextStyle(fontSize: 11.5, color: c.inkSoft)),
          ],
        ),
      ),
    );
  }
}

class _DayStrip extends StatelessWidget {
  const _DayStrip({
    required this.day,
    required this.today,
    required this.oldest,
    required this.hasActivity,
    required this.onChanged,
  });

  final DateTime day;
  final DateTime today;
  final DateTime oldest;
  final bool Function(DateTime) hasActivity;
  final ValueChanged<DateTime> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = HelpyTokens.of(context);
    const labels = ['Lun', 'Mar', 'Mié', 'Jue', 'Vie', 'Sáb', 'Dom'];
    final weekEnd = today.difference(day).inDays < 7 ? today : day;
    final dates = List.generate(
      7,
      (i) => DateTime(weekEnd.year, weekEnd.month, weekEnd.day - 6 + i),
    );
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = ((constraints.maxWidth - 24) / 7).clamp(42.0, 74.0);
        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          reverse: true,
          child: Row(
            spacing: 4,
            children: [
              for (final date in dates) ...[
                Semantics(
                  selected: isSameDay(day, date),
                  child: Material(
                    color: isSameDay(day, date) ? c.accent : Colors.transparent,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                      side: isSameDay(day, date)
                          ? BorderSide(color: c.accent)
                          : BorderSide.none,
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      onTap: date.isBefore(oldest)
                          ? null
                          : () => onChanged(date),
                      child: SizedBox(
                        width: width,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          child: Column(
                            children: [
                              Text(
                                labels[date.weekday - 1],
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: isSameDay(day, date)
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                                  color: isSameDay(day, date)
                                      ? c.onAccent.withValues(alpha: 0.78)
                                      : c.inkSoft,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '${date.day}',
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w800,
                                  color: isSameDay(day, date)
                                      ? c.onAccent
                                      : c.ink,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 3),
                              SizedBox.square(
                                dimension: 4,
                                child: DecoratedBox(
                                  decoration: BoxDecoration(
                                    color: hasActivity(date)
                                        ? (isSameDay(day, date)
                                              ? c.onAccent
                                              : c.lime)
                                        : Colors.transparent,
                                    shape: BoxShape.circle,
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
