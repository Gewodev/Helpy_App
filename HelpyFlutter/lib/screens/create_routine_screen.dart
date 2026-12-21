import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../models/training_set.dart';
import '../models/workout_routine.dart';
import '../providers/app_provider.dart';
import '../theme/app_colors.dart';
import '../widgets/common_widgets.dart';
import 'exercise_library.dart';

/// Full-screen dedicated routine builder & editor.
/// Supports optional Calentamiento / Estiramiento stages (never "Fase 1/2/3")
/// and per-exercise configuration of sets, reps/seconds, load, and rest.
class CreateRoutineScreen extends StatefulWidget {
  const CreateRoutineScreen({
    super.key,
    this.editing,
    this.saveAsNewCopy = false,
  });

  final WorkoutRoutine? editing;
  final bool saveAsNewCopy;

  @override
  State<CreateRoutineScreen> createState() => _CreateRoutineScreenState();
}

class _DraftSpec {
  _DraftSpec({
    required this.exercise,
    required this.sets,
    required this.reps,
    required this.loadKg,
    required this.seconds,
  });

  final Exercise exercise;
  int sets;
  int reps;
  double loadKg;
  int seconds;
}

class _CreateRoutineScreenState extends State<CreateRoutineScreen> {
  final _nameCtrl = TextEditingController();
  late String _location;
  late int _restSeconds;
  late bool _includeWarmup;
  late bool _includeCooldown;
  late List<Exercise> _warmup;
  late List<_DraftSpec> _main;
  late List<Exercise> _cooldown;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final editing = widget.editing;
    if (editing != null) {
      _nameCtrl.text = widget.saveAsNewCopy
          ? '${editing.name} (Personal)'
          : editing.name;
      _location = editing.location;
      _restSeconds = editing.restSeconds.clamp(15, 240);
      _warmup = List<Exercise>.from(editing.resolvedWarmup);
      _cooldown = List<Exercise>.from(editing.resolvedCooldown);
      _includeWarmup = _warmup.isNotEmpty;
      _includeCooldown = _cooldown.isNotEmpty;
      _main = [
        for (final ex in editing.resolvedExercises)
          () {
            final spec = editing.specFor(ex.id);
            return _DraftSpec(
              exercise: ex,
              sets: spec.sets.clamp(1, 10),
              reps: spec.reps.clamp(1, 100),
              loadKg: (spec.loadKg ?? 0).clamp(0, 300),
              seconds: spec.effectiveSeconds(ex).clamp(10, 300),
            );
          }(),
      ];
    } else {
      _location = 'En casa';
      _restSeconds = 60;
      _includeWarmup = false;
      _includeCooldown = false;
      _warmup = [];
      _main = [];
      _cooldown = [];
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickExercise(String stage) async {
    final excluded = switch (stage) {
      'warmup' => _warmup.map((e) => e.id).toSet(),
      'cooldown' => _cooldown.map((e) => e.id).toSet(),
      _ => _main.map((e) => e.exercise.id).toSet(),
    };
    final picked = await Navigator.push<Exercise>(
      context,
      MaterialPageRoute(
        builder: (_) => ExerciseLibrary(picking: true, excluded: excluded),
      ),
    );
    if (!mounted || picked == null) return;
    setState(() {
      if (stage == 'warmup') {
        _warmup.add(picked);
        _includeWarmup = true;
      } else if (stage == 'cooldown') {
        _cooldown.add(picked);
        _includeCooldown = true;
      } else {
        final isBw =
            picked.usesBodyweight ||
            picked.equipment == 'Calentamiento' ||
            picked.equipment == 'Estiramiento';
        _main.add(
          _DraftSpec(
            exercise: picked,
            sets: 3,
            reps: 10,
            loadKg: (isBw || picked.isTimed)
                ? 0
                : (_location == 'En casa' ? 10 : 20),
            seconds: picked.isTimed ? picked.defaultHoldSeconds : 40,
          ),
        );
      }
    });
  }

  Future<void> _save() async {
    if (_saving) return;
    final name = _nameCtrl.text.trim();
    if (name.isEmpty) {
      showToast(context, 'Escribe un nombre para la rutina.', error: true);
      return;
    }
    if (_main.isEmpty) {
      showToast(
        context,
        'Agrega al menos un ejercicio al bloque principal.',
        error: true,
      );
      return;
    }
    setState(() => _saving = true);
    try {
      final app = context.read<AppProvider>();
      final editing = widget.editing;
      final routine = WorkoutRoutine(
        id: (editing != null && !widget.saveAsNewCopy && !editing.isBuiltIn)
            ? editing.id
            : null,
        name: name.length > 60 ? name.substring(0, 60).trim() : name,
        location: _location,
        objective: editing?.objective ?? 'Plan personalizado',
        level: editing?.level ?? 'Personal',
        defaultSets: _main.first.sets,
        defaultReps: _main.first.reps,
        restSeconds: _restSeconds,
        warmupIds: _includeWarmup && _warmup.isNotEmpty
            ? [for (final ex in _warmup) ex.id]
            : const ['__none__'],
        exerciseIds: [for (final s in _main) s.exercise.id],
        exerciseSpecs: [
          for (final s in _main)
            RoutineExerciseSpec(
              exerciseId: s.exercise.id,
              sets: s.sets,
              reps: s.exercise.isTimed ? s.seconds : s.reps,
              loadKg: s.exercise.isTimed || s.loadKg <= 0 ? null : s.loadKg,
              durationSeconds: s.exercise.isTimed ? s.seconds : null,
            ),
        ],
        cooldownIds: _includeCooldown && _cooldown.isNotEmpty
            ? [for (final ex in _cooldown) ex.id]
            : const ['__none__'],
        scheduledWeekdays: editing?.scheduledWeekdays ?? const [],
        scheduledTime: editing?.scheduledTime,
        createdAt: editing?.createdAt ?? DateTime.now().millisecondsSinceEpoch,
      );
      await app.saveWorkoutRoutine(routine);
      if (!mounted) return;
      Navigator.pop(context, routine);
    } catch (_) {
      if (mounted) {
        showToast(context, 'No se pudo guardar la rutina.', error: true);
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = HelpyTokens.of(context);
    final isEdit = widget.editing != null;
    final title = isEdit
        ? (widget.saveAsNewCopy ? 'Personalizar plantilla' : 'Editar rutina')
        : 'Nueva rutina';

    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: SafeArea(
        top: false,
        child: ResponsiveBody(
          child: Column(
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 10, 20, 24),
                  children: [
                    TextField(
                      controller: _nameCtrl,
                      maxLength: 60,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: const InputDecoration(
                        labelText: 'Nombre de la rutina',
                        hintText: 'Ej. Empuje calisténico en casa',
                        counterText: '',
                      ),
                    ),
                    const SizedBox(height: 16),
                    // Implicit segmented location switch (clean, no bulky tags)
                    Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: c.tint,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: c.border),
                      ),
                      child: Row(
                        children: [
                          for (final loc in const ['En casa', 'Gimnasio'])
                            Expanded(
                              child: GestureDetector(
                                onTap: () {
                                  HapticFeedback.selectionClick();
                                  setState(() => _location = loc);
                                },
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 180),
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 10,
                                  ),
                                  decoration: BoxDecoration(
                                    color: _location == loc
                                        ? c.surface
                                        : Colors.transparent,
                                    borderRadius: BorderRadius.circular(10),
                                    border: _location == loc
                                        ? Border.all(color: c.border)
                                        : null,
                                  ),
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(
                                        loc == 'En casa'
                                            ? Icons.home_outlined
                                            : Icons.fitness_center_rounded,
                                        size: 17,
                                        color: _location == loc
                                            ? c.ink
                                            : c.inkSoft,
                                      ),
                                      const SizedBox(width: 6),
                                      Text(
                                        loc,
                                        style: TextStyle(
                                          fontSize: 13.5,
                                          fontWeight: _location == loc
                                              ? FontWeight.w800
                                              : FontWeight.w600,
                                          color: _location == loc
                                              ? c.ink
                                              : c.inkSoft,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    // Global rest interval stepper
                    AppCard(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Descanso entre rondas',
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w700,
                                    color: c.ink,
                                  ),
                                ),
                                Text(
                                  'Intervalo de recuperación del circuito',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: c.inkSoft,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          _CompactValueStepper(
                            value: '$_restSeconds s',
                            onMinus: _restSeconds <= 15
                                ? null
                                : () => setState(() => _restSeconds -= 15),
                            onPlus: _restSeconds >= 240
                                ? null
                                : () => setState(() => _restSeconds += 15),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),
                    // Optional Stage Cards (Calentamiento / Estiramiento) — no FilterChips
                    Text(
                      'Estructura de la rutina',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: c.ink,
                      ),
                    ),
                    const SizedBox(height: 10),
                    if (_includeWarmup) ...[
                      _StageSectionHeader(
                        title: 'Calentamiento',
                        subtitle: 'Activación articular y pulso',
                        onAdd: () => _pickExercise('warmup'),
                        onRemoveStage: () => setState(() {
                          _includeWarmup = false;
                          _warmup.clear();
                        }),
                      ),
                      const SizedBox(height: 8),
                      if (_warmup.isEmpty)
                        _EmptyStageBox(
                          label: 'Agrega movimientos de movilidad o activación',
                          onTap: () => _pickExercise('warmup'),
                        )
                      else
                        GroupedSurface(
                          children: [
                            for (final (i, ex) in _warmup.indexed)
                              ListTile(
                                dense: true,
                                title: Text(
                                  ex.name,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 13.5,
                                  ),
                                ),
                                subtitle: Text(
                                  ex.isTimed
                                      ? '${ex.defaultHoldSeconds} s'
                                      : '10–12 reps',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: c.inkSoft,
                                  ),
                                ),
                                trailing: IconButton(
                                  tooltip: 'Quitar',
                                  icon: const Icon(
                                    Icons.close_rounded,
                                    size: 18,
                                  ),
                                  onPressed: () =>
                                      setState(() => _warmup.removeAt(i)),
                                ),
                              ),
                          ],
                        ),
                    ] else
                      AppCard(
                        color: c.tint,
                        borderColor: c.border,
                        onTap: () {
                          setState(() => _includeWarmup = true);
                          if (_warmup.isEmpty) _pickExercise('warmup');
                        },
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 36,
                              height: 36,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: c.surface,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(color: c.border),
                              ),
                              child: Icon(
                                Icons.wb_sunny_outlined,
                                size: 18,
                                color: c.accent,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Añadir calentamiento',
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w700,
                                      color: c.ink,
                                    ),
                                  ),
                                  Text(
                                    'Opcional · movilidad y activación previa',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: c.inkSoft,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Icon(Icons.add_rounded, color: c.accent),
                          ],
                        ),
                      ),
                    const SizedBox(height: 18),
                    AppCard(
                      color: c.surface,
                      borderColor: c.accent.withValues(alpha: 0.28),
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _StageSectionHeader(
                            title: 'Bloque principal',
                            subtitle: '${_main.length} ejercicios',
                            onAdd: () => _pickExercise('main'),
                          ),
                          const SizedBox(height: 10),
                          if (_main.isEmpty)
                            _EmptyStageBox(
                              label:
                                  'Toca para agregar ejercicios al bloque principal',
                              onTap: () => _pickExercise('main'),
                            )
                          else
                            for (final (i, spec) in _main.indexed) ...[
                              AppCard(
                                padding: const EdgeInsets.fromLTRB(
                                  14,
                                  12,
                                  10,
                                  12,
                                ),
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    Row(
                                      children: [
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                spec.exercise.name,
                                                style: TextStyle(
                                                  fontSize: 14.5,
                                                  fontWeight: FontWeight.w800,
                                                  color: c.ink,
                                                ),
                                              ),
                                              Text(
                                                '${spec.exercise.primary.label} · ${spec.exercise.equipment}',
                                                style: TextStyle(
                                                  fontSize: 12,
                                                  color: c.inkSoft,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        if (i > 0)
                                          IconButton(
                                            tooltip: 'Subir',
                                            visualDensity:
                                                VisualDensity.compact,
                                            icon: const Icon(
                                              Icons.arrow_upward_rounded,
                                              size: 18,
                                            ),
                                            onPressed: () => setState(() {
                                              final item = _main.removeAt(i);
                                              _main.insert(i - 1, item);
                                            }),
                                          ),
                                        IconButton(
                                          tooltip: 'Quitar',
                                          visualDensity: VisualDensity.compact,
                                          icon: Icon(
                                            Icons.delete_outline_rounded,
                                            size: 19,
                                            color: c.danger,
                                          ),
                                          onPressed: () =>
                                              setState(() => _main.removeAt(i)),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 10),
                                    Wrap(
                                      spacing: 10,
                                      runSpacing: 8,
                                      children: [
                                        _LabeledCompactStepper(
                                          label: 'Series',
                                          value: '${spec.sets}',
                                          onMinus: spec.sets <= 1
                                              ? null
                                              : () =>
                                                    setState(() => spec.sets--),
                                          onPlus: spec.sets >= 10
                                              ? null
                                              : () =>
                                                    setState(() => spec.sets++),
                                        ),
                                        if (spec.exercise.isTimed)
                                          _LabeledCompactStepper(
                                            label: 'Tiempo',
                                            value: '${spec.seconds} s',
                                            onMinus: spec.seconds <= 10
                                                ? null
                                                : () => setState(
                                                    () => spec.seconds =
                                                        (spec.seconds - 5)
                                                            .clamp(10, 300),
                                                  ),
                                            onPlus: spec.seconds >= 300
                                                ? null
                                                : () => setState(
                                                    () => spec.seconds =
                                                        (spec.seconds + 5)
                                                            .clamp(10, 300),
                                                  ),
                                          )
                                        else ...[
                                          _LabeledCompactStepper(
                                            label: 'Reps',
                                            value: '${spec.reps}',
                                            onMinus: spec.reps <= 1
                                                ? null
                                                : () => setState(
                                                    () => spec.reps--,
                                                  ),
                                            onPlus: spec.reps >= 60
                                                ? null
                                                : () => setState(
                                                    () => spec.reps++,
                                                  ),
                                          ),
                                          _LabeledCompactStepper(
                                            label: 'Carga',
                                            value: spec.loadKg <= 0
                                                ? 'Corporal'
                                                : '${formatTrainingLoad(spec.loadKg)} kg',
                                            onMinus: spec.loadKg <= 0
                                                ? null
                                                : () => setState(
                                                    () => spec.loadKg =
                                                        (spec.loadKg - 2.5)
                                                            .clamp(0, 300),
                                                  ),
                                            onPlus: spec.loadKg >= 300
                                                ? null
                                                : () => setState(
                                                    () => spec.loadKg =
                                                        (spec.loadKg + 2.5)
                                                            .clamp(0, 300),
                                                  ),
                                          ),
                                        ],
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 10),
                            ],
                        ],
                      ),
                    ),
                    if (_includeCooldown) ...[
                      const SizedBox(height: 16),
                      _StageSectionHeader(
                        title: 'Estiramiento',
                        subtitle: 'Descarga muscular y postura',
                        onAdd: () => _pickExercise('cooldown'),
                        onRemoveStage: () => setState(() {
                          _includeCooldown = false;
                          _cooldown.clear();
                        }),
                      ),
                      const SizedBox(height: 8),
                      if (_cooldown.isEmpty)
                        _EmptyStageBox(
                          label: 'Agrega estiramientos de vuelta a la calma',
                          onTap: () => _pickExercise('cooldown'),
                        )
                      else
                        GroupedSurface(
                          children: [
                            for (final (i, ex) in _cooldown.indexed)
                              ListTile(
                                dense: true,
                                title: Text(
                                  ex.name,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 13.5,
                                  ),
                                ),
                                subtitle: Text(
                                  '${ex.defaultHoldSeconds} s',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: c.inkSoft,
                                  ),
                                ),
                                trailing: IconButton(
                                  tooltip: 'Quitar',
                                  icon: const Icon(
                                    Icons.close_rounded,
                                    size: 18,
                                  ),
                                  onPressed: () =>
                                      setState(() => _cooldown.removeAt(i)),
                                ),
                              ),
                          ],
                        ),
                    ] else ...[
                      const SizedBox(height: 14),
                      AppCard(
                        color: c.tint,
                        borderColor: c.border,
                        onTap: () {
                          setState(() => _includeCooldown = true);
                          if (_cooldown.isEmpty) _pickExercise('cooldown');
                        },
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 36,
                              height: 36,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: c.surface,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(color: c.border),
                              ),
                              child: Icon(
                                Icons.self_improvement_rounded,
                                size: 18,
                                color: c.accent,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Añadir estiramiento',
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w700,
                                      color: c.ink,
                                    ),
                                  ),
                                  Text(
                                    'Opcional · vuelta a la calma al finalizar',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: c.inkSoft,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Icon(Icons.add_rounded, color: c.accent),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                child: ActionPillButton(
                  label: widget.saveAsNewCopy
                      ? 'Guardar en mis rutinas'
                      : isEdit
                      ? 'Guardar cambios'
                      : 'Guardar rutina',
                  icon: Icons.check_rounded,
                  busy: _saving,
                  onPressed: _saving ? null : _save,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StageSectionHeader extends StatelessWidget {
  const _StageSectionHeader({
    required this.title,
    required this.subtitle,
    required this.onAdd,
    this.onRemoveStage,
  });

  final String title;
  final String subtitle;
  final VoidCallback onAdd;
  final VoidCallback? onRemoveStage;

  @override
  Widget build(BuildContext context) {
    final c = HelpyTokens.of(context);
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: c.ink,
                ),
              ),
              Text(subtitle, style: TextStyle(fontSize: 12, color: c.inkSoft)),
            ],
          ),
        ),
        if (onRemoveStage != null)
          TextButton(
            onPressed: onRemoveStage,
            style: TextButton.styleFrom(
              foregroundColor: c.danger,
              padding: const EdgeInsets.symmetric(horizontal: 8),
              minimumSize: const Size(0, 34),
            ),
            child: const Text('Quitar fase'),
          ),
        TextButton.icon(
          onPressed: onAdd,
          icon: const Icon(Icons.add_rounded, size: 18),
          label: const Text('Añadir'),
        ),
      ],
    );
  }
}

