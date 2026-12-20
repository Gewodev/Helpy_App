import 'dart:math' as math;
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/food_log.dart';
import '../providers/app_provider.dart';
import '../services/health_service.dart';
import '../theme/app_colors.dart';
import '../widgets/common_widgets.dart';
import 'food_editor.dart';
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

  Future<void> _editPortion(BuildContext context, FoodLog food) async {
    final id = food.id;
    if (id == null) return;
    Uint8List? photo;
    if (food.hasPhoto) {
      try {
        photo = await context.read<AppProvider>().foodPhoto(id);
      } catch (_) {
        // The entry can still be edited if its preview is unavailable.
      }
    }
    if (context.mounted) {
      await openFoodEditor(context, day, log: food, photo: photo);
    }
  }

  void _openFoodDetail(BuildContext context, FoodLog food) {
    final c = HelpyTokens.of(context);
    final slot = mealSlotFor(food.mealType);
    final photoFuture = food.hasPhoto && food.id != null
        ? context.read<AppProvider>().foodPhoto(food.id!)
        : null;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (sheet) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 6, 20, 22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (photoFuture != null) ...[
                FutureBuilder<Uint8List?>(
                  future: photoFuture,
                  builder: (_, snapshot) {
                    final bytes = snapshot.data;
                    if (bytes == null) return const SizedBox.shrink();
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 14),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(18),
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: c.tint,
                            border: Border.all(color: c.border),
                            borderRadius: BorderRadius.circular(18),
                          ),
                          child: AspectRatio(
                            aspectRatio: 16 / 10,
                            child: Image.memory(
                              bytes,
                              fit: BoxFit.cover,
                              gaplessPlayback: true,
                              semanticLabel: 'Foto de ${food.name}',
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ],
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          food.name,
                          style: Theme.of(sheet).textTheme.titleLarge,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${food.calories} kcal · ${formatHourMinute(DateTime.fromMillisecondsSinceEpoch(food.timestamp))}',
                          style: Theme.of(sheet).textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  PillBadge(
                    label: slot.label,
                    background: c.tint,
                    foreground: c.ink,
                    borderColor: c.border,
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: _MacroChipBox(
                      'Proteínas',
                      food.protein,
                      c.protein,
                      ProteinMeatIcon(size: 17, color: c.protein),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _MacroChipBox(
                      'Carbos',
                      food.carbs,
                      c.carbs,
                      Icon(Icons.grain_rounded, size: 17, color: c.carbs),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _MacroChipBox(
                      'Grasas',
                      food.fat,
                      c.fat,
                      Icon(Icons.water_drop_rounded, size: 17, color: c.fat),
                    ),
                  ),
                ],
              ),
              if (food.id != null) ...[
                const SizedBox(height: 18),
                FilledButton.icon(
                  onPressed: () {
                    Navigator.pop(sheet);
                    _editPortion(context, food);
                  },
                  icon: const Icon(Icons.tune_rounded),
                  label: const Text('Editar porción'),
                ),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  onPressed: () {
                    Navigator.pop(sheet);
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
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = HelpyTokens.of(context);
    final app = context.read<AppProvider>();
    final logs = context.select<AppProvider, List<FoodLog>>(
      (app) => app.logsForDay(day),
    );
    final weekEnd = today.difference(day).inDays < 7 ? today : day;
    final activityDays = context.select<AppProvider, List<bool>>(
      (app) => List.generate(7, (index) {
        final date = DateTime(
          weekEnd.year,
          weekEnd.month,
          weekEnd.day - 6 + index,
        );
        return app.logsForDay(date).isNotEmpty || app.waterForDay(date) > 0;
      }),
    );
    final summary = context
        .select<
          AppProvider,
          ({
            bool teenPlan,
            int water,
            int burned,
            int goal,
            int proteinGoal,
            int carbsGoal,
            int fatGoal,
            int streak,
          })
        >((app) {
          final teenPlan = app.profile.isTeenPlan;
          final burned = app.burnedCaloriesForDay(day);
          final dayGoals = app.nutritionGoalsForDay(day);
          return (
            teenPlan: teenPlan,
            water: app.waterForDay(day),
            burned: burned,
            goal: app.effectiveCalorieGoalForDay(day),
            proteinGoal: dayGoals.protein,
            carbsGoal: dayGoals.carbs,
            fatGoal: dayGoals.fat,
            streak: app.activityStreakDays(today),
          );
        });
    final kcal = logs.fold(0, (total, food) => total + food.calories);
    final protein = logs.fold(0, (total, food) => total + food.protein);
    final carbs = logs.fold(0, (total, food) => total + food.carbs);
    final fat = logs.fold(0, (total, food) => total + food.fat);
    final water = summary.water;
    final isToday = isSameDay(day, today);
    final oldest = DateTime(2000);
    final shortMonth = kSpanishMonths[day.month - 1].substring(0, 3);
    final compactDate = isToday
        ? 'Hoy · ${day.day} $shortMonth'
        : '${day.day} $shortMonth';
    final text = Theme.of(context).textTheme;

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
              ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 40),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    const Align(
                      alignment: Alignment.centerLeft,
                      child: LogoMark(size: 30),
                    ),
                    Center(
                      child: Material(
                        color: c.surface,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(999),
                          side: BorderSide(color: c.border),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: InkWell(
                          onTap: () async {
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
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 7,
                            ),
                            child: Text(
                              compactDate,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: c.ink,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    Align(
                      alignment: Alignment.centerRight,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _StreakPill(days: summary.streak),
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
                                width: 38,
                                height: 38,
                              ),
                              padding: EdgeInsets.zero,
                              icon: Icon(
                                Icons.calendar_today_outlined,
                                size: 17,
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
                  ],
                ),
              ),
              const SizedBox(height: 24),
              _DayStrip(
                day: day,
                today: today,
                oldest: oldest,
                activityDays: activityDays,
                onChanged: onDateChanged,
              ),
              const SizedBox(height: 24),
              RepaintBoundary(
                child: _CalorieHeroCard(
                  calories: kcal,
                  goal: summary.goal,
                  burned: summary.burned,
                ),
              ),
              const SizedBox(height: 20),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: _MacroCard(
                      label: 'Proteínas',
                      consumed: protein,
                      goal: summary.proteinGoal,
                      color: c.protein,
                      icon: ProteinMeatIcon(size: 16, color: c.protein),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _MacroCard(
                      label: 'Carbos',
                      consumed: carbs,
                      goal: summary.carbsGoal,
                      color: c.carbs,
                      icon: Icon(Icons.grain_rounded, size: 16, color: c.carbs),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _MacroCard(
                      label: 'Grasas',
                      consumed: fat,
                      goal: summary.fatGoal,
                      color: c.fat,
                      icon: Icon(
                        Icons.water_drop_rounded,
                        size: 16,
                        color: c.fat,
                      ),
                    ),
                  ),
                ],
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
                      _DiaryFoodCard(
                        key: ValueKey(food.id),
                        food: food,
                        onTap: () => _openFoodDetail(context, food),
                        onEdit: food.id == null
                            ? null
                            : () => _editPortion(context, food),
                        onDelete: food.id == null
                            ? null
                            : () => _delete(context, food),
                      ),
                  ],
                ),
              const SizedBox(height: 20),
              const SectionHeader('Hidratación y pasos'),
              const SizedBox(height: 10),
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      child: _WaterBentoCard(
                        water: water,
                        goal: AppProvider.waterGoal,
                        onAdd: () => _changeWater(context, true),
                        onRemove: water == 0
                            ? null
                            : () => _changeWater(context, false),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child:
                          Selector<
                            AppProvider,
                            ({StepsReading value, bool loading})
                          >(
                            selector: (_, app) =>
                                (value: app.steps, loading: app.stepsLoading),
                            builder: (_, steps, _) => _StepsBentoCard(
                              isToday: isToday,
                              showGoal: true,
                              reading: steps.value,
                              loading: steps.loading,
                              onConnect: () =>
                                  app.syncSteps(requestPermission: true),
                              onRefresh: app.syncSteps,
                            ),
                          ),
                    ),
                  ],
                ),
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
  });

  final int calories;
  final int? goal;
  final int burned;

  @override
  Widget build(BuildContext context) {
    final c = HelpyTokens.of(context);
    final goal = this.goal;
    final difference = goal == null ? calories : goal - calories;
    final ratio = goal == null || goal <= 0
        ? 0.0
        : (calories / goal).clamp(0.0, 1.0);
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
                      'Calorías registradas',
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
                              '$calories',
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
                    if (goal != null && goal > 0) ...[
                      const SizedBox(height: 8),
                      Text(
                        over
                            ? 'Exceso: ${difference.abs()} kcal'
                            : 'Te quedan $difference kcal',
                        style: TextStyle(
                          color: over
                              ? c.danger
                              : c.heroInk.withValues(alpha: 0.74),
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                      if (burned > 0) ...[
                        const SizedBox(height: 3),
                        Text(
                          'Actividad · −$burned kcal',
                          style: TextStyle(
                            color: c.heroInk.withValues(alpha: 0.62),
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ],
                  ],
                ),
              ),
              if (goal != null) ...[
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
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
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
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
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
  });

  final String label;
  final int consumed;
  final int goal;
  final Color color;
  final Widget icon;

  @override
  Widget build(BuildContext context) {
    final c = HelpyTokens.of(context);
    final progress = goal <= 0 ? 0.0 : (consumed / goal).clamp(0.0, 1.0);
    final remaining = (goal - consumed).clamp(0, 9999);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: c.border),
        boxShadow: [
          BoxShadow(
            color: c.ink.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(9, 13, 9, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: SizedBox.square(
                    dimension: 24,
                    child: Center(child: icon),
                  ),
                ),
                const SizedBox(width: 5),
                Expanded(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: c.inkSoft,
                    ),
                  ),
                ),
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
                    '${consumed}g',
                    style: TextStyle(
                      fontSize: 19,
                      height: 1.05,
                      fontWeight: FontWeight.w800,
                      color: c.ink,
                      letterSpacing: -0.5,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                  if (goal > 0) ...[
                    const SizedBox(width: 2),
                    Text(
                      '/${goal}g',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: c.inkFaint,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: LinearProgressIndicator(
                value: progress,
                minHeight: 7,
                backgroundColor: color.withValues(alpha: 0.14),
                valueColor: AlwaysStoppedAnimation<Color>(color),
                semanticsLabel: 'Progreso de $label',
              ),
            ),
            if (goal > 0) ...[
              const SizedBox(height: 7),
              Text(
                consumed >= goal ? 'Meta lista' : 'Faltan ${remaining}g',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                  color: consumed >= goal ? color : c.inkFaint,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _StepsBentoCard extends StatelessWidget {
  const _StepsBentoCard({
    required this.isToday,
    required this.showGoal,
    required this.reading,
    required this.loading,
    required this.onConnect,
    required this.onRefresh,
  });

  final bool isToday;
  final bool showGoal;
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
    final pct = (progress * 100).round();
    final kmApprox = (count * 0.00075).toStringAsFixed(1);
    final canRefresh =
        reading.status == StepsStatus.ok ||
        (reading.status == StepsStatus.noData && !isIos);

    return AppCard(
      borderRadius: 20,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              DecoratedBox(
                decoration: BoxDecoration(
                  color: c.steps.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: SizedBox.square(
                  dimension: 34,
                  child: Icon(
                    Icons.directions_walk_rounded,
                    size: 19,
                    color: c.steps,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Pasos',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: c.ink,
                  ),
                ),
              ),
              if (showGoal)
                Text(
                  '$pct%',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: c.steps,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              '$count',
              style: TextStyle(
                fontSize: 21,
                height: 1.05,
                fontWeight: FontWeight.w800,
                color: c.ink,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            showGoal
                ? (count > 0
                      ? 'de 10 000 · $kmApprox km'
                      : 'Meta: 10 000 pasos')
                : (count > 0 ? '$kmApprox km aprox.' : 'Actividad diaria'),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: c.inkSoft,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: showGoal ? progress : (count > 0 ? 1.0 : 0.0),
              minHeight: 6,
              backgroundColor: c.tint,
              valueColor: AlwaysStoppedAnimation<Color>(c.steps),
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: !isToday || loading
                  ? null
                  : (canRefresh ? onRefresh : onConnect),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(0, 36),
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
    final pct = (progress * 100).round();
    final waveFill = water == 0 ? 0.0 : progress.clamp(0.14, 1.0);
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    final segments = goal.clamp(4, 10);
    return AppCard(
      borderRadius: 20,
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
              children: [
                Row(
                  children: [
                    DecoratedBox(
                      decoration: BoxDecoration(
                        color: c.water.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(11),
                      ),
                      child: SizedBox.square(
                        dimension: 34,
                        child: Icon(
                          Icons.water_drop_rounded,
                          size: 19,
                          color: c.water,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Agua',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: c.ink,
                        ),
                      ),
                    ),
                    Text(
                      '$pct%',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: c.water,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    '${water * 250} ml',
                    style: TextStyle(
                      fontSize: 21,
                      height: 1.05,
                      fontWeight: FontWeight.w800,
                      color: c.ink,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '$water de $goal vasos · ${goal * 250} ml',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: c.inkSoft,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    for (var i = 0; i < segments; i++) ...[
                      if (i > 0) const SizedBox(width: 3),
                      Expanded(
                        child: Container(
                          height: 6,
                          decoration: BoxDecoration(
                            color: i < water
                                ? c.water
                                : c.water.withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(999),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: onRemove,
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(0, 36),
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
                          minimumSize: const Size(0, 36),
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
    this.onEdit,
    this.onDelete,
  });

  final FoodLog food;
  final VoidCallback onTap;
  final VoidCallback? onEdit;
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
            DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: c.border),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(13),
                child: SizedBox.square(
                  dimension: 60,
                  child: _photo == null
                      ? fallback
                      : FutureBuilder<Uint8List?>(
                          future: _photo,
                          builder: (_, snapshot) => snapshot.data == null
                              ? fallback
                              : Image.memory(
                                  snapshot.data!,
                                  fit: BoxFit.cover,
                                  cacheWidth: 200,
                                  filterQuality: FilterQuality.medium,
                                  gaplessPlayback: true,
                                  semanticLabel: 'Foto de ${food.name}',
                                  errorBuilder: (_, _, _) => fallback,
                                ),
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
                      Text(
                        '${food.calories} kcal',
                        style: text.labelMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: c.inkSoft,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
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
            if (widget.onEdit != null || widget.onDelete != null)
              PopupMenuButton<String>(
                tooltip: 'Opciones para ${food.name}',
                onSelected: (action) => action == 'edit'
                    ? widget.onEdit?.call()
                    : widget.onDelete?.call(),
                itemBuilder: (_) => [
                  if (widget.onEdit != null)
                    const PopupMenuItem(
                      value: 'edit',
                      child: Text('Editar porción'),
                    ),
                  if (widget.onDelete != null)
                    const PopupMenuItem(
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
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: textColor,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
    ],
  );
}

class _MacroChipBox extends StatelessWidget {
  const _MacroChipBox(this.label, this.grams, this.color, this.icon);

  final String label;
  final int grams;
  final Color color;
  final Widget icon;

  @override
  Widget build(BuildContext context) {
    final c = HelpyTokens.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.24)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
        child: Column(
          children: [
            icon,
            const SizedBox(height: 4),
            Text(
              '${grams}g',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: c.ink,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: c.inkSoft,
              ),
            ),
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
    required this.activityDays,
    required this.onChanged,
  });

  final DateTime day;
  final DateTime today;
  final DateTime oldest;
  final List<bool> activityDays;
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
              for (final (index, date) in dates.indexed) ...[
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
                                  fontSize: 12,
                                  fontWeight: isSameDay(day, date)
                                      ? FontWeight.w700
                                      : FontWeight.w600,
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
                                    color: activityDays[index]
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
