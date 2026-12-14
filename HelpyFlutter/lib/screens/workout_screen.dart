import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../models/training_set.dart';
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
                              if (kg != null && reps != null) {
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
                    color: isDark ? c.surfaceElevated : c.tint,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: c.border),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(4),
                    child: ColorFiltered(
                      colorFilter: ColorFilter.mode(c.ink, BlendMode.srcIn),
                      child: Image.asset(
                        entry.exercise.photo(0),
                        width: 46,
                        height: 40,
                        fit: BoxFit.contain,
                        cacheWidth: 140,
                        excludeFromSemantics: true,
                      ),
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
                    'Carga',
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
                final est1Rm = (row.kg != null && row.count != null)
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
                                      row.kg! > 1000
                                  ? '0–1000 kg'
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
                                      row.count! > 100
                                  ? '1–100 rep.'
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
                                  ? Colors.white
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

enum _GuidedStage { warmup, exercise, rest }

class GuidedWorkoutScreen extends StatefulWidget {
  const GuidedWorkoutScreen({
    super.key,
    required this.routineName,
    required this.exercises,
    this.targetSets = 3,
    this.targetReps = 10,
    this.defaultLoadKg = 0.0,
    this.restSeconds = 60,
  });

  final String routineName;
  final List<Exercise> exercises;
  final int targetSets;
  final int targetReps;
  final double defaultLoadKg;
  final int restSeconds;

  @override
  State<GuidedWorkoutScreen> createState() => _GuidedWorkoutScreenState();
}

class _GuidedWorkoutScreenState extends State<GuidedWorkoutScreen> {
  static const _warmups = [
    (
      title: 'Movilidad articular',
      detail: 'Rotaciones suaves de hombros, cadera y tobillos sin impacto.',
      seconds: 45,
    ),
    (
      title: 'Activación de core',
      detail: 'Mantén respiración fluida y zona media firme.',
      seconds: 35,
    ),
    (
      title: 'Series de aproximación',
      detail: 'Prepara el patrón del primer ejercicio a carga ligera.',
      seconds: 40,
    ),
  ];

  final _started = DateTime.now();
  final _loggedSets = <TrainingSet>[];
  Timer? _timer;
  bool _saving = false;
  _GuidedStage _stage = _GuidedStage.warmup;
  int _warmupIndex = 0;
  int _exerciseIndex = 0;
  int _setIndex = 1;
  int _secondsLeft = _warmups.first.seconds;
  int _totalStageSeconds = _warmups.first.seconds;
  int _exerciseSeconds = 0;
  late double _loadKg = widget.defaultLoadKg;
  late int _reps = widget.targetReps;

  @override
  void initState() {
    super.initState();
    _startTicker();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _startTicker() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      if (_stage == _GuidedStage.exercise) {
        setState(() => _exerciseSeconds++);
        return;
      }
      if (_secondsLeft <= 1) {
        if (_stage == _GuidedStage.warmup) {
          _advanceWarmup();
        } else if (_stage == _GuidedStage.rest) {
          _advanceAfterRest();
        }
      } else {
        setState(() => _secondsLeft--);
      }
    });
  }

  void _adjustClock(int delta) {
    setState(() {
      _secondsLeft = (_secondsLeft + delta).clamp(5, 300);
      if (_secondsLeft > _totalStageSeconds) {
        _totalStageSeconds = _secondsLeft;
      }
    });
  }

  void _advanceWarmup() {
    if (_warmupIndex + 1 < _warmups.length) {
      final next = _warmups[_warmupIndex + 1];
      setState(() {
        _warmupIndex++;
        _secondsLeft = next.seconds;
        _totalStageSeconds = next.seconds;
      });
    } else {
      _skipWarmup();
    }
  }

  void _skipWarmup() {
    if (widget.exercises.isEmpty) {
      _timer?.cancel();
      Navigator.pop(context);
      return;
    }
    setState(() {
      _stage = _GuidedStage.exercise;
      _exerciseSeconds = 0;
      _loadKg =
          widget.exercises.first.isHomeFriendly && widget.defaultLoadKg == 0.0
          ? 0.0
          : widget.defaultLoadKg;
      _reps = widget.targetReps;
    });
    _startTicker();
  }

  void _completeSet() {
    final current = widget.exercises[_exerciseIndex];
    HapticFeedback.mediumImpact();
    _loggedSets.add(
      TrainingSet(
        exerciseId: current.id,
        load: _loadKg,
        reps: _reps,
        date: DateTime.now(),
        sessionId: _started.microsecondsSinceEpoch,
      ),
    );
    final isVeryLast =
        _exerciseIndex + 1 >= widget.exercises.length &&
        _setIndex >= widget.targetSets;
    if (isVeryLast) {
      _finishSession();
      return;
    }
    setState(() {
      _stage = _GuidedStage.rest;
      _secondsLeft = widget.restSeconds;
      _totalStageSeconds = widget.restSeconds;
    });
    _startTicker();
  }

  void _advanceAfterRest() {
    setState(() {
      if (_setIndex < widget.targetSets) {
        _setIndex++;
      } else if (_exerciseIndex + 1 < widget.exercises.length) {
        _exerciseIndex++;
        _setIndex = 1;
        _reps = widget.targetReps;
      }
      _exerciseSeconds = 0;
      _stage = _GuidedStage.exercise;
    });
    _startTicker();
  }

  Future<void> _finishSession() async {
    if (_saving) return;
    _timer?.cancel();
    if (_loggedSets.isEmpty) {
      Navigator.pop(context);
      return;
    }
    setState(() => _saving = true);
    try {
      await context.read<AppProvider>().addTrainingSession(_loggedSets);
      if (mounted) {
        showToast(context, 'Rutina completada y guardada.');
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

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.routineName),
        actions: [
          if (_loggedSets.isNotEmpty)
            TextButton(
              onPressed: _saving ? null : _finishSession,
              child: const Text('Finalizar'),
            ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: ResponsiveBody(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
            child: switch (_stage) {
              _GuidedStage.warmup => _buildWarmup(c, text, currentExercise),
              _GuidedStage.exercise => _buildExercise(c, text, currentExercise),
              _GuidedStage.rest => _buildRest(c, text, currentExercise),
            },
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
        size: 64,
        strokeWidth: 5,
        color: ringColor,
        trackColor: c.tint,
        child: Text(
          label,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w800,
            color: c.ink,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ),
    );
  }

  double _figureHeight(BuildContext context) =>
      (MediaQuery.sizeOf(context).height * 0.31).clamp(160.0, 256.0);

  Widget _buildWarmup(HelpyTokens c, TextTheme text, Exercise leadExercise) {
    final step = _warmups[_warmupIndex];
    final warmupExercise =
        switch (_warmupIndex) {
          0 => exerciseById['Arm_Circles'],
          1 => exerciseById['Jumping_Jacks'],
          _ => exerciseById['Worlds_Greatest_Stretch'],
        } ??
        leadExercise;
    final ratio = _totalStageSeconds <= 0
        ? 0.0
        : (_secondsLeft / _totalStageSeconds).clamp(0.0, 1.0);
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    PillBadge(
                      label:
                          'Calentamiento · Paso ${_warmupIndex + 1} de ${_warmups.length}',
                      background: c.tint,
                      foreground: c.accent,
                      borderColor: c.border,
                    ),
                    const SizedBox(height: 8),
                    Text(step.title, style: text.headlineSmall),
                    const SizedBox(height: 4),
                    Text(step.detail, style: text.bodyMedium),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              _buildTopRightTimer(
                c,
                progress: ratio,
                label: '$_secondsLeft s',
                ringColor: c.lime,
              ),
            ],
          ),
          const SizedBox(height: 14),
          BezelCard(
            color: c.surface,
            innerBorderColor: c.border,
            padding: const EdgeInsets.all(14),
            child: HelpyExerciseFigure(
              exercise: warmupExercise,
              height: _figureHeight(context),
            ),
          ),
          const SizedBox(height: 16),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 10,
            runSpacing: 6,
            children: [
              OutlinedButton(
                onPressed: () => _adjustClock(5),
                child: const Text('+5 s'),
              ),
              OutlinedButton(
                onPressed: _advanceWarmup,
                child: const Text('Siguiente paso'),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ActionPillButton(
            label: 'Saltar calentamiento',
            icon: Icons.skip_next_rounded,
            onPressed: _skipWarmup,
          ),
        ],
      ),
    );
  }

  Widget _buildExercise(HelpyTokens c, TextTheme text, Exercise exercise) {
    final weightKg = context.read<AppProvider>().profile.weight;
    final setKcal = estimatedExerciseKcal(
      exercise: exercise,
      weightKg: weightKg,
      sets: 1,
      reps: _reps,
    ).round();
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        PillBadge(
                          label:
                              'Ejercicio ${_exerciseIndex + 1} de ${widget.exercises.length}',
                          background: c.tint,
                          foreground: c.accent,
                          borderColor: c.border,
                        ),
                        PillBadge(
                          label: 'Serie $_setIndex de ${widget.targetSets}',
                          background: c.accent,
                          foreground: c.onAccent,
                          borderColor: c.border,
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(exercise.name, style: text.headlineSmall),
                    const SizedBox(height: 4),
                    Text(
                      '${exercise.primary.label} · Tempo ${exercise.tempo} · ~$setKcal kcal/serie',
                      style: text.bodyMedium,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              _buildTopRightTimer(
                c,
                progress: (_exerciseSeconds % 60) / 60.0,
                label: _formatClock(_exerciseSeconds),
                ringColor: c.accent,
              ),
            ],
          ),
          const SizedBox(height: 14),
          BezelCard(
            color: c.surface,
            innerBorderColor: c.border,
            padding: const EdgeInsets.all(14),
            child: HelpyExerciseFigure(
              exercise: exercise,
              height: _figureHeight(context),
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              PillBadge(
                label: exercise.primary.label,
                background: c.protein.withValues(alpha: 0.14),
                foreground: c.protein,
              ),
              for (final sec in exercise.secondary) PillBadge(label: sec.label),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _GuidedStepperCard(
                  label: 'Carga',
                  value: '${formatTrainingLoad(_loadKg)} kg',
                  onMinus: _loadKg <= 0
                      ? null
                      : () => setState(
                          () => _loadKg = (_loadKg - 2.5).clamp(0, 300),
                        ),
                  onPlus: () =>
                      setState(() => _loadKg = (_loadKg + 2.5).clamp(0, 300)),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _GuidedStepperCard(
                  label: 'Repeticiones',
                  value: '$_reps rep',
                  onMinus: _reps <= 1 ? null : () => setState(() => _reps--),
                  onPlus: _reps >= 50 ? null : () => setState(() => _reps++),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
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
    final upcoming = _setIndex < widget.targetSets
        ? current
        : (_exerciseIndex + 1 < widget.exercises.length
              ? widget.exercises[_exerciseIndex + 1]
              : current);
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    PillBadge(
                      label: 'Descanso entre series',
                      background: c.tint,
                      foreground: c.accent,
                      borderColor: c.border,
                    ),
                    const SizedBox(height: 8),
                    Text('Recupera el aliento', style: text.headlineSmall),
                    const SizedBox(height: 4),
                    Text(
                      _setIndex < widget.targetSets
                          ? 'Siguiente: ${current.name} · Serie ${_setIndex + 1}'
                          : (_exerciseIndex + 1 < widget.exercises.length
                                ? 'Siguiente ejercicio: ${widget.exercises[_exerciseIndex + 1].name}'
                                : 'Cierre de sesión'),
                      style: text.bodyMedium,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              _buildTopRightTimer(
                c,
                progress: ratio,
                label: '$_secondsLeft s',
                ringColor: c.lime,
              ),
            ],
          ),
          const SizedBox(height: 14),
          BezelCard(
            color: c.surface,
            innerBorderColor: c.border,
            padding: const EdgeInsets.all(14),
            child: Column(
              children: [
                HelpyExerciseFigure(
                  exercise: upcoming,
                  height: _figureHeight(context),
                ),
                const SizedBox(height: 6),
                Text(
                  upcoming.breathing,
                  textAlign: TextAlign.center,
                  style: text.bodyMedium?.copyWith(color: c.inkSoft),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 10,
            runSpacing: 8,
            children: [
              OutlinedButton(
                onPressed: () => _adjustClock(-5),
                child: const Text('-5 s'),
              ),
              OutlinedButton(
                onPressed: () => _adjustClock(5),
                child: const Text('+5 s'),
              ),
              OutlinedButton(
                onPressed: () => _adjustClock(15),
                child: const Text('+15 s'),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ActionPillButton(
            label: 'Saltar descanso',
            icon: Icons.play_arrow_rounded,
            onPressed: _advanceAfterRest,
          ),
        ],
      ),
    );
  }
}

class _GuidedStepperCard extends StatelessWidget {
  const _GuidedStepperCard({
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
    return AppCard(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      child: Column(
        children: [
          Text(label, style: TextStyle(fontSize: 12, color: c.inkSoft)),
          const SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: c.ink,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              IconButton.outlined(
                onPressed: onMinus,
                icon: const Icon(Icons.remove_rounded, size: 17),
                style: IconButton.styleFrom(
                  minimumSize: const Size.square(34),
                  padding: EdgeInsets.zero,
                ),
              ),
              const SizedBox(width: 8),
              IconButton.outlined(
                onPressed: onPlus,
                icon: const Icon(Icons.add_rounded, size: 17),
                style: IconButton.styleFrom(
                  minimumSize: const Size.square(34),
                  padding: EdgeInsets.zero,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
