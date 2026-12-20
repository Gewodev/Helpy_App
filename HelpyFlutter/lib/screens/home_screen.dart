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
                      MacroDrumstickIcon(size: 18, color: c.protein),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _MacroChipBox(
                      'Carbos',
                      food.carbs,
                      c.carbs,
                      MacroWheatIcon(size: 18, color: c.carbs),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _MacroChipBox(
                      'Grasas',
                      food.fat,
                      c.fat,
                      MacroAvocadoIcon(size: 18, color: c.fat),
                    ),
                  ),
                ],
              ),
              if (food.ingredients.isNotEmpty) ...[
                const SizedBox(height: 16),
                Text(
                  'Ingredientes (${food.ingredients.length})',
                  style: Theme.of(sheet).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                AppCard(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  color: c.tint,
                  child: Column(
                    children: [
                      for (var i = 0; i < food.ingredients.length; i++) ...[
                        if (i > 0) Divider(color: c.border, height: 14),
                        Builder(
                          builder: (_) {
                            final ing = food.ingredients[i];
                            return Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    '${ing.name} · ${ing.grams.round()} g',
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                      color: c.ink,
                                    ),
                                  ),
                                ),
                                Text(
                                  '${ing.caloriesFor(ing.grams).round()} kcal',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                    color: c.inkSoft,
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                                ),
                              ],
                            );
                          },
                        ),
                      ],
                    ],
                  ),
                ),
              ],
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
                child: Row(
                  children: [
                    const LogoMark(size: 28),
                    const SizedBox(width: 7),
                    Flexible(
                      flex: 0,
                      child: Text(
                        'Helpy',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: 'Manrope',
                          fontSize: 19,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.6,
                          color: c.ink,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Align(
                        alignment: Alignment.centerRight,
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
                                horizontal: 10,
                                vertical: 6,
                              ),
                              child: Text(
                                compactDate,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: c.inkSoft,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    _StreakPill(days: summary.streak),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              _DayStrip(
                day: day,
                today: today,
                oldest: oldest,
                activityDays: activityDays,
                onChanged: onDateChanged,
              ),
              const SizedBox(height: 18),
              _SummaryMetricsPager(
                calories: kcal,
                goal: summary.goal,
                burned: summary.burned,
                protein: protein,
                proteinGoal: summary.proteinGoal,
                carbs: carbs,
                carbsGoal: summary.carbsGoal,
                fat: fat,
                fatGoal: summary.fatGoal,
                water: water,
                isToday: isToday,
                onAddWater: () => _changeWater(context, true),
                onRemoveWater: water == 0
                    ? null
                    : () => _changeWater(context, false),
              ),
              const SizedBox(height: 22),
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
                _DiaryMealsBlock(
                  logs: logs,
                  onTap: (food) => _openFoodDetail(context, food),
                  onEdit: (food) => _editPortion(context, food),
                  onDelete: (food) => _delete(context, food),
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
    final over = difference < 0;
    final ringColor = over ? c.danger : c.heroInk;

    return AppCard(
      color: c.heroBg,
      borderColor: c.heroBorder,
      borderRadius: 24,
      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 20),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    goal != null && goal > 0
                        ? '${difference.abs()}'
                        : '$calories',
                    style: TextStyle(
                      fontFamily: 'Manrope',
                      color: over ? c.danger : c.heroInk,
                      fontSize: 44,
                      height: 1.0,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -1.8,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  goal != null && goal > 0
                      ? (over ? 'Calorías extra' : 'Calorías restantes')
                      : 'Calorías registradas',
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: over ? c.danger : c.heroInk.withValues(alpha: 0.72),
                  ),
                ),
                if (burned > 0) ...[
                  const SizedBox(height: 4),
                  Text(
                    '−$burned kcal activas',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: c.steps,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 12),
          CircularProgressRing(
            progress: goal == null ? 0.0 : ratio,
            size: 86,
            strokeWidth: 7.5,
            color: ringColor,
            trackColor: c.heroInk.withValues(alpha: 0.09),
            semanticsLabel: 'Progreso diario de calorías',
            child: Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(color: c.tint, shape: BoxShape.circle),
              child: Center(
                child: MacroFlameIcon(
                  size: 19,
                  color: over ? c.danger : c.heroInk,
                ),
              ),
            ),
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
    return AppCard(
      color: c.surface,
      borderRadius: 20,
      padding: const EdgeInsets.fromLTRB(11, 13, 11, 13),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              goal > 0 ? '${remaining}g' : '${consumed}g',
              style: TextStyle(
                fontFamily: 'Manrope',
                fontSize: 21,
                height: 1.05,
                fontWeight: FontWeight.w800,
                color: c.ink,
                letterSpacing: -0.6,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            goal > 0 ? (consumed >= goal ? '$label ✓' : '$label rest.') : label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: c.inkSoft,
            ),
          ),
          const SizedBox(height: 12),
          Center(
            child: CircularProgressRing(
              progress: progress,
              size: 56,
              strokeWidth: 5.5,
              color: color,
              trackColor: color.withValues(alpha: 0.13),
              semanticsLabel: 'Progreso de $label',
              child: Container(
                width: 26,
                height: 26,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.10),
                  shape: BoxShape.circle,
                ),
                child: Center(child: icon),
              ),
            ),
          ),
        ],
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
                          foregroundColor: contrastOnColor(c.water),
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
    final timeLabel = formatClock12(
      DateTime.fromMillisecondsSinceEpoch(food.timestamp),
    );

    return AppCard(
      borderRadius: 20,
      padding: EdgeInsets.zero,
      onTap: widget.onTap,
      child: Row(
        children: [
          ClipRRect(
            borderRadius: const BorderRadius.horizontal(
              left: Radius.circular(19),
            ),
            child: SizedBox(
              width: 82,
              height: 92,
              child: _photo == null
                  ? fallback
                  : FutureBuilder<Uint8List?>(
                      future: _photo,
                      builder: (_, snapshot) => snapshot.data == null
                          ? fallback
                          : Image.memory(
                              snapshot.data!,
                              fit: BoxFit.cover,
                              cacheWidth: 220,
                              filterQuality: FilterQuality.medium,
                              gaplessPlayback: true,
                              semanticLabel: 'Foto de ${food.name}',
                              errorBuilder: (_, _, _) => fallback,
                            ),
                    ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          food.name,
                          style: text.titleMedium?.copyWith(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w700,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 2.5,
                        ),
                        decoration: BoxDecoration(
                          color: c.tint,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          timeLabel,
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                            color: c.inkSoft,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      MacroFlameIcon(size: 15, color: c.ink),
                      const SizedBox(width: 4),
                      Text(
                        '${food.calories} calorías',
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w800,
                          color: c.ink,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 10,
                    runSpacing: 2,
                    children: [
                      _MacroIconStat(
                        MacroDrumstickIcon(size: 13, color: c.protein),
                        '${food.protein}g',
                        c.inkSoft,
                      ),
                      _MacroIconStat(
                        MacroWheatIcon(size: 13, color: c.carbs),
                        '${food.carbs}g',
                        c.inkSoft,
                      ),
                      _MacroIconStat(
                        MacroAvocadoIcon(size: 13, color: c.fat),
                        '${food.fat}g',
                        c.inkSoft,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          if (widget.onEdit != null || widget.onDelete != null)
            PopupMenuButton<String>(
              tooltip: 'Opciones para ${food.name}',
              padding: EdgeInsets.zero,
              iconSize: 19,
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
            )
          else
            const SizedBox(width: 10),
        ],
      ),
    );
  }
}

class _SummaryMetricsPager extends StatefulWidget {
  const _SummaryMetricsPager({
    required this.calories,
    required this.goal,
    required this.burned,
    required this.protein,
    required this.proteinGoal,
    required this.carbs,
    required this.carbsGoal,
    required this.fat,
    required this.fatGoal,
    required this.water,
    required this.isToday,
    required this.onAddWater,
    required this.onRemoveWater,
  });

  final int calories;
  final int? goal;
  final int burned;
  final int protein;
  final int proteinGoal;
  final int carbs;
  final int carbsGoal;
  final int fat;
  final int fatGoal;
  final int water;
  final bool isToday;
  final VoidCallback onAddWater;
  final VoidCallback? onRemoveWater;

  @override
  State<_SummaryMetricsPager> createState() => _SummaryMetricsPagerState();
}

class _SummaryMetricsPagerState extends State<_SummaryMetricsPager> {
  final _ctrl = PageController();
  int _page = 0;

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = HelpyTokens.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        RepaintBoundary(
          child: _CalorieHeroCard(
            calories: widget.calories,
            goal: widget.goal,
            burned: widget.burned,
          ),
        ),
        const SizedBox(height: 12),
        AnimatedCrossFade(
          duration: const Duration(milliseconds: 220),
          crossFadeState: _page == 0
              ? CrossFadeState.showFirst
              : CrossFadeState.showSecond,
          firstChild: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _MacroCard(
                  label: 'Proteína',
                  consumed: widget.protein,
                  goal: widget.proteinGoal,
                  color: c.protein,
                  icon: MacroDrumstickIcon(size: 16, color: c.protein),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _MacroCard(
                  label: 'Carbos',
                  consumed: widget.carbs,
                  goal: widget.carbsGoal,
                  color: c.carbs,
                  icon: MacroWheatIcon(size: 16, color: c.carbs),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _MacroCard(
                  label: 'Grasas',
                  consumed: widget.fat,
                  goal: widget.fatGoal,
                  color: c.fat,
                  icon: MacroAvocadoIcon(size: 16, color: c.fat),
                ),
              ),
            ],
          ),
          secondChild: AppCard(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                Icon(Icons.water_drop_rounded, color: c.water, size: 22),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    '${widget.water}/${AppProvider.waterGoal} vasos hoy',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: c.ink,
                    ),
                  ),
                ),
                IconButton.outlined(
                  onPressed: widget.onRemoveWater,
                  icon: const Icon(Icons.remove_rounded, size: 17),
                  constraints: const BoxConstraints.tightFor(
                    width: 34,
                    height: 34,
                  ),
                  padding: EdgeInsets.zero,
                ),
                const SizedBox(width: 6),
                IconButton.filled(
                  onPressed: widget.onAddWater,
                  icon: const Icon(Icons.add_rounded, size: 17),
                  constraints: const BoxConstraints.tightFor(
                    width: 34,
                    height: 34,
                  ),
                  padding: EdgeInsets.zero,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 10),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (var i = 0; i < 2; i++)
              GestureDetector(
                onTap: () => setState(() => _page = i),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  width: _page == i ? 7 : 6,
                  height: _page == i ? 7 : 6,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: _page == i ? c.ink : c.border,
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _DiaryMealsBlock extends StatefulWidget {
  const _DiaryMealsBlock({
    required this.logs,
    required this.onTap,
    required this.onEdit,
    required this.onDelete,
  });

  final List<FoodLog> logs;
  final ValueChanged<FoodLog> onTap;
  final ValueChanged<FoodLog> onEdit;
  final ValueChanged<FoodLog> onDelete;

  @override
  State<_DiaryMealsBlock> createState() => _DiaryMealsBlockState();
}

class _DiaryMealsBlockState extends State<_DiaryMealsBlock> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final c = HelpyTokens.of(context);
    final hasMore = widget.logs.length > 3;
    final visible = (!_expanded && hasMore)
        ? widget.logs.take(3).toList()
        : widget.logs;
    final hiddenCount = widget.logs.length - 3;

    return AnimatedSize(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < visible.length; i++) ...[
            if (i > 0) const SizedBox(height: 10),
            _DiaryFoodCard(
              key: ValueKey(visible[i].id),
              food: visible[i],
              onTap: () => widget.onTap(visible[i]),
              onEdit: visible[i].id == null
                  ? null
                  : () => widget.onEdit(visible[i]),
              onDelete: visible[i].id == null
                  ? null
                  : () => widget.onDelete(visible[i]),
            ),
          ],
          if (hasMore) ...[
            const SizedBox(height: 8),
            Material(
              color: c.surface,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
                side: BorderSide(color: c.border),
              ),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: () => setState(() => _expanded = !_expanded),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        _expanded ? 'Ver menos' : 'Ver más (+$hiddenCount)',
                        style: TextStyle(
                          fontFamily: 'Manrope',
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                          color: c.ink,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Icon(
                        _expanded
                            ? Icons.keyboard_arrow_up_rounded
                            : Icons.keyboard_arrow_down_rounded,
                        size: 18,
                        color: c.inkSoft,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _MacroIconStat extends StatelessWidget {
  const _MacroIconStat(this.icon, this.value, this.textColor);
  final Widget icon;
  final String value;
  final Color textColor;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      icon,
      const SizedBox(width: 4),
      Text(
        value,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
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
    const labels = ['L', 'M', 'X', 'J', 'V', 'S', 'D'];
    final weekEnd = today.difference(day).inDays < 7 ? today : day;
    final dates = List.generate(
      7,
      (i) => DateTime(weekEnd.year, weekEnd.month, weekEnd.day - 6 + i),
    );
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        for (final (index, date) in dates.indexed)
          Expanded(
            child: Semantics(
              selected: isSameDay(day, date),
              child: InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: date.isBefore(oldest) ? null : () => onChanged(date),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _DashedDayCircle(
                        label: labels[date.weekday - 1],
                        selected: isSameDay(day, date),
                        active: activityDays[index],
                        c: c,
                      ),
                      const SizedBox(height: 5),
                      Text(
                        '${date.day}',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: isSameDay(day, date)
                              ? FontWeight.w800
                              : FontWeight.w600,
                          color: isSameDay(day, date) ? c.ink : c.inkSoft,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _DashedDayCircle extends StatelessWidget {
  const _DashedDayCircle({
    required this.label,
    required this.selected,
    required this.active,
    required this.c,
  });

  final String label;
  final bool selected;
  final bool active;
  final HelpyTokens c;

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: 34,
      child: CustomPaint(
        painter: _DayRingPainter(
          color: selected ? c.ink : (active ? c.inkSoft : c.border),
          dashed: !selected,
          fill: selected ? c.surface : Colors.transparent,
        ),
        child: Center(
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
              color: selected ? c.ink : (active ? c.ink : c.inkSoft),
            ),
          ),
        ),
      ),
    );
  }
}

class _DayRingPainter extends CustomPainter {
  const _DayRingPainter({
    required this.color,
    required this.dashed,
    required this.fill,
  });

  final Color color;
  final bool dashed;
  final Color fill;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = (size.width / 2) - 1.5;
    if (fill.a > 0) {
      canvas.drawCircle(center, radius, Paint()..color = fill);
    }
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = dashed ? 1.2 : 1.7
      ..strokeCap = StrokeCap.round;
    if (!dashed) {
      canvas.drawCircle(center, radius, paint);
      return;
    }
    final rect = Rect.fromCircle(center: center, radius: radius);
    const segments = 10;
    const sweep = (2 * math.pi) / segments;
    for (var i = 0; i < segments; i++) {
      canvas.drawArc(rect, i * sweep, sweep * 0.56, false, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _DayRingPainter old) =>
      old.color != color || old.dashed != dashed || old.fill != fill;
}
