import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/training_set.dart';
import '../models/user_profile.dart';
import '../models/workout_routine.dart';
import '../providers/app_provider.dart';
import '../theme/app_colors.dart';
import '../widgets/common_widgets.dart';
import '../widgets/exercise_character.dart';
import '../widgets/muscle_map.dart';
import 'exercise_library.dart';
import 'workout_screen.dart';

const _routineIcons = <({String key, String label, IconData icon})>[
  (key: 'fitness', label: 'Fuerza', icon: Icons.fitness_center_rounded),
  (key: 'home', label: 'En casa', icon: Icons.home_rounded),
  (key: 'bolt', label: 'Potencia', icon: Icons.bolt_rounded),
  (key: 'run', label: 'Cardio', icon: Icons.directions_run_rounded),
  (key: 'stretch', label: 'Movilidad', icon: Icons.self_improvement_rounded),
];

const _routineColors = <int>[
  0xFF19382D,
  0xFF0A84FF,
  0xFFE11D48,
  0xFF10B981,
  0xFFF59E0B,
];

const _shortWeekdays = ['L', 'M', 'X', 'J', 'V', 'S', 'D'];

IconData _routineIcon(String key) {
  for (final item in _routineIcons) {
    if (item.key == key) return item.icon;
  }
  return Icons.fitness_center_rounded;
}

String? _formatRoutineSchedule(List<int> days, String? time) {
  if (days.isEmpty && (time == null || time.isEmpty)) return null;
  final cleanDays = days.where((d) => d >= 1 && d <= 7).toList()..sort();
  final daysStr = cleanDays.map((d) => _shortWeekdays[d - 1]).join(' · ');
  if (daysStr.isNotEmpty && time != null && time.isNotEmpty) {
    return '$daysStr · $time';
  }
  return daysStr.isNotEmpty ? daysStr : time;
}

class TrainingScreen extends StatefulWidget {
  const TrainingScreen({super.key, this.routineRequest = 0});

  final int routineRequest;

  @override
  State<TrainingScreen> createState() => _TrainingScreenState();
}

class _TrainingScreenState extends State<TrainingScreen> {
  bool _showWeeklyIntensity = true;
  final _atlas = AnatomyAtlas.load();

  @override
  void initState() {
    super.initState();
    if (widget.routineRequest > 0) _openRequestedPicker();
  }

