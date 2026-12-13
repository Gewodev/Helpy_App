import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/food_log.dart';
import '../providers/app_provider.dart';
import '../providers/auth_provider.dart';
import '../services/health_service.dart';
import '../theme/app_colors.dart';
import '../widgets/common_widgets.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({
    super.key,
    required this.day,
    required this.today,
    required this.onDateChanged,
    required this.onAdd,
  });

  final DateTime day;
  final DateTime today;
  final ValueChanged<DateTime> onDateChanged;
  final VoidCallback onAdd;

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

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppProvider>();
    final name = context.select<AuthProvider, String>((auth) => auth.userName);
    final logs = app.logsForDay(day);
    final kcal = logs.fold(0, (total, food) => total + food.calories);
    final water = app.waterForDay(day);
    final isToday = isSameDay(day, today);
    final oldest = DateTime(2000);
    final remaining = app.targetCalories - kcal;
    final date = '${day.day} de ${kSpanishMonths[day.month - 1]}';
    final text = Theme.of(context).textTheme;
    return SafeArea(
      child: ResponsiveBody(
        child: RefreshIndicator(
          onRefresh: () async {
            try {
              await app.refreshAll();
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
            padding: const EdgeInsets.fromLTRB(22, 18, 22, 30),
            children: [
              Row(
                children: [
                  const LogoMark(size: 43),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Helpy', style: text.titleMedium),
                        Text(
                          name.isEmpty
                              ? 'Tu diario'
                              : 'Hola, ${name.split(' ').first}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: text.bodyMedium,
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Elegir fecha',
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
              const SizedBox(height: 21),
              Text(isToday ? 'Hoy, $date' : date, style: text.headlineLarge),
              const SizedBox(height: 12),
              _DayStrip(
                day: day,
                today: today,
                oldest: oldest,
                onChanged: onDateChanged,
              ),
              const SizedBox(height: 15),
              _EnergyCard(
                calories: kcal,
                goal: app.targetCalories,
                difference: remaining,
              ),
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: onAdd,
                icon: const Icon(Icons.add_rounded),
                label: const Text('Registrar alimento'),
              ),
              const SizedBox(height: 12),
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Macronutrientes', style: text.titleMedium),
                    const SizedBox(height: 14),
                    _Macro(
                      'Proteínas',
                      logs.fold(0, (sum, f) => sum + f.protein),
                      app.proteinGoal,
                      cProtein,
                    ),
                    _Macro(
                      'Carbohidratos',
                      logs.fold(0, (sum, f) => sum + f.carbs),
                      app.carbsGoal,
                      cCarbs,
                    ),
                    _Macro(
                      'Grasas',
                      logs.fold(0, (sum, f) => sum + f.fat),
                      app.fatGoal,
                      cFat,
                    ),
                  ],
                ),
              ),
              if (isToday) ...[
                const SizedBox(height: 12),
                _StepsCard(
                  reading: app.steps,
                  loading: app.stepsLoading,
                  onConnect: () => app.syncSteps(requestPermission: true),
                  onRefresh: app.syncSteps,
                ),
              ],
              const SizedBox(height: 24),
              Text('Alimentos registrados', style: text.headlineSmall),
              const SizedBox(height: 10),
              if (logs.isEmpty)
                const AppCard(
                  child: Text('Cuando registres un alimento, aparecerá aquí.'),
                ),
              for (final food in logs)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: AppCard(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 5,
                    ),
                    child: ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(food.name),
                      subtitle: Text(
                        '${food.calories} kcal · ${food.protein} g de proteína',
                      ),
                      trailing: IconButton(
                        tooltip: 'Quitar ${food.name}',
                        icon: const Icon(
                          Icons.delete_outline_rounded,
                          size: 20,
                        ),
                        onPressed: () => _delete(context, food),
                      ),
                    ),
                  ),
                ),
              const SizedBox(height: 24),
              Text('Hidratación', style: text.headlineSmall),
              const SizedBox(height: 10),
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.water_drop_outlined, color: cWater),
                        const SizedBox(width: 8),
                        const Expanded(child: Text('Agua')),
                        IconButton(
                          tooltip: 'Quitar vaso',
                          onPressed: water == 0
                              ? null
                              : () => _changeWater(context, false),
                          icon: const Icon(Icons.remove_circle_outline),
                        ),
                        IconButton(
                          tooltip: 'Agregar vaso',
                          onPressed: () => _changeWater(context, true),
                          icon: const Icon(Icons.add_circle_outline),
                        ),
                      ],
                    ),
                    Text(
                      '$water de ${AppProvider.waterGoal} vasos',
                      style: text.titleMedium,
                    ),
                    const SizedBox(height: 8),
                    LinearProgressIndicator(
                      value: (water / AppProvider.waterGoal).clamp(0, 1),
                      color: cWater,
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

class _StepsCard extends StatelessWidget {
  const _StepsCard({
    required this.reading,
    required this.loading,
    required this.onConnect,
    required this.onRefresh,
  });

  final StepsReading reading;
  final bool loading;
  final VoidCallback onConnect;
  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context) {
    final isIos = Theme.of(context).platform == TargetPlatform.iOS;
    final healthName = isIos ? 'Apple Salud' : 'Health Connect';
    final title = reading.status == StepsStatus.ok
        ? '${reading.steps} pasos'
        : 'Pasos';
    final detail = switch (reading.status) {
      StepsStatus.ok => 'Registrados hoy en $healthName',
      StepsStatus.noData => '$healthName · sin mediciones de hoy',
      StepsStatus.unavailable => '$healthName no está disponible',
      _ => 'Conecta $healthName',
    };
    final text = Theme.of(context).textTheme;
    return AppCard(
      child: Row(
        children: [
          const DecoratedBox(
            decoration: BoxDecoration(
              color: fill,
              borderRadius: BorderRadius.all(Radius.circular(12)),
            ),
            child: Padding(
              padding: EdgeInsets.all(10),
              child: Icon(Icons.directions_walk_rounded, color: cSteps),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: text.titleMedium),
                Text(detail, style: text.bodyMedium),
              ],
            ),
          ),
          if (loading)
            const SizedBox.square(
              dimension: 19,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                semanticsLabel: 'Consultando pasos',
              ),
            )
          else if (reading.status == StepsStatus.ok ||
              (reading.status == StepsStatus.noData && !isIos))
            IconButton(
              tooltip: 'Actualizar pasos',
              onPressed: onRefresh,
              icon: const Icon(Icons.refresh_rounded),
            )
          else
            IconButton(
              tooltip: 'Conectar pasos',
              onPressed: onConnect,
              icon: const Icon(Icons.link_rounded),
            ),
        ],
      ),
    );
  }
}

