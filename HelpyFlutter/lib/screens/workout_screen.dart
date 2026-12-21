import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../models/training_set.dart';
import '../models/workout_routine.dart';
import '../providers/app_provider.dart';
import '../theme/app_colors.dart';
import '../widgets/common_widgets.dart';
import '../widgets/exercise_character.dart';
import '../widgets/muscle_map.dart';
import 'exercise_library.dart';

class WorkoutScreen extends StatefulWidget {
  const WorkoutScreen({
    super.key,
    this.initialExercises = const [],
    this.routineName,
  });

  final List<Exercise> initialExercises;
  final String? routineName;

  @override
  State<WorkoutScreen> createState() => _WorkoutScreenState();
}

class _WorkoutScreenState extends State<WorkoutScreen> {
  final _form = GlobalKey<FormState>();
  final _entries = <_ExerciseDraft>[];
  final _started = DateTime.now();
  Timer? _restTimer;
  DateTime? _restUntil;
  int _restPresetSeconds = 90;
  int _seconds = 0;
  bool _saving = false;
  bool _discarding = false;
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onResume: _syncRestTimer);
    if (widget.initialExercises.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        final history = context.read<AppProvider>().training;
        setState(() {
          for (final exercise in widget.initialExercises) {
            if (_entries.any((e) => e.exercise.id == exercise.id)) continue;
            _entries.add(_buildDraft(exercise, history));
          }
        });
      });
    }
  }

  _ExerciseDraft _buildDraft(Exercise exercise, List<TrainingSet> allSets) {
    final history = allSets.where((set) => set.exerciseId == exercise.id);
    final last = history.firstOrNull;
    final previous = last == null
        ? <TrainingSet>[]
        : history
              .where(
                (set) => last.sessionId != null
                    ? set.sessionId == last.sessionId
                    : set.sessionId == null && isSameDay(set.date, last.date),
              )
              .toList()
              .reversed
              .toList();
    final best1Rm = history
        .map((set) => set.oneRepMax ?? 0)
        .fold<double>(0, (a, b) => a > b ? a : b);
    return _ExerciseDraft(exercise, previous, best1Rm);
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _restTimer?.cancel();
    for (final entry in _entries) {
      entry.dispose();
    }
    super.dispose();
  }

  Future<void> _pickExercise() async {
    final exercise = await Navigator.push<Exercise>(
      context,
      MaterialPageRoute(
        builder: (_) => ExerciseLibrary(
          picking: true,
          excluded: _entries.map((entry) => entry.exercise.id).toSet(),
        ),
      ),
    );
    if (!mounted || exercise == null) return;
    final history = context.read<AppProvider>().training;
    setState(() => _entries.add(_buildDraft(exercise, history)));
  }

  void _remove(_ExerciseDraft entry, _SetDraft row) {
    setState(() {
      entry.rows.remove(row);
      if (entry.rows.isEmpty) _entries.remove(entry);
    });
    WidgetsBinding.instance.addPostFrameCallback((_) => row.dispose());
  }

  void _syncRestTimer() {
    final until = _restUntil;
    if (!mounted || until == null || _seconds == 0) return;
    final remaining = until.difference(DateTime.now());
    final seconds = (remaining.inMilliseconds / 1000).ceil().clamp(0, 300);
    setState(() => _seconds = seconds);
    if (seconds == 0) {
      _restTimer?.cancel();
      _restUntil = null;
    }
  }

  void _startRest([int? customSeconds]) {
    final target = customSeconds ?? _restPresetSeconds;
    _restTimer?.cancel();
    _restUntil = DateTime.now().add(Duration(seconds: target));
    setState(() => _seconds = target);
    _restTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      _syncRestTimer();
    });
  }

  void _adjustRest(int delta) {
    if (_seconds <= 0) return;
    final next = (_seconds + delta).clamp(0, 300);
    if (next == 0) {
      _stopRest();
    } else {
      _startRest(next);
    }
  }

  void _stopRest() {
    _restTimer?.cancel();
    _restUntil = null;
    setState(() => _seconds = 0);
  }

  void _toggleRest() {
    if (_seconds > 0) {
      _stopRest();
    } else {
      _startRest();
    }
  }

  void _toggleSetDone(_SetDraft row) {
    HapticFeedback.selectionClick();
    setState(() => row.done = !row.done);
    if (row.done) {
      _startRest();
    }
  }

  Future<void> _leave() async {
    if (_discarding || _saving) return;
    _discarding = true;
    final discard = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: const Text('¿Descartar la sesión?'),
        content: const Text(
          'Las series de esta sesión aún no se han guardado.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog, false),
            child: const Text('Seguir entrenando'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialog, true),
            child: const Text('Descartar'),
          ),
        ],
      ),
    );
    if (!mounted) return;
    _discarding = false;
    if (discard == true) Navigator.pop(context);
  }

  Future<void> _save() async {
    if (_saving || _entries.isEmpty || !_form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    final finished = DateTime.now();
    setState(() => _saving = true);
    try {
      await context.read<AppProvider>().addTrainingSession([
        for (final entry in _entries)
          for (final row in entry.rows)
            TrainingSet(
              exerciseId: entry.exercise.id,
              load: row.kg!,
              reps: row.count!,
              date: finished,
              sessionId: _started.microsecondsSinceEpoch,
            ),
      ]);
      if (mounted) Navigator.pop(context);
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      showToast(context, 'No se pudo guardar la sesión.', error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = HelpyTokens.of(context);
    final text = Theme.of(context).textTheme;
    final rest =
        '${_seconds ~/ 60}:${(_seconds % 60).toString().padLeft(2, '0')}';

    return PopScope(
      canPop: !_saving && _entries.isEmpty,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _leave();
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(widget.routineName ?? 'Sesión de fuerza'),
          actions: [
            PopupMenuButton<int>(
              tooltip: 'Duración de descanso ($_restPresetSeconds s)',
              onSelected: (value) => setState(() => _restPresetSeconds = value),
              itemBuilder: (_) => [
                for (final sec in [60, 90, 120])
                  CheckedPopupMenuItem(
                    value: sec,
                    checked: _restPresetSeconds == sec,
                    child: Text('Descanso $sec s'),
                  ),
              ],
              icon: const Icon(Icons.tune_rounded, size: 20),
            ),
            IconButton(
              tooltip: _seconds == 0
                  ? 'Iniciar descanso de $_restPresetSeconds segundos'
                  : 'Cancelar descanso',
              onPressed: _saving ? null : _toggleRest,
              icon: Icon(
                _seconds == 0 ? Icons.timer_outlined : Icons.timer_off_outlined,
              ),
            ),
            const SizedBox(width: 4),
          ],
        ),
        body: SafeArea(
          top: false,
          child: ResponsiveBody(
            child: Form(
              key: _form,
              child: SingleChildScrollView(
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                padding: const EdgeInsets.fromLTRB(20, 10, 20, 28),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (_seconds > 0) ...[
                      BezelCard(
                        outerColor: c.bezelOuter,
                        outerBorderColor: c.border,
                        color: c.surface,
                        innerBorderColor: c.border,
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(
                              children: [
                                Icon(
                                  Icons.timer_outlined,
                                  color: c.lime,
                                  size: 20,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    'Descanso · $rest',
                                    style: TextStyle(
                                      color: c.ink,
                                      fontWeight: FontWeight.w800,
                                      fontSize: 16,
                                      fontFeatures: const [
                                        FontFeature.tabularFigures(),
                                      ],
                                    ),
                                  ),
                                ),
                                TextButton(
                                  onPressed: () => _adjustRest(-15),
                                  style: TextButton.styleFrom(
                                    foregroundColor: c.lime,
                                    minimumSize: const Size(44, 34),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 6,
                                    ),
                                  ),
                                  child: const Text('-15s'),
                                ),
                                TextButton(
                                  onPressed: () => _adjustRest(15),
                                  style: TextButton.styleFrom(
                                    foregroundColor: c.lime,
                                    minimumSize: const Size(44, 34),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 6,
                                    ),
                                  ),
                                  child: const Text('+15s'),
                                ),
                                TextButton(
                                  onPressed: _stopRest,
                                  style: TextButton.styleFrom(
                                    foregroundColor: c.ink,
                                    minimumSize: const Size(48, 34),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 6,
                                    ),
                                  ),
                                  child: const Text('Saltar'),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(999),
                              child: LinearProgressIndicator(
                                value: _restPresetSeconds <= 0
                                    ? 0
                                    : (_seconds / _restPresetSeconds).clamp(
                                        0.0,
                                        1.0,
                                      ),
                                minHeight: 4.5,
                                backgroundColor: c.tint,
                                valueColor: AlwaysStoppedAnimation<Color>(
                                  c.lime,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                    ],
                    if (_entries.isEmpty) ...[
                      const PageTitle(
                        'Tu rutina',
                        subtitle: 'Elige el primer ejercicio de esta sesión.',
                      ),
                      const SizedBox(height: 20),
                    ] else ...[
                      Builder(
                        builder: (context) {
                          var totalSets = 0;
                          var doneSets = 0;
                          var liveVolume = 0.0;
                          for (final e in _entries) {
                            for (final r in e.rows) {
                              totalSets++;
                              if (r.done) doneSets++;
                              final kg = r.kg;
                              final reps = r.count;
                              if (!e.exercise.usesAssistance &&
                                  kg != null &&
                                  reps != null) {
                                liveVolume += kg * reps;
                              }
                            }
                          }
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: AppCard(
                              color: c.tint,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 10,
                              ),
                              child: Wrap(
                                spacing: 14,
                                runSpacing: 6,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  PillBadge(
                                    label: '$doneSets/$totalSets series ✓',
                                    background: c.surface,
                                    borderColor: c.border,
                                  ),
                                  Text(
                                    'Volumen: ${liveVolume.round()} kg',
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                      color: c.accent,
                                      fontFeatures: const [
                                        FontFeature.tabularFigures(),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ],
                    for (final entry in _entries)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 16),
                        child: _ExerciseBlock(
                          key: ObjectKey(entry),
                          entry: entry,
                          saving: _saving,
                          onAdd: () => setState(() => entry.addRow()),
                          onRemove: (row) => _remove(entry, row),
                          onToggleDone: _toggleSetDone,
                          onValueChanged: () => setState(() {}),
                        ),
                      ),
                    OutlinedButton.icon(
                      onPressed: _saving || _entries.length >= 12
                          ? null
                          : _pickExercise,
                      icon: const Icon(Icons.add_rounded),
                      label: const Text('Añadir ejercicio'),
                    ),
                    if (_entries.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      FilledButton(
                        onPressed: _saving ? null : _save,
                        child: Text(_saving ? 'Guardando…' : 'Guardar sesión'),
                      ),
                    ],
                    if (_entries.isEmpty) ...[
                      const SizedBox(height: 14),
                      Text(
                        'Consejo: al marcar ✓ una serie se inicia automáticamente el temporizador de descanso.',
                        style: text.bodyMedium,
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ExerciseBlock extends StatelessWidget {
  const _ExerciseBlock({
    super.key,
    required this.entry,
    required this.saving,
    required this.onAdd,
    required this.onRemove,
    required this.onToggleDone,
    required this.onValueChanged,
  });

  final _ExerciseDraft entry;
  final bool saving;
  final VoidCallback onAdd;
  final ValueChanged<_SetDraft> onRemove;
  final ValueChanged<_SetDraft> onToggleDone;
  final VoidCallback onValueChanged;

  @override
  Widget build(BuildContext context) {
    final c = HelpyTokens.of(context);
    final text = Theme.of(context).textTheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return AppCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: saving
                    ? null
                    : () => openExerciseDetail(context, entry.exercise),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: isDark
                        ? const Color(0xFF1D222C)
                        : const Color(0xFFF2F4F8),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: c.border),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(4),
                    child: helpyExerciseArtwork(
                      context,
                      entry.exercise,
                      1,
                      width: 60,
                      height: 50,
                      cacheWidth: 180,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      entry.exercise.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: text.titleMedium,
                    ),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        Container(
                          width: 7,
                          height: 7,
                          decoration: const BoxDecoration(
                            color: kMusclePrimaryHighlight,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 5),
                        Flexible(
                          child: Text(
                            '${entry.exercise.primary.label} · ${entry.exercise.equipment}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontSize: 12, color: c.inkSoft),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Ver técnica de ${entry.exercise.name}',
                onPressed: saving
                    ? null
                    : () => openExerciseDetail(context, entry.exercise),
                icon: Icon(Icons.play_circle_outline_rounded, color: c.accent),
              ),
            ],
          ),
          const SizedBox(height: 10),
          const Divider(),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 0, 8, 6),
            child: Row(
              children: [
                SizedBox(
                  width: 24,
                  child: Text(
                    '#',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: c.inkFaint,
                    ),
                  ),
                ),
                Expanded(
                  child: Text(
                    entry.exercise.usesAssistance ? 'Asistencia' : 'Carga',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: c.inkFaint,
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'Repeticiones',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: c.inkFaint,
                    ),
                  ),
                ),
                const SizedBox(width: 76),
              ],
            ),
          ),
          for (final (index, row) in entry.rows.indexed) ...[
            Builder(
              builder: (context) {
                final est1Rm =
                    (!entry.exercise.usesAssistance &&
                        row.kg != null &&
                        row.count != null)
                    ? estimateOneRepMax(row.kg!, row.count!)
                    : null;
                final isPr =
                    est1Rm != null &&
                    entry.previousBest1Rm > 0 &&
                    est1Rm > entry.previousBest1Rm;
                return Container(
                  key: ObjectKey(row),
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: row.done ? c.tint : c.canvas.withValues(alpha: 0.7),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: row.done ? c.success : c.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (index < entry.previous.length || isPr)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 6),
                          child: Row(
                            children: [
                              if (index < entry.previous.length)
                                Expanded(
                                  child: Text(
                                    'Previa · ${formatTrainingLoad(entry.previous[index].load)} kg × ${entry.previous[index].reps}',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: c.inkSoft,
                                      fontFeatures: const [
                                        FontFeature.tabularFigures(),
                                      ],
                                    ),
                                  ),
                                )
                              else
                                const Spacer(),
                              if (isPr)
                                PillBadge(
                                  label: 'PR',
                                  background: c.accent,
                                  foreground: c.onAccent,
                                  borderColor: c.border,
                                ),
                            ],
                          ),
                        ),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Padding(
                            padding: const EdgeInsets.only(top: 13, right: 6),
                            child: Text(
                              '${index + 1}',
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                color: c.accent,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                          ),
                          Expanded(
                            child: TextFormField(
                              enabled: !saving,
                              controller: row.weight,
                              onChanged: (_) => onValueChanged(),
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                    decimal: true,
                                  ),
                              decoration: const InputDecoration(
                                labelText: 'kg',
                                contentPadding: EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 11,
                                ),
                                errorMaxLines: 2,
                              ),
                              validator: (_) =>
                                  row.kg == null ||
                                      !row.kg!.isFinite ||
                                      row.kg! < 0 ||
                                      row.kg! > 300
                                  ? '0–300 kg'
                                  : null,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: TextFormField(
                              enabled: !saving,
                              controller: row.reps,
                              onChanged: (_) => onValueChanged(),
                              keyboardType: TextInputType.number,
                              decoration: const InputDecoration(
                                labelText: 'Rep.',
                                contentPadding: EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 11,
                                ),
                                errorMaxLines: 2,
                              ),
                              validator: (_) =>
                                  row.count == null ||
                                      row.count! < 1 ||
                                      row.count! > 50
                                  ? '1–50 rep.'
                                  : null,
                            ),
                          ),
                          const SizedBox(width: 4),
                          IconButton(
                            tooltip: 'Completar serie ${index + 1}',
                            onPressed: saving ? null : () => onToggleDone(row),
                            style: IconButton.styleFrom(
                              backgroundColor: row.done ? c.success : c.surface,
                              foregroundColor: row.done
                                  ? contrastOnColor(c.success)
                                  : c.accent,
                              minimumSize: const Size.square(38),
                              padding: EdgeInsets.zero,
                              side: BorderSide(
                                color: row.done ? c.success : c.border,
                              ),
                            ),
                            icon: const Icon(Icons.check_rounded, size: 18),
                          ),
                          IconButton(
                            tooltip: 'Quitar serie ${index + 1}',
                            onPressed: saving ? null : () => onRemove(row),
                            style: IconButton.styleFrom(
                              minimumSize: const Size.square(34),
                              padding: EdgeInsets.zero,
                            ),
                            icon: Icon(
                              Icons.close_rounded,
                              size: 18,
                              color: c.inkFaint,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                );
              },
            ),
          ],
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton.icon(
              onPressed: saving || entry.rows.length >= 10 ? null : onAdd,
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text('Añadir serie'),
            ),
          ),
        ],
      ),
    );
  }
}

class _ExerciseDraft {
  _ExerciseDraft(this.exercise, this.previous, this.previousBest1Rm) {
    addRow();
  }

  final Exercise exercise;
  final List<TrainingSet> previous;
  final double previousBest1Rm;
  final rows = <_SetDraft>[];

  void addRow() {
    final index = rows.length;
    final last = rows.lastOrNull;
    final prior = index < previous.length ? previous[index] : null;
    rows.add(
      _SetDraft(
        weight: prior == null
            ? (last?.weight.text ?? '')
            : formatTrainingLoad(prior.load),
        reps: prior == null ? (last?.reps.text ?? '') : '${prior.reps}',
      ),
    );
  }

  void dispose() {
    for (final row in rows) {
      row.dispose();
    }
  }
}

class _SetDraft {
  _SetDraft({required String weight, required String reps})
    : weight = TextEditingController(text: weight),
      reps = TextEditingController(text: reps);

  final TextEditingController weight;
  final TextEditingController reps;
  bool done = false;

  double? get kg => double.tryParse(weight.text.trim().replaceAll(',', '.'));
  int? get count => int.tryParse(reps.text.trim());

  void dispose() {
    weight.dispose();
    reps.dispose();
  }
}

enum GuidedStage { countdown, warmup, exercise, rest, cooldown, summary }

enum _ExitChoice { minimize, resume, cancel }

class LoggedSetDraft {
  LoggedSetDraft({
    required this.exercise,
    required this.loadKg,
    required this.reps,
    required this.date,
    required this.sessionId,
  });

  final Exercise exercise;
  double loadKg;
  int reps;
  final DateTime date;
  final int sessionId;
}

class MinimizedGuidedWorkout {
  const MinimizedGuidedWorkout({
    required this.routineName,
    required this.exercises,
    required this.warmupExercises,
    required this.cooldownExercises,
    required this.exerciseSpecs,
    required this.targetSets,
    required this.targetReps,
    required this.defaultLoadKg,
    required this.restSeconds,
    required this.stage,
    required this.countdownValue,
    required this.phaseIndex,
    required this.exerciseIndex,
    required this.setIndex,
    required this.secondsLeft,
    required this.totalStageSeconds,
    required this.exerciseSeconds,
    required this.targetExerciseSeconds,
    required this.paused,
    required this.loadKg,
    required this.reps,
    required this.started,
    required this.loggedSets,
  });

  final String routineName;
  final List<Exercise> exercises;
  final List<Exercise> warmupExercises;
  final List<Exercise> cooldownExercises;
  final List<RoutineExerciseSpec> exerciseSpecs;
  final int targetSets;
  final int targetReps;
  final double defaultLoadKg;
  final int restSeconds;
  final GuidedStage stage;
  final int countdownValue;
  final int phaseIndex;
  final int exerciseIndex;
  final int setIndex;
  final int secondsLeft;
  final int totalStageSeconds;
  final int exerciseSeconds;
  final int targetExerciseSeconds;
  final bool paused;
  final double loadKg;
  final int reps;
  final DateTime started;
  final List<LoggedSetDraft> loggedSets;

  String get currentExerciseName {
    if (stage == GuidedStage.warmup && phaseIndex < warmupExercises.length) {
      return warmupExercises[phaseIndex].name;
    }
    if (stage == GuidedStage.cooldown &&
        phaseIndex < cooldownExercises.length) {
      return cooldownExercises[phaseIndex].name;
    }
    if (exercises.isEmpty) return routineName;
    return exercises[exerciseIndex.clamp(0, exercises.length - 1)].name;
  }

  int get currentTargetSets {
    if (exercises.isEmpty) return targetSets;
    final ex = exercises[exerciseIndex.clamp(0, exercises.length - 1)];
    for (final s in exerciseSpecs) {
      if (s.exerciseId == ex.id) return s.sets;
    }
    return targetSets;
  }

  int get loggedCount => loggedSets.length;
}

final ValueNotifier<MinimizedGuidedWorkout?> activeGuidedWorkoutNotifier =
    ValueNotifier<MinimizedGuidedWorkout?>(null);

class GuidedWorkoutScreen extends StatefulWidget {
  const GuidedWorkoutScreen({
    super.key,
    required this.routineName,
    required this.exercises,
    this.warmupExercises = const [],
    this.cooldownExercises = const [],
    this.exerciseSpecs = const [],
    this.targetSets = 3,
    this.targetReps = 10,
    this.defaultLoadKg = 0.0,
    this.restSeconds = 60,
    this.showCountdown = true,
    this.resumeSnapshot,
  });

  final String routineName;
  final List<Exercise> exercises;
  final List<Exercise> warmupExercises;
  final List<Exercise> cooldownExercises;
  final List<RoutineExerciseSpec> exerciseSpecs;
  final int targetSets;
  final int targetReps;
  final double defaultLoadKg;
  final int restSeconds;
  final bool showCountdown;
  final MinimizedGuidedWorkout? resumeSnapshot;

  @override
  State<GuidedWorkoutScreen> createState() => _GuidedWorkoutScreenState();
}

class _GuidedWorkoutScreenState extends State<GuidedWorkoutScreen> {
  static const _defaultWarmupIds = [
    'Arm_Circles',
    'Jumping_Jacks',
    'Worlds_Greatest_Stretch',
  ];

  late final DateTime _started;
  final _loggedSets = <LoggedSetDraft>[];
  Timer? _timer;
  bool _saving = false;
  bool _allowPop = false;
  bool _exitPromptOpen = false;
  bool _countdownChecked = false;
  GuidedStage _stage = GuidedStage.countdown;
  int _countdownValue = 5;
  int _phaseIndex = 0;
  int _exerciseIndex = 0;
  int _setIndex = 1;
  int _secondsLeft = 40;
  int _totalStageSeconds = 40;
  int _exerciseSeconds = 0;
  int _targetExerciseSeconds = 40;
  bool _paused = false;
  double _loadKg = 0.0;
  int _reps = 10;

  late final List<Exercise> _warmups = widget.warmupExercises.isNotEmpty
      ? widget.warmupExercises
      : [for (final id in _defaultWarmupIds) ?exerciseById[id]];
  late final List<Exercise> _cooldowns = widget.cooldownExercises;

  @override
  void initState() {
    super.initState();
    final snap = widget.resumeSnapshot;
    if (snap != null) {
      _started = snap.started;
      _loggedSets.addAll([
        for (final s in snap.loggedSets)
          LoggedSetDraft(
            exercise: s.exercise,
            loadKg: s.loadKg,
            reps: s.reps,
            date: s.date,
            sessionId: s.sessionId,
          ),
      ]);
      _stage = snap.stage;
      _countdownValue = snap.countdownValue;
      _phaseIndex = snap.phaseIndex;
      _exerciseIndex = snap.exerciseIndex;
      _setIndex = snap.setIndex;
      _secondsLeft = snap.secondsLeft;
      _totalStageSeconds = snap.totalStageSeconds;
      _exerciseSeconds = snap.exerciseSeconds;
      _targetExerciseSeconds = snap.targetExerciseSeconds;
      _paused = snap.paused;
      _loadKg = snap.loadKg;
      _reps = snap.reps;
    } else {
      _started = DateTime.now();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_countdownChecked) {
      _countdownChecked = true;
      if (widget.resumeSnapshot != null) {
        if (_stage == GuidedStage.countdown) {
          _startCountdownTicker();
        } else if (_stage != GuidedStage.summary) {
          _startTicker();
        }
      } else if (!widget.showCountdown) {
        _enterInitialWorkoutStage(notify: false);
      } else {
        _startCountdownTicker();
      }
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  RoutineExerciseSpec? _specFor(Exercise ex) {
    for (final s in widget.exerciseSpecs) {
      if (s.exerciseId == ex.id) return s;
    }
    return null;
  }

  int get _currentTargetSets {
    if (widget.exercises.isEmpty) return widget.targetSets;
    return _specFor(widget.exercises[_exerciseIndex])?.sets ??
        widget.targetSets;
  }

  double _initialLoadFor(Exercise ex) {
    final spec = _specFor(ex);
    if (spec != null) return spec.loadKg ?? 0.0;
    if (ex.usesBodyweight ||
        ex.equipment == 'Mochila' ||
        ex.equipment == 'Ligas') {
      return 0.0;
    }
    return widget.defaultLoadKg;
  }

  int _initialRepsFor(Exercise ex) => ex.isTimed
      ? (_specFor(ex)?.durationSeconds ?? ex.defaultHoldSeconds)
      : (_specFor(ex)?.reps ?? widget.targetReps);

  void _prepareExerciseState(Exercise ex, {bool repeat = false}) {
    if (!repeat || ex.isTimed) {
      _loadKg = _initialLoadFor(ex);
      _reps = _initialRepsFor(ex);
    }
    _exerciseSeconds = 0;
    _paused = false;
    if (ex.isTimed) {
      final sec = _reps.clamp(10, 300);
      _secondsLeft = sec;
      _totalStageSeconds = sec;
      _targetExerciseSeconds = sec;
    }
  }

  void _startCountdownTicker() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_paused) return;
      if (_countdownValue <= 1) {
        _enterInitialWorkoutStage();
      } else {
        setState(() => _countdownValue--);
      }
    });
  }

  void _enterInitialWorkoutStage({bool notify = true}) {
    _timer?.cancel();
    void apply() {
      if (_warmups.isNotEmpty) {
        _stage = GuidedStage.warmup;
        _phaseIndex = 0;
        _secondsLeft = 40;
        _totalStageSeconds = 40;
      } else if (widget.exercises.isNotEmpty) {
        _stage = GuidedStage.exercise;
        _exerciseIndex = 0;
        _setIndex = 1;
        _prepareExerciseState(widget.exercises.first);
      } else {
        _stage = GuidedStage.summary;
      }
    }

    if (notify) {
      setState(apply);
    } else {
      apply();
    }
    if (_stage != GuidedStage.summary) _startTicker();
  }

  void _startTicker() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      if (_stage == GuidedStage.exercise) {
        final current = widget.exercises[_exerciseIndex];
        if (current.isTimed) {
          if (_paused) return;
          if (_secondsLeft <= 1) {
            HapticFeedback.heavyImpact();
            _completeSet();
          } else {
            setState(() => _secondsLeft--);
          }
          return;
        }
        setState(() => _exerciseSeconds++);
        return;
      }
      if (_stage == GuidedStage.summary || _stage == GuidedStage.countdown) {
        return;
      }
      if (_secondsLeft <= 1) {
        if (_stage == GuidedStage.warmup || _stage == GuidedStage.cooldown) {
          _advanceTimedPhase();
        } else if (_stage == GuidedStage.rest) {
          _advanceAfterRest();
        }
      } else {
        setState(() => _secondsLeft--);
      }
    });
  }

  void _adjustClock(int delta) {
    final next = _secondsLeft + delta;
    setState(() {
      _secondsLeft = next.clamp(_stage == GuidedStage.rest ? 0 : 5, 300);
      if (_secondsLeft > _totalStageSeconds) {
        _totalStageSeconds = _secondsLeft;
      }
    });
  }

  void _advanceTimedPhase() {
    if (_stage == GuidedStage.warmup) {
      if (_phaseIndex + 1 < _warmups.length) {
        setState(() {
          _phaseIndex++;
          _secondsLeft = 40;
          _totalStageSeconds = 40;
        });
      } else {
        _skipTimedPhase();
      }
    } else if (_stage == GuidedStage.cooldown) {
      if (_phaseIndex + 1 < _cooldowns.length) {
        setState(() {
          _phaseIndex++;
          _secondsLeft = 35;
          _totalStageSeconds = 35;
        });
      } else {
        _skipTimedPhase();
      }
    }
  }

  void _skipTimedPhase() {
    if (_stage == GuidedStage.warmup) {
      if (widget.exercises.isEmpty) {
        _enterCooldownOrSummary();
        return;
      }
      final firstEx = widget.exercises.first;
      setState(() {
        _stage = GuidedStage.exercise;
        _exerciseIndex = 0;
        _setIndex = 1;
        _prepareExerciseState(firstEx);
      });
      _startTicker();
    } else {
      _enterSummary();
    }
  }

  void _completeSet() {
    final current = widget.exercises[_exerciseIndex];
    HapticFeedback.mediumImpact();
    _loggedSets.add(
      LoggedSetDraft(
        exercise: current,
        loadKg: _loadKg,
        reps: current.isTimed ? _targetExerciseSeconds : _reps,
        date: DateTime.now(),
        sessionId: _started.microsecondsSinceEpoch,
      ),
    );
    final isVeryLast =
        _exerciseIndex + 1 >= widget.exercises.length &&
        _setIndex >= _currentTargetSets;
    if (isVeryLast) {
      _enterCooldownOrSummary();
      return;
    }
    setState(() {
      _stage = GuidedStage.rest;
      _secondsLeft = widget.restSeconds;
      _totalStageSeconds = widget.restSeconds;
    });
    _startTicker();
  }

  void _advanceAfterRest() {
    setState(() {
      if (_setIndex < _currentTargetSets) {
        _setIndex++;
        _prepareExerciseState(widget.exercises[_exerciseIndex], repeat: true);
      } else if (_exerciseIndex + 1 < widget.exercises.length) {
        _exerciseIndex++;
        _setIndex = 1;
        _prepareExerciseState(widget.exercises[_exerciseIndex]);
      }
      _stage = GuidedStage.exercise;
    });
    _startTicker();
  }

  void _enterCooldownOrSummary() {
    if (_cooldowns.isNotEmpty) {
      setState(() {
        _stage = GuidedStage.cooldown;
        _phaseIndex = 0;
        _secondsLeft = 35;
        _totalStageSeconds = 35;
      });
      _startTicker();
    } else {
      _enterSummary();
    }
  }

  void _enterSummary() {
    _timer?.cancel();
    if (_loggedSets.isEmpty) {
      activeGuidedWorkoutNotifier.value = null;
      _allowPop = true;
      Navigator.pop(context);
      return;
    }
    setState(() => _stage = GuidedStage.summary);
  }

  Future<void> _confirmExitOrMinimize() async {
    if (_exitPromptOpen || _saving || _stage == GuidedStage.summary) return;
    _exitPromptOpen = true;
    _timer?.cancel();
    final choice = await showModalBottomSheet<_ExitChoice>(
      context: context,
      isScrollControlled: true,
      builder: (sheet) {
        final c = HelpyTokens.of(sheet);
        final text = Theme.of(sheet).textTheme;
        return SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('Entrenamiento en curso', style: text.titleLarge),
                const SizedBox(height: 4),
                Text(
                  'Puedes minimizar esta rutina en una barra flotante para consultar el diario o el atlas sin perder tu avance.',
                  style: text.bodyMedium?.copyWith(color: c.inkSoft),
                ),
                const SizedBox(height: 12),
                ActionPillButton(
                  label: 'Minimizar a barra flotante',
                  icon: Icons.picture_in_picture_alt_rounded,
                  onPressed: () => Navigator.pop(sheet, _ExitChoice.minimize),
                ),
                const SizedBox(height: 8),
                OutlinedButton(
                  onPressed: () => Navigator.pop(sheet, _ExitChoice.resume),
                  child: const Text('Seguir entrenando'),
                ),
                const SizedBox(height: 4),
                TextButton(
                  onPressed: () => Navigator.pop(sheet, _ExitChoice.cancel),
                  style: TextButton.styleFrom(foregroundColor: c.danger),
                  child: const Text('Cancelar rutina'),
                ),
              ],
            ),
          ),
        );
      },
    );
    if (!mounted) return;
    _exitPromptOpen = false;
    if (choice == null || choice == _ExitChoice.resume) {
      if (_stage == GuidedStage.countdown) {
        _startCountdownTicker();
      } else {
        _startTicker();
      }
      return;
    }
    if (choice == _ExitChoice.minimize) {
      activeGuidedWorkoutNotifier.value = MinimizedGuidedWorkout(
        routineName: widget.routineName,
        exercises: widget.exercises,
        warmupExercises: widget.warmupExercises,
        cooldownExercises: widget.cooldownExercises,
        exerciseSpecs: widget.exerciseSpecs,
        targetSets: widget.targetSets,
        targetReps: widget.targetReps,
        defaultLoadKg: widget.defaultLoadKg,
        restSeconds: widget.restSeconds,
        stage: _stage,
        countdownValue: _countdownValue,
        phaseIndex: _phaseIndex,
        exerciseIndex: _exerciseIndex,
        setIndex: _setIndex,
        secondsLeft: _secondsLeft,
        totalStageSeconds: _totalStageSeconds,
        exerciseSeconds: _exerciseSeconds,
        targetExerciseSeconds: _targetExerciseSeconds,
        paused: _paused,
        loadKg: _loadKg,
        reps: _reps,
        started: _started,
        loggedSets: [
          for (final s in _loggedSets)
            LoggedSetDraft(
              exercise: s.exercise,
              loadKg: s.loadKg,
              reps: s.reps,
              date: s.date,
              sessionId: s.sessionId,
            ),
        ],
      );
    } else {
      activeGuidedWorkoutNotifier.value = null;
    }
    setState(() => _allowPop = true);
    Navigator.pop(context);
  }

  Future<void> _saveSummary() async {
    if (_saving || _loggedSets.isEmpty) return;
    setState(() => _saving = true);
    try {
      await context.read<AppProvider>().addTrainingSession([
        for (final s in _loggedSets)
          TrainingSet(
            exerciseId: s.exercise.id,
            load: s.loadKg,
            reps: s.reps,
            date: s.date,
            sessionId: s.sessionId,
          ),
      ]);
      activeGuidedWorkoutNotifier.value = null;
      if (mounted) {
        showToast(context, 'Rutina completada y guardada.');
        setState(() => _allowPop = true);
        Navigator.pop(context);
      }
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      showToast(context, 'No se pudo guardar la rutina.', error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = HelpyTokens.of(context);
    final text = Theme.of(context).textTheme;
    final currentExercise = widget.exercises.isNotEmpty
        ? widget.exercises[_exerciseIndex]
        : exercises.first;

    return PopScope(
      canPop: _allowPop || _stage == GuidedStage.summary || _saving,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && !_saving && _stage != GuidedStage.summary) {
          _confirmExitOrMinimize();
        }
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(widget.routineName),
          actions: [
            if (_stage != GuidedStage.summary)
              IconButton(
                tooltip: 'Minimizar rutina',
                onPressed: _saving ? null : _confirmExitOrMinimize,
                icon: const Icon(Icons.keyboard_arrow_down_rounded),
              ),
            if (_loggedSets.isNotEmpty && _stage != GuidedStage.summary)
              TextButton(
                onPressed: _saving ? null : _enterSummary,
                child: const Text('Finalizar'),
              ),
          ],
        ),
        body: SafeArea(
          top: false,
          child: ResponsiveBody(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 18),
              child: switch (_stage) {
                GuidedStage.countdown => _buildCountdown(c, text),
                GuidedStage.warmup => _buildTimedPhase(
                  c,
                  text,
                  badge:
                      'Calentamiento · ${_phaseIndex + 1} de ${_warmups.length}',
                  exercise: _warmups[_phaseIndex],
                  skipTooltip: 'Saltar calentamiento',
                  ringColor: c.lime,
                ),
                GuidedStage.cooldown => _buildTimedPhase(
                  c,
                  text,
                  badge:
                      'Estiramiento · ${_phaseIndex + 1} de ${_cooldowns.length}',
                  exercise: _cooldowns[_phaseIndex],
                  skipTooltip: 'Saltar estiramiento',
                  ringColor: c.lime,
                ),
                GuidedStage.exercise => _buildExercise(c, currentExercise),
                GuidedStage.rest => _buildRest(c, text, currentExercise),
                GuidedStage.summary => _buildSummary(c, text),
              },
            ),
          ),
        ),
      ),
    );
  }

  static String _formatClock(int totalSeconds) {
    final mins = totalSeconds ~/ 60;
    final secs = totalSeconds % 60;
    if (mins == 0) return '${secs}s';
    return '$mins:${secs.toString().padLeft(2, '0')}';
  }

  Widget _buildTopRightTimer(
    HelpyTokens c, {
    required double progress,
    required String label,
    required Color ringColor,
  }) {
    return Semantics(
      label: 'Temporizador $label',
      child: CircularProgressRing(
        progress: progress,
        size: 60,
        strokeWidth: 5,
        color: ringColor,
        trackColor: c.tint,
        child: Text(
          label,
          style: TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w800,
            color: c.ink,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ),
    );
  }

  // Symmetry-style PREPARADOS countdown centered vertically with large figure
  Widget _buildCountdown(HelpyTokens c, TextTheme text) {
    final first = _warmups.isNotEmpty
        ? _warmups.first
        : (widget.exercises.isNotEmpty ? widget.exercises.first : null);
    final ratio = (_countdownValue / 10.0).clamp(0.0, 1.0);
    const symmetryBlue = Color(0xFF1D63ED);

    final figureArea = first == null
        ? const SizedBox.shrink()
        : Container(
            width: double.infinity,
            decoration: BoxDecoration(
              color: c.surface,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: c.border),
            ),
            clipBehavior: Clip.antiAlias,
            child: Stack(
              children: [
                Positioned.fill(
                  child: Padding(
                    padding: const EdgeInsets.all(10),
                    child: HelpyExerciseFigure(
                      exercise: first,
                      borderless: true,
                      showLegend: false,
                    ),
                  ),
                ),
                Positioned(
                  top: 8,
                  right: 8,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton.filledTonal(
                        tooltip: 'Ver técnica',
                        onPressed: () => openExerciseDetail(context, first),
                        style: IconButton.styleFrom(
                          backgroundColor: c.tint,
                          foregroundColor: c.ink,
                          minimumSize: const Size.square(38),
                        ),
                        icon: const Icon(Icons.videocam_outlined, size: 19),
                      ),
                      const SizedBox(width: 6),
                      IconButton.filledTonal(
                        tooltip: _paused ? 'Reanudar' : 'Pausar',
                        onPressed: () => setState(() => _paused = !_paused),
                        style: IconButton.styleFrom(
                          backgroundColor: c.tint,
                          foregroundColor: c.ink,
                          minimumSize: const Size.square(38),
                        ),
                        icon: Icon(
                          _paused
                              ? Icons.volume_off_outlined
                              : Icons.volume_up_outlined,
                          size: 19,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );

    final countdownCenter = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Text(
          'PREPARADOS',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontFamily: 'Inter',
            fontSize: 26,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.5,
            color: symmetryBlue,
          ),
        ),
        const SizedBox(height: 6),
        if (first != null)
          InkWell(
            borderRadius: BorderRadius.circular(10),
            onTap: () => openExerciseDetail(context, first),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Flexible(
                    child: Text(
                      first.name,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: c.ink,
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Icon(Icons.help_outline_rounded, size: 18, color: c.inkSoft),
                ],
              ),
            ),
          ),
        const SizedBox(height: 22),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const SizedBox(width: 44),
            CircularProgressRing(
              progress: ratio,
              size: 114,
              strokeWidth: 7.5,
              color: symmetryBlue,
              trackColor: c.border,
              child: Text(
                '$_countdownValue',
                style: TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 38,
                  fontWeight: FontWeight.w700,
                  color: c.ink,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
            const SizedBox(width: 8),
            IconButton(
              tooltip: 'Empezar ahora',
              onPressed: _enterInitialWorkoutStage,
              icon: Icon(Icons.chevron_right_rounded, size: 32, color: c.ink),
            ),
          ],
        ),
      ],
    );

    final bottomControls = Row(
      children: [
        Expanded(
          child: OutlinedButton.icon(
            onPressed: () => setState(() => _paused = !_paused),
            icon: Icon(
              _paused ? Icons.play_arrow_rounded : Icons.pause_rounded,
              size: 19,
            ),
            label: Text(_paused ? 'Reanudar' : 'Pausar'),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: ActionPillButton(
            label: 'Empezar ya',
            icon: Icons.play_arrow_rounded,
            onPressed: _enterInitialWorkoutStage,
          ),
        ),
      ],
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxHeight < 460) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: SingleChildScrollView(
                  child: Column(
                    children: [
                      if (first != null)
                        SizedBox(height: 210, child: figureArea),
                      const SizedBox(height: 18),
                      countdownCenter,
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              bottomControls,
            ],
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (first != null) Expanded(flex: 5, child: figureArea),
            Expanded(flex: 5, child: Center(child: countdownCenter)),
            const SizedBox(height: 12),
            bottomControls,
          ],
        );
      },
    );
  }

  Widget _buildStageLayout({
    required Widget header,
    required Exercise exercise,
    required String titleText,
    required Widget footer,
  }) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final compactHeight =
            constraints.maxHeight < 390 ||
            (constraints.maxWidth < 400 &&
                MediaQuery.textScalerOf(context).scale(16) > 20);
        final figWidget = HelpyExerciseFigure(
          exercise: exercise,
          borderless: true,
          showLegend: false,
          height: compactHeight ? 150 : null,
        );
        final titleWidget = Text(
          titleText,
          textAlign: TextAlign.center,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: Theme.of(context).textTheme.headlineSmall,
        );
        if (compactHeight) {
          return SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                header,
                const SizedBox(height: 10),
                titleWidget,
                const SizedBox(height: 8),
                figWidget,
                const SizedBox(height: 12),
                footer,
              ],
            ),
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            header,
            const SizedBox(height: 8),
            titleWidget,
            const SizedBox(height: 8),
            Expanded(child: figWidget),
            const SizedBox(height: 14),
            footer,
          ],
        );
      },
    );
  }

  Widget _buildTimedPhase(
    HelpyTokens c,
    TextTheme text, {
    required String badge,
    required Exercise exercise,
    required String skipTooltip,
    required Color ringColor,
  }) {
    final ratio = _totalStageSeconds <= 0
        ? 0.0
        : (_secondsLeft / _totalStageSeconds).clamp(0.0, 1.0);
    return _buildStageLayout(
      header: Row(
        children: [
          Expanded(
            child: Align(
              alignment: Alignment.centerLeft,
              child: PillBadge(
                label: badge,
                background: c.tint,
                foreground: c.accent,
                borderColor: c.border,
              ),
            ),
          ),
          const SizedBox(width: 12),
          _buildTopRightTimer(
            c,
            progress: ratio,
            label: '$_secondsLeft s',
            ringColor: ringColor,
          ),
        ],
      ),
      exercise: exercise,
      titleText: exercise.name,
      footer: Row(
        children: [
          Expanded(
            child: FilledButton(
              onPressed: _advanceTimedPhase,
              child: const Text('Siguiente paso'),
            ),
          ),
          const SizedBox(width: 8),
          OutlinedButton(
            onPressed: () => _adjustClock(5),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(62, 50),
              padding: const EdgeInsets.symmetric(horizontal: 12),
            ),
            child: const Text('+5 s'),
          ),
          const SizedBox(width: 8),
          IconButton.outlined(
            tooltip: skipTooltip,
            onPressed: _skipTimedPhase,
            style: IconButton.styleFrom(
              minimumSize: const Size.square(50),
              side: BorderSide(color: c.border),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            icon: const Icon(Icons.skip_next_rounded),
          ),
        ],
      ),
    );
  }

  Widget _buildExercise(HelpyTokens c, Exercise exercise) {
    final setsTotal = _currentTargetSets;
    final timed = exercise.isTimed;
    final timedRatio = _totalStageSeconds <= 0
        ? 0.0
        : (_secondsLeft / _totalStageSeconds).clamp(0.0, 1.0);
    return _buildStageLayout(
      header: Row(
        children: [
          Expanded(
            child: Wrap(
              spacing: 6,
              runSpacing: 4,
              children: [
                PillBadge(
                  label: 'Ej. ${_exerciseIndex + 1}/${widget.exercises.length}',
                  background: c.tint,
                  foreground: c.accent,
                  borderColor: c.border,
                ),
                PillBadge(
                  label: 'Serie $_setIndex de $setsTotal',
                  background: c.accent,
                  foreground: c.onAccent,
                  borderColor: c.border,
                ),
                if (timed)
                  PillBadge(
                    label: 'Por tiempo · $_targetExerciseSeconds s',
                    background: c.tint,
                    foreground: c.ink,
                    borderColor: c.border,
                  ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          _buildTopRightTimer(
            c,
            progress: timed ? timedRatio : (_exerciseSeconds % 60) / 60.0,
            label: timed ? '$_secondsLeft s' : _formatClock(_exerciseSeconds),
            ringColor: c.accent,
          ),
        ],
      ),
      exercise: exercise,
      titleText: exercise.name,
      footer: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (timed) ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: LinearProgressIndicator(
                value: timedRatio,
                minHeight: 6,
                backgroundColor: c.tint,
                color: c.accent,
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _saving
                        ? null
                        : () => setState(() => _paused = !_paused),
                    icon: Icon(
                      _paused ? Icons.play_arrow_rounded : Icons.pause_rounded,
                      size: 18,
                    ),
                    label: Text(_paused ? 'Reanudar' : 'Pausar'),
                  ),
                ),
                const SizedBox(width: 8),
                OutlinedButton(
                  onPressed: _saving
                      ? null
                      : () {
                          _adjustClock(10);
                          setState(
                            () => _targetExerciseSeconds = _totalStageSeconds,
                          );
                        },
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(64, 48),
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                  ),
                  child: const Text('+10 s'),
                ),
              ],
            ),
            const SizedBox(height: 10),
          ] else ...[
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 10,
              runSpacing: 6,
              children: [
                _CompactStepAdjust(
                  label: 'Reps',
                  value: '$_reps',
                  onMinus: _reps <= 1 ? null : () => setState(() => _reps--),
                  onPlus: _reps >= 50 ? null : () => setState(() => _reps++),
                ),
                if (!exercise.usesBodyweight || _loadKg > 0)
                  _CompactStepAdjust(
                    label: exercise.usesAssistance ? 'Asistencia' : 'Carga',
                    value: '${formatTrainingLoad(_loadKg)} kg',
                    onMinus: _loadKg <= 0
                        ? null
                        : () => setState(
                            () => _loadKg = (_loadKg - 2.5).clamp(0, 300),
                          ),
                    onPlus: _loadKg >= 300
                        ? null
                        : () => setState(
                            () => _loadKg = (_loadKg + 2.5).clamp(0, 300),
                          ),
                  ),
              ],
            ),
            const SizedBox(height: 12),
          ],
          ActionPillButton(
            label: _saving ? 'Guardando…' : 'Completar serie',
            busy: _saving,
            icon: Icons.check_rounded,
            onPressed: _saving ? null : _completeSet,
          ),
        ],
      ),
    );
  }

  Widget _buildRest(HelpyTokens c, TextTheme text, Exercise current) {
    final ratio = _totalStageSeconds <= 0
        ? 0.0
        : (_secondsLeft / _totalStageSeconds).clamp(0.0, 1.0);
    final setsTotal = _currentTargetSets;
    final upcoming = _setIndex < setsTotal
        ? current
        : (_exerciseIndex + 1 < widget.exercises.length
              ? widget.exercises[_exerciseIndex + 1]
              : current);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: Center(
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('Descanso entre series', style: text.titleLarge),
                  const SizedBox(height: 20),
                  Semantics(
                    label: 'Temporizador $_secondsLeft segundos',
                    child: CircularProgressRing(
                      progress: ratio,
                      size: 148,
                      strokeWidth: 8,
                      color: const Color(0xFF2563EB),
                      trackColor: c.tint,
                      child: Text(
                        _formatClock(_secondsLeft),
                        style: text.headlineMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  Text(
                    'Siguiente: ${upcoming.name}',
                    style: text.titleMedium,
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: () => _adjustClock(-10),
                child: const Text('-10 s'),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: OutlinedButton(
                onPressed: () => _adjustClock(10),
                child: const Text('+10 s'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        ActionPillButton(
          label: 'Saltar descanso',
          icon: Icons.skip_next_rounded,
          onPressed: _advanceAfterRest,
        ),
      ],
    );
  }

  Widget _buildSummary(HelpyTokens c, TextTheme text) {
    final weightKg = context.read<AppProvider>().profile.weight;
    final durationMin = DateTime.now()
        .difference(_started)
        .inMinutes
        .clamp(1, 240);
    final totalVolume = _loggedSets.fold<double>(
      0,
      (sum, s) => sum + (s.exercise.usesAssistance ? 0 : s.loadKg * s.reps),
    );
    final totalKcal = _loggedSets
        .fold<double>(
          0,
          (sum, s) =>
              sum +
              estimatedExerciseKcal(
                exercise: s.exercise,
                weightKg: weightKg,
                sets: 1,
                reps: s.reps,
              ),
        )
        .round();
    final benchPress = exerciseById['Barbell_Bench_Press_-_Medium_Grip'];
    final showBenchPress =
        benchPress != null &&
        _loggedSets.any((item) => item.exercise.id == benchPress.id);

    return ListView(
      children: [
        const PageTitle(
          'Resumen de la rutina',
          subtitle: 'Revisa y ajusta tus series antes de guardar.',
        ),
        const SizedBox(height: 14),
        if (showBenchPress) ...[
          HelpyExerciseFigure(
            exercise: benchPress,
            height: 170,
            animate: false,
            showLegend: false,
          ),
          const SizedBox(height: 14),
        ],
        Row(
          children: [
            _SummaryStat(label: 'Series', value: '${_loggedSets.length}', c: c),
            const SizedBox(width: 8),
            _SummaryStat(
              label: 'Volumen',
              value: '${totalVolume.round()} kg',
              c: c,
            ),
            const SizedBox(width: 8),
            _SummaryStat(label: 'Gasto', value: '~$totalKcal kcal', c: c),
            const SizedBox(width: 8),
            _SummaryStat(label: 'Tiempo', value: '$durationMin m', c: c),
          ],
        ),
        const SizedBox(height: 16),
        GroupedSurface(
          children: [
            for (final (idx, item) in _loggedSets.indexed)
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.exercise.name,
                      style: text.titleMedium?.copyWith(fontSize: 14),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 12,
                      runSpacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        if (item.exercise.isTimed)
                          _CompactStepAdjust(
                            label: 'Tiempo',
                            value: '${item.reps} s',
                            onMinus: item.reps <= 10
                                ? null
                                : () => setState(
                                    () => _loggedSets[idx].reps =
                                        (item.reps - 5).clamp(5, 300),
                                  ),
                            onPlus: item.reps >= 300
                                ? null
                                : () => setState(
                                    () => _loggedSets[idx].reps =
                                        (item.reps + 5).clamp(5, 300),
                                  ),
                          )
                        else ...[
                          _CompactStepAdjust(
                            label: item.exercise.usesAssistance
                                ? 'Asistencia'
                                : 'Carga',
                            value: '${formatTrainingLoad(item.loadKg)} kg',
                            onMinus: item.loadKg <= 0
                                ? null
                                : () => setState(
                                    () => _loggedSets[idx].loadKg =
                                        (item.loadKg - 2.5).clamp(0, 300),
                                  ),
                            onPlus: () => setState(
                              () => _loggedSets[idx].loadKg =
                                  (item.loadKg + 2.5).clamp(0, 300),
                            ),
                          ),
                          _CompactStepAdjust(
                            label: 'Reps',
                            value: '${item.reps}',
                            onMinus: item.reps <= 1
                                ? null
                                : () => setState(() => _loggedSets[idx].reps--),
                            onPlus: item.reps >= 50
                                ? null
                                : () => setState(() => _loggedSets[idx].reps++),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
          ],
        ),
        const SizedBox(height: 18),
        ActionPillButton(
          label: _saving ? 'Guardando…' : 'Guardar y salir',
          busy: _saving,
          icon: Icons.check_rounded,
          onPressed: _saving ? null : _saveSummary,
        ),
        const SizedBox(height: 8),
        TextButton(
          onPressed: _saving ? null : () => Navigator.pop(context),
          child: const Text('Descartar sesión'),
        ),
      ],
    );
  }
}

class _SummaryStat extends StatelessWidget {
  const _SummaryStat({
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
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
          child: Column(
            children: [
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  value,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: c.ink,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
              const SizedBox(height: 2),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 10.5, color: c.inkSoft),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CompactStepAdjust extends StatelessWidget {
  const _CompactStepAdjust({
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
        color: c.tint,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: c.border),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '$label: ',
                style: TextStyle(fontSize: 11.5, color: c.inkSoft),
              ),
              IconButton(
                tooltip: 'Reducir $label',
                onPressed: onMinus,
                visualDensity: VisualDensity.compact,
                constraints: const BoxConstraints.tightFor(
                  width: 40,
                  height: 40,
                ),
                padding: EdgeInsets.zero,
                icon: const Icon(Icons.remove_rounded, size: 15),
              ),
              Text(
                value,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w800,
                  color: c.ink,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              IconButton(
                tooltip: 'Aumentar $label',
                onPressed: onPlus,
                visualDensity: VisualDensity.compact,
                constraints: const BoxConstraints.tightFor(
                  width: 40,
                  height: 40,
                ),
                padding: EdgeInsets.zero,
                icon: const Icon(Icons.add_rounded, size: 15),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
