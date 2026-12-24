import 'dart:math' as math;
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../models/food_log.dart';
import '../providers/app_provider.dart';
import '../services/health_service.dart';
import '../theme/app_colors.dart';
import '../widgets/common_widgets.dart';
import '../widgets/food_icons.dart';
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
    final confirm = await showHelpyConfirmDialog(
      context,
      title: 'Quitar alimento',
      message: '¿Deseas quitar «${food.name}» de tu diario?',
      confirmLabel: 'Quitar',
      destructive: true,
      icon: Icons.delete_outline_rounded,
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
    final slot = mealSlotFor(food.mealType);
    final photoFuture = food.hasPhoto && food.id != null
        ? context.read<AppProvider>().foodPhoto(food.id!)
        : null;
    showHelpySheet<void>(
      context,
      title: food.name,
      subtitle:
          '${slot.label} · ${formatClock12(DateTime.fromMillisecondsSinceEpoch(food.timestamp))}',
      builder: (sheet) {
        final c = HelpyTokens.of(sheet);
        final text = Theme.of(sheet).textTheme;
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (photoFuture != null)
              FutureBuilder<Uint8List?>(
                future: photoFuture,
                builder: (_, snapshot) {
                  final bytes = snapshot.data;
                  if (bytes == null) return const SizedBox.shrink();
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 14),
                    child: ClipRSuperellipse(
                      borderRadius: BorderRadius.circular(AppRadius.lg),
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
                  );
                },
              ),
            AppCard(
              color: c.tint,
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 16),
              child: Row(
                children: [
                  _FoodFact('${food.calories}', 'kcal', c.ink),
                  _FoodFact('${food.protein} g', 'Proteína', c.protein),
                  _FoodFact('${food.carbs} g', 'Carbos', c.carbs),
                  _FoodFact('${food.fat} g', 'Grasas', c.fat),
                ],
              ),
            ),
            if (food.ingredients.isNotEmpty) ...[
              const SizedBox(height: 20),
              SectionHeader(
                'Ingredientes',
                trailing: '${food.ingredients.length}',
              ),
              const SizedBox(height: 10),
              GroupedSurface(
                color: c.tint,
                children: [
                  for (final ing in food.ingredients)
                    HelpyRow(
                      title: ing.name,
                      subtitle: '${ing.grams.round()} g',
                      value: '${ing.caloriesFor(ing.grams).round()} kcal',
                    ),
                ],
              ),
            ],
            if (food.id != null) ...[
              const SizedBox(height: 20),
              FilledButton(
                onPressed: () {
                  Navigator.pop(sheet);
                  _editPortion(context, food);
                },
                child: const Text('Editar porción'),
              ),
              const SizedBox(height: 8),
              TextButton(
                onPressed: () {
                  Navigator.pop(sheet);
                  _delete(context, food);
                },
                style: TextButton.styleFrom(
                  foregroundColor: c.danger,
                  minimumSize: const Size.fromHeight(48),
                  textStyle: text.labelLarge,
                ),
                child: const Text('Quitar alimento'),
              ),
            ],
          ],
        );
      },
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
            int burned,
            int goal,
            int baseGoal,
            bool countsExercise,
            int proteinGoal,
            int carbsGoal,
            int fatGoal,
            int streak,
          })
        >((app) {
          final burned = app.burnedCaloriesForDay(day);
          final dayGoals = app.nutritionGoalsForDay(day);
          return (
            burned: burned,
            goal: app.effectiveCalorieGoalForDay(day),
            baseGoal: dayGoals.calories,
            countsExercise: app.profile.includeBurnedCalories,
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
    final isToday = isSameDay(day, today);
    final oldest = DateTime(2000);

    return HelpyScrollPage(
      title: _dayTitle(day, today),
      subtitle: _daySubtitle(day),
      leading: const LogoMark(size: 32),
      center: HelpyStreakHeaderPill(
        days: summary.streak,
        activeDays: activityDays,
        tooltip: summary.streak == 1
            ? 'Racha: 1 día'
            : 'Racha: ${summary.streak} días',
      ),
      trailing: CircleIconButton(
        icon: CupertinoIcons.calendar,
        tooltip: 'Elegir fecha',
        onPressed: () async {
          final picked = await showHelpyDatePicker(
            context,
            initialDate: day,
            firstDate: oldest,
            lastDate: today,
          );
          if (context.mounted && picked != null) onDateChanged(picked);
        },
      ),
      onRefresh: () async {
        try {
          await Future.wait([app.refreshAll(day: day), app.syncSteps()]);
        } catch (_) {
          if (context.mounted) {
            showToast(context, 'No se pudo actualizar el diario.', error: true);
          }
        }
      },
      children: [
        Reveal(
          order: 0,
          child: _DayStrip(
            day: day,
            today: today,
            oldest: oldest,
            onChanged: onDateChanged,
          ),
        ),
        const SizedBox(height: 14),
        Reveal(
          order: 1,
          child: RepaintBoundary(
            child: _CalorieHeroCard(
              calories: kcal,
              goal: summary.goal,
              baseGoal: summary.baseGoal,
              burned: summary.burned,
              countsExercise: summary.countsExercise,
              macros: [
                (
                  label: 'Proteína',
                  grams: protein,
                  goal: summary.proteinGoal,
                  color: c.protein,
                ),
                (
                  label: 'Carbos',
                  grams: carbs,
                  goal: summary.carbsGoal,
                  color: c.carbs,
                ),
                (
                  label: 'Grasas',
                  grams: fat,
                  goal: summary.fatGoal,
                  color: c.fat,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.section),
        Reveal(
          order: 3,
          child: SectionHeader(
            isToday ? 'Comidas de hoy' : 'Comidas',
            trailing: logs.isEmpty
                ? null
                : '${logs.length} ${logs.length == 1 ? 'registro' : 'registros'}',
          ),
        ),
        const SizedBox(height: 10),
        Reveal(
          order: 4,
          child: logs.isEmpty
              ? AppCard(
                  padding: EdgeInsets.zero,
                  child: HelpyEmptyState(
                    icon: Icons.restaurant_rounded,
                    title: isToday
                        ? 'Aún no registras comidas'
                        : 'Sin comidas este día',
                    message:
                        'Busca un alimento, toma una foto o lee su código de barras.',
                    actionLabel: 'Añadir comida',
                    onAction: () => Navigator.of(context).push<bool>(
                      MaterialPageRoute(builder: (_) => SearchScreen(day: day)),
                    ),
                  ),
                )
              : _DiaryMealsBlock(
                  logs: logs,
                  onTap: (food) => _openFoodDetail(context, food),
                  onDelete: (food) => _delete(context, food),
                ),
        ),
        const SizedBox(height: AppSpacing.section),
        const Reveal(order: 5, child: SectionHeader('Agua y pasos')),
        const SizedBox(height: 10),
        Reveal(
          order: 6,
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child:
                      Selector<
                        AppProvider,
                        ({int ml, bool synced, bool loading})
                      >(
                        selector: (_, a) => (
                          ml: a.waterMlForDay(day),
                          synced: isToday && a.isHealthWaterAutoSynced,
                          loading: a.stepsLoading,
                        ),
                        builder: (_, w, _) => _WaterCard(
                          waterMl: w.ml,
                          syncedFromHealth: w.synced,
                          syncLoading: w.loading,
                          onRefreshHealth: app.syncSteps,
                          onAdd: () => _changeWater(context, true),
                          onRemove: w.ml <= 0
                              ? null
                              : () => _changeWater(context, false),
                        ),
                      ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child:
                      Selector<
                        AppProvider,
                        ({StepsReading value, bool loading, int goal})
                      >(
                        selector: (_, app) => (
                          value: app.steps,
                          loading: app.stepsLoading,
                          goal: app.profile.stepGoal,
                        ),
                        builder: (_, steps, _) => _StepsCard(
                          isToday: isToday,
                          goal: steps.goal,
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
        ),
      ],
    );
  }
}

const _weekdays = [
  'lunes',
  'martes',
  'miércoles',
  'jueves',
  'viernes',
  'sábado',
  'domingo',
];

String _dayTitle(DateTime day, DateTime today) {
  if (isSameDay(day, today)) return 'Hoy';
  if (isSameDay(day, DateTime(today.year, today.month, today.day - 1))) {
    return 'Ayer';
  }
  final name = _weekdays[day.weekday - 1];
  return '${name[0].toUpperCase()}${name.substring(1)}';
}

String _daySubtitle(DateTime day) =>
    '${_weekdays[day.weekday - 1]}, ${day.day} de ${kSpanishMonths[day.month - 1]}'
    '${day.year == DateTime.now().year ? '' : ' de ${day.year}'}';

/// Miles separados con espacio fino, como pide el español.
String _thousands(int value) {
  final digits = value.abs().toString();
  if (digits.length < 5) return '$value';
  final buffer = StringBuffer(value < 0 ? '−' : '');
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) buffer.write('\u202F');
    buffer.write(digits[i]);
  }
  return buffer.toString();
}

typedef _Macro = ({String label, int grams, int goal, Color color});

/// Resumen del día: lo que queda en el anillo y la cuenta que lo explica.
class _CalorieHeroCard extends StatelessWidget {
  const _CalorieHeroCard({
    required this.calories,
    required this.goal,
    required this.baseGoal,
    required this.burned,
    required this.countsExercise,
    required this.macros,
  });

  final int calories;
  final int goal;
  final int baseGoal;
  final int burned;
  final bool countsExercise;
  final List<_Macro> macros;

  @override
  Widget build(BuildContext context) {
    final c = HelpyTokens.of(context);
    final text = Theme.of(context).textTheme;
    final remaining = goal - calories;
    final over = remaining < 0;
    final ratio = goal <= 0 ? 0.0 : (calories / goal).clamp(0.0, 1.0);
    // Lo que no explican la meta ni el ejercicio viene del día anterior.
    final carried = goal - baseGoal - (countsExercise ? burned : 0);
    final largeText = MediaQuery.textScalerOf(context).scale(16) > 20;

    final ring = CircularProgressRing(
      progress: ratio,
      size: 142,
      strokeWidth: 13,
      color: over ? c.danger : c.accent,
      trackColor: c.tint,
      semanticsLabel: 'Progreso diario de calorías',
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 22),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CountUp(
                remaining.abs(),
                style: text.headlineLarge?.copyWith(
                  fontSize: 34,
                  height: 1.05,
                  color: over ? c.danger : c.ink,
                ),
              ),
              Text(
                over ? 'kcal de más' : 'kcal restantes',
                style: text.labelMedium,
              ),
            ],
          ),
        ),
      ),
    );
    final facts = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text('Calorías', style: text.titleLarge),
        const SizedBox(height: 8),
        _CalorieFact(label: 'Meta', value: '$baseGoal'),
        _CalorieFact(label: 'Comidas', value: '$calories'),
        if (burned > 0)
          _CalorieFact(
            label: countsExercise ? 'Actividad' : 'Quemadas',
            value: countsExercise ? '+$burned' : '$burned',
          ),
        if (carried != 0)
          _CalorieFact(
            label: 'De ayer',
            value: carried > 0 ? '+$carried' : '−${carried.abs()}',
          ),
      ],
    );

    return BezelCard(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 18),
      child: Column(
        children: [
          if (largeText) ...[
            ring,
            const SizedBox(height: 16),
            facts,
          ] else
            Row(
              children: [
                Flexible(
                  child: FittedBox(fit: BoxFit.scaleDown, child: ring),
                ),
                const SizedBox(width: 22),
                Expanded(child: facts),
              ],
            ),
          const SizedBox(height: 20),
          Divider(color: c.border, height: 1),
          const SizedBox(height: 16),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final (i, macro) in macros.indexed) ...[
                if (i > 0) const SizedBox(width: 16),
                Expanded(child: _MacroMeter(macro)),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _CalorieFact extends StatelessWidget {
  const _CalorieFact({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3.5),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: text.bodyMedium,
            ),
          ),
          const SizedBox(width: 6),
          Text(
            value,
            style: text.titleSmall?.copyWith(
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}

class _MacroMeter extends StatelessWidget {
  const _MacroMeter(this.macro);

  final _Macro macro;

  @override
  Widget build(BuildContext context) {
    final c = HelpyTokens.of(context);
    final text = Theme.of(context).textTheme;
    final (:label, :grams, :goal, :color) = macro;
    final progress = goal <= 0 ? 0.0 : (grams / goal).clamp(0.0, 1.0);
    return Semantics(
      label: '$label: $grams de $goal gramos',
      excludeSemantics: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: text.labelMedium,
          ),
          const SizedBox(height: 3),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                CountUp(grams, style: text.titleLarge),
                Text(' / $goal g', style: text.bodySmall),
              ],
            ),
          ),
          const SizedBox(height: 8),
          _Meter(value: progress, color: color, track: c.tint),
        ],
      ),
    );
  }
}