class _DayStrip extends StatelessWidget {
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
  Widget build(BuildContext context) {
    const labels = ['Lun', 'Mar', 'Mié', 'Jue', 'Vie', 'Sáb', 'Dom'];
    final weekEnd = today.difference(day).inDays < 7 ? today : day;
    final dates = List.generate(
      7,
      (i) => DateTime(weekEnd.year, weekEnd.month, weekEnd.day - 6 + i),
    );
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = ((constraints.maxWidth - 24) / 7).clamp(44.0, 80.0);
        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          reverse: true,
          child: Row(
            spacing: 4,
            children: [
              for (final date in dates)
                Semantics(
                  selected: isSameDay(day, date),
                  child: Material(
                    color: isSameDay(day, date) ? accent : surface,
                    borderRadius: BorderRadius.circular(14),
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
                                  fontSize: 11,
                                  color: isSameDay(day, date)
                                      ? surface
                                      : inkSoft,
                                ),
                              ),
                              Text(
                                '${date.day}',
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: isSameDay(day, date) ? surface : ink,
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
      },
    );
  }
}

class _EnergyCard extends StatelessWidget {
  const _EnergyCard({
    required this.calories,
    required this.goal,
    required this.difference,
  });
  final int calories;
  final int goal;
  final int difference;

  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(
      color: accent,
      borderRadius: BorderRadius.circular(26),
    ),
    padding: const EdgeInsets.all(22),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          difference < 0 ? 'Por encima de tu meta' : 'Calorías restantes',
          style: TextStyle(color: surface, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 8),
        Row(
          spacing: 14,
          children: [
            Expanded(
              child: Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 8,
                children: [
                  Text(
                    '${difference.abs()}',
                    style: const TextStyle(
                      color: surface,
                      fontSize: 48,
                      height: 1.05,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -2,
                      fontFeatures: [FontFeature.tabularFigures()],
                    ),
                  ),
                  Text(
                    'kcal',
                    style: const TextStyle(color: surface, fontSize: 16),
                  ),
                ],
              ),
            ),
            SizedBox.square(
              dimension: 72,
              child: CircularProgressIndicator(
                semanticsLabel: 'Proporción de la meta diaria',
                value: (calories / goal).clamp(0, 1),
                strokeWidth: 7,
                strokeCap: StrokeCap.round,
                color: surface,
                trackGap: 2,
                backgroundColor: const Color(0xff424242),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 5,
          children: [
            Text(
              '$calories',
              style: const TextStyle(
                color: surface,
                fontWeight: FontWeight.w700,
              ),
            ),
            Text(
              'kcal consumidas de $goal',
              style: const TextStyle(color: surface),
            ),
          ],
        ),
      ],
    ),
  );
}

class _Macro extends StatelessWidget {
  const _Macro(this.name, this.value, this.target, this.color);
  final String name;
  final int value;
  final int target;
  final Color color;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Column(
      children: [
        Row(
          children: [
            Expanded(child: Text(name)),
            Text(
              '$value / $target g',
              style: TextStyle(color: color, fontWeight: FontWeight.w600),
            ),
          ],
        ),
        const SizedBox(height: 6),
        LinearProgressIndicator(
          value: target == 0 ? 0 : (value / target).clamp(0, 1),
          color: color,
          backgroundColor: fill,
        ),
      ],
    ),
  );
}
