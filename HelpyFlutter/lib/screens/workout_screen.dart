import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../models/training_set.dart';
import '../providers/app_provider.dart';
import '../theme/app_colors.dart';
import '../widgets/common_widgets.dart';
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
                      AppCard(
                        color: accent,
                        borderColor: accent,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.timer_outlined,
                              color: lime,
                              size: 20,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Descanso · $rest',
                                style: const TextStyle(
                                  color: surface,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 16,
                                  fontFeatures: [FontFeature.tabularFigures()],
                                ),
                              ),
                            ),
                            TextButton(
                              onPressed: () => _adjustRest(-15),
                              style: TextButton.styleFrom(
                                foregroundColor: lime,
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
                                foregroundColor: lime,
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
                                foregroundColor: surface,
                                minimumSize: const Size(48, 34),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                ),
                              ),
                              child: const Text('Saltar'),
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
                              color: fill,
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
                                    background: surface,
                                    borderColor: line,
                                  ),
                                  Text(
                                    'Volumen: ${liveVolume.round()} kg',
                                    style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                      color: accent,
                                      fontFeatures: [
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
    final text = Theme.of(context).textTheme;
    return AppCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              InkWell(
                borderRadius: BorderRadius.circular(10),
                onTap: saving
                    ? null
                    : () => openExerciseDetail(context, entry.exercise),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: Image.asset(
                    entry.exercise.photo(0),
                    width: 48,
                    height: 44,
                    fit: BoxFit.cover,
                    cacheWidth: 120,
                    excludeFromSemantics: true,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(entry.exercise.name, style: text.titleMedium),
                    Text(
                      '${entry.exercise.primary.label} · ${entry.exercise.equipment}',
                      style: const TextStyle(fontSize: 12, color: inkSoft),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Ver técnica de ${entry.exercise.name}',
                onPressed: saving
                    ? null
                    : () => openExerciseDetail(context, entry.exercise),
                icon: const Icon(
                  Icons.play_circle_outline_rounded,
                  color: accent,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          const Divider(),
          const SizedBox(height: 8),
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
                    color: row.done ? fill : bg.withValues(alpha: 0.6),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: row.done ? success : line),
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
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: inkSoft,
                                      fontFeatures: [
                                        FontFeature.tabularFigures(),
                                      ],
                                    ),
                                  ),
                                )
                              else
                                const Spacer(),
                              if (isPr)
                                const PillBadge(
                                  label: 'PR',
                                  background: lime,
                                  foreground: accent,
                                  borderColor: limeBorder,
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
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                color: accent,
                                fontFeatures: [FontFeature.tabularFigures()],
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
                              backgroundColor: row.done ? success : surface,
                              foregroundColor: row.done ? surface : accent,
                              minimumSize: const Size.square(38),
                              padding: EdgeInsets.zero,
                              side: BorderSide(
                                color: row.done ? success : line,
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
                            icon: const Icon(
                              Icons.close_rounded,
                              size: 18,
                              color: inkFaint,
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
