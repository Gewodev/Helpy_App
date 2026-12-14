import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/training_set.dart';
import '../models/user_profile.dart';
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
  bool _showTiers = true;
  final _atlas = AnatomyAtlas.load();

  Future<void> _openCreateRoutine() async {
    final app = context.read<AppProvider>();
    final result =
        await showModalBottomSheet<
          ({String name, String location, List<String> exerciseIds})
        >(
          context: context,
          isScrollControlled: true,
          builder: (_) =>
              _CreateRoutineSheet(atlasFuture: _atlas, profile: app.profile),
        );
    if (result == null || !mounted) return;
    try {
      await context.read<AppProvider>().addWorkoutRoutine(
        name: result.name,
        location: result.location,
        exerciseIds: result.exerciseIds,
      );
    } catch (_) {
      if (mounted) {
        showToast(context, 'No se pudo guardar la rutina.', error: true);
      }
    }
  }

  Future<void> _openRoutinePreview(WorkoutRoutine routine) async {
    final app = context.read<AppProvider>();
    final items = routine.resolvedExercises;
    var sets = 3;
    var reps = 10;
    var loadKg = routine.location == 'En casa' ? 0.0 : 20.0;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (sheet) => StatefulBuilder(
        builder: (sheetContext, setModal) {
          final c = HelpyTokens.of(sheetContext);
          final previewLoads = previewRoutineMuscleLoad(
            routineExercises: items,
            profile: app.profile,
            setsPerExercise: sets,
            repsPerSet: reps,
            externalLoadKg: loadKg,
          );
          return SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(22, 6, 22, 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              routine.name,
                              style: const TextStyle(
                                fontSize: 19,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            Text(
                              '${routine.location} · ${items.length} ejercicios · ~${estimateRoutineKcal(exercises: items, weightKg: app.profile.weight, setsPerExercise: sets, repsPerSet: reps).round()} kcal',
                              style: TextStyle(fontSize: 13, color: c.inkSoft),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: 'Cerrar',
                        onPressed: () => Navigator.pop(sheet),
                        icon: const Icon(Icons.close_rounded),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  BezelCard(
                    color: c.surface,
                    innerBorderColor: c.border,
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      children: [
                        SizedBox(
                          height: 148,
                          child: FutureBuilder<AnatomyAtlas>(
                            future: _atlas,
                            builder: (_, snapshot) {
                              final atlas = snapshot.data;
                              if (atlas == null) {
                                return const Center(
                                  child: CircularProgressIndicator(),
                                );
                              }
                              return IgnorePointer(
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    AspectRatio(
                                      aspectRatio: 0.5,
                                      child: MuscleMap(
                                        view: atlas.front,
                                        loads: previewLoads,
                                        onSelected: (_) {},
                                      ),
                                    ),
                                    const SizedBox(width: 14),
                                    AspectRatio(
                                      aspectRatio: 0.5,
                                      child: MuscleMap(
                                        view: atlas.back,
                                        loads: previewLoads,
                                        onSelected: (_) {},
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          alignment: WrapAlignment.center,
                          children: [
                            _MiniStepper(
                              label: 'Series',
                              value: '$sets',
                              onMinus: sets <= 1
                                  ? null
                                  : () => setModal(() => sets--),
                              onPlus: sets >= 8
                                  ? null
                                  : () => setModal(() => sets++),
                            ),
                            _MiniStepper(
                              label: 'Reps',
                              value: '$reps',
                              onMinus: reps <= 4
                                  ? null
                                  : () => setModal(() => reps -= 2),
                              onPlus: reps >= 25
                                  ? null
                                  : () => setModal(() => reps += 2),
                            ),
                            _MiniStepper(
                              label: 'Carga',
                              value: '${loadKg.round()} kg',
                              onMinus: loadKg <= 0
                                  ? null
                                  : () => setModal(
                                      () => loadKg = (loadKg - 5).clamp(0, 150),
                                    ),
                              onPlus: loadKg >= 150
                                  ? null
                                  : () => setModal(
                                      () => loadKg = (loadKg + 5).clamp(0, 150),
                                    ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  GroupedSurface(
                    children: [
                      for (final ex in items)
                        ListTile(
                          dense: true,
                          leading: DecoratedBox(
                            decoration: BoxDecoration(
                              color: c.tint,
                              borderRadius: BorderRadius.circular(9),
                              border: Border.all(color: c.border),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.all(3),
                              child: ColorFiltered(
                                colorFilter: ColorFilter.mode(
                                  c.ink,
                                  BlendMode.srcIn,
                                ),
                                child: Image.asset(
                                  ex.photo(0),
                                  width: 36,
                                  height: 30,
                                  fit: BoxFit.contain,
                                  cacheWidth: 110,
                                  excludeFromSemantics: true,
                                ),
                              ),
                            ),
                          ),
                          title: Text(
                            ex.name,
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          subtitle: Row(
                            children: [
                              Container(
                                width: 6,
                                height: 6,
                                decoration: const BoxDecoration(
                                  color: kMusclePrimaryHighlight,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 5),
                              Flexible(
                                child: Text(
                                  '${ex.primary.label} · ${ex.equipment}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                          trailing: PillBadge(
                            label: '$sets×$reps',
                            background: c.tint,
                            foreground: c.inkSoft,
                            borderColor: c.border,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  ActionPillButton(
                    label: 'Comenzar rutina guiada',
                    icon: Icons.play_arrow_rounded,
                    onPressed: () {
                      Navigator.pop(sheet);
                      Navigator.push<void>(
                        context,
                        MaterialPageRoute(
                          builder: (_) => GuidedWorkoutScreen(
                            routineName: routine.name,
                            exercises: items,
                            targetSets: sets,
                            targetReps: reps,
                            defaultLoadKg: loadKg,
                          ),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 8),
                  OutlinedButton(
                    onPressed: () {
                      Navigator.pop(sheet);
                      Navigator.push<void>(
                        context,
                        MaterialPageRoute(
                          builder: (_) => WorkoutScreen(
                            routineName: routine.name,
                            initialExercises: items,
                          ),
                        ),
                      );
                    },
                    child: const Text('Registro rápido por series'),
                  ),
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
          profile: app.profile,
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

    final c = HelpyTokens.of(context);
    final text = Theme.of(context).textTheme;
    final muscleTiers = allMuscleTiers(sets, profile: app.profile);
    final rankedZones =
        muscleTiers.entries
            .where((e) => e.value != MuscleTier.unranked)
            .toList()
          ..sort((a, b) => b.value.rank.compareTo(a.value.rank));
    final topWorked = muscleLoads.entries.where((e) => e.value >= 0.05).toList()
      ..sort((a, b) => b.value.compareTo(a.value));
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
            const SizedBox(height: 14),
            BezelCard(
              outerColor: c.bezelOuter,
              outerBorderColor: c.border,
              color: c.heroBg,
              innerBorderColor: c.heroBorder,
              onTap: () => Navigator.push<void>(
                context,
                MaterialPageRoute(builder: (_) => const _AtlasScreen()),
              ),
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Zonas trabajadas',
                              style: TextStyle(
                                color: c.heroInk,
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            Text(
                              _showTiers
                                  ? '${rankedZones.length} ${rankedZones.length == 1 ? 'zona con nivel' : 'zonas con nivel'} · Recup. $globalRecovery%'
                                  : 'Recuperación general $globalRecovery%',
                              style: TextStyle(
                                color: c.inkSoft,
                                fontSize: 12.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                      PillBadge(
                        label: globalRecovery >= 75
                            ? 'Óptima'
                            : globalRecovery >= 45
                            ? 'Moderada'
                            : 'Carga alta',
                        background: c.tint,
                        foreground: c.lime,
                        borderColor: c.border,
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  SegmentedButton<bool>(
                    showSelectedIcon: false,
                    style: SegmentedButton.styleFrom(
                      backgroundColor: c.tint,
                      foregroundColor: c.inkSoft,
                      selectedBackgroundColor: c.accent,
                      selectedForegroundColor: c.onAccent,
                      side: BorderSide(color: c.border),
                      visualDensity: VisualDensity.compact,
                    ),
                    segments: const [
                      ButtonSegment(value: true, label: Text('Nivel')),
                      ButtonSegment(value: false, label: Text('Carga')),
                    ],
                    selected: {_showTiers},
                    onSelectionChanged: (v) =>
                        setState(() => _showTiers = v.single),
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    height: 184,
                    child: FutureBuilder<AnatomyAtlas>(
                      future: _atlas,
                      builder: (context, snapshot) {
                        final atlas = snapshot.data;
                        if (atlas == null) {
                          return Center(
                            child: Icon(
                              Icons.accessibility_new_rounded,
                              color: c.accent,
                              size: 36,
                            ),
                          );
                        }
                        return IgnorePointer(
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Expanded(
                                child: MuscleMap(
                                  view: atlas.front,
                                  loads: muscleLoads,
                                  tiers: _showTiers ? muscleTiers : null,
                                  onSelected: (_) {},
                                ),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: MuscleMap(
                                  view: atlas.back,
                                  loads: muscleLoads,
                                  tiers: _showTiers ? muscleTiers : null,
                                  onSelected: (_) {},
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 10),
                  if (_showTiers)
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        if (rankedZones.isEmpty)
                          const PillBadge(
                            label: 'Registra series para subir de nivel',
                          )
                        else
                          for (final entry in rankedZones.take(4))
                            PillBadge(
                              label:
                                  '${entry.key.label} · ${entry.value.label}',
                              background: Color(
                                entry.value.colorValue,
                              ).withValues(alpha: 0.16),
                              foreground: Color(entry.value.colorValue),
                              borderColor: Color(
                                entry.value.colorValue,
                              ).withValues(alpha: 0.45),
                            ),
                      ],
                    )
                  else ...[
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        if (topWorked.isEmpty)
                          const PillBadge(label: 'Listo para entrenar')
                        else
                          for (final entry in topWorked.take(4))
                            PillBadge(
                              label: entry.key.label,
                              background: c.tint,
                              foreground: c.ink,
                              borderColor: c.border,
                            ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    const Wrap(
                      spacing: 12,
                      runSpacing: 4,
                      children: [
                        _AtlasLegendDot('Descansado', Color(0xFFD4D8E0)),
                        _AtlasLegendDot('Ligero', Color(0xFF60A5FA)),
                        _AtlasLegendDot('Moderado', Color(0xFFF59E0B)),
                        _AtlasLegendDot('Intenso', Color(0xFFE03146)),
                      ],
                    ),
                  ],
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          'Mapa muscular',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: c.accent,
                          ),
                        ),
                      ),
                      const SizedBox(width: 4),
                      Icon(
                        Icons.chevron_right_rounded,
                        size: 17,
                        color: c.accent,
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            AppCard(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.fitness_center_rounded,
                        color: c.accent,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Sesión de fuerza',
                          style: text.titleMedium,
                        ),
                      ),
                      PillBadge(
                        label: '$weeklyStreak sem',
                        icon: Icons.local_fire_department_rounded,
                        background: c.tint,
                        foreground: c.ink,
                        borderColor: c.border,
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 16,
                    runSpacing: 4,
                    children: [
                      Text(
                        '$weekSessions ${weekSessions == 1 ? 'sesión' : 'sesiones'} esta semana',
                        style: TextStyle(color: c.inkSoft, fontSize: 13),
                      ),
                      Text(
                        '${weekVolume.round()} kg movidos',
                        style: TextStyle(
                          color: c.inkSoft,
                          fontSize: 13,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  ActionPillButton(
                    label: 'Empezar sesión',
                    backgroundColor: c.accent,
                    foregroundColor: c.onAccent,
                    onPressed: () => Navigator.push<void>(
                      context,
                      MaterialPageRoute(builder: (_) => const WorkoutScreen()),
                    ),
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
                weightKg: app.profile.weight,
                onTap: () => _openRoutinePreview(routine),
                onStart: () => Navigator.push<void>(
                  context,
                  MaterialPageRoute(
                    builder: (_) => GuidedWorkoutScreen(
                      routineName: routine.name,
                      exercises: routine.resolvedExercises,
                      defaultLoadKg: routine.location == 'En casa' ? 0.0 : 20.0,
                    ),
                  ),
                ),
                onDelete: routine.isBuiltIn || routine.id == null
                    ? null
                    : () => app.deleteWorkoutRoutine(routine.id!),
              ),
              const SizedBox(height: 10),
            ],
            const SizedBox(height: 6),
            const SizedBox(height: 10),
            AppCard(
              onTap: () => Navigator.push<void>(
                context,
                MaterialPageRoute(builder: (_) => const ExerciseLibrary()),
              ),
              padding: EdgeInsets.zero,
              child: ListTile(
                leading: Icon(Icons.grid_view_rounded, color: c.accent),
                title: const Text('Biblioteca de ejercicios'),
                subtitle: const Text(
                  'Demostraciones animadas, material y técnica',
                ),
                trailing: const Icon(Icons.chevron_right_rounded),
              ),
            ),
            const SizedBox(height: 22),
            SectionHeader(
              'Historial',
              trailing: sessions.isEmpty
                  ? null
                  : '${sessions.length} ${sessions.length == 1 ? 'sesión' : 'sesiones'}',
            ),
            const SizedBox(height: 10),
            if (sets.isEmpty)
              AppCard(
                child: Text(
                  'Tus sesiones guardadas aparecerán aquí.',
                  style: text.bodyMedium,
                ),
              )
            else
              GroupedSurface(
                children: [
                  for (final session in sessions.values.take(8))
                    _SessionRow(sets: session),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

class _RoutineCard extends StatelessWidget {
  const _RoutineCard({
    required this.routine,
    required this.weightKg,
    required this.onTap,
    required this.onStart,
    this.onDelete,
  });

  final WorkoutRoutine routine;
  final double weightKg;
  final VoidCallback onTap;
  final VoidCallback onStart;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final c = HelpyTokens.of(context);
    final text = Theme.of(context).textTheme;
    final items = routine.resolvedExercises;
    final equipment = routine.requiredEquipment.join(' · ');
    final estKcal = estimateRoutineKcal(
      exercises: items,
      weightKg: weightKg,
    ).round();
    final targetMuscles = <String>{
      for (final ex in items) ex.primary.label,
    }.take(3).toList();
    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: [
                    PillBadge(
                      label: routine.location,
                      icon: routine.location == 'En casa'
                          ? Icons.home_outlined
                          : Icons.fitness_center_rounded,
                      background: c.tint,
                      foreground: c.accent,
                      borderColor: c.border,
                    ),
                    PillBadge(label: '~$estKcal kcal'),
                  ],
                ),
              ),
              if (onDelete != null)
                IconButton(
                  tooltip: 'Eliminar rutina',
                  onPressed: onDelete,
                  constraints: const BoxConstraints.tightFor(
                    width: 34,
                    height: 34,
                  ),
                  padding: EdgeInsets.zero,
                  icon: const Icon(Icons.delete_outline_rounded, size: 18),
                ),
            ],
          ),
          const SizedBox(height: 10),
          Text(routine.name, style: text.titleMedium),
          const SizedBox(height: 3),
          Text(
            '${items.length} ejercicios${equipment.isEmpty ? '' : ' · $equipment'}',
            style: text.bodyMedium?.copyWith(color: c.inkSoft),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          if (targetMuscles.isNotEmpty) ...[
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 4,
              children: [
                for (final muscleLabel in targetMuscles)
                  PillBadge(label: muscleLabel),
              ],
            ),
          ],
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: onTap,
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 40),
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                  ),
                  child: const FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text('Ver detalle'),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton.icon(
                  onPressed: onStart,
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(0, 40),
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                  ),
                  icon: const Icon(Icons.play_arrow_rounded, size: 18),
                  label: const FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text('Iniciar'),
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

class _SessionRow extends StatelessWidget {
  const _SessionRow({required this.sets});
  final List<TrainingSet> sets;

  @override
  Widget build(BuildContext context) {
    final c = HelpyTokens.of(context);
    final date = sets.first.date;
    final count = sets.map((set) => set.exerciseId).toSet().length;
    final volume = sets.fold<double>(0, (s, set) => s + set.load * set.reps);
    final title = '${date.day} de ${kSpanishMonths[date.month - 1]}';
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
      leading: Icon(Icons.history_rounded, color: c.accent),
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
  bool _showTiers = true;

  @override
  Widget build(BuildContext context) {
    final c = HelpyTokens.of(context);
    final app = context.watch<AppProvider>();
    final sets = app.training;
    final now = DateTime.now();
    final load = {
      for (final muscle in Muscle.values)
        muscle: muscleLoad(
          muscle,
          sets,
          now,
          also: muscle == Muscle.upperBack ? Muscle.lats : null,
          profile: app.profile,
        ),
    };
    final tiers = allMuscleTiers(sets, profile: app.profile);
    final summary = muscleStrengthSummary(
      _selected,
      sets,
      profile: app.profile,
    );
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
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final tierColor = Color(summary.tier.colorValue);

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
              BezelCard(
                outerColor: c.bezelOuter,
                outerBorderColor: c.border,
                color: c.heroBg,
                innerBorderColor: c.heroBorder,
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        Text(
                          _back ? 'Vista posterior' : 'Vista anterior',
                          style: TextStyle(
                            color: c.heroInk,
                            fontWeight: FontWeight.w800,
                            fontSize: 16,
                          ),
                        ),
                        Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          children: [
                            SegmentedButton<bool>(
                              showSelectedIcon: false,
                              style: SegmentedButton.styleFrom(
                                backgroundColor: c.tint,
                                foregroundColor: c.inkSoft,
                                selectedBackgroundColor: c.accent,
                                selectedForegroundColor: c.onAccent,
                                side: BorderSide(color: c.border),
                                visualDensity: VisualDensity.compact,
                              ),
                              segments: const [
                                ButtonSegment(
                                  value: true,
                                  label: Text('Nivel'),
                                ),
                                ButtonSegment(
                                  value: false,
                                  label: Text('Carga'),
                                ),
                              ],
                              selected: {_showTiers},
                              onSelectionChanged: (v) =>
                                  setState(() => _showTiers = v.single),
                            ),
                            SegmentedButton<bool>(
                              showSelectedIcon: false,
                              style: SegmentedButton.styleFrom(
                                backgroundColor: c.tint,
                                foregroundColor: c.inkSoft,
                                selectedBackgroundColor: c.accent,
                                selectedForegroundColor: c.onAccent,
                                side: BorderSide(color: c.border),
                                visualDensity: VisualDensity.compact,
                              ),
                              segments: const [
                                ButtonSegment(
                                  value: false,
                                  label: Text('Anterior'),
                                ),
                                ButtonSegment(
                                  value: true,
                                  label: Text('Posterior'),
                                ),
                              ],
                              selected: {_back},
                              onSelectionChanged: (v) {
                                final nextBack = v.single;
                                setState(() {
                                  _back = nextBack;
                                  _selected = nextBack
                                      ? Muscle.upperBack
                                      : Muscle.chest;
                                });
                              },
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    FutureBuilder<AnatomyAtlas>(
                      future: _atlas,
                      builder: (context, snapshot) {
                        final atlas = snapshot.data;
                        if (atlas == null) {
                          return SizedBox(
                            height: 224,
                            child: Center(
                              child: snapshot.hasError
                                  ? Text(
                                      'Mapa no disponible.',
                                      style: TextStyle(color: c.heroInk),
                                    )
                                  : CircularProgressIndicator(color: c.accent),
                            ),
                          );
                        }
                        final view = _back ? atlas.back : atlas.front;
                        return Column(
                          children: [
                            SizedBox(
                              height: 224,
                              child: AspectRatio(
                                aspectRatio: .5,
                                child: MuscleMap(
                                  view: view,
                                  selected: _selected,
                                  loads: load,
                                  tiers: _showTiers ? tiers : null,
                                  onSelected: (muscle) =>
                                      setState(() => _selected = muscle),
                                ),
                              ),
                            ),
                            const SizedBox(height: 8),
                            if (_showTiers)
                              Wrap(
                                spacing: 10,
                                runSpacing: 4,
                                alignment: WrapAlignment.center,
                                children: [
                                  _AtlasLegendDot('Elegido', c.lime),
                                  const _AtlasLegendDot(
                                    'Sin datos',
                                    Color(0xFFDDE1E8),
                                  ),
                                  _AtlasLegendDot(
                                    summary.tier == MuscleTier.unranked
                                        ? 'Progreso'
                                        : summary.tier.label,
                                    tierColor,
                                  ),
                                ],
                              )
                            else
                              Wrap(
                                spacing: 10,
                                runSpacing: 4,
                                alignment: WrapAlignment.center,
                                children: [
                                  const _AtlasLegendDot(
                                    'Descansado',
                                    Color(0xFFD4D8E0),
                                  ),
                                  const _AtlasLegendDot(
                                    'Ligero',
                                    Color(0xFF60A5FA),
                                  ),
                                  const _AtlasLegendDot(
                                    'Moderado',
                                    Color(0xFFF59E0B),
                                  ),
                                  const _AtlasLegendDot(
                                    'Intenso',
                                    Color(0xFFE03146),
                                  ),
                                  _AtlasLegendDot('Elegido', c.lime),
                                ],
                              ),
                          ],
                        );
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              AppCard(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        TierEmblemBadge(tier: summary.tier, size: 50),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(_selected.label, style: text.titleLarge),
                              const SizedBox(height: 4),
                              Wrap(
                                spacing: 6,
                                runSpacing: 4,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  PillBadge(
                                    label: summary.tier.label,
                                    background: tierColor.withValues(
                                      alpha: isDark ? 0.22 : 0.14,
                                    ),
                                    foreground: tierColor,
                                    borderColor: tierColor.withValues(
                                      alpha: 0.45,
                                    ),
                                  ),
                                  Text(
                                    count == 0
                                        ? 'Zona descansada'
                                        : '$count ${count == 1 ? 'serie' : 'series'} · carga ${zoneLoad.toStringAsFixed(1)}',
                                    style: text.bodyMedium,
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        CircularProgressRing(
                          progress: recoveryPct / 100,
                          size: 52,
                          strokeWidth: 5,
                          color: recoveryPct >= 70
                              ? c.success
                              : recoveryPct >= 40
                              ? c.warning
                              : c.danger,
                          trackColor: c.tint,
                          child: Text(
                            '$recoveryPct%',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              color: c.ink,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        _AtlasStatTile(
                          label: 'Kg máx.',
                          value: summary.bestLoadKg == null
                              ? '—'
                              : formatTrainingLoad(summary.bestLoadKg!),
                          c: c,
                        ),
                        const SizedBox(width: 8),
                        _AtlasStatTile(
                          label: 'Reps',
                          value: summary.bestReps == null
                              ? '—'
                              : '${summary.bestReps}',
                          c: c,
                        ),
                        const SizedBox(width: 8),
                        _AtlasStatTile(
                          label: '1RM est.',
                          value: summary.bestOneRepMax == null
                              ? '—'
                              : '${formatTrainingLoad(summary.bestOneRepMax!)} kg',
                          c: c,
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    ActionPillButton(
                      label: 'Ver ejercicios de ${_selected.label}',
                      icon: Icons.grid_view_rounded,
                      onPressed: () => Navigator.push<void>(
                        context,
                        MaterialPageRoute(
                          builder: (_) =>
                              ExerciseLibrary(muscles: selectedGroup),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              AppCard(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text('Escala de niveles', style: text.titleMedium),
                    const SizedBox(height: 4),
                    Text(
                      'Tu rango por zona sube al registrar mejores levantamientos respecto a tu peso corporal.',
                      style: TextStyle(fontSize: 12, color: c.inkSoft),
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 14,
                      runSpacing: 12,
                      alignment: WrapAlignment.center,
                      children: [
                        for (final tier in allMuscleTiersOrdered)
                          SizedBox(
                            width: 68,
                            child: TierEmblemBadge(
                              tier: tier,
                              size: 32,
                              showLabel: true,
                            ),
                          ),
                      ],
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

class _AtlasStatTile extends StatelessWidget {
  const _AtlasStatTile({
    required this.label,
    required this.value,
    required this.c,
  });

  final String label;
  final String value;
  final HelpyTokens c;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: c.tint,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: c.border),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
          child: Column(
            children: [
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 11, color: c.inkSoft),
              ),
              const SizedBox(height: 3),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  value,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: c.ink,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AtlasLegendDot extends StatelessWidget {
  const _AtlasLegendDot(this.label, this.color);

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final c = HelpyTokens.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox.square(
          dimension: 8,
          child: DecoratedBox(
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
        ),
        const SizedBox(width: 5),
        Text(
          label,
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w600,
            color: c.inkSoft,
          ),
        ),
      ],
    );
  }
}

class _MiniStepper extends StatelessWidget {
  const _MiniStepper({
    required this.label,
    required this.value,
    required this.onMinus,
    required this.onPlus,
  });

  final String label;
  final String value;
  final VoidCallback? onMinus;
  final VoidCallback? onPlus;

  @override
  Widget build(BuildContext context) {
    final c = HelpyTokens.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: c.border),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              onPressed: onMinus,
              visualDensity: VisualDensity.compact,
              constraints: const BoxConstraints.tightFor(width: 28, height: 28),
              padding: EdgeInsets.zero,
              icon: const Icon(Icons.remove_rounded, size: 15),
            ),
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(label, style: TextStyle(fontSize: 9.5, color: c.inkFaint)),
                Text(
                  value,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: c.ink,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
            IconButton(
              onPressed: onPlus,
              visualDensity: VisualDensity.compact,
              constraints: const BoxConstraints.tightFor(width: 28, height: 28),
              padding: EdgeInsets.zero,
              icon: const Icon(Icons.add_rounded, size: 15),
            ),
          ],
        ),
      ),
    );
  }
}

class _CreateRoutineSheet extends StatefulWidget {
  const _CreateRoutineSheet({required this.atlasFuture, required this.profile});

  final Future<AnatomyAtlas> atlasFuture;
  final UserProfile profile;

  @override
  State<_CreateRoutineSheet> createState() => _CreateRoutineSheetState();
}

class _CreateRoutineSheetState extends State<_CreateRoutineSheet> {
  final _nameCtrl = TextEditingController();
  String _location = 'En casa';
  final Set<String> _selectedIds = <String>{};
  int _previewSets = 3;
  int _previewReps = 10;
  double _previewLoadKg = 0.0;

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = HelpyTokens.of(context);
    final selectedExercises = [
      for (final id in _selectedIds) ?exerciseById[id],
    ];
    final previewLoads = previewRoutineMuscleLoad(
      routineExercises: selectedExercises,
      profile: widget.profile,
      setsPerExercise: _previewSets,
      repsPerSet: _previewReps,
      externalLoadKg: _previewLoadKg,
    );
    final estKcal = estimateRoutineKcal(
      exercises: selectedExercises,
      weightKg: widget.profile.weight,
      setsPerExercise: _previewSets,
      repsPerSet: _previewReps,
    ).round();

    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          22,
          6,
          22,
          MediaQuery.viewInsetsOf(context).bottom + 22,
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
                    style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800),
                  ),
                ),
                IconButton(
                  tooltip: 'Cerrar',
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _nameCtrl,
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
              selected: {_location},
              onSelectionChanged: (v) => setState(() {
                _location = v.single;
                if (_location == 'Gimnasio' && _previewLoadKg == 0) {
                  _previewLoadKg = 20.0;
                } else if (_location == 'En casa') {
                  _previewLoadKg = 0.0;
                }
              }),
            ),
            const SizedBox(height: 14),
            AppCard(
              color: c.tint,
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Impacto algorítmico',
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w800,
                                color: c.ink,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${widget.profile.weight.round()} kg · ${widget.profile.height.round()} cm · ~$estKcal kcal',
                              style: TextStyle(
                                fontSize: 11.5,
                                color: c.inkSoft,
                              ),
                            ),
                          ],
                        ),
                      ),
                      SizedBox(
                        width: 84,
                        height: 86,
                        child: FutureBuilder<AnatomyAtlas>(
                          future: widget.atlasFuture,
                          builder: (_, snapshot) {
                            final atlas = snapshot.data;
                            if (atlas == null) {
                              return const SizedBox.shrink();
                            }
                            return IgnorePointer(
                              child: Row(
                                children: [
                                  Expanded(
                                    child: MuscleMap(
                                      view: atlas.front,
                                      loads: previewLoads,
                                      onSelected: (_) {},
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                  Expanded(
                                    child: MuscleMap(
                                      view: atlas.back,
                                      loads: previewLoads,
                                      onSelected: (_) {},
                                    ),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      _MiniStepper(
                        label: 'Series',
                        value: '$_previewSets',
                        onMinus: _previewSets <= 1
                            ? null
                            : () => setState(() => _previewSets--),
                        onPlus: _previewSets >= 8
                            ? null
                            : () => setState(() => _previewSets++),
                      ),
                      _MiniStepper(
                        label: 'Reps',
                        value: '$_previewReps',
                        onMinus: _previewReps <= 4
                            ? null
                            : () => setState(() => _previewReps -= 2),
                        onPlus: _previewReps >= 25
                            ? null
                            : () => setState(() => _previewReps += 2),
                      ),
                      _MiniStepper(
                        label: 'Carga',
                        value: '${_previewLoadKg.round()} kg',
                        onMinus: _previewLoadKg <= 0
                            ? null
                            : () => setState(
                                () => _previewLoadKg = (_previewLoadKg - 5)
                                    .clamp(0, 150),
                              ),
                        onPlus: _previewLoadKg >= 150
                            ? null
                            : () => setState(
                                () => _previewLoadKg = (_previewLoadKg + 5)
                                    .clamp(0, 150),
                              ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Text(
              'Ejercicios (${_selectedIds.length} elegidos)',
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
                  if (_location == 'Gimnasio' || ex.isHomeFriendly)
                    FilterChip(
                      label: Text(ex.name),
                      selected: _selectedIds.contains(ex.id),
                      onSelected: (picked) => setState(() {
                        if (picked) {
                          _selectedIds.add(ex.id);
                        } else {
                          _selectedIds.remove(ex.id);
                        }
                      }),
                    ),
              ],
            ),
            const SizedBox(height: 18),
            ActionPillButton(
              label: 'Guardar rutina',
              icon: Icons.check_rounded,
              onPressed: () {
                final rawName = _nameCtrl.text.trim();
                if (rawName.isEmpty || _selectedIds.isEmpty) return;
                Navigator.pop(context, (
                  name: rawName,
                  location: _location,
                  exerciseIds: _selectedIds.toList(),
                ));
              },
            ),
          ],
        ),
      ),
    );
  }
}