  @override
  void didUpdateWidget(covariant TrainingScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.routineRequest != oldWidget.routineRequest) {
      _openRequestedPicker();
    }
  }

  void _openRequestedPicker() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _openSessionChooser(context.read<AppProvider>(), routinesOnly: true);
    });
  }

  /// Panel lateral derecho animado con las rutinas (3 puntos).
  void _openRoutinesSidebar() {
    final app = context.read<AppProvider>();
    final routines = [
      ...app.customRoutines,
      ...app.allRoutines.where((r) => r.isBuiltIn),
    ];
    showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Cerrar rutinas',
      barrierColor: Colors.black38,
      transitionDuration: const Duration(milliseconds: 260),
      transitionBuilder: (_, animation, _, child) {
        final curved = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutCubic,
        );
        return SlideTransition(
          position: Tween(
            begin: const Offset(1, 0),
            end: Offset.zero,
          ).animate(curved),
          child: FadeTransition(opacity: curved, child: child),
        );
      },
      pageBuilder: (dialog, _, _) {
        final c = HelpyTokens.of(dialog);
        return Align(
          alignment: Alignment.centerRight,
          child: Material(
            color: c.surface,
            clipBehavior: Clip.antiAlias,
            shape: const RoundedRectangleBorder(
              borderRadius: BorderRadius.horizontal(left: Radius.circular(26)),
            ),
            child: SafeArea(
              child: SizedBox(
                width: 320,
                height: double.infinity,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(18, 18, 8, 8),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Rutinas',
                              style: TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w800,
                                color: c.ink,
                                letterSpacing: -0.4,
                              ),
                            ),
                          ),
                          IconButton(
                            tooltip: 'Cerrar',
                            onPressed: () => Navigator.pop(dialog),
                            icon: const Icon(Icons.close_rounded, size: 20),
                          ),
                        ],
                      ),
                    ),
                    Divider(height: 1, color: c.border),
                    Expanded(
                      child: routines.isEmpty
                          ? Center(
                              child: Text(
                                'Sin rutinas todavía',
                                style: TextStyle(color: c.inkSoft),
                              ),
                            )
                          : ListView.separated(
                              padding: const EdgeInsets.symmetric(
                                vertical: 8,
                              ),
                              itemCount: routines.length,
                              separatorBuilder: (_, _) => Divider(
                                height: 1,
                                indent: 16,
                                endIndent: 16,
                                color: c.border.withValues(alpha: 0.7),
                              ),
                              itemBuilder: (_, i) {
                                final routine = routines[i];
                                final schedule = _formatRoutineSchedule(
                                  routine.scheduledWeekdays,
                                  routine.scheduledTime,
                                );
                                return ListTile(
                                  contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                    vertical: 4,
                                  ),
                                  leading: DecoratedBox(
                                    decoration: BoxDecoration(
                                      color: c.tint,
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Padding(
                                      padding: const EdgeInsets.all(8),
                                      child: Icon(
                                        _routineIcon(routine.iconKey),
                                        size: 20,
                                        color: c.ink,
                                      ),
                                    ),
                                  ),
                                  title: Text(
                                    routine.name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 14.5,
                                      fontWeight: FontWeight.w700,
                                      color: c.ink,
                                    ),
                                  ),
                                  subtitle: schedule == null
                                      ? null
                                      : Text(
                                          schedule,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 11.5,
                                            color: c.inkSoft,
                                          ),
                                        ),
                                  trailing: Icon(
                                    Icons.chevron_right_rounded,
                                    color: c.inkSoft,
                                  ),
                                  onTap: () {
                                    Navigator.pop(dialog);
                                    _launchGuided(routine);
                                  },
                                );
                              },
                            ),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(14),
                      child: SizedBox(
                        width: double.infinity,
                        child: FilledButton.icon(
                          onPressed: () {
                            Navigator.pop(dialog);
                            _openSessionChooser(
                              context.read<AppProvider>(),
                              routinesOnly: true,
                            );
                          },
                          style: FilledButton.styleFrom(
                            backgroundColor: c.accent,
                            foregroundColor: c.onAccent,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          icon: const Icon(Icons.add_rounded, size: 18),
                          label: const Text('Agregar rutina'),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  void _launchGuided(WorkoutRoutine routine, {double? overrideLoadKg}) {
    final items = routine.resolvedExercises;
    Navigator.push<void>(
      context,
      MaterialPageRoute(
        builder: (_) => GuidedWorkoutScreen(
          routineName: routine.name,
          exercises: items,
          warmupExercises: routine.resolvedWarmup,
          cooldownExercises: routine.resolvedCooldown,
          exerciseSpecs: [for (final ex in items) routine.specFor(ex.id)],
          targetSets: routine.defaultSets,
          targetReps: routine.defaultReps,
          defaultLoadKg:
              overrideLoadKg ?? (routine.location == 'En casa' ? 0.0 : 20.0),
          restSeconds: routine.restSeconds,
        ),
      ),
    );
  }

  Future<void> _openCreateRoutine() async {
    final app = context.read<AppProvider>();
    final result =
        await showModalBottomSheet<
          ({
            String name,
            String location,
            List<String> warmupIds,
            List<String> exerciseIds,
            List<String> cooldownIds,
            List<RoutineExerciseSpec> exerciseSpecs,
            String iconKey,
            int accentColorValue,
            List<int> scheduledWeekdays,
            String? scheduledTime,
            int defaultSets,
            int defaultReps,
            int restSeconds,
          })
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
        warmupIds: result.warmupIds,
        exerciseIds: result.exerciseIds,
        cooldownIds: result.cooldownIds,
        exerciseSpecs: result.exerciseSpecs,
        iconKey: result.iconKey,
        accentColorValue: result.accentColorValue,
        scheduledWeekdays: result.scheduledWeekdays,
        scheduledTime: result.scheduledTime,
        defaultSets: result.defaultSets,
        defaultReps: result.defaultReps,
        restSeconds: result.restSeconds,
      );
    } catch (_) {
      if (mounted) {
        showToast(context, 'No se pudo guardar la rutina.', error: true);
      }
    }
  }

  Future<void> _openSessionChooser(
    AppProvider app, {
    bool routinesOnly = false,
    bool templates = false,
  }) async {
    final scheduledToday = templates
        ? null
        : app.routineScheduledFor(DateTime.now());
    final routines = templates
        ? app.allRoutines.where((routine) => routine.isBuiltIn).toList()
        : app.customRoutines;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (sheet) {
        final sc = HelpyTokens.of(sheet);
        return SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(22, 8, 22, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        templates
                            ? 'Plantillas de rutina'
                            : routinesOnly
                            ? 'Empezar rutina'
                            : 'Elegir sesión',
                        style: const TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Cerrar',
                      onPressed: () => Navigator.pop(sheet),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                if (scheduledToday != null) ...[
                  AppCard(
                    color: sc.tint,
                    borderColor: sc.lime,
                    onTap: () {
                      Navigator.pop(sheet);
                      _launchGuided(scheduledToday);
                    },
                    padding: const EdgeInsets.all(14),
                    child: Row(
                      children: [
                        DecoratedBox(
                          decoration: BoxDecoration(
                            color: sc.lime.withValues(alpha: 0.18),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(9),
                            child: Icon(
                              _routineIcon(scheduledToday.iconKey),
                              color: sc.lime,
                              size: 20,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Programada hoy',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w800,
                                  color: sc.lime,
                                ),
                              ),
                              Text(
                                scheduledToday.name,
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Icon(Icons.play_arrow_rounded, color: sc.accent),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                ],
                if (!routinesOnly && !templates)
                  AppCard(
                    onTap: () {
                      Navigator.pop(sheet);
                      Navigator.push<void>(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const WorkoutScreen(),
                        ),
                      );
                    },
                    padding: EdgeInsets.zero,
                    child: ListTile(
                      leading: Icon(Icons.edit_note_rounded, color: sc.accent),
                      title: const Text(
                        'Sesión libre',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                      subtitle: const Text(
                        'Registra ejercicios y series a tu ritmo',
                      ),
                      trailing: const Icon(Icons.chevron_right_rounded),
                    ),
                  ),
                if (!routinesOnly && !templates) ...[
                  const SizedBox(height: 12),
                  const SectionHeader('Rutinas guiadas'),
                  const SizedBox(height: 6),
                ],
                if (routines.isEmpty)
                  OutlinedButton.icon(
                    icon: const Icon(Icons.add_rounded),
                    label: const Text('Crear rutina'),
                    onPressed: () {
                      Navigator.pop(sheet);
                      _openCreateRoutine();
                    },
                  )
                else
                  GroupedSurface(
                    children: [
                      for (final routine in routines)
                        ListTile(
                          dense: true,
                          leading: Icon(
                            _routineIcon(routine.iconKey),
                            color: Color(
                              routine.accentColorValue ?? sc.accent.toARGB32(),
                            ),
                            size: 20,
                          ),
                          title: Text(
                            routine.name,
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                          subtitle: Text(
                            '${routine.location} · ~${routine.estimatedMinutes} min',
                          ),
                          trailing: Icon(
                            Icons.play_arrow_rounded,
                            color: sc.accent,
                          ),
                          onTap: () {
                            Navigator.pop(sheet);
                            if (templates) {
                              _openRoutinePreview(routine);
                            } else {
                              _launchGuided(routine);
                            }
                          },
                        ),
                    ],
                  ),
                if (!templates)
                  TextButton(
                    onPressed: () {
                      Navigator.pop(sheet);
                      _openSessionChooser(app, templates: true);
                    },
                    child: const Text('Ver plantillas de rutina'),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _openStartOptions(
    AppProvider app,
    WorkoutRoutine routine,
  ) async {
    await showModalBottomSheet<void>(
      context: context,
      builder: (sheet) {
        final sc = HelpyTokens.of(sheet);
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(22, 8, 22, 22),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        routine.name,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Cerrar',
                      onPressed: () => Navigator.pop(sheet),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                ActionPillButton(
                  label: 'Iniciar ahora',
                  icon: Icons.play_arrow_rounded,
                  onPressed: () {
                    Navigator.pop(sheet);
                    _launchGuided(routine);
                  },
                ),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  onPressed: () {
                    Navigator.pop(sheet);
                    _openScheduleSheet(app, routine);
                  },
                  icon: Icon(Icons.calendar_month_outlined, color: sc.accent),
                  label: const Text('Programar horario'),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _openScheduleSheet(
    AppProvider app,
    WorkoutRoutine routine,
  ) async {
    final days = Set<int>.from(routine.scheduledWeekdays);
    var pickedTime = routine.scheduledTime ?? '18:00';
    final saved = await showModalBottomSheet<bool>(
      context: context,
      builder: (sheet) => StatefulBuilder(
        builder: (sheetContext, setModal) {
          final sc = HelpyTokens.of(sheetContext);
          return SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(22, 8, 22, 22),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Programar · ${routine.name}',
                          style: const TextStyle(
                            fontSize: 17,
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
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      for (var d = 1; d <= 7; d++)
                        InkWell(
                          customBorder: const CircleBorder(),
                          onTap: () => setModal(() {
                            if (days.contains(d)) {
                              days.remove(d);
                            } else {
                              days.add(d);
                            }
                          }),
                          child: Container(
                            width: 36,
                            height: 36,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: days.contains(d) ? sc.accent : sc.tint,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: days.contains(d) ? sc.accent : sc.border,
                              ),
                            ),
                            child: Text(
                              _shortWeekdays[d - 1],
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w800,
                                color: days.contains(d) ? sc.onAccent : sc.ink,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  AppCard(
                    color: sc.tint,
                    padding: EdgeInsets.zero,
                    child: ListTile(
                      leading: Icon(Icons.schedule_rounded, color: sc.accent),
                      title: const Text('Hora preferida'),
                      trailing: PillBadge(
                        label: pickedTime,
                        background: sc.surface,
                        foreground: sc.ink,
                        borderColor: sc.border,
                      ),
                      onTap: () async {
                        final parts = pickedTime.split(':');
                        final initial = TimeOfDay(
                          hour: int.tryParse(parts[0]) ?? 18,
                          minute: parts.length > 1
                              ? (int.tryParse(parts[1]) ?? 0)
                              : 0,
                        );
                        final t = await showTimePicker(
                          context: sheetContext,
                          initialTime: initial,
                        );
                        if (t == null) return;
                        setModal(
                          () => pickedTime =
                              '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}',
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 16),
                  ActionPillButton(
                    label: 'Guardar horario',
                    icon: Icons.check_rounded,
                    onPressed: () => Navigator.pop(sheet, true),
                  ),
                  if (days.isNotEmpty || routine.scheduledTime != null) ...[
                    const SizedBox(height: 6),
                    TextButton(
                      onPressed: () {
                        days.clear();
                        Navigator.pop(sheet, true);
                      },
                      child: const Text('Quitar programación'),
                    ),
                  ],
                ],
              ),
            ),
          );
        },
      ),
    );
    if (saved != true || !mounted) return;
    try {
      await app.scheduleRoutine(
        routine,
        weekdays: days.toList()..sort(),
        time: days.isEmpty ? null : pickedTime,
      );
      if (mounted) {
        showToast(
          context,
          days.isEmpty
              ? 'Programación eliminada.'
              : 'Rutina programada correctamente.',
        );
      }
    } catch (_) {
      if (mounted) {
        showToast(context, 'No se pudo guardar el horario.', error: true);
      }
    }
  }

  Future<void> _openRoutinePreview(WorkoutRoutine routine) async {
    final app = context.read<AppProvider>();
    final items = routine.resolvedExercises;
    final warmup = routine.resolvedWarmup;
    final cooldown = routine.resolvedCooldown;
    var sets = routine.defaultSets;
    var reps = routine.defaultReps;
    var rest = routine.restSeconds;
    var loadKg = routine.location == 'En casa' ? 0.0 : 20.0;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (sheet) => StatefulBuilder(
        builder: (sheetContext, setModal) {
          final c = HelpyTokens.of(sheetContext);
          final isDark = Theme.of(sheetContext).brightness == Brightness.dark;
          final previewLoads = previewRoutineMuscleLoad(
            routineExercises: items,
            profile: app.profile,
            setsPerExercise: sets,
            repsPerSet: reps,
            externalLoadKg: loadKg,
          );
          final phases = [
            if (warmup.isNotEmpty)
              (
                title: 'Fase 1 · Calentamiento',
                subtitle: '40 s por movimiento · activación previa',
                items: warmup,
                badge: '40 s',
              ),
            if (items.isNotEmpty)
              (
                title: warmup.isEmpty
                    ? 'Fase 1 · Bloque principal'
                    : 'Fase 2 · Bloque principal',
                subtitle: '$sets×$reps · ${rest}s descanso',
                items: items,
                badge: '$sets×$reps',
              ),
            if (cooldown.isNotEmpty)
              (
                title:
                    'Fase ${(warmup.isEmpty ? 1 : 2) + 1} · Vuelta a la calma',
                subtitle: '35 s por estiramiento',
                items: cooldown,
                badge: '35 s',
              ),
          ];
          final mainSec = items.fold<int>(0, (sum, ex) {
            final work = ex.isTimed
                ? routine.specFor(ex.id).effectiveSeconds(ex)
                : 35;
            return sum + sets * (work + rest);
          });
          final estMinutes =
              ((warmup.length * 40 + mainSec + cooldown.length * 35) / 60)
                  .round()
                  .clamp(5, 180);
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
                              '${routine.objective} · ${routine.level} · ~$estMinutes min · ~${estimateRoutineKcal(exercises: items, weightKg: app.profile.weight, setsPerExercise: sets, repsPerSet: reps).round()} kcal',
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
                          height: 152,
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
                            _MiniStepper(
                              label: 'Descanso',
                              value: '$rest s',
                              onMinus: rest <= 15
                                  ? null
                                  : () => setModal(
                                      () => rest = (rest - 15).clamp(15, 180),
                                    ),
                              onPlus: rest >= 180
                                  ? null
                                  : () => setModal(
                                      () => rest = (rest + 15).clamp(15, 180),
                                    ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  for (final phase in phases) ...[
                    const SizedBox(height: 14),
                    SectionHeader(phase.title, trailing: phase.subtitle),
                    const SizedBox(height: 6),
                    GroupedSurface(
                      children: [
                        for (final ex in phase.items)
                          ListTile(
                            dense: true,
                            onTap: () => openExerciseDetail(sheetContext, ex),
                            leading: DecoratedBox(
                              decoration: BoxDecoration(
                                color: isDark
                                    ? const Color(0xFF252A35)
                                    : const Color(0xFFF2F4F8),
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(color: c.border),
                              ),
                              child: Padding(
                                padding: const EdgeInsets.all(3),
                                child: helpyExerciseArtwork(
                                  sheetContext,
                                  ex,
                                  1,
                                  width: 52,
                                  height: 44,
                                  cacheWidth: 160,
                                ),
                              ),
                            ),
                            title: Text(
                              ex.name,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                              ),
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
                              label:
                                  phase.title.contains('Bloque principal') &&
                                      ex.isTimed
                                  ? '$sets×${routine.specFor(ex.id).effectiveSeconds(ex)} s'
                                  : phase.badge,
                              background: c.tint,
                              foreground: c.inkSoft,
                              borderColor: c.border,
                            ),
                          ),
                      ],
                    ),
                  ],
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
                            warmupExercises: warmup,
                            cooldownExercises: cooldown,
                            exerciseSpecs: [
                              for (final ex in items) routine.specFor(ex.id),
                            ],
                            targetSets: sets,
                            targetReps: reps,
                            defaultLoadKg: loadKg,
                            restSeconds: rest,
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

    final routines = app.customRoutines;

    final c = HelpyTokens.of(context);
    final text = Theme.of(context).textTheme;
    final weeklyIntensities = allWeeklyIntensities(
      sets,
      now: now,
      profile: app.profile,
    );
    final activeZones =
        weeklyIntensities.entries
            .where((e) => e.value != MuscleIntensity.none)
            .toList()
          ..sort((a, b) => b.value.level.compareTo(a.value.level));
    return SafeArea(
      child: ResponsiveBody(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
          children: [
            // Cabecera sin título: 3 puntos que abren panel de rutinas
            Row(
              children: [
                const Spacer(),
                IconButton.filledTonal(
                  tooltip: 'Rutinas',
                  onPressed: _openRoutinesSidebar,
                  style: IconButton.styleFrom(
                    backgroundColor: c.tint,
                    foregroundColor: c.ink,
                    shape: const StadiumBorder(),
                  ),
                  icon: const Icon(Icons.more_horiz_rounded, size: 20),
                ),
              ],
            ),
            const SizedBox(height: 16),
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
                              'Carga muscular',
                              style: TextStyle(
                                color: c.heroInk,
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            Text(
                              _showWeeklyIntensity
                                  ? (activeZones.isEmpty
                                        ? 'Sin series en 7 días · Recup. $globalRecovery%'
                                        : '${activeZones.length} ${activeZones.length == 1 ? 'zona activa (7 d)' : 'zonas activas (7 d)'} · Recup. $globalRecovery%')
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
                      ButtonSegment(value: true, label: Text('Intensidad 7 d')),
                      ButtonSegment(value: false, label: Text('Recuperación')),
                    ],
                    selected: {_showWeeklyIntensity},
                    onSelectionChanged: (v) =>
                        setState(() => _showWeeklyIntensity = v.single),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    height: 228,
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
                              for (final view in [atlas.front, atlas.back]) ...[
                                if (view == atlas.back)
                                  const SizedBox(width: 14),
                                Flexible(
                                  child: AspectRatio(
                                    aspectRatio:
                                        AnatomyView.width / AnatomyView.height,
                                    child: MuscleMap(
                                      view: view,
                                      loads: muscleLoads,
                                      intensities: _showWeeklyIntensity
                                          ? weeklyIntensities
                                          : null,
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 14),
                  if (_showWeeklyIntensity)
                    Wrap(
                      spacing: 10,
                      runSpacing: 4,
                      children: [
                        for (final level in allMuscleIntensitiesOrdered)
                          _AtlasLegendDot(level.label, Color(level.colorValue)),
                      ],
                    )
                  else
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
                  const SizedBox(height: 10),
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
                    onPressed: () => _openSessionChooser(app),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              runSpacing: 4,
              children: [
                Text('Rutinas', style: text.headlineSmall),
                if (routines.isNotEmpty)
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
            const SizedBox(height: 10),
            if (routines.isEmpty)
              AppCard(
                onTap: _openCreateRoutine,
                padding: EdgeInsets.zero,
                child: ListTile(
                  leading: Icon(Icons.add_rounded, color: c.accent),
                  title: const Text('Crear rutina'),
                  subtitle: const Text('Aún no tienes rutinas propias.'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                ),
              ),
            for (final routine in routines) ...[
              _RoutineCard(
                routine: routine,
                weightKg: app.profile.weight,
                onTap: () => _openRoutinePreview(routine),
                onStart: () => _openStartOptions(app, routine),
                onDelete: routine.isBuiltIn || routine.id == null
                    ? null
                    : () => app.deleteWorkoutRoutine(routine.id!),
              ),
              const SizedBox(height: 10),
            ],
            TextButton.icon(
              onPressed: () => _openSessionChooser(app, templates: true),
              icon: const Icon(Icons.list_alt_rounded),
              label: const Text('Ver plantillas de rutina'),
            ),
            const SizedBox(height: 16),
            AppCard(
              onTap: () => Navigator.push<void>(
                context,
                MaterialPageRoute(
                  builder: (_) =>
                      const ExerciseLibrary(showRecommendations: true),
                ),
              ),
              padding: EdgeInsets.zero,
              child: ListTile(
                leading: Icon(Icons.grid_view_rounded, color: c.accent),
                title: const Text('Biblioteca de ejercicios'),
                subtitle: const Text(
                  'Sugerencias según tus deportes y tu equipo',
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
    final warmup = routine.resolvedWarmup;
    final cooldown = routine.resolvedCooldown;
    final accent = Color(routine.accentColorValue ?? c.accent.toARGB32());
    final estKcal = estimateRoutineKcal(
      exercises: items,
      weightKg: weightKg,
      setsPerExercise: routine.defaultSets,
      repsPerSet: routine.defaultReps,
    ).round();
    final scheduleLabel = _formatRoutineSchedule(
      routine.scheduledWeekdays,
      routine.scheduledTime,
    );
    final phaseParts = <String>[
      if (warmup.isNotEmpty) 'Calentamiento (${warmup.length})',
      'Principal (${items.length})',
      if (cooldown.isNotEmpty) 'Estiramiento (${cooldown.length})',
    ];
    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              DecoratedBox(
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(9),
                  child: Icon(
                    _routineIcon(routine.iconKey),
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
                    Text(
                      routine.name,
                      style: text.titleMedium,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${routine.location} · ~${routine.estimatedMinutes} min · ~$estKcal kcal',
                      style: text.bodyMedium?.copyWith(color: c.inkSoft),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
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
          const SizedBox(height: 8),
          Text(
            phaseParts.join(' · '),
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: c.inkSoft,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          if (scheduleLabel != null) ...[
            const SizedBox(height: 6),
            Row(
              children: [
                Icon(Icons.event_available_rounded, size: 14, color: c.lime),
                const SizedBox(width: 5),
                Flexible(
                  child: Text(
                    scheduleLabel,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: c.lime,
                    ),
                  ),
                ),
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
                    child: Text('Ver fases'),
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
  bool _showWeeklyIntensity = true;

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
    final weeklyIntensities = allWeeklyIntensities(
      sets,
      now: now,
      profile: app.profile,
    );
    final summary = weeklyMuscleSummary(
      _selected,
      sets,
      now: now,
      profile: app.profile,
    );
    final selectedGroup = {
      _selected,
      if (_selected == Muscle.upperBack) Muscle.lats,
    };
    final zoneLoad = load[_selected] ?? 0;
    final recoveryPct = summary.recoveryPct;
    final text = Theme.of(context).textTheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final intensityColor = Color(summary.intensity.colorValue);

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
                                  label: Text('Intensidad 7 d'),
                                ),
                                ButtonSegment(
                                  value: false,
                                  label: Text('Recuperación'),
                                ),
                              ],
                              selected: {_showWeeklyIntensity},
                              onSelectionChanged: (v) => setState(
                                () => _showWeeklyIntensity = v.single,
                              ),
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
                            height: 256,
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
                              height: 256,
                              child: AspectRatio(
                                aspectRatio: .5,
                                child: MuscleMap(
                                  view: view,
                                  selected: _selected,
                                  loads: load,
                                  intensities: _showWeeklyIntensity
                                      ? weeklyIntensities
                                      : null,
                                  onSelected: (muscle) =>
                                      setState(() => _selected = muscle),
                                ),
                              ),
                            ),
                            const SizedBox(height: 8),
                            if (_showWeeklyIntensity)
                              Wrap(
                                spacing: 10,
                                runSpacing: 4,
                                alignment: WrapAlignment.center,
                                children: [
                                  for (final level
                                      in allMuscleIntensitiesOrdered)
                                    _AtlasLegendDot(
                                      level.label,
                                      Color(level.colorValue),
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
                                    label:
                                        '${summary.intensity.label} · ${summary.intensity.rangeHint}',
                                    background: intensityColor.withValues(
                                      alpha: isDark ? 0.22 : 0.14,
                                    ),
                                    foreground:
                                        summary.intensity ==
                                            MuscleIntensity.none
                                        ? c.inkSoft
                                        : intensityColor,
                                    borderColor: intensityColor.withValues(
                                      alpha: 0.45,
                                    ),
                                  ),
                                  Text(
                                    summary.totalSets == 0
                                        ? 'Sin series recientes'
                                        : '${summary.totalSets} ${summary.totalSets == 1 ? 'serie total' : 'series totales'} · carga ${zoneLoad.toStringAsFixed(1)}',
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
                          label: 'Series (7 d)',
                          value: '${summary.weeklySets}',
                          c: c,
                        ),
                        const SizedBox(width: 8),
                        _AtlasStatTile(
                          label: 'Volumen (7 d)',
                          value: '${summary.weeklyVolumeKg.round()} kg',
                          c: c,
                        ),
                        const SizedBox(width: 8),
                        _AtlasStatTile(
                          label: 'Mejor 1RM',
                          value: summary.bestOneRepMax == null
                              ? '—'
                              : '${formatTrainingLoad(summary.bestOneRepMax!)} kg',
                          c: c,
                        ),
                      ],
                    ),
                    if (summary.bestExerciseName != null &&
                        summary.bestLoadKg != null) ...[
                      const SizedBox(height: 10),
                      Text(
                        'Mejor marca: ${summary.bestExerciseName} (${formatTrainingLoad(summary.bestLoadKg!)} kg × ${summary.bestReps})',
                        style: TextStyle(fontSize: 12, color: c.inkSoft),
                      ),
                    ],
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
                    Text(
                      'Intensidad semanal por zona',
                      style: text.titleMedium,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Suma las series efectivas de los últimos 7 días (músculo principal = 1, secundario = 0,5).',
                      style: TextStyle(fontSize: 12, color: c.inkSoft),
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 10,
                      runSpacing: 8,
                      children: [
                        for (final level in allMuscleIntensitiesOrdered)
                          DecoratedBox(
                            decoration: BoxDecoration(
                              color: c.tint,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: c.border),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 8,
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Container(
                                    width: 10,
                                    height: 10,
                                    decoration: BoxDecoration(
                                      color: Color(level.colorValue),
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    '${level.label} · ${level.rangeHint}',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      color: c.ink,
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
  String _iconKey = _routineIcons.first.key;
  int _colorValue = _routineColors.first;
  int _phaseTab = 1; // 0: warmup, 1: main, 2: cooldown
  final List<String> _warmupIds = [];
  final List<String> _cooldownIds = [];
  final List<
    ({
      Exercise exercise,
      int sets,
      int reps,
      double? loadKg,
      int? durationSeconds,
    })
  >
  _mainSpecs = [];
  bool _enableSchedule = false;
  final Set<int> _days = {};
  String _scheduledTime = '18:00';

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }

  bool _isBodyweight(Exercise ex) =>
      ex.usesBodyweight ||
      ex.equipment == 'Calentamiento' ||
      ex.equipment == 'Estiramiento';

  Future<void> _pickForPhase() async {
    final excluded = switch (_phaseTab) {
      0 => _warmupIds.toSet(),
      2 => _cooldownIds.toSet(),
      _ => _mainSpecs.map((e) => e.exercise.id).toSet(),
    };
    final picked = await Navigator.push<Exercise>(
      context,
      MaterialPageRoute(
        builder: (_) => ExerciseLibrary(picking: true, excluded: excluded),
      ),
    );
    if (!mounted || picked == null) return;
    setState(() {
      if (_phaseTab == 0) {
        _warmupIds.add(picked.id);
      } else if (_phaseTab == 2) {
        _cooldownIds.add(picked.id);
      } else {
        final bw = _isBodyweight(picked);
        final timed = picked.isTimed;
        _mainSpecs.add((
          exercise: picked,
          sets: 3,
          reps: timed ? picked.defaultHoldSeconds : 10,
          loadKg: bw || timed ? null : (_location == 'En casa' ? 10.0 : 20.0),
          durationSeconds: timed ? picked.defaultHoldSeconds : null,
        ));
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = HelpyTokens.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final mainExercises = [for (final item in _mainSpecs) item.exercise];
    final avgSets = _mainSpecs.isEmpty
        ? 3
        : (_mainSpecs.fold<int>(0, (s, e) => s + e.sets) / _mainSpecs.length)
              .round();
    final avgReps = _mainSpecs.isEmpty
        ? 10
        : (_mainSpecs.fold<int>(0, (s, e) => s + e.reps) / _mainSpecs.length)
              .round();
    final avgLoad = _mainSpecs.isEmpty
        ? 0.0
        : _mainSpecs.fold<double>(0, (s, e) => s + (e.loadKg ?? 0.0)) /
              _mainSpecs.length;
    final previewLoads = previewRoutineMuscleLoad(
      routineExercises: mainExercises,
      profile: widget.profile,
      setsPerExercise: avgSets,
      repsPerSet: avgReps,
      externalLoadKg: avgLoad,
    );
    final estKcal = estimateRoutineKcal(
      exercises: mainExercises,
      weightKg: widget.profile.weight,
      setsPerExercise: avgSets,
      repsPerSet: avgReps,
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
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Nombre de la rutina',
                hintText: 'Ej. Fuerza superior en casa',
                counterText: '',
              ),
            ),
            const SizedBox(height: 10),
            SegmentedButton<String>(
              showSelectedIcon: false,
              segments: const [
                ButtonSegment(value: 'En casa', label: Text('En casa')),
                ButtonSegment(value: 'Gimnasio', label: Text('Gimnasio')),
              ],
              selected: {_location},
              onSelectionChanged: (v) => setState(() => _location = v.single),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                for (final item in _routineIcons) ...[
                  Tooltip(
                    message: item.label,
                    child: InkWell(
                      customBorder: const CircleBorder(),
                      onTap: () => setState(() => _iconKey = item.key),
                      child: Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          color: _iconKey == item.key
                              ? Color(_colorValue)
                              : c.tint,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: _iconKey == item.key
                                ? Color(_colorValue)
                                : c.border,
                          ),
                        ),
                        child: Icon(
                          item.icon,
                          size: 18,
                          color: _iconKey == item.key
                              ? Colors.white
                              : c.inkSoft,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                ],
                const Spacer(),
                for (final hex in _routineColors) ...[
                  InkWell(
                    customBorder: const CircleBorder(),
                    onTap: () => setState(() => _colorValue = hex),
                    child: Container(
                      width: 24,
                      height: 24,
                      decoration: BoxDecoration(
                        color: Color(hex),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: _colorValue == hex
                              ? c.ink
                              : Colors.transparent,
                          width: 2,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 5),
                ],
              ],
            ),
            const SizedBox(height: 12),
            AppCard(
              color: c.tint,
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Impacto estimado',
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w800,
                            color: c.ink,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${widget.profile.weight.round()} kg · ${widget.profile.height.round()} cm · ~$estKcal kcal',
                          style: TextStyle(fontSize: 12, color: c.inkSoft),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${_mainSpecs.length} principales · ${_warmupIds.length} calent. · ${_cooldownIds.length} estir.',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: c.accent,
                          ),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(
                    width: 92,
                    height: 88,
                    child: FutureBuilder<AnatomyAtlas>(
                      future: widget.atlasFuture,
                      builder: (_, snapshot) {
                        final atlas = snapshot.data;
                        if (atlas == null) return const SizedBox.shrink();
                        return Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            for (final view in [atlas.front, atlas.back]) ...[
                              if (view == atlas.back) const SizedBox(width: 4),
                              Flexible(
                                child: AspectRatio(
                                  aspectRatio:
                                      AnatomyView.width / AnatomyView.height,
                                  child: MuscleMap(
                                    view: view,
                                    loads: previewLoads,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            SegmentedButton<int>(
              showSelectedIcon: false,
              style: SegmentedButton.styleFrom(
                visualDensity: VisualDensity.compact,
              ),
              segments: const [
                ButtonSegment(value: 0, label: Text('Calent.')),
                ButtonSegment(value: 1, label: Text('Principal')),
                ButtonSegment(value: 2, label: Text('Estiram.')),
              ],
              selected: {_phaseTab},
              onSelectionChanged: (v) => setState(() => _phaseTab = v.single),
            ),
            const SizedBox(height: 10),
            if (_phaseTab == 1) ...[
              for (final (idx, spec) in _mainSpecs.indexed) ...[
                AppCard(
                  padding: const EdgeInsets.all(10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          DecoratedBox(
                            decoration: BoxDecoration(
                              color: isDark
                                  ? const Color(0xFF1D222C)
                                  : const Color(0xFFF2F4F8),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.all(3),
                              child: helpyExerciseArtwork(
                                context,
                                spec.exercise,
                                1,
                                width: 46,
                                height: 38,
                                cacheWidth: 140,
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  spec.exercise.name,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 13.5,
                                  ),
                                ),
                                Text(
                                  spec.exercise.equipment,
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    color: c.inkSoft,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            tooltip: 'Quitar ejercicio',
                            onPressed: () =>
                                setState(() => _mainSpecs.removeAt(idx)),
                            icon: Icon(
                              Icons.close_rounded,
                              size: 18,
                              color: c.inkFaint,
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
                            value: '${spec.sets}',
                            onMinus: spec.sets <= 1
                                ? null
                                : () => setState(
                                    () => _mainSpecs[idx] = (
                                      exercise: spec.exercise,
                                      sets: spec.sets - 1,
                                      reps: spec.reps,
                                      loadKg: spec.loadKg,
                                      durationSeconds: spec.durationSeconds,
                                    ),
                                  ),
                            onPlus: spec.sets >= 8
                                ? null
                                : () => setState(
                                    () => _mainSpecs[idx] = (
                                      exercise: spec.exercise,
                                      sets: spec.sets + 1,
                                      reps: spec.reps,
                                      loadKg: spec.loadKg,
                                      durationSeconds: spec.durationSeconds,
                                    ),
                                  ),
                          ),
                          if (spec.exercise.isTimed)
                            _MiniStepper(
                              label: 'Tiempo',
                              value:
                                  '${spec.durationSeconds ?? spec.exercise.defaultHoldSeconds} s',
                              onMinus:
                                  (spec.durationSeconds ??
                                          spec.exercise.defaultHoldSeconds) <=
                                      10
                                  ? null
                                  : () => setState(() {
                                      final next =
                                          ((spec.durationSeconds ??
                                                      spec
                                                          .exercise
                                                          .defaultHoldSeconds) -
                                                  5)
                                              .clamp(10, 300);
                                      _mainSpecs[idx] = (
                                        exercise: spec.exercise,
                                        sets: spec.sets,
                                        reps: next,
                                        loadKg: null,
                                        durationSeconds: next,
                                      );
                                    }),
                              onPlus:
                                  (spec.durationSeconds ??
                                          spec.exercise.defaultHoldSeconds) >=
                                      300
                                  ? null
                                  : () => setState(() {
                                      final next =
                                          ((spec.durationSeconds ??
                                                      spec
                                                          .exercise
                                                          .defaultHoldSeconds) +
                                                  5)
                                              .clamp(10, 300);
                                      _mainSpecs[idx] = (
                                        exercise: spec.exercise,
                                        sets: spec.sets,
                                        reps: next,
                                        loadKg: null,
                                        durationSeconds: next,
                                      );
                                    }),
                            )
                          else ...[
                            _MiniStepper(
                              label: 'Reps',
                              value: '${spec.reps}',
                              onMinus: spec.reps <= 2
                                  ? null
                                  : () => setState(
                                      () => _mainSpecs[idx] = (
                                        exercise: spec.exercise,
                                        sets: spec.sets,
                                        reps: spec.reps - 1,
                                        loadKg: spec.loadKg,
                                        durationSeconds: spec.durationSeconds,
                                      ),
                                    ),
                              onPlus: spec.reps >= 40
                                  ? null
                                  : () => setState(
                                      () => _mainSpecs[idx] = (
                                        exercise: spec.exercise,
                                        sets: spec.sets,
                                        reps: spec.reps + 1,
                                        loadKg: spec.loadKg,
                                        durationSeconds: spec.durationSeconds,
                                      ),
                                    ),
                            ),
                            if (spec.loadKg != null)
                              _MiniStepper(
                                label: spec.exercise.usesAssistance
                                    ? 'Asistencia'
                                    : 'Carga',
                                value: '${formatTrainingLoad(spec.loadKg!)} kg',
                                onMinus: spec.loadKg! <= 0
                                    ? null
                                    : () => setState(
                                        () => _mainSpecs[idx] = (
                                          exercise: spec.exercise,
                                          sets: spec.sets,
                                          reps: spec.reps,
                                          loadKg: (spec.loadKg! - 2.5).clamp(
                                            0,
                                            250,
                                          ),
                                          durationSeconds: spec.durationSeconds,
                                        ),
                                      ),
                                onPlus: () => setState(
                                  () => _mainSpecs[idx] = (
                                    exercise: spec.exercise,
                                    sets: spec.sets,
                                    reps: spec.reps,
                                    loadKg: (spec.loadKg! + 2.5).clamp(0, 250),
                                    durationSeconds: spec.durationSeconds,
                                  ),
                                ),
                              )
                            else
                              OutlinedButton(
                                onPressed: () => setState(
                                  () => _mainSpecs[idx] = (
                                    exercise: spec.exercise,
                                    sets: spec.sets,
                                    reps: spec.reps,
                                    loadKg: 5.0,
                                    durationSeconds: spec.durationSeconds,
                                  ),
                                ),
                                style: OutlinedButton.styleFrom(
                                  minimumSize: const Size(0, 38),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                  ),
                                ),
                                child: const Text(
                                  'Peso corporal · + Lastre',
                                  style: TextStyle(fontSize: 11.5),
                                ),
                              ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
              ],
            ] else ...[
              for (final (idx, exId)
                  in (_phaseTab == 0 ? _warmupIds : _cooldownIds).indexed) ...[
                if (exerciseById[exId] case final ex?) ...[
                  AppCard(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 8,
                    ),
                    child: Row(
                      children: [
                        helpyExerciseArtwork(
                          context,
                          ex,
                          1,
                          width: 44,
                          height: 36,
                          cacheWidth: 140,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            ex.name,
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                        PillBadge(label: _phaseTab == 0 ? '40 s' : '35 s'),
                        IconButton(
                          onPressed: () => setState(() {
                            if (_phaseTab == 0) {
                              _warmupIds.removeAt(idx);
                            } else {
                              _cooldownIds.removeAt(idx);
                            }
                          }),
                          icon: Icon(
                            Icons.close_rounded,
                            size: 18,
                            color: c.inkFaint,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 6),
                ],
              ],
            ],
            OutlinedButton.icon(
              onPressed: _pickForPhase,
              icon: const Icon(Icons.add_rounded),
              label: Text(switch (_phaseTab) {
                0 => 'Añadir al calentamiento',
                2 => 'Añadir al estiramiento',
                _ => 'Añadir ejercicio principal',
              }),
            ),
            const SizedBox(height: 12),
            AppCard(
              color: c.tint,
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  SwitchListTile.adaptive(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 14),
                    title: const Text(
                      'Programar días y hora',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    value: _enableSchedule,
                    onChanged: (v) => setState(() => _enableSchedule = v),
                  ),
                  if (_enableSchedule)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                      child: Column(
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              for (var d = 1; d <= 7; d++)
                                InkWell(
                                  customBorder: const CircleBorder(),
                                  onTap: () => setState(() {
                                    if (_days.contains(d)) {
                                      _days.remove(d);
                                    } else {
                                      _days.add(d);
                                    }
                                  }),
                                  child: Container(
                                    width: 32,
                                    height: 32,
                                    alignment: Alignment.center,
                                    decoration: BoxDecoration(
                                      color: _days.contains(d)
                                          ? c.accent
                                          : c.surface,
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: _days.contains(d)
                                            ? c.accent
                                            : c.border,
                                      ),
                                    ),
                                    child: Text(
                                      _shortWeekdays[d - 1],
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w800,
                                        color: _days.contains(d)
                                            ? c.onAccent
                                            : c.ink,
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          ListTile(
                            dense: true,
                            contentPadding: EdgeInsets.zero,
                            leading: Icon(
                              Icons.schedule_rounded,
                              color: c.accent,
                            ),
                            title: const Text('Hora de entrenamiento'),
                            trailing: PillBadge(
                              label: _scheduledTime,
                              background: c.surface,
                              foreground: c.ink,
                            ),
                            onTap: () async {
                              final t = await showTimePicker(
                                context: context,
                                initialTime: const TimeOfDay(
                                  hour: 18,
                                  minute: 0,
                                ),
                              );
                              if (t == null || !mounted) return;
                              setState(
                                () => _scheduledTime =
                                    '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}',
                              );
                            },
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            ActionPillButton(
              label: 'Guardar rutina',
              icon: Icons.check_rounded,
              onPressed: () {
                final rawName = _nameCtrl.text.trim();
                if (rawName.isEmpty || _mainSpecs.isEmpty) {
                  showToast(
                    context,
                    'Escribe un nombre y agrega al menos un ejercicio principal.',
                    error: true,
                  );
                  return;
                }
                Navigator.pop(context, (
                  name: rawName,
                  location: _location,
                  warmupIds: List<String>.unmodifiable(_warmupIds),
                  exerciseIds: List<String>.unmodifiable([
                    for (final s in _mainSpecs) s.exercise.id,
                  ]),
                  cooldownIds: List<String>.unmodifiable(_cooldownIds),
                  exerciseSpecs: List<RoutineExerciseSpec>.unmodifiable([
                    for (final s in _mainSpecs)
                      RoutineExerciseSpec(
                        exerciseId: s.exercise.id,
                        sets: s.sets,
                        reps: s.reps,
                        loadKg: s.loadKg,
                        durationSeconds: s.durationSeconds,
                      ),
                  ]),
                  iconKey: _iconKey,
                  accentColorValue: _colorValue,
                  scheduledWeekdays: _enableSchedule
                      ? (List<int>.from(_days)..sort())
                      : const <int>[],
                  scheduledTime: _enableSchedule && _days.isNotEmpty
                      ? _scheduledTime
                      : null,
                  defaultSets: avgSets,
                  defaultReps: avgReps,
                  restSeconds: 60,
                ));
              },
            ),
          ],
        ),
      ),
    );
  }
}
