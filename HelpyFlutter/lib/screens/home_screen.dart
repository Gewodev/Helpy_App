import 'dart:typed_data';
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
    required this.onCapture,
  });

  final DateTime day;
  final DateTime today;
  final ValueChanged<DateTime> onDateChanged;
  final VoidCallback onAdd;
  final VoidCallback onCapture;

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
            padding: const EdgeInsets.fromLTRB(22, 18, 22, 30),
            children: [
              Row(
                children: [
                  const LogoMark(size: 30),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Helpy',
                      style: text.titleLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                        letterSpacing: -.7,
                      ),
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
              const SizedBox(height: 14),
              _DayStrip(
                day: day,
                today: today,
                oldest: oldest,
                onChanged: onDateChanged,
              ),
              const SizedBox(height: 20),
              const Divider(),
              const SizedBox(height: 20),
              Text(
                isToday && name.isNotEmpty
                    ? 'Buen día, ${name.split(' ').first}'
                    : 'Diario',
                style: text.headlineLarge,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 5),
              Text(isToday ? 'Hoy · $date' : date, style: text.bodyMedium),
              const SizedBox(height: 16),
              _EnergyCard(
                calories: kcal,
                goal: app.targetCalories,
                difference: remaining,
              ),
              const SizedBox(height: 22),
              Row(
                children: [
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: onAdd,
                      icon: const Icon(Icons.add_rounded),
                      label: const Text(
                        'Registrar alimento',
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.outlined(
                    onPressed: onCapture,
                    tooltip: 'Tomar foto o escanear',
                    style: IconButton.styleFrom(
                      minimumSize: const Size.square(52),
                      backgroundColor: surface,
                      side: const BorderSide(color: line),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    icon: const Icon(Icons.photo_camera_outlined),
                  ),
                ],
              ),
              const SizedBox(height: 26),
              Text('Comidas', style: text.headlineSmall),
              const SizedBox(height: 10),
              if (logs.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 12),
                  child: Text('Todavía no hay comidas para este día.'),
                ),
              for (final food in logs) ...[
                _DiaryFoodRow(
                  key: ValueKey(food.id),
                  food: food,
                  onDelete: food.id == null
                      ? null
                      : () => _delete(context, food),
                ),
                const Divider(),
              ],
              const SizedBox(height: 26),
              Text('Macronutrientes', style: text.headlineSmall),
              const SizedBox(height: 10),
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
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

class _DiaryFoodRow extends StatefulWidget {
  const _DiaryFoodRow({super.key, required this.food, this.onDelete});
  final FoodLog food;
  final VoidCallback? onDelete;

  @override
  State<_DiaryFoodRow> createState() => _DiaryFoodRowState();
}

class _DiaryFoodRowState extends State<_DiaryFoodRow> {
  Future<Uint8List?>? _photo;

  @override
  void initState() {
    super.initState();
    _loadPhoto();
  }

  @override
  void didUpdateWidget(covariant _DiaryFoodRow oldWidget) {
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
      child: Icon(Icons.restaurant_rounded, color: accent, size: 20),
    );
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(vertical: 7),
      leading: ClipRRect(
        borderRadius: BorderRadius.circular(8),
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
                          cacheWidth: 156,
                          gaplessPlayback: true,
                          semanticLabel: 'Foto de ${food.name}',
                          errorBuilder: (_, _, _) => fallback,
                        ),
                ),
        ),
      ),
      title: Text(food.name, style: text.titleMedium),
      subtitle: Padding(
        padding: const EdgeInsets.only(top: 3),
        child: Text('${food.calories} kcal', style: text.bodyMedium),
      ),
      trailing: widget.onDelete == null
          ? null
          : PopupMenuButton<String>(
              tooltip: 'Opciones para ${food.name}',
              onSelected: (_) => widget.onDelete!(),
              itemBuilder: (_) => const [
                PopupMenuItem(value: 'delete', child: Text('Quitar alimento')),
              ],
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
  Widget build(BuildContext context) => AppCard(
    color: fill,
    padding: const EdgeInsets.all(16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          difference < 0 ? 'Por encima de tu meta' : 'Calorías restantes',
          style: Theme.of(context).textTheme.bodyMedium,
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
                      color: accent,
                      fontSize: 52,
                      height: 1.0,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -2,
                      fontFeatures: [FontFeature.tabularFigures()],
                    ),
                  ),
                  Text(
                    'kcal',
                    style: const TextStyle(color: accent, fontSize: 16),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        LinearProgressIndicator(
          semanticsLabel: 'Proporción de la meta diaria',
          value: goal == 0 ? 0 : (calories / goal).clamp(0, 1),
          minHeight: 5,
          borderRadius: BorderRadius.circular(3),
          color: accent,
          backgroundColor: line,
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 5,
          children: [
            Text(
              '$calories',
              style: const TextStyle(color: ink, fontWeight: FontWeight.w700),
            ),
            Text(
              'kcal consumidas de $goal',
              style: const TextStyle(color: inkSoft),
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
