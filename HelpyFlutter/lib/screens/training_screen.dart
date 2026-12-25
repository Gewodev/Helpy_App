import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../models/training_set.dart';
import '../models/workout_routine.dart';
import '../providers/app_provider.dart';
import '../services/gemini_service.dart';
import '../theme/app_colors.dart';
import '../widgets/common_widgets.dart';
import '../widgets/exercise_character.dart';
import '../widgets/muscle_map.dart';
import 'create_routine_screen.dart';
import 'exercise_library.dart';
import 'workout_screen.dart';

const _routineIcons = <({String key, String label, IconData icon})>[
  (key: 'fitness', label: 'Fuerza', icon: Icons.fitness_center_rounded),
  (key: 'home', label: 'En casa', icon: Icons.home_rounded),
  (key: 'bolt', label: 'Potencia', icon: Icons.bolt_rounded),
  (key: 'run', label: 'Cardio', icon: Icons.directions_run_rounded),
  (key: 'stretch', label: 'Movilidad', icon: Icons.self_improvement_rounded),
];

const _shortWeekdays = ['L', 'M', 'X', 'J', 'V', 'S', 'D'];
const _weekdayNames = [
  'Lunes',
  'Martes',
  'Miércoles',
  'Jueves',
  'Viernes',
  'Sábado',
  'Domingo',
];

