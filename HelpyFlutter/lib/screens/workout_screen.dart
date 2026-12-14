import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/training_set.dart';
import '../providers/app_provider.dart';
import '../theme/app_colors.dart';
import '../widgets/common_widgets.dart';
import 'exercise_library.dart';

class WorkoutScreen extends StatefulWidget {
  const WorkoutScreen({super.key});

  @override
  State<WorkoutScreen> createState() => _WorkoutScreenState();
}

class _WorkoutScreenState extends State<WorkoutScreen> {
  final _form = GlobalKey<FormState>();
  final _entries = <_ExerciseDraft>[];
  final _started = DateTime.now();
  Timer? _restTimer;
  DateTime? _restUntil;
  int _seconds = 0;
  bool _saving = false;
  bool _discarding = false;
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onResume: _syncRestTimer);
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
    final history = context.read<AppProvider>().training.where(
      (set) => set.exerciseId == exercise.id,
    );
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
    setState(() => _entries.add(_ExerciseDraft(exercise, previous)));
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
    final seconds = (remaining.inMilliseconds / 1000).ceil().clamp(0, 90);
    setState(() => _seconds = seconds);
    if (seconds == 0) {
      _restTimer?.cancel();
      _restUntil = null;
    }
  }

  void _toggleRest() {
    _restTimer?.cancel();
    if (_seconds > 0) {
      _restUntil = null;
      setState(() => _seconds = 0);
      return;
    }
    _restUntil = DateTime.now().add(const Duration(seconds: 90));
    setState(() => _seconds = 90);
    _restTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      _syncRestTimer();
    });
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
          title: const Text('Sesión de fuerza'),
          actions: [
            IconButton(
              tooltip: _seconds == 0
                  ? 'Iniciar descanso de 90 segundos'
                  : 'Cancelar descanso',
              onPressed: _saving ? null : _toggleRest,
              icon: Icon(
                _seconds == 0 ? Icons.timer_outlined : Icons.timer_off_outlined,
              ),
            ),
            const SizedBox(width: 8),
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
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 26),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (_seconds > 0) ...[
                      AppCard(
                        color: fill,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Flexible(child: Text('Descanso')),
                            Text(rest, style: text.titleLarge),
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
                      const SizedBox(height: 22),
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
  });
  final _ExerciseDraft entry;
  final bool saving;
  final VoidCallback onAdd;
  final ValueChanged<_SetDraft> onRemove;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return AppCard(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(entry.exercise.name, style: text.titleMedium),
            subtitle: Text(entry.exercise.equipment),
            trailing: IconButton(
              tooltip: 'Ver técnica de ${entry.exercise.name}',
              onPressed: saving
                  ? null
                  : () => openExerciseDetail(context, entry.exercise),
              icon: const Icon(Icons.info_outline_rounded, color: accent),
            ),
          ),
          const Divider(),
          const SizedBox(height: 8),
          for (final (index, row) in entry.rows.indexed)
            Padding(
              key: ObjectKey(row),
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (index < entry.previous.length)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Text(
                        'Previa · ${formatTrainingLoad(entry.previous[index].load)} kg × ${entry.previous[index].reps}',
                        style: text.bodyMedium,
                      ),
                    ),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(top: 15, right: 6),
                        child: Text('${index + 1}', style: text.titleMedium),
                      ),
                      Expanded(
                        child: TextFormField(
                          enabled: !saving,
                          controller: row.weight,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          decoration: const InputDecoration(
                            labelText: 'kg',
                            contentPadding: EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 13,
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
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'Rep.',
                            contentPadding: EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 13,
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
                      IconButton(
                        tooltip: 'Quitar serie ${index + 1}',
                        onPressed: saving ? null : () => onRemove(row),
                        icon: const Icon(
                          Icons.remove_circle_outline_rounded,
                          size: 20,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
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
  _ExerciseDraft(this.exercise, this.previous) {
    addRow();
  }
  final Exercise exercise;
  final List<TrainingSet> previous;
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
  double? get kg => double.tryParse(weight.text.trim().replaceAll(',', '.'));
  int? get count => int.tryParse(reps.text.trim());

  void dispose() {
    weight.dispose();
    reps.dispose();
  }
}
