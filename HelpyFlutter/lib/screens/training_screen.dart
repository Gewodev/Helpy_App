import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../models/training_set.dart';
import '../models/user_profile.dart';
import '../models/workout_routine.dart';
import '../providers/app_provider.dart';
import '../services/gemini_service.dart';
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
  final bool _showWeeklyIntensity = true;
  final _atlas = AnatomyAtlas.load();
  bool _importingRoutine = false;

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
                'Importar rutina con foto',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 6),
              Text(
                'Sube una captura o foto de tu plan y la convertiremos automáticamente.',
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
        maxWidth: 1800,
        maxHeight: 1800,
        imageQuality: 90,
        requestFullMetadata: false,
      );
      if (file == null || !mounted) return;
      final bytes = await file.readAsBytes();
      final mime =
          bytes.length >= 3 &&
              bytes[0] == 0xff &&
              bytes[1] == 0xd8 &&
              bytes[2] == 0xff
          ? 'image/jpeg'
          : 'image/png';
      final routine = await GeminiService.instance.analyzeRoutineFromImage(
        bytes,
        mime,
        weightKg: app.profile.weight,
      );
      if (!mounted) return;
      if (routine == null) {
        showToast(
          context,
          'No pudimos detectar ejercicios claros en la imagen.',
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
    final routines = app.customRoutines;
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
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 320),
                child: SizedBox(
                  width: double.infinity,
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
                      Divider(height: 1, color: c.border),
                      ListTile(
                        dense: true,
                        leading: Icon(
                          Icons.accessibility_new_rounded,
                          size: 19,
                          color: c.inkSoft,
                        ),
                        title: Text(
                          'Detalle por músculo',
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                            color: c.ink,
                          ),
                        ),
                        trailing: Icon(
                          Icons.chevron_right_rounded,
                          size: 18,
                          color: c.inkSoft,
                        ),
                        onTap: () {
                          Navigator.of(dialog).pushReplacement<void, void>(
                            MaterialPageRoute(
                              builder: (_) => const _AtlasScreen(),
                            ),
                          );
                        },
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(14, 6, 14, 14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            OutlinedButton.icon(
                              onPressed: () {
                                Navigator.pop(dialog);
                                _importRoutineFromPhoto();
                              },
                              icon: const Icon(
                                Icons.document_scanner_outlined,
                                size: 18,
                              ),
                              label: const Text('Importar rutina con foto'),
                            ),
                            const SizedBox(height: 8),
                            SizedBox(
                              width: double.infinity,
                              child: FilledButton.icon(
                                onPressed: () {
                                  Navigator.pop(dialog);
                                  _openCreateRoutine();
                                },
                                style: FilledButton.styleFrom(
                                  backgroundColor: c.accent,
                                  foregroundColor: c.onAccent,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                ),
                                icon: const Icon(Icons.add_rounded, size: 18),
                                label: const Text('Crear rutina'),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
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

  Future<void> _openCreateRoutine({WorkoutRoutine? initialRoutine}) async {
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
          builder: (_) => _CreateRoutineSheet(
            atlasFuture: _atlas,
            profile: app.profile,
            initialRoutine: initialRoutine,
            onImportPhoto: _importRoutineFromPhoto,
          ),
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
                                      child: RepaintBoundary(
                                        child: MuscleMap(
                                          view: atlas.front,
                                          loads: previewLoads,
                                          onSelected: (_) {},
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 14),
                                    AspectRatio(
                                      aspectRatio: 0.5,
                                      child: RepaintBoundary(
                                        child: MuscleMap(
                                          view: atlas.back,
                                          loads: previewLoads,
                                          onSelected: (_) {},
                                        ),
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
    final last7Active = [
      for (var i = 6; i >= 0; i--)
        sets.any(
          (s) => isSameDay(s.date, DateTime(now.year, now.month, now.day - i)),
        ),
    ];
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

    return SafeArea(
      child: ResponsiveBody(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
                children: [
                  ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 44),
                    child: Row(
                      children: [
                        const LogoMark(size: 30),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Center(
                            child: HelpyStreakHeaderPill(
                              days: streakDays,
                              activeDays: last7Active,
                              tooltip: streakDays == 1
                                  ? 'Racha: 1 día'
                                  : 'Racha: $streakDays días',
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Material(
                          color: c.surface,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                            side: BorderSide(color: c.border),
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: IconButton(
                            tooltip: 'Opciones y rutinas',
                            constraints: const BoxConstraints.tightFor(
                              width: 38,
                              height: 38,
                            ),
                            padding: EdgeInsets.zero,
                            icon: Icon(
                              Icons.more_vert_rounded,
                              size: 21,
                              color: c.ink,
                            ),
                            onPressed: _openRoutinesSidebar,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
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
                              future: _atlas,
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
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceEvenly,
                                  children: [
                                    for (final view in [
                                      atlas.front,
                                      atlas.back,
                                    ])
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
                                                  intensities:
                                                      _showWeeklyIntensity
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
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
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
                                      if (idx < 0 ||
                                          idx >= dailyLabels.length) {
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
                                        borderRadius:
                                            const BorderRadius.vertical(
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
                                    color:
                                        summary.intensity ==
                                            MuscleIntensity.none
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
            Container(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 12),
              decoration: BoxDecoration(
                color: c.canvas,
                border: Border(top: BorderSide(color: c.border, width: 0.8)),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: ActionPillButton(
                      label: 'Empezar sesión',
                      icon: Icons.play_arrow_rounded,
                      backgroundColor: c.accent,
                      foregroundColor: c.onAccent,
                      onPressed: () => _openSessionChooser(app),
                    ),
                  ),
                  const SizedBox(width: 10),
                  IconButton.filledTonal(
                    tooltip: 'Biblioteca de ejercicios',
                    onPressed: () => Navigator.push<void>(
                      context,
                      MaterialPageRoute(
                        builder: (_) =>
                            const ExerciseLibrary(showRecommendations: true),
                      ),
                    ),
                    style: IconButton.styleFrom(
                      backgroundColor: c.surface,
                      foregroundColor: c.ink,
                      side: BorderSide(color: c.border),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      minimumSize: const Size(52, 52),
                      padding: EdgeInsets.zero,
                    ),
                    icon: const Icon(Icons.grid_view_rounded, size: 22),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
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

class _AtlasScreen extends StatefulWidget {
  const _AtlasScreen();
  @override
  State<_AtlasScreen> createState() => _AtlasScreenState();
}

class _AtlasScreenState extends State<_AtlasScreen> {
  final _atlas = AnatomyAtlas.load();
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
    final text = Theme.of(context).textTheme;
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
                      future: _atlas,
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
                                  : CircularProgressIndicator(color: c.accent),
                            ),
                          );
                        }
                        return Column(
                          children: [
                            SizedBox(
                              height: 410,
                              child: Row(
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
                          child: Padding(
                            padding: const EdgeInsets.all(6),
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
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
  const _CreateRoutineSheet({
    required this.atlasFuture,
    required this.profile,
    this.initialRoutine,
    this.onImportPhoto,
  });

  final Future<AnatomyAtlas> atlasFuture;
  final UserProfile profile;
  final WorkoutRoutine? initialRoutine;
  final VoidCallback? onImportPhoto;

  @override
  State<_CreateRoutineSheet> createState() => _CreateRoutineSheetState();
}

class _CreateRoutineSheetState extends State<_CreateRoutineSheet> {
  final _nameCtrl = TextEditingController();
  String _location = 'En casa';
  final String _iconKey = 'fitness';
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
  void initState() {
    super.initState();
    final seed = widget.initialRoutine;
    if (seed != null) {
      _nameCtrl.text = seed.name;
      _location = seed.location;
      _warmupIds.addAll(seed.warmupIds);
      _cooldownIds.addAll(seed.cooldownIds);
      for (final ex in seed.resolvedExercises) {
        final spec = seed.specFor(ex.id);
        _mainSpecs.add((
          exercise: ex,
          sets: spec.sets,
          reps: spec.reps,
          loadKg: spec.loadKg,
          durationSeconds: spec.durationSeconds,
        ));
      }
      if (seed.scheduledWeekdays.isNotEmpty) {
        _enableSchedule = true;
        _days.addAll(seed.scheduledWeekdays);
      }
    }
  }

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
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: Color(_colorValue),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.fitness_center_rounded,
                    size: 19,
                    color: contrastOnColor(Color(_colorValue)),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      for (final hex in _routineColors)
                        InkWell(
                          customBorder: const CircleBorder(),
                          onTap: () => setState(() => _colorValue = hex),
                          child: Container(
                            width: 26,
                            height: 26,
                            decoration: BoxDecoration(
                              color: Color(hex),
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: _colorValue == hex
                                    ? c.ink
                                    : Colors.transparent,
                                width: 2.2,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                if (widget.onImportPhoto != null)
                  IconButton.outlined(
                    tooltip: 'Importar desde foto',
                    onPressed: () {
                      Navigator.pop(context);
                      widget.onImportPhoto!();
                    },
                    icon: const Icon(Icons.document_scanner_outlined, size: 19),
                  ),
              ],
            ),
            const SizedBox(height: 10),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: () {
                  showModalBottomSheet<void>(
                    context: context,
                    builder: (detailSheet) {
                      final dc = HelpyTokens.of(detailSheet);
                      return SafeArea(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(20, 14, 20, 22),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              const Text(
                                'Detalles técnicos',
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                '${widget.profile.weight.round()} kg · ${widget.profile.height.round()} cm · ~$estKcal kcal estimadas',
                                style: TextStyle(
                                  fontSize: 13.5,
                                  color: dc.inkSoft,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '${_mainSpecs.length} principales · ${_warmupIds.length} calentamiento · ${_cooldownIds.length} estiramiento',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                  color: dc.accent,
                                ),
                              ),
                              const SizedBox(height: 14),
                              SizedBox(
                                height: 220,
                                child: FutureBuilder<AnatomyAtlas>(
                                  future: widget.atlasFuture,
                                  builder: (_, snapshot) {
                                    final atlas = snapshot.data;
                                    if (atlas == null) {
                                      return const Center(
                                        child: CircularProgressIndicator(),
                                      );
                                    }
                                    return Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceEvenly,
                                      children: [
                                        for (final view in [
                                          atlas.front,
                                          atlas.back,
                                        ])
                                          Expanded(
                                            child: Center(
                                              child: AspectRatio(
                                                aspectRatio:
                                                    AnatomyView.width /
                                                    AnatomyView.height,
                                                child: MuscleMap(
                                                  view: view,
                                                  loads: previewLoads,
                                                ),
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
                      );
                    },
                  );
                },
                icon: const Icon(Icons.analytics_outlined, size: 17),
                label: const Text('Detalles técnicos'),
              ),
            ),
            const SizedBox(height: 12),
            SegmentedButton<int>(
              showSelectedIcon: false,
              style: SegmentedButton.styleFrom(
                visualDensity: VisualDensity.compact,
              ),
              segments: const [
                ButtonSegment(
                  value: 0,
                  label: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text('Calent.'),
                  ),
                ),
                ButtonSegment(
                  value: 1,
                  label: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text('Principal'),
                  ),
                ),
                ButtonSegment(
                  value: 2,
                  label: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text('Estiram.'),
                  ),
                ),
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
                            onPlus: spec.sets >= 12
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
                              onMinus: spec.reps <= 1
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
                              onPlus: spec.reps >= 50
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