/// Barra redondeada que se llena al cargar.
class _Meter extends StatelessWidget {
  const _Meter({required this.value, required this.color, required this.track});

  final double value;
  final Color color;
  final Color track;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(begin: 0, end: value),
    duration: HelpyMotion.reduced(context) ? Duration.zero : HelpyMotion.data,
    curve: HelpyMotion.easeOut,
    builder: (_, shown, _) => SizedBox(
      height: 7,
      width: double.infinity,
      child: CustomPaint(painter: _MeterPainter(shown, color, track)),
    ),
  );
}

class _MeterPainter extends CustomPainter {
  const _MeterPainter(this.value, this.color, this.track);

  final double value;
  final Color color;
  final Color track;

  @override
  void paint(Canvas canvas, Size size) {
    final radius = Radius.circular(size.height / 2);
    canvas.drawRRect(
      RRect.fromRectAndRadius(Offset.zero & size, radius),
      Paint()..color = track,
    );
    if (value <= 0) return;
    // Nunca más estrecha que su propio redondeo.
    final width = math.max(size.height, size.width * value);
    canvas.drawRRect(
      RRect.fromRectAndRadius(Offset.zero & Size(width, size.height), radius),
      Paint()..color = color,
    );
  }

  @override
  bool shouldRepaint(covariant _MeterPainter old) =>
      old.value != value || old.color != color || old.track != track;
}