class _EmptyStageBox extends StatelessWidget {
  const _EmptyStageBox({required this.label, required this.onTap});
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = HelpyTokens.of(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
        decoration: BoxDecoration(
          color: c.tint,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: c.border),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.add_circle_outline_rounded, size: 19, color: c.accent),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: c.inkSoft,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CompactValueStepper extends StatelessWidget {
  const _CompactValueStepper({
    required this.value,
    required this.onMinus,
    required this.onPlus,
  });

  final String value;
  final VoidCallback? onMinus;
  final VoidCallback? onPlus;

  @override
  Widget build(BuildContext context) {
    final c = HelpyTokens.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton.outlined(
          visualDensity: VisualDensity.compact,
          style: IconButton.styleFrom(
            minimumSize: const Size.square(32),
            padding: EdgeInsets.zero,
            side: BorderSide(color: c.border),
          ),
          onPressed: onMinus,
          icon: const Icon(Icons.remove_rounded, size: 16),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10),
          child: Text(
            value,
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w800,
              color: c.ink,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
        IconButton.outlined(
          visualDensity: VisualDensity.compact,
          style: IconButton.styleFrom(
            minimumSize: const Size.square(32),
            padding: EdgeInsets.zero,
            side: BorderSide(color: c.border),
          ),
          onPressed: onPlus,
          icon: const Icon(Icons.add_rounded, size: 16),
        ),
      ],
    );
  }
}

class _LabeledCompactStepper extends StatelessWidget {
  const _LabeledCompactStepper({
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
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        color: c.tint,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: c.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '$label: ',
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: c.inkSoft,
            ),
          ),
          InkWell(
            onTap: onMinus,
            child: Icon(
              Icons.remove_circle_outline_rounded,
              size: 18,
              color: onMinus == null ? c.inkFaint : c.ink,
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: Text(
              value,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w800,
                color: c.ink,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
          InkWell(
            onTap: onPlus,
            child: Icon(
              Icons.add_circle_outline_rounded,
              size: 18,
              color: onPlus == null ? c.inkFaint : c.ink,
            ),
          ),
        ],
      ),
    );
  }
}
