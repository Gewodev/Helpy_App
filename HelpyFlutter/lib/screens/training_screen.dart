import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/training_set.dart';
import '../models/workout_routine.dart';
import '../providers/app_provider.dart';
import '../theme/app_colors.dart';
import '../widgets/common_widgets.dart';
import '../widgets/muscle_map.dart';
import 'exercise_library.dart';
import 'workout_screen.dart';

enum _RoutineScope { all, home, gym, mine }

class TrainingScreen extends StatefulWidget {
  const TrainingScreen({super.key});

  @override
  State<TrainingScreen> createState() => _TrainingScreenState();
}

class _TrainingScreenState extends State<TrainingScreen> {
  _RoutineScope _scope = _RoutineScope.all;
  final _atlas = AnatomyAtlas.load();

  Future<void> _openCreateRoutine() async {
    final nameCtrl = TextEditingController();
    var location = 'En casa';
    final selectedIds = <String>{};

    final created = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (sheet) => StatefulBuilder(
        builder: (sheetContext, setModal) => SafeArea(
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(
              22,
              6,
              22,
              MediaQuery.viewInsetsOf(sheetContext).bottom + 22,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Nueva rutina',
                        style: TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Cerrar',
                      onPressed: () => Navigator.pop(sheet, false),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: nameCtrl,
                  maxLength: 45,
                  decoration: const InputDecoration(
                    labelText: 'Nombre de la rutina',
                    hintText: 'Ej. Full body en casa',
                  ),
                ),
                const SizedBox(height: 8),
                SegmentedButton<String>(
                  showSelectedIcon: false,
                  segments: const [
                    ButtonSegment(value: 'En casa', label: Text('En casa')),
                    ButtonSegment(value: 'Gimnasio', label: Text('Gimnasio')),
                  ],
                  selected: {location},
                  onSelectionChanged: (v) =>
                      setModal(() => location = v.single),
                ),
                const SizedBox(height: 14),
                Text(
                  'Ejercicios (${selectedIds.length} elegidos)',
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final ex in exercises)
                      if (location == 'Gimnasio' || ex.isHomeFriendly)
                        FilterChip(
                          label: Text(ex.name),
                          selected: selectedIds.contains(ex.id),
                          onSelected: (picked) => setModal(() {
                            if (picked) {
                              selectedIds.add(ex.id);
                            } else {
                              selectedIds.remove(ex.id);
                            }
                          }),
                        ),
                  ],
                ),
                const SizedBox(height: 18),
                FilledButton(
                  onPressed: () {
                    if (nameCtrl.text.trim().isEmpty || selectedIds.isEmpty) {
                      return;
                    }
                    Navigator.pop(sheet, true);
                  },
                  child: const Text('Guardar rutina'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    final rawName = nameCtrl.text.trim();
    nameCtrl.dispose();
    if (created != true || rawName.isEmpty || selectedIds.isEmpty || !mounted) {
      return;
    }
    try {
      await context.read<AppProvider>().addWorkoutRoutine(
        name: rawName,
        location: location,
        exerciseIds: selectedIds.toList(),
      );
    } catch (_) {
      if (mounted) {
        showToast(context, 'No se pudo guardar la rutina.', error: true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppProvider>();
    final sets = app.training;
    final now = DateTime.now();
    final weeklyStreak = trainingWeeklyStreak(sets, now);
    final weekSessions = weeklySessionCount(sets, now);
    final weekVolume = weeklyTrainingVolume(sets, now);
    final muscleLoads = {
      for (final muscle in Muscle.values)
        muscle: muscleLoad(
          muscle,
          sets,
          now,
          also: muscle == Muscle.upperBack ? Muscle.lats : null,
        ),
    };
    final avgLoad = muscleLoads.values.isEmpty
        ? 0.0
        : muscleLoads.values.reduce((a, b) => a + b) / muscleLoads.length;
    final globalRecovery = (math.exp(-avgLoad / 2.5) * 100).round().clamp(
      0,
      100,
    );

    final sessions = <({int? id, int day}), List<TrainingSet>>{};
    for (final set in sets) {
      final key = (
        id: set.sessionId,
        day: set.sessionId == null ? AppProvider.dayKey(set.date) : 0,
      );
      sessions.putIfAbsent(key, () => []).add(set);
    }

    final routines = app.allRoutines.where((r) {
      return switch (_scope) {
        _RoutineScope.all => true,
        _RoutineScope.home => r.location == 'En casa',
        _RoutineScope.gym => r.location == 'Gimnasio',
        _RoutineScope.mine => !r.isBuiltIn,
      };
    }).toList();

    final text = Theme.of(context).textTheme;
    return SafeArea(
      child: ResponsiveBody(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 32),
          children: [
            const PageTitle(
              'Entrenamiento',
              subtitle: 'Fuerza, técnica y recuperación muscular',
              trailing: LogoMark(size: 38),
            ),
            const SizedBox(height: 16),
            AppCard(
              color: accent,
              borderColor: accent,
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.fitness_center_rounded,
                        color: lime,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      const Expanded(
                        child: Text(
                          'Sesión de fuerza',
                          style: TextStyle(
                            color: surface,
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      PillBadge(
                        label: '$weeklyStreak sem',
                        icon: Icons.local_fire_department_rounded,
                        background: forestDeep,
                        foreground: lime,
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 16,
                    runSpacing: 6,
                    children: [
                      Text(
                        '$weekSessions ${weekSessions == 1 ? 'sesión' : 'sesiones'} esta semana',
                        style: TextStyle(
                          color: surface.withValues(alpha: 0.85),
                          fontSize: 13,
                        ),
                      ),
                      Text(
                        '${weekVolume.round()} kg movidos',
                        style: TextStyle(
                          color: surface.withValues(alpha: 0.85),
                          fontSize: 13,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: () => Navigator.push<void>(
                      context,
                      MaterialPageRoute(builder: (_) => const WorkoutScreen()),
                    ),
                    style: FilledButton.styleFrom(
                      backgroundColor: lime,
                      foregroundColor: ink,
                    ),
                    child: const Text('Empezar sesión'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              runSpacing: 4,
              children: [
                Text('Rutinas', style: text.headlineSmall),
                TextButton.icon(
                  onPressed: _openCreateRoutine,
                  style: TextButton.styleFrom(
                    minimumSize: Size.zero,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 6,
                    ),
                  ),
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: const Text('Crear rutina'),
                ),
              ],
            ),
            const SizedBox(height: 8),
            SizedBox(
              height: 48,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: [
                  for (final option in [
                    (scope: _RoutineScope.all, label: 'Todas'),
                    (scope: _RoutineScope.home, label: 'En casa'),
                    (scope: _RoutineScope.gym, label: 'Gimnasio'),
                    (scope: _RoutineScope.mine, label: 'Mis rutinas'),
                  ])
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(option.label),
                        selected: _scope == option.scope,
                        onSelected: (_) =>
                            setState(() => _scope = option.scope),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            if (routines.isEmpty)
              AppCard(
                padding: const EdgeInsets.all(14),
                child: Text(
                  'Todavía no has creado rutinas personalizadas en esta vista.',
                  style: text.bodyMedium,
                ),
              ),
            for (final routine in routines) ...[
              _RoutineCard(
                routine: routine,
                onStart: () => Navigator.push<void>(
                  context,
                  MaterialPageRoute(
                    builder: (_) => WorkoutScreen(
                      routineName: routine.name,
                      initialExercises: routine.resolvedExercises,
                    ),
                  ),
                ),
                onDelete: routine.isBuiltIn || routine.id == null
                    ? null
                    : () => app.deleteWorkoutRoutine(routine.id!),
              ),
              const SizedBox(height: 10),
            ],
            const SizedBox(height: 12),
            AppCard(
              color: forestDeep,
              borderColor: forestDeep,
              elevated: true,
              onTap: () => Navigator.push<void>(
                context,
                MaterialPageRoute(builder: (_) => const _AtlasScreen()),
              ),
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  SizedBox(
                    width: 68,
                    height: 132,
                    child: FutureBuilder<AnatomyAtlas>(
                      future: _atlas,
                      builder: (context, snapshot) {
                        final atlas = snapshot.data;
                        if (atlas == null) {
                          return const Center(
                            child: Icon(
                              Icons.accessibility_new_rounded,
                              color: lime,
                              size: 32,
                            ),
                          );
                        }
                        return IgnorePointer(
                          child: MuscleMap(
                            view: atlas.front,
                            selected: Muscle.chest,
                            loads: muscleLoads,
                            onSelected: (_) {},
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const PillBadge(
                          label: 'Estado muscular',
                          background: accent,
                          foreground: lime,
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'Mapa muscular',
                          style: TextStyle(
                            color: surface,
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Recuperación general $globalRecovery% · toca para inspeccionar zonas anterior y posterior.',
                          style: TextStyle(
                            color: surface.withValues(alpha: 0.78),
                            fontSize: 12.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Icon(Icons.chevron_right_rounded, color: lime),
                ],
              ),
            ),
            const SizedBox(height: 10),
            AppCard(
              onTap: () => Navigator.push<void>(
                context,
                MaterialPageRoute(builder: (_) => const ExerciseLibrary()),
              ),
              padding: EdgeInsets.zero,
              child: const ListTile(
                leading: Icon(Icons.grid_view_rounded, color: accent),
                title: Text('Biblioteca de ejercicios'),
                subtitle: Text('Demostraciones animadas, material y técnica'),
                trailing: Icon(Icons.chevron_right_rounded),
              ),
            ),
            const SizedBox(height: 22),
            Text('Historial', style: text.headlineSmall),
            const SizedBox(height: 8),
            if (sets.isEmpty)
              Text(
                'Tus sesiones guardadas aparecerán aquí.',
                style: text.bodyMedium,
              ),
            for (final session in sessions.values.take(8)) ...[
              _SessionRow(sets: session),
              const Divider(),
            ],
          ],
        ),
      ),
    );
  }
}

class _RoutineCard extends StatelessWidget {
  const _RoutineCard({
    required this.routine,
    required this.onStart,
    this.onDelete,
  });

  final WorkoutRoutine routine;
  final VoidCallback onStart;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final items = routine.resolvedExercises;
    final equipment = routine.requiredEquipment.join(' · ');
    return AppCard(
      onTap: onStart,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          DecoratedBox(
            decoration: BoxDecoration(
              color: fill,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Padding(
              padding: const EdgeInsets.all(10),
              child: Icon(
                routine.location == 'En casa'
                    ? Icons.home_outlined
                    : Icons.fitness_center_rounded,
                color: accent,
                size: 20,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(routine.name, style: text.titleMedium),
                const SizedBox(height: 2),
                Text(
                  '${routine.location} · ${items.length} ej.${equipment.isEmpty ? '' : ' · $equipment'}',
                  style: text.bodyMedium,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          if (onDelete != null)
            IconButton(
              tooltip: 'Eliminar rutina',
              onPressed: onDelete,
              icon: const Icon(Icons.delete_outline_rounded, size: 19),
            ),
          const Icon(Icons.play_arrow_rounded, color: accent),
        ],
      ),
    );
  }
}

class _SessionRow extends StatelessWidget {
  const _SessionRow({required this.sets});
  final List<TrainingSet> sets;

  @override
  Widget build(BuildContext context) {
    final date = sets.first.date;
    final count = sets.map((set) => set.exerciseId).toSet().length;
    final volume = sets.fold<double>(0, (s, set) => s + set.load * set.reps);
    final title = '${date.day} de ${kSpanishMonths[date.month - 1]}';
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: const Icon(Icons.history_rounded, color: accent),
      title: Text(title),
      subtitle: Text(
        '$count ${count == 1 ? 'ejercicio' : 'ejercicios'} · ${sets.length} ${sets.length == 1 ? 'serie' : 'series'} · ${volume.round()} kg',
      ),
      trailing: const Icon(Icons.chevron_right_rounded),
      onTap: () => Navigator.push<void>(
        context,
        MaterialPageRoute(
          builder: (_) => Scaffold(
            appBar: AppBar(title: Text(title)),
            body: SafeArea(
              top: false,
              child: ResponsiveBody(
                child: ListView.separated(
                  padding: const EdgeInsets.all(20),
                  itemCount: sets.length,
                  separatorBuilder: (_, _) => const Divider(),
                  itemBuilder: (_, index) {
                    final set = sets[sets.length - 1 - index];
                    final estimate = set.oneRepMax;
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(set.exercise?.name ?? 'Ejercicio'),
                      subtitle: Text(
                        '${formatTrainingLoad(set.load)} kg × ${set.reps} rep.',
                      ),
                      trailing: estimate == null
                          ? null
                          : Text('${estimate.round()} kg 1RM'),
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _AtlasScreen extends StatefulWidget {
  const _AtlasScreen();
  @override
  State<_AtlasScreen> createState() => _AtlasScreenState();
}

class _AtlasScreenState extends State<_AtlasScreen> {
  final _atlas = AnatomyAtlas.load();
  Muscle _selected = Muscle.chest;
  bool _back = false;

  @override
  Widget build(BuildContext context) {
    final sets = context.watch<AppProvider>().training;
    final now = DateTime.now();
    final load = {
      for (final muscle in Muscle.values)
        muscle: muscleLoad(
          muscle,
          sets,
          now,
          also: muscle == Muscle.upperBack ? Muscle.lats : null,
        ),
    };
    final selectedGroup = {
      _selected,
      if (_selected == Muscle.upperBack) Muscle.lats,
    };
    final count = sets.where((set) {
      final exercise = set.exercise;
      return selectedGroup.contains(exercise?.primary) ||
          (exercise?.secondary.any(selectedGroup.contains) ?? false);
    }).length;
    final zoneLoad = load[_selected] ?? 0;
    final recoveryPct = (math.exp(-zoneLoad / 2.5) * 100).round().clamp(0, 100);
    final text = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Mapa muscular'),
        actions: [
          IconButton(
            tooltip: _back ? 'Vista anterior' : 'Vista posterior',
            onPressed: () => setState(() {
              _back = !_back;
              _selected = _back ? Muscle.upperBack : Muscle.chest;
            }),
            icon: const Icon(Icons.flip_camera_android_outlined),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        top: false,
        child: ResponsiveBody(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
            children: [
              AppCard(
                color: forestDeep,
                borderColor: forestDeep,
                child: Column(
                  children: [
                    Text(
                      _back ? 'Vista posterior' : 'Vista anterior',
                      style: const TextStyle(
                        color: surface,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 10),
                    FutureBuilder<AnatomyAtlas>(
                      future: _atlas,
                      builder: (context, snapshot) {
                        final atlas = snapshot.data;
                        if (atlas == null) {
                          return SizedBox(
                            height: 320,
                            child: Center(
                              child: snapshot.hasError
                                  ? const Text(
                                      'Mapa no disponible.',
                                      style: TextStyle(color: surface),
                                    )
                                  : const CircularProgressIndicator(
                                      color: lime,
                                    ),
                            ),
                          );
                        }
                        final view = _back ? atlas.back : atlas.front;
                        return Column(
                          children: [
                            SizedBox(
                              height: 344,
                              child: AspectRatio(
                                aspectRatio: .5,
                                child: MuscleMap(
                                  view: view,
                                  selected: _selected,
                                  loads: load,
                                  onSelected: (muscle) =>
                                      setState(() => _selected = muscle),
                                ),
                              ),
                            ),
                            const SizedBox(height: 12),
                            DropdownButtonHideUnderline(
                              child: DropdownButton<Muscle>(
                                isExpanded: true,
                                value: view.muscles.contains(_selected)
                                    ? _selected
                                    : null,
                                hint: const Text(
                                  'Elegir zona muscular',
                                  style: TextStyle(color: surface),
                                ),
                                dropdownColor: forestDeep,
                                iconEnabledColor: lime,
                                style: const TextStyle(
                                  color: surface,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                ),
                                items: [
                                  for (final muscle in view.muscles)
                                    DropdownMenuItem(
                                      value: muscle,
                                      child: Text(
                                        muscle.label,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                ],
                                onChanged: (muscle) {
                                  if (muscle != null) {
                                    setState(() => _selected = muscle);
                                  }
                                },
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Actividad de la zona',
                      style: text.headlineSmall,
                    ),
                  ),
                  PillBadge(label: 'Recup. $recoveryPct%'),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                count == 0
                    ? 'Sin series registradas para esta zona.'
                    : '$count ${count == 1 ? 'serie registrada' : 'series registradas'} · carga reciente ${zoneLoad.toStringAsFixed(1)}',
                style: text.bodyMedium,
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: () => Navigator.push<void>(
                  context,
                  MaterialPageRoute(
                    builder: (_) => ExerciseLibrary(muscles: selectedGroup),
                  ),
                ),
                icon: const Icon(Icons.grid_view_rounded),
                label: const Text('Ver ejercicios de esta zona'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