/// Cabecera común de las tarjetas de agua y pasos.
class _MetricHeader extends StatelessWidget {
  const _MetricHeader({
    required this.icon,
    required this.label,
    required this.color,
    required this.percent,
  });

  final IconData icon;
  final String label;
  final Color color;
  final int percent;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Row(
      children: [
        Icon(icon, size: 20, color: color),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: text.titleMedium,
          ),
        ),
        Text(
          '$percent%',
          style: text.labelMedium?.copyWith(
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}

class _StepsCard extends StatelessWidget {
  const _StepsCard({
    required this.isToday,
    required this.goal,
    required this.reading,
    required this.loading,
    required this.onConnect,
    required this.onRefresh,
  });

  final bool isToday;
  final int goal;
  final StepsReading reading;
  final bool loading;
  final VoidCallback onConnect;
  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context) {
    final c = HelpyTokens.of(context);
    final text = Theme.of(context).textTheme;
    final isIos = Theme.of(context).platform == TargetPlatform.iOS;
    final healthName = isIos ? 'Apple Salud' : 'Health Connect';
    final connected = reading.status == StepsStatus.ok;
    final count = connected && isToday ? reading.steps : 0;
    final progress = (goal <= 0 ? 0.0 : count / goal).clamp(0.0, 1.0);
    final km = reading.distanceMeters > 0
        ? reading.distanceKm
        : count * 0.00075;
    final canRefresh =
        connected || (reading.status == StepsStatus.noData && !isIos);
    final label = switch (reading.status) {
      _ when !isToday => 'Solo hoy',
      StepsStatus.ok => 'Sincronizado',
      StepsStatus.noData => 'Actualizar',
      StepsStatus.unavailable => 'No disponible',
      _ => 'Conectar',
    };
    final action = !isToday || loading
        ? null
        : (canRefresh ? onRefresh : onConnect);

    return AppCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _MetricHeader(
            icon: Icons.directions_walk_rounded,
            label: 'Pasos',
            color: c.steps,
            percent: (progress * 100).round(),
          ),
          const SizedBox(height: 14),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              _thousands(count),
              style: text.headlineMedium?.copyWith(
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
          const SizedBox(height: 1),
          Text(
            count > 0
                ? 'de ${_thousands(goal)} · ${km.toStringAsFixed(1).replaceAll('.', ',')} km'
                : 'Meta ${_thousands(goal)}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: text.bodySmall,
          ),
          const SizedBox(height: 12),
          _Meter(value: progress, color: c.steps, track: c.tint),
          const Spacer(),
          const SizedBox(height: 14),
          Semantics(
            button: true,
            enabled: action != null,
            label: '$healthName: $label',
            excludeSemantics: true,
            child: Material(
              color: c.tint,
              shape: const StadiumBorder(),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: action,
                child: SizedBox(
                  height: 40,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        if (loading)
                          const CupertinoActivityIndicator(radius: 8)
                        else
                          HealthSourceMark(size: 22, isIos: isIos),
                        const SizedBox(width: 7),
                        Flexible(
                          child: Text(
                            label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: text.titleSmall?.copyWith(fontSize: 13.5),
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
      ),
    );
  }
}

class _WaterCard extends StatelessWidget {
  const _WaterCard({
    required this.waterMl,
    required this.syncedFromHealth,
    required this.syncLoading,
    required this.onRefreshHealth,
    required this.onAdd,
    required this.onRemove,
  });

  final int waterMl;
  final bool syncedFromHealth;
  final bool syncLoading;
  final VoidCallback onRefreshHealth;
  final VoidCallback onAdd;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    final c = HelpyTokens.of(context);
    final text = Theme.of(context).textTheme;
    const goalMl = AppProvider.waterGoalMl;
    final progress = goalMl <= 0 ? 0.0 : (waterMl / goalMl).clamp(0.0, 1.0);

    return AppCard(
      padding: EdgeInsets.zero,
      child: Stack(
        children: [
          Positioned.fill(
            child: TweenAnimationBuilder<double>(
              tween: Tween<double>(begin: 0, end: progress),
              duration: HelpyMotion.reduced(context)
                  ? Duration.zero
                  : HelpyMotion.data,
              curve: HelpyMotion.easeOut,
              builder: (_, fill, _) => CustomPaint(
                painter: _LiquidWaterPainter(fill: fill, color: c.water),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _MetricHeader(
                  icon: CupertinoIcons.drop_fill,
                  label: 'Agua',
                  color: c.water,
                  percent: (progress * 100).round(),
                ),
                const SizedBox(height: 14),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    '$waterMl ml',
                    style: text.headlineMedium?.copyWith(
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
                const SizedBox(height: 1),
                Text(
                  'Meta $goalMl ml',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: text.bodySmall,
                ),
                const Spacer(),
                const SizedBox(height: 33),
                if (syncedFromHealth)
                  Semantics(
                    button: true,
                    label: 'Agua sincronizada. Actualizar',
                    excludeSemantics: true,
                    child: Material(
                      color: c.surface.withValues(alpha: 0.8),
                      shape: const StadiumBorder(),
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        onTap: syncLoading ? null : onRefreshHealth,
                        child: SizedBox(
                          height: 40,
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              if (syncLoading)
                                const CupertinoActivityIndicator(radius: 8)
                              else
                                HealthSourceMark(
                                  size: 22,
                                  isIos:
                                      Theme.of(context).platform ==
                                      TargetPlatform.iOS,
                                ),
                              const SizedBox(width: 7),
                              Flexible(
                                child: Text(
                                  'Sincronizado',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: text.titleSmall?.copyWith(
                                    fontSize: 13.5,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  )
                else
                  Row(
                    children: [
                      Expanded(
                        child: _WaterButton(
                          icon: CupertinoIcons.minus,
                          tooltip: 'Quitar vaso',
                          onTap: onRemove,
                          background: c.surface.withValues(alpha: 0.8),
                          foreground: c.ink,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _WaterButton(
                          icon: CupertinoIcons.plus,
                          tooltip: 'Agregar vaso',
                          onTap: onAdd,
                          background: c.water,
                          foreground: Colors.white,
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

class _WaterButton extends StatelessWidget {
  const _WaterButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
    required this.background,
    required this.foreground,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onTap;
  final Color background;
  final Color foreground;

  @override
  Widget build(BuildContext context) => Tooltip(
    message: tooltip,
    child: TactileTap(
      enabled: onTap != null,
      child: Material(
        color: background,
        shape: const StadiumBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap == null
              ? null
              : () {
                  HapticFeedback.lightImpact();
                  onTap!();
                },
          child: SizedBox(
            height: 40,
            child: Icon(
              icon,
              size: 18,
              color: onTap == null
                  ? HelpyTokens.of(context).inkFaint
                  : foreground,
            ),
          ),
        ),
      ),
    ),
  );
}

class _LiquidWaterPainter extends CustomPainter {
  const _LiquidWaterPainter({required this.fill, required this.color});

  final double fill;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    if (fill <= 0.005) return;
    final clamped = fill.clamp(0.0, 1.0);
    final levelY = size.height * (1.0 - (0.10 + clamped * 0.68));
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

/// Miniatura de un registro: su foto, el dibujo del alimento o un símbolo.
class _FoodThumb extends StatefulWidget {
  const _FoodThumb(this.food);

  final FoodLog food;

  @override
  State<_FoodThumb> createState() => _FoodThumbState();
}

class _FoodThumbState extends State<_FoodThumb> {
  static const _size = 52.0;
  Future<Uint8List?>? _photo;

  @override
  void initState() {
    super.initState();
    _loadPhoto();
  }

  @override
  void didUpdateWidget(covariant _FoodThumb old) {
    super.didUpdateWidget(old);
    if (old.food.id != widget.food.id ||
        old.food.hasPhoto != widget.food.hasPhoto) {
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
    final fallback =
        buildExactFoodIcon(widget.food.name, size: _size) ??
        ColoredBox(
          color: c.tint,
          child: Icon(Icons.restaurant_rounded, color: c.inkSoft, size: 22),
        );
    return ClipRSuperellipse(
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: SizedBox.square(
        dimension: _size,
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
                        filterQuality: FilterQuality.medium,
                        gaplessPlayback: true,
                        semanticLabel: 'Foto de ${widget.food.name}',
                        errorBuilder: (_, _, _) => fallback,
                      ),
              ),
      ),
    );
  }
}

/// Fila del diario. Se toca para ver el detalle y se desliza para quitar.
class _DiaryFoodRow extends StatelessWidget {
  const _DiaryFoodRow({
    super.key,
    required this.food,
    required this.onTap,
    required this.onDelete,
  });

  final FoodLog food;
  final VoidCallback onTap;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final c = HelpyTokens.of(context);
    final text = Theme.of(context).textTheme;
    final time = formatClock12(
      DateTime.fromMillisecondsSinceEpoch(food.timestamp),
    );
    final row = InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 11, 16, 11),
        child: Row(
          children: [
            _FoodThumb(food),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    food.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: text.titleMedium,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '$time · P ${food.protein} · C ${food.carbs} · G ${food.fat}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: text.bodySmall?.copyWith(
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                    semanticsLabel:
                        '$time, ${food.protein} gramos de proteína, ${food.carbs} de carbohidratos, ${food.fat} de grasa',
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  '${food.calories}',
                  style: text.titleLarge?.copyWith(
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                Text('kcal', style: text.labelSmall),
              ],
            ),
          ],
        ),
      ),
    );
    if (onDelete == null) return row;
    return Dismissible(
      key: ValueKey('diario-${food.id}'),
      direction: DismissDirection.endToStart,
      dismissThresholds: const {DismissDirection.endToStart: 0.3},
      // La fila solo sale cuando el diario la quita tras confirmar.
      confirmDismiss: (_) async {
        onDelete!();
        return false;
      },
      background: ColoredBox(
        color: c.danger,
        child: const Align(
          alignment: Alignment.centerRight,
          child: Padding(
            padding: EdgeInsets.only(right: 24),
            child: Icon(CupertinoIcons.trash_fill, color: Colors.white),
          ),
        ),
      ),
      child: Material(color: c.surface, child: row),
    );
  }
}

class _DiaryMealsBlock extends StatefulWidget {
  const _DiaryMealsBlock({
    required this.logs,
    required this.onTap,
    required this.onDelete,
  });

  final List<FoodLog> logs;
  final ValueChanged<FoodLog> onTap;
  final ValueChanged<FoodLog> onDelete;

  @override
  State<_DiaryMealsBlock> createState() => _DiaryMealsBlockState();
}

class _DiaryMealsBlockState extends State<_DiaryMealsBlock> {
  static const _visible = 3;
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final c = HelpyTokens.of(context);
    final text = Theme.of(context).textTheme;
    final hidden = math.max(0, widget.logs.length - _visible);
    final shown = _expanded ? widget.logs : widget.logs.take(_visible);

    return AnimatedSize(
      duration: HelpyMotion.reduced(context)
          ? Duration.zero
          : HelpyMotion.standard,
      curve: HelpyMotion.easeOut,
      alignment: Alignment.topCenter,
      child: GroupedSurface(
        dividerIndent: 80,
        children: [
          for (final food in shown)
            _DiaryFoodRow(
              key: ValueKey(food.id),
              food: food,
              onTap: () => widget.onTap(food),
              onDelete: food.id == null ? null : () => widget.onDelete(food),
            ),
          if (hidden > 0)
            InkWell(
              onTap: () => setState(() => _expanded = !_expanded),
              child: SizedBox(
                height: 50,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      _expanded ? 'Ver menos' : 'Ver más ($hidden)',
                      style: text.titleSmall,
                    ),
                    const SizedBox(width: 6),
                    AnimatedRotation(
                      turns: _expanded ? 0.5 : 0,
                      duration: HelpyMotion.quick,
                      curve: HelpyMotion.easeOut,
                      child: Icon(
                        CupertinoIcons.chevron_down,
                        size: 15,
                        color: c.inkSoft,
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _FoodFact extends StatelessWidget {
  const _FoodFact(this.value, this.label, this.color);

  final String value;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Expanded(
      child: Column(
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              style: text.titleLarge?.copyWith(
                fontSize: 19,
                fontWeight: FontWeight.w700,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
          const SizedBox(height: 6),
          SizedBox(
            width: 22,
            height: 4,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: text.labelMedium,
          ),
        ],
      ),
    );
  }
}

/// Semanas deslizables. La primera página termina en hoy.
class _DayStrip extends StatefulWidget {
  const _DayStrip({
    required this.day,
    required this.today,
    required this.oldest,
    required this.onChanged,
  });

  final DateTime day;
  final DateTime today;
  final DateTime oldest;
  final ValueChanged<DateTime> onChanged;

  @override
  State<_DayStrip> createState() => _DayStripState();
}

class _DayStripState extends State<_DayStrip> {
  late final PageController _pages = PageController(initialPage: _pageOf());

  int _daysBetween(DateTime from, DateTime to) => DateTime.utc(
    to.year,
    to.month,
    to.day,
  ).difference(DateTime.utc(from.year, from.month, from.day)).inDays;

  int _pageOf() => math.max(0, _daysBetween(widget.day, widget.today)) ~/ 7;

  @override
  void didUpdateWidget(covariant _DayStrip old) {
    super.didUpdateWidget(old);
    if (isSameDay(old.day, widget.day) && isSameDay(old.today, widget.today)) {
      return;
    }
    final target = _pageOf();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_pages.hasClients || _pages.page?.round() == target) {
        return;
      }
      _pages.animateToPage(
        target,
        duration: const Duration(milliseconds: 420),
        curve: HelpyMotion.sheet,
      );
    });
  }

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final today = widget.today;
    final scale = MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.3);
    return SizedBox(
      height: 46 + scale.scale(12) * 1.7,
      child: PageView.builder(
        controller: _pages,
        reverse: true,
        itemCount: _daysBetween(widget.oldest, today) ~/ 7 + 1,
        itemBuilder: (context, page) => Row(
          children: [
            for (var i = 6; i >= 0; i--)
              Expanded(
                child: _DayCell(
                  date: DateTime(
                    today.year,
                    today.month,
                    today.day - page * 7 - i,
                  ),
                  selected: widget.day,
                  today: today,
                  scaler: scale,
                  onTap: widget.onChanged,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _DayCell extends StatelessWidget {
  const _DayCell({
    required this.date,
    required this.selected,
    required this.today,
    required this.scaler,
    required this.onTap,
  });

  static const _labels = ['L', 'M', 'X', 'J', 'V', 'S', 'D'];

  final DateTime date;
  final DateTime selected;
  final DateTime today;
  final TextScaler scaler;
  final ValueChanged<DateTime> onTap;

  @override
  Widget build(BuildContext context) {
    final c = HelpyTokens.of(context);
    final text = Theme.of(context).textTheme;
    final isSelected = isSameDay(date, selected);
    final isToday = isSameDay(date, today);
    final active = context.select<AppProvider, bool>(
      (app) => app.logsForDay(date).isNotEmpty || app.waterForDay(date) > 0,
    );
    return Semantics(
      selected: isSelected,
      button: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          HapticFeedback.selectionClick();
          onTap(date);
        },
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              _labels[date.weekday - 1],
              textScaler: scaler,
              style: text.labelSmall?.copyWith(
                height: 1.2,
                color: isToday ? c.ink : c.inkFaint,
                fontWeight: isToday ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
            const SizedBox(height: 4),
            AnimatedContainer(
              duration: HelpyMotion.quick,
              curve: HelpyMotion.easeOut,
              width: 38,
              height: 38,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isSelected
                    ? c.accent
                    : (active ? c.surface : c.surface.withValues(alpha: 0)),
              ),
              child: Text(
                '${date.day}',
                textScaler: scaler,
                style: text.titleMedium?.copyWith(
                  height: 1.1,
                  fontWeight: isSelected || isToday
                      ? FontWeight.w700
                      : FontWeight.w500,
                  color: isSelected
                      ? c.onAccent
                      : (active || isToday ? c.ink : c.inkSoft),
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