String _routineSummary(WorkoutRoutine routine) =>
    '${routine.resolvedExercises.length} ejercicios · ~${routine.estimatedMinutes} min';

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
  final bool _showWeeklyIntensity = true;
  bool _importingRoutine = false;
  GuidedWorkoutScreen? _pending;

  Future<void> _loadPending() async {
    try {
      final raw = await context.read<AppProvider>().loadWorkoutDraft();
      if (!mounted) return;
      setState(() => _pending = GuidedWorkoutScreen.fromDraft(raw));
    } catch (_) {
      // Sin borrador legible no hay nada que ofrecer.
    }
  }

  Future<void> _openGuided(GuidedWorkoutScreen screen) async {
    setState(() => _pending = null);
    await Navigator.push<void>(
      context,
      MaterialPageRoute(builder: (_) => screen),
    );
    if (mounted) await _loadPending();
  }

  Future<void> _discardPending() async {
    final ok = await showHelpyConfirmDialog(
      context,
      title: '¿Descartar el entrenamiento?',
      message: 'Se perderá el avance que tenías guardado.',
      confirmLabel: 'Descartar',
      destructive: true,
      icon: Icons.delete_outline_rounded,
    );
    if (!mounted || ok != true) return;
    await context.read<AppProvider>().workoutDraftWriter()('');
    if (mounted) setState(() => _pending = null);
  }

  Future<void> _importRoutineFromPhoto() async {
    if (_importingRoutine) return;
    final app = context.read<AppProvider>();
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      builder: (sheet) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Crear rutina con foto',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 6),
              Text(
                'Fotografía tu plan escrito, o una máquina o equipo del gimnasio.',
                style: TextStyle(color: HelpyTokens.of(sheet).inkSoft),
              ),
              const SizedBox(height: 12),
              ListTile(
                leading: const Icon(Icons.photo_camera_outlined),
                title: const Text('Tomar foto'),
                onTap: () => Navigator.pop(sheet, ImageSource.camera),
              ),
              ListTile(
                leading: const Icon(Icons.photo_library_outlined),
                title: const Text('Elegir de la galería'),
                onTap: () => Navigator.pop(sheet, ImageSource.gallery),
              ),
            ],
          ),
        ),
      ),
    );
    if (source == null || !mounted) return;
    setState(() => _importingRoutine = true);
    try {
      final file = await ImagePicker().pickImage(
        source: source,
        // El servidor rechaza más de 1,5 MB.
        maxWidth: 1600,
        maxHeight: 1600,
        imageQuality: 80,
        requestFullMetadata: false,
      );
      if (file == null || !mounted) return;
      final bytes = await file.readAsBytes();
      final mime = bytes.length >= 2 && bytes[0] == 0xff && bytes[1] == 0xd8
          ? 'image/jpeg'
          : 'image/png';
      var dialogOpen = false;
      if (mounted) {
        dialogOpen = true;
        showDialog<void>(
          context: context,
          barrierDismissible: false,
          builder: (dCtx) {
            final dc = HelpyTokens.of(dCtx);
            return PopScope(
              canPop: false,
              child: AlertDialog(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                ),
                content: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const LogoMark(size: 40),
                      const SizedBox(height: 16),
                      const LinearProgressIndicator(minHeight: 4),
                      const SizedBox(height: 14),
                      Text(
                        'Helpy está analizando tu foto…',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w700,
                          color: dc.ink,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      }
      final WorkoutRoutine? routine;
      try {
        routine = await GeminiService.instance.analyzeRoutineFromImage(
          bytes,
          mime,
          weightKg: app.profile.weight,
        );
      } finally {
        if (dialogOpen && mounted) {
          Navigator.of(context, rootNavigator: true).pop();
        }
      }
      if (!mounted) return;
      if (routine == null) {
        showToast(
          context,
          'No reconocimos ejercicios. Acerca la cámara y usa buena luz.',
          error: true,
        );
        return;
      }
      await _openCreateRoutine(initialRoutine: routine);
    } on FormatException catch (e) {
      if (mounted) showToast(context, e.message, error: true);
    } catch (_) {
      if (mounted) {
        showToast(context, 'No se pudo importar la rutina.', error: true);
      }
    } finally {
      if (mounted) setState(() => _importingRoutine = false);
    }
  }

  @override
  void initState() {
    super.initState();
    _loadPending();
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
      _openSessionChooser(context.read<AppProvider>());
    });
  }

  /// Rutinas guardadas (botón de tres puntos).
  void _openRoutinesSheet() {
    final routines = context.read<AppProvider>().customRoutines;
    showHelpySheet<void>(
      context,
      title: 'Rutinas',
      builder: (sheet) {
        void close(VoidCallback next) {
          Navigator.pop(sheet);
          next();
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (routines.isEmpty)
              const HelpyEmptyState(
                icon: Icons.fitness_center_rounded,
                title: 'Sin rutinas todavía',
                message: 'Crea la tuya, o fotografía tu plan o una máquina.',
              )
            else
              GroupedSurface(
                color: HelpyTokens.of(sheet).tint,
                dividerIndent: 60,
                children: [
                  for (final routine in routines)
                    HelpyRow(
                      leading: _RoutineMark(routine),
                      title: routine.name,
                      subtitle:
                          _formatRoutineSchedule(
                            routine.scheduledWeekdays,
                            routine.scheduledTime,
                          ) ??
                          _routineSummary(routine),
                      onTap: () => close(() => _openRoutinePreview(routine)),
                    ),
                ],
              ),
            const SizedBox(height: 18),
            ActionPillButton(
              label: 'Crear rutina',
              icon: CupertinoIcons.add,
              onPressed: () => close(_openCreateRoutine),
            ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: () => close(_importRoutineFromPhoto),
              icon: const Icon(CupertinoIcons.camera),
              label: const Text('Crear rutina con foto'),
            ),
          ],
        );
      },
    );
  }

  Future<void> _launchGuided(
    WorkoutRoutine routine, {
    double? overrideLoadKg,
    int? overrideRestSeconds,
  }) async {
    if (_pending != null) {
      final ok = await showHelpyConfirmDialog(
        context,
        title: 'Tienes un entrenamiento a medias',
        message:
            'Si empiezas «${routine.name}», se descartará «${_pending!.routineName}».',
        confirmLabel: 'Empezar',
        destructive: true,
      );
      if (!mounted || ok != true) return;
    }
    final items = routine.resolvedExercises;
    await _openGuided(
      GuidedWorkoutScreen(
        routineName: routine.name,
        exercises: items,
        warmupExercises: routine.resolvedWarmup,
        cooldownExercises: routine.resolvedCooldown,
        warmupSeconds: routine.warmupSeconds,
        cooldownSeconds: routine.cooldownSeconds,
        seriesGroups: routine.seriesGroups,
        exerciseSpecs: [for (final ex in items) routine.specFor(ex.id)],
        targetSets: routine.defaultSets,
        targetReps: routine.defaultReps,
        defaultLoadKg:
            overrideLoadKg ?? (routine.location == 'En casa' ? 0.0 : 20.0),
        restSeconds: overrideRestSeconds ?? routine.restSeconds,
      ),
    );
  }

  Future<void> _openCreateRoutine({
    WorkoutRoutine? initialRoutine,
    bool saveAsNewCopy = false,
  }) async {
    await Navigator.push<WorkoutRoutine>(
      context,
      MaterialPageRoute(
        builder: (_) => CreateRoutineScreen(
          editing: initialRoutine,
          saveAsNewCopy: saveAsNewCopy,
        ),
      ),
    );
  }

  Future<void> _openSessionChooser(AppProvider app, {bool templates = false}) {
    final today = templates ? null : app.routineScheduledFor(DateTime.now());
    final routines = templates
        ? app.allRoutines.where((routine) => routine.isBuiltIn).toList()
        : app.customRoutines.where((routine) => routine.id != today?.id);
    return showHelpySheet<void>(
      context,
      title: templates ? 'Plantillas de rutina' : 'Elige una rutina',
      subtitle: templates ? 'Ábrela para ver sus ejercicios y ajustarla' : null,
      builder: (sheet) {
        final c = HelpyTokens.of(sheet);
        void close(VoidCallback next) {
          Navigator.pop(sheet);
          next();
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (today != null) ...[
              const SectionHeader('Programada para hoy'),
              const SizedBox(height: 10),
              GroupedSurface(
                color: c.tint,
                children: [
                  HelpyRow(
                    leading: _RoutineMark(today),
                    title: today.name,
                    subtitle: _routineSummary(today),
                    trailing: Icon(
                      CupertinoIcons.play_circle_fill,
                      size: 28,
                      color: c.accent,
                    ),
                    onTap: () => close(() => _launchGuided(today)),
                  ),
                ],
              ),
              const SizedBox(height: 22),
              if (routines.isNotEmpty) ...[
                const SectionHeader('Tus rutinas'),
                const SizedBox(height: 10),
              ],
            ],
            if (routines.isNotEmpty)
              GroupedSurface(
                color: c.tint,
                dividerIndent: 60,
                children: [
                  for (final routine in routines)
                    HelpyRow(
                      leading: _RoutineMark(routine),
                      title: routine.name,
                      subtitle: _routineSummary(routine),
                      trailing: templates
                          ? null
                          : CircleIconButton(
                              icon: CupertinoIcons.eye,
                              tooltip: 'Vista previa',
                              size: 36,
                              iconSize: 18,
                              onPressed: () =>
                                  close(() => _openRoutinePreview(routine)),
                            ),
                      onTap: () => close(
                        () => templates
                            ? _openRoutinePreview(routine)
                            : _launchGuided(routine),
                      ),
                    ),
                ],
              )
            else if (today == null)
              const HelpyEmptyState(
                icon: Icons.fitness_center_rounded,
                title: 'Aún no tienes rutinas',
                message: 'Empieza con una plantilla o crea la tuya.',
              ),
            if (!templates) ...[
              const SizedBox(height: 18),
              Row(
                children: [
                  for (final (i, (icon, label, action)) in [
                    (
                      CupertinoIcons.square_stack,
                      'Plantillas',
                      () => _openSessionChooser(app, templates: true),
                    ),
                    (CupertinoIcons.add, 'Nueva rutina', _openCreateRoutine),
                    (
                      CupertinoIcons.camera,
                      'Importar foto',
                      _importRoutineFromPhoto,
                    ),
                  ].indexed) ...[
                    if (i > 0) const SizedBox(width: 8),
                    Expanded(
                      child: _ChooserActionTile(
                        icon: icon,
                        label: label,
                        onTap: () => close(action),
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ],
        );
      },
    );
  }

  Future<void> _openStartOptions(AppProvider app, WorkoutRoutine routine) =>
      showHelpySheet<void>(
        context,
        title: routine.name,
        subtitle: _routineSummary(routine),
        builder: (sheet) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ActionPillButton(
              label: 'Iniciar ahora',
              icon: CupertinoIcons.play_fill,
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
              icon: const Icon(CupertinoIcons.calendar),
              label: const Text('Programar horario'),
            ),
          ],
        ),
      );

  Future<void> _openScheduleSheet(
    AppProvider app,
    WorkoutRoutine routine,
  ) async {
    final days = Set<int>.from(routine.scheduledWeekdays);
    var pickedTime = routine.scheduledTime ?? '18:00';
    final saved = await showHelpySheet<bool>(
      context,
      title: 'Programar',
      subtitle: routine.name,
      builder: (sheet) => StatefulBuilder(
        builder: (sheetContext, setModal) {
          final c = HelpyTokens.of(sheetContext);
          final text = Theme.of(sheetContext).textTheme;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  for (var d = 1; d <= 7; d++) ...[
                    if (d > 1) const SizedBox(width: 6),
                    Expanded(
                      child: Semantics(
                        button: true,
                        selected: days.contains(d),
                        label: _weekdayNames[d - 1],
                        excludeSemantics: true,
                        child: TactileTap(
                          child: AspectRatio(
                            aspectRatio: 1,
                            child: Material(
                              color: days.contains(d) ? c.accent : c.tint,
                              shape: const CircleBorder(),
                              clipBehavior: Clip.antiAlias,
                              child: InkWell(
                                onTap: () => setModal(() {
                                  if (!days.remove(d)) days.add(d);
                                }),
                                child: Center(
                                  child: Text(
                                    _shortWeekdays[d - 1],
                                    style: text.titleSmall?.copyWith(
                                      color: days.contains(d)
                                          ? c.onAccent
                                          : c.ink,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 18),
              GroupedSurface(
                color: c.tint,
                children: [
                  HelpyRow(
                    title: 'Hora preferida',
                    value: pickedTime,
                    onTap: () async {
                      final parts = pickedTime.split(':');
                      final next = await showHelpyTimePicker(
                        sheetContext,
                        title: 'Hora preferida',
                        initialTime: TimeOfDay(
                          hour: int.tryParse(parts.first) ?? 18,
                          minute: int.tryParse(parts.last) ?? 0,
                        ),
                      );
                      if (next == null || !sheetContext.mounted) return;
                      setModal(
                        () => pickedTime =
                            '${next.hour.toString().padLeft(2, '0')}:${next.minute.toString().padLeft(2, '0')}',
                      );
                    },
                  ),
                ],
              ),
              const SizedBox(height: 18),
              ActionPillButton(
                label: 'Guardar horario',
                onPressed: days.isEmpty
                    ? null
                    : () => Navigator.pop(sheet, true),
              ),
              if (routine.scheduledWeekdays.isNotEmpty ||
                  routine.scheduledTime != null) ...[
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
    final sets = routine.defaultSets;
    final reps = routine.defaultReps;
    final rest = routine.restSeconds;
    final loadKg = routine.location == 'En casa' ? 0.0 : 20.0;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      constraints: const BoxConstraints(maxWidth: 640),
      builder: (sheet) => Builder(
        builder: (sheetContext) {
          final c = HelpyTokens.of(sheetContext);
          final text = Theme.of(sheetContext).textTheme;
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
                title: 'Calentamiento',
                subtitle: '40 s por movimiento',
                items: warmup,
                badge: '40 s',
              ),
            if (items.isNotEmpty)
              (
                title: 'Bloque principal',
                subtitle: '$sets×$reps · ${rest}s desc.',
                items: items,
                badge: '$sets×$reps',
              ),
            if (cooldown.isNotEmpty)
              (
                title: 'Estiramiento',
                subtitle: '35 s por postura',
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
          final estKcal = estimateRoutineKcal(
            exercises: items,
            weightKg: app.profile.weight,
            setsPerExercise: sets,
            repsPerSet: reps,
          ).round();
          return SafeArea(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(20, 6, 20, 14),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        SheetHeader(
                          routine.name,
                          subtitle:
                              '${routine.objective} · ${routine.location}\n~$estMinutes min · ~$estKcal kcal',
                        ),
                        SizedBox(
                          height: 210,
                          child: FutureBuilder<AnatomyAtlas>(
                            future: AnatomyAtlas.load(sex: app.profile.sex),
                            builder: (_, snapshot) {
                              final atlas = snapshot.data;
                              if (atlas == null) {
                                return const Center(
                                  child: CupertinoActivityIndicator(),
                                );
                              }
                              return IgnorePointer(
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    for (final (i, view) in [
                                      atlas.front,
                                      atlas.back,
                                    ].indexed) ...[
                                      if (i > 0) const SizedBox(width: 28),
                                      Flexible(
                                        child: AspectRatio(
                                          aspectRatio: 0.5,
                                          child: RepaintBoundary(
                                            child: MuscleMap(
                                              view: view,
                                              loads: previewLoads,
                                              onSelected: (_) {},
                                            ),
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
                        AppCard(
                          color: c.tint,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 14,
                          ),
                          child: Row(
                            children: [
                              for (final (label, value) in [
                                ('Series', '$sets'),
                                ('Reps', '$reps'),
                                (
                                  'Carga',
                                  loadKg <= 0
                                      ? 'Corporal'
                                      : '${loadKg.round()} kg',
                                ),
                                ('Descanso', '$rest s'),
                              ])
                                Expanded(
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 3,
                                    ),
                                    child: Column(
                                      children: [
                                        for (final (i, line) in [
                                          value,
                                          label,
                                        ].indexed)
                                          FittedBox(
                                            fit: BoxFit.scaleDown,
                                            child: Text(
                                              line,
                                              maxLines: 1,
                                              style: i == 0
                                                  ? text.titleLarge
                                                  : text.bodySmall,
                                            ),
                                          ),
                                      ],
                                    ),
                                  ),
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
                                  onTap: () =>
                                      openExerciseDetail(sheetContext, ex),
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
                                        width: 48,
                                        height: 40,
                                        cacheWidth: 144,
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
                                        phase.title == 'Bloque principal' &&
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
                      ],
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.fromLTRB(20, 10, 20, 16),
                  decoration: BoxDecoration(
                    color: c.surface,
                    border: Border(top: BorderSide(color: c.border)),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      ActionPillButton(
                        label: 'Comenzar rutina',
                        icon: Icons.play_arrow_rounded,
                        onPressed: () {
                          Navigator.pop(sheet);
                          _launchGuided(routine);
                        },
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              style: OutlinedButton.styleFrom(
                                minimumSize: const Size(0, 46),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                ),
                              ),
                              onPressed: () {
                                Navigator.pop(sheet);
                                _openCreateRoutine(
                                  initialRoutine: routine,
                                  saveAsNewCopy: routine.isBuiltIn,
                                );
                              },
                              icon: const Icon(Icons.edit_rounded, size: 17),
                              label: const FitLabel('Editar'),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: OutlinedButton.icon(
                              style: OutlinedButton.styleFrom(
                                backgroundColor: c.tint,
                                minimumSize: const Size(0, 46),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                ),
                              ),
                              onPressed: () {
                                Navigator.pop(sheet);
                                Navigator.push<void>(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => WorkoutScreen(
                                      routineName: routine.name,
                                      initialExercises: items,
                                      initialSpecs: routine.exerciseSpecs,
                                      defaultSets: sets,
                                      defaultReps: reps,
                                      defaultLoadKg: loadKg,
                                    ),
                                  ),
                                );
                              },
                              icon: const Icon(Icons.bolt_rounded, size: 18),
                              label: const FitLabel('Registro rápido'),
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
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppProvider>();
    final sets = app.training;
    final now = DateTime.now();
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

    final routines = app.customRoutines;
    final c = HelpyTokens.of(context);
    final weeklyIntensities = allWeeklyIntensities(
      sets,
      now: now,
      profile: app.profile,
    );
    final streakDays = app.activityStreakDays(now);
    final last7Active = app.activeWeek(now);
    final dailyKcal = <double>[
      for (var i = 6; i >= 0; i--)
        sets
            .where(
              (s) =>
                  isSameDay(s.date, DateTime(now.year, now.month, now.day - i)),
            )
            .fold<double>(
              0,
              (sum, s) =>
                  sum +
                  (s.exercise == null
                      ? 12.0
                      : estimatedExerciseKcal(
                          exercise: s.exercise!,
                          weightKg: app.profile.weight,
                          sets: 1,
                          reps: s.reps,
                        )),
            ),
    ];
    final dailyLabels = [
      for (var i = 6; i >= 0; i--)
        _shortWeekdays[DateTime(now.year, now.month, now.day - i).weekday - 1],
    ];
    final maxDailyKcal = dailyKcal.fold<double>(
      100,
      (best, v) => v > best ? v : best,
    );

    final weekKcal = dailyKcal.fold<double>(0, (a, b) => a + b).round();
    final weekVolumeKg = sets
        .where((s) => now.difference(s.date).inDays < 7)
        .fold<double>(
          0,
          (sum, s) =>
              sum +
              ((s.exercise?.usesAssistance ?? false) ? 0 : s.load * s.reps),
        )
        .round();
    final weekSessions = weeklySessionCount(sets, now);
    final topMuscles = ([
      for (final m in Muscle.values)
        weeklyMuscleSummary(m, sets, now: now, profile: app.profile),
    ]..sort((a, b) => b.weeklySets.compareTo(a.weeklySets))).take(4).toList();
    final maxMuscleSets = topMuscles.fold<int>(
      10,
      (best, s) => s.weeklySets > best ? s.weeklySets : best,
    );

    final insets = MediaQuery.paddingOf(context);
    return Stack(
      children: [
        MediaQuery(
          // Deja sitio al botón fijo para que no tape el final de la lista.
          data: MediaQuery.of(
            context,
          ).copyWith(padding: insets.copyWith(bottom: insets.bottom + 68)),
          child: HelpyScrollPage(
            title: 'Entreno',
            leading: const LogoMark(size: 32),
            center: HelpyStreakHeaderPill(
              days: streakDays,
              activeDays: last7Active,
              tooltip: streakDays == 1
                  ? 'Racha: 1 día'
                  : 'Racha: $streakDays días',
            ),
            trailing: CircleIconButton(
              icon: CupertinoIcons.ellipsis,
              tooltip: 'Opciones y rutinas',
              onPressed: _openRoutinesSheet,
            ),
            children: [
              if (_pending case final pending?) ...[
                GroupedSurface(
                  dividerIndent: 60,
                  children: [
                    HelpyRow(
                      leading: SettingsIcon(
                        Icons.play_arrow_rounded,
                        color: c.accent,
                      ),
                      title: 'Continuar entrenamiento',
                      subtitle: pending.routineName,
                      onTap: () => _openGuided(pending),
                    ),
                    HelpyRow(
                      leading: SettingsIcon(
                        Icons.delete_outline_rounded,
                        color: c.danger,
                      ),
                      title: 'Descartar avance',
                      onTap: _discardPending,
                    ),
                  ],
                ),
                const SizedBox(height: 14),
              ],
              BezelCard(
                outerColor: c.bezelOuter,
                outerBorderColor: c.border,
                color: c.heroBg,
                innerBorderColor: c.heroBorder,
                padding: const EdgeInsets.fromLTRB(10, 14, 10, 14),
                child: SizedBox(
                  height: 410,
                  child: Row(
                    children: [
                      Expanded(
                        child: FutureBuilder<AnatomyAtlas>(
                          future: AnatomyAtlas.load(sex: app.profile.sex),
                          builder: (context, snapshot) {
                            final atlas = snapshot.data;
                            if (atlas == null) {
                              return Center(
                                child: Icon(
                                  Icons.accessibility_new_rounded,
                                  color: c.accent,
                                  size: 44,
                                ),
                              );
                            }
                            return Row(
                              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                              children: [
                                for (final view in [atlas.front, atlas.back])
                                  Expanded(
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 4,
                                      ),
                                      child: Center(
                                        child: AspectRatio(
                                          aspectRatio:
                                              AnatomyView.width /
                                              AnatomyView.height,
                                          child: RepaintBoundary(
                                            child: MuscleMap(
                                              view: view,
                                              loads: muscleLoads,
                                              intensities: _showWeeklyIntensity
                                                  ? weeklyIntensities
                                                  : null,
                                              onSelected: (muscle) =>
                                                  _openMuscleDetailSheet(
                                                    app,
                                                    muscle,
                                                  ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                              ],
                            );
                          },
                        ),
                      ),
                      const SizedBox(width: 8),
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 28),
                        child: Column(
                          children: [
                            Icon(
                              Icons.local_fire_department_rounded,
                              size: 13,
                              color: Color(MuscleIntensity.peak.colorValue),
                            ),
                            const SizedBox(height: 5),
                            Expanded(
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(999),
                                child: Container(
                                  width: 9,
                                  decoration: const BoxDecoration(
                                    gradient: LinearGradient(
                                      begin: Alignment.topCenter,
                                      end: Alignment.bottomCenter,
                                      colors: [
                                        Color(0xFFE03146),
                                        Color(0xFFF59E0B),
                                        Color(0xFF2563EB),
                                        Color(0xFF60A5FA),
                                        Color(0xFFCBD2DC),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 5),
                            Icon(
                              Icons.remove_rounded,
                              size: 13,
                              color: c.heroInk.withValues(alpha: 0.45),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              AppCard(
                borderRadius: 16,
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                onTap: () => Navigator.push<void>(
                  context,
                  MaterialPageRoute(builder: (_) => const _AtlasScreen()),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        color: c.tint,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(
                        Icons.accessibility_new_rounded,
                        size: 19,
                        color: c.ink,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Mapa muscular y recuperación',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: c.ink,
                        ),
                      ),
                    ),
                    Icon(Icons.chevron_right_rounded, color: c.inkSoft),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              AppCard(
                borderRadius: 20,
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        MacroFlameIcon(size: 17, color: c.carbs),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            'Gasto calórico (7 días)',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 14.5,
                              fontWeight: FontWeight.w600,
                              color: c.ink,
                            ),
                          ),
                        ),
                        Text(
                          '~$weekKcal kcal',
                          style: TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            color: c.ink,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    SizedBox(
                      height: 136,
                      child: BarChart(
                        BarChartData(
                          alignment: BarChartAlignment.spaceAround,
                          maxY: (maxDailyKcal * 1.2).ceilToDouble(),
                          gridData: FlGridData(
                            show: true,
                            drawVerticalLine: false,
                            getDrawingHorizontalLine: (_) => FlLine(
                              color: c.border.withValues(alpha: 0.6),
                              strokeWidth: 0.8,
                            ),
                          ),
                          borderData: FlBorderData(show: false),
                          titlesData: FlTitlesData(
                            leftTitles: const AxisTitles(
                              sideTitles: SideTitles(showTitles: false),
                            ),
                            topTitles: const AxisTitles(
                              sideTitles: SideTitles(showTitles: false),
                            ),
                            rightTitles: const AxisTitles(
                              sideTitles: SideTitles(showTitles: false),
                            ),
                            bottomTitles: AxisTitles(
                              sideTitles: SideTitles(
                                showTitles: true,
                                reservedSize: 22,
                                getTitlesWidget: (val, _) {
                                  final idx = val.toInt();
                                  if (idx < 0 || idx >= dailyLabels.length) {
                                    return const SizedBox.shrink();
                                  }
                                  return Padding(
                                    padding: const EdgeInsets.only(top: 6),
                                    child: Text(
                                      dailyLabels[idx],
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: idx == 6
                                            ? FontWeight.w700
                                            : FontWeight.w500,
                                        color: idx == 6 ? c.ink : c.inkSoft,
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ),
                          ),
                          barTouchData: BarTouchData(enabled: false),
                          barGroups: [
                            for (var i = 0; i < dailyKcal.length; i++)
                              BarChartGroupData(
                                x: i,
                                barRods: [
                                  BarChartRodData(
                                    toY: dailyKcal[i] <= 0
                                        ? maxDailyKcal * 0.04
                                        : dailyKcal[i],
                                    width: 14,
                                    borderRadius: const BorderRadius.vertical(
                                      top: Radius.circular(6),
                                    ),
                                    color: dailyKcal[i] <= 0
                                        ? c.tint
                                        : (i == 6
                                              ? c.accent
                                              : c.carbs.withValues(
                                                  alpha: 0.78,
                                                )),
                                  ),
                                ],
                              ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: _MiniTrainingStat(
                            label: 'Sesiones',
                            value: '$weekSessions',
                            c: c,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _MiniTrainingStat(
                            label: 'Volumen',
                            value: '$weekVolumeKg kg',
                            c: c,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              AppCard(
                borderRadius: 20,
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
                          child: Text(
                            'Estímulo semanal por músculo',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 14.5,
                              fontWeight: FontWeight.w600,
                              color: c.ink,
                            ),
                          ),
                        ),
                        Icon(Icons.chevron_right_rounded, color: c.inkSoft),
                      ],
                    ),
                    const SizedBox(height: 12),
                    for (final summary in topMuscles) ...[
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    summary.muscle.label,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                      color: c.ink,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  summary.totalSets == 0
                                      ? '0 series'
                                      : '${summary.weeklySets} series',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w500,
                                    color: c.inkSoft,
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 5),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(999),
                              child: LinearProgressIndicator(
                                value: summary.weeklySets <= 0
                                    ? 0.0
                                    : (summary.weeklySets / maxMuscleSets)
                                          .clamp(0.06, 1.0),
                                minHeight: 7,
                                backgroundColor: c.tint,
                                color: summary.intensity == MuscleIntensity.none
                                    ? c.border
                                    : Color(summary.intensity.colorValue),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (routines.isNotEmpty) ...[
                const SizedBox(height: 18),
                const SectionHeader('Tus rutinas'),
                const SizedBox(height: 10),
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
              ],
            ],
          ),
        ),
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                stops: const [0, 0.3],
                colors: [c.canvas.withValues(alpha: 0), c.canvas],
              ),
            ),
            child: ResponsiveBody(
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  AppSpacing.page,
                  22,
                  AppSpacing.page,
                  insets.bottom + 4,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: ActionPillButton(
                        label: 'Empezar sesión',
                        icon: CupertinoIcons.play_fill,
                        onPressed: () => _openSessionChooser(app),
                      ),
                    ),
                    const SizedBox(width: 10),
                    CircleIconButton(
                      icon: Icons.menu_book_rounded,
                      tooltip: 'Biblioteca de ejercicios',
                      size: 52,
                      iconSize: 23,
                      onPressed: () => Navigator.push<void>(
                        context,
                        MaterialPageRoute(
                          builder: (_) =>
                              const ExerciseLibrary(showRecommendations: true),
                        ),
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

  void _openMuscleDetailSheet(AppProvider app, Muscle muscle) {
    final now = DateTime.now();
    final summary = weeklyMuscleSummary(
      muscle,
      app.training,
      now: now,
      profile: app.profile,
    );
    final intensityColor = Color(summary.intensity.colorValue);
    final role = switch (muscle) {
      Muscle.chest => 'Empuje horizontal y estabilidad del hombro.',
      Muscle.upperBack ||
      Muscle.lats => 'Tracción, postura y fuerza escapular.',
      Muscle.shoulders => 'Elevación y control del brazo en todos los planos.',
      Muscle.biceps => 'Flexión del codo y supinación del antebrazo.',
      Muscle.triceps => 'Extensión del codo y potencia en empujes.',
      Muscle.forearms => 'Agarre firme y control de muñeca.',
      Muscle.quads => 'Extensión de rodilla, sentadilla y saltos.',
      Muscle.hamstrings => 'Flexión de rodilla y extensión de cadera.',
      Muscle.glutes => 'Potencia de cadera, postura y zancada.',
      Muscle.calves => 'Propulsión del tobillo al caminar y correr.',
      Muscle.core => 'Estabilidad lumbar y transferencia de fuerza.',
      Muscle.obliques =>
        'Rotación controlada y estabilidad lateral del tronco.',
      Muscle.traps => 'Elevación y retracción escapular, soporte del cuello.',
      Muscle.adductors => 'Aducción y estabilidad interna de la cadera.',
      Muscle.lowerBack => 'Extensión espinal y soporte del tronco.',
    };
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (sheet) {
        final sc = HelpyTokens.of(sheet);
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(22, 8, 22, 24),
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
                            muscle.label,
                            style: TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 21,
                              fontWeight: FontWeight.w800,
                              color: sc.ink,
                            ),
                          ),
                          const SizedBox(height: 4),
                          PillBadge(
                            label:
                                '${summary.intensity.label} · ${summary.totalSets} series',
                            background: intensityColor.withValues(alpha: 0.14),
                            foreground:
                                summary.intensity == MuscleIntensity.none
                                ? sc.inkSoft
                                : intensityColor,
                          ),
                        ],
                      ),
                    ),
                    CircularProgressRing(
                      progress: summary.recoveryPct / 100,
                      size: 56,
                      strokeWidth: 5.5,
                      color: summary.recoveryPct >= 70
                          ? sc.success
                          : summary.recoveryPct >= 40
                          ? sc.warning
                          : sc.danger,
                      trackColor: sc.tint,
                      child: Text(
                        '${summary.recoveryPct}%',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: sc.ink,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  role,
                  style: TextStyle(
                    fontSize: 13.5,
                    color: sc.inkSoft,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 18),
                ActionPillButton(
                  label: 'Ver ejercicios para ${muscle.label}',
                  icon: Icons.fitness_center_rounded,
                  onPressed: () {
                    Navigator.pop(sheet);
                    Navigator.push<void>(
                      context,
                      MaterialPageRoute(
                        builder: (_) => ExerciseLibrary(muscles: {muscle}),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        );
      },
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
            maxLines: 2,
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
                  child: const FitLabel('Ver fases'),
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
                  label: const FitLabel('Iniciar'),
                ),
              ),
            ],
          ),
        ],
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
  Muscle _selected = Muscle.chest;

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
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final intensityColor = Color(summary.intensity.colorValue);

    return Scaffold(
      appBar: AppBar(title: const Text('Mapa muscular')),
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
                padding: const EdgeInsets.fromLTRB(10, 14, 10, 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    FutureBuilder<AnatomyAtlas>(
                      future: AnatomyAtlas.load(sex: app.profile.sex),
                      builder: (context, snapshot) {
                        final atlas = snapshot.data;
                        if (atlas == null) {
                          return SizedBox(
                            height: 310,
                            child: Center(
                              child: snapshot.hasError
                                  ? Text(
                                      'Mapa no disponible.',
                                      style: TextStyle(color: c.heroInk),
                                    )
                                  : const CupertinoActivityIndicator(),
                            ),
                          );
                        }
                        return Column(
                          children: [
                            SizedBox(
                              height: 460,
                              child: Row(
                                children: [
                                  for (final view in [atlas.front, atlas.back])
                                    Expanded(
                                      child: Padding(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 2,
                                        ),
                                        child: Center(
                                          child: AspectRatio(
                                            aspectRatio:
                                                AnatomyView.width /
                                                AnatomyView.height,
                                            child: MuscleMap(
                                              view: view,
                                              selected: _selected,
                                              loads: load,
                                              intensities: weeklyIntensities,
                                              onSelected: (muscle) => setState(
                                                () => _selected = muscle,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 10),
                            Wrap(
                              spacing: 10,
                              runSpacing: 4,
                              alignment: WrapAlignment.center,
                              children: [
                                for (final level in allMuscleIntensitiesOrdered)
                                  _AtlasLegendDot(
                                    level.label,
                                    Color(level.colorValue),
                                  ),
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
                borderRadius: 22,
                padding: const EdgeInsets.all(18),
                child: Builder(
                  builder: (_) {
                    final dailyMuscleSets = <double>[
                      for (var i = 6; i >= 0; i--)
                        sets
                            .where(
                              (s) =>
                                  isSameDay(
                                    s.date,
                                    DateTime(now.year, now.month, now.day - i),
                                  ) &&
                                  (selectedGroup.contains(
                                        s.exercise?.primary,
                                      ) ||
                                      (s.exercise?.secondary.any(
                                            selectedGroup.contains,
                                          ) ??
                                          false)),
                            )
                            .fold<double>(
                              0,
                              (acc, s) =>
                                  acc +
                                  (selectedGroup.contains(s.exercise?.primary)
                                      ? 1.0
                                      : 0.5),
                            ),
                    ];
                    final maxDaySet = dailyMuscleSets.fold<double>(
                      4,
                      (m, v) => v > m ? v : m,
                    );
                    final targetWeekly = 12.0;
                    final weeklyRatio = (summary.weeklySets / targetWeekly)
                        .clamp(0.0, 1.0);
                    final recoveryColor = recoveryPct >= 70
                        ? c.success
                        : recoveryPct >= 40
                        ? c.warning
                        : c.danger;
                    return Column(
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
                                    _selected.label,
                                    style: TextStyle(
                                      fontFamily: 'Inter',
                                      fontSize: 22,
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: -0.5,
                                      color: c.ink,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  PillBadge(
                                    label:
                                        '${summary.intensity.label} · ${summary.weeklySets} series (7 d)',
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
                                ],
                              ),
                            ),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text(
                                  '$recoveryPct%',
                                  style: TextStyle(
                                    fontFamily: 'Inter',
                                    fontSize: 26,
                                    fontWeight: FontWeight.w800,
                                    color: recoveryColor,
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                                ),
                                Text(
                                  'Recuperado',
                                  style: TextStyle(
                                    fontFamily: 'Inter',
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w600,
                                    color: c.inkSoft,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(999),
                          child: TweenAnimationBuilder<double>(
                            tween: Tween(begin: 0, end: recoveryPct / 100.0),
                            duration: const Duration(milliseconds: 520),
                            curve: Curves.easeOutCubic,
                            builder: (_, v, _) => LinearProgressIndicator(
                              value: v,
                              minHeight: 8,
                              backgroundColor: c.tint,
                              color: recoveryColor,
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                'Estímulo semanal (7 días)',
                                style: TextStyle(
                                  fontFamily: 'Inter',
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: c.ink,
                                ),
                              ),
                            ),
                            Text(
                              '${summary.weeklySets}/${targetWeekly.round()} series',
                              style: TextStyle(
                                fontFamily: 'Inter',
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: c.inkSoft,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(999),
                          child: LinearProgressIndicator(
                            value: weeklyRatio,
                            minHeight: 6,
                            backgroundColor: c.tint,
                            color: c.accent,
                          ),
                        ),
                        const SizedBox(height: 14),
                        SizedBox(
                          height: 110,
                          child: BarChart(
                            BarChartData(
                              maxY: maxDaySet + 1,
                              gridData: const FlGridData(show: false),
                              borderData: FlBorderData(show: false),
                              barTouchData: BarTouchData(enabled: false),
                              titlesData: FlTitlesData(
                                topTitles: const AxisTitles(
                                  sideTitles: SideTitles(showTitles: false),
                                ),
                                rightTitles: const AxisTitles(
                                  sideTitles: SideTitles(showTitles: false),
                                ),
                                leftTitles: const AxisTitles(
                                  sideTitles: SideTitles(showTitles: false),
                                ),
                                bottomTitles: AxisTitles(
                                  sideTitles: SideTitles(
                                    showTitles: true,
                                    reservedSize: 22,
                                    getTitlesWidget: (v, _) {
                                      final i = v.toInt();
                                      if (i < 0 || i > 6) {
                                        return const SizedBox.shrink();
                                      }
                                      final d = DateTime(
                                        now.year,
                                        now.month,
                                        now.day - (6 - i),
                                      );
                                      return Padding(
                                        padding: const EdgeInsets.only(top: 4),
                                        child: Text(
                                          _shortWeekdays[d.weekday - 1],
                                          style: TextStyle(
                                            fontFamily: 'Inter',
                                            fontSize: 11,
                                            fontWeight: i == 6
                                                ? FontWeight.w700
                                                : FontWeight.w500,
                                            color: i == 6 ? c.ink : c.inkSoft,
                                          ),
                                        ),
                                      );
                                    },
                                  ),
                                ),
                              ),
                              barGroups: [
                                for (var i = 0; i < 7; i++)
                                  BarChartGroupData(
                                    x: i,
                                    barRods: [
                                      BarChartRodData(
                                        toY: dailyMuscleSets[i] <= 0
                                            ? 0.15
                                            : dailyMuscleSets[i],
                                        width: 18,
                                        borderRadius: BorderRadius.circular(6),
                                        color: dailyMuscleSets[i] <= 0
                                            ? c.tint
                                            : intensityColor,
                                      ),
                                    ],
                                  ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            _AtlasStatTile(
                              label: 'Volumen 7 d',
                              value: '${summary.weeklyVolumeKg.round()} kg',
                              c: c,
                            ),
                            const SizedBox(width: 8),
                            _AtlasStatTile(
                              label: 'Carga zona',
                              value: zoneLoad.toStringAsFixed(1),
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
                            'Récord: ${summary.bestExerciseName} (${formatTrainingLoad(summary.bestLoadKg!)} kg × ${summary.bestReps})',
                            style: TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 12,
                              color: c.inkSoft,
                            ),
                          ),
                        ],
                        const SizedBox(height: 16),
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
                    );
                  },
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

class _MiniTrainingStat extends StatelessWidget {
  const _MiniTrainingStat({
    required this.label,
    required this.value,
    required this.c,
  });

  final String label;
  final String value;
  final HelpyTokens c;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
    decoration: BoxDecoration(
      color: c.tint,
      borderRadius: BorderRadius.circular(14),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: c.inkSoft,
          ),
        ),
        const SizedBox(height: 2),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            value,
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: c.ink,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
      ],
    ),
  );
}

class _RoutineMark extends StatelessWidget {
  const _RoutineMark(this.routine);

  final WorkoutRoutine routine;

  @override
  Widget build(BuildContext context) {
    final c = HelpyTokens.of(context);
    return SizedBox.square(
      dimension: 30,
      child: Icon(
        _routineIcon(routine.iconKey),
        size: 23,
        color: Color(routine.accentColorValue ?? c.accent.toARGB32()),
      ),
    );
  }
}

class _ChooserActionTile extends StatelessWidget {
  const _ChooserActionTile({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = HelpyTokens.of(context);
    return Material(
      color: c.tint,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: c.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 11),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 20, color: c.accent),
              const SizedBox(height: 4),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
                  maxLines: 1,
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: c.ink,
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
