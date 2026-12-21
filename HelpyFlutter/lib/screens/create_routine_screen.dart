import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../models/training_set.dart';
import '../models/workout_routine.dart';
import '../providers/app_provider.dart';
import '../services/gemini_service.dart';
import '../theme/app_colors.dart';
import '../widgets/common_widgets.dart';
import 'exercise_library.dart';

/// Full-screen dedicated routine builder & editor.
/// Supports distinct Calentamiento / Bloque principal / Estiramiento cards,
/// editable warmup/cooldown durations, per-stage photo import via Helpy, and
/// collapsible `Serie N` groups with repeat counts.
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

enum _ImportScope { all, warmup, main, cooldown }

class _DraftSpec {
  _DraftSpec({
    required this.exercise,
    required this.reps,
    required this.loadKg,
    required this.seconds,
  });

  final Exercise exercise;
  int reps;
  double loadKg;
  int seconds;
}

class _SeriesDraft {
  _SeriesDraft({
    required this.exercises,
    this.repeatCount = 1,
    this.expanded = true,
  });

  final List<_DraftSpec> exercises;
  int repeatCount;
  bool expanded;
}

class _CreateRoutineScreenState extends State<CreateRoutineScreen> {
  final _nameCtrl = TextEditingController();
  late String _location;
  late int _restSeconds;
  late bool _includeWarmup;
  late bool _includeCooldown;
  late List<Exercise> _warmup;
  late Map<String, int> _warmupSeconds;
  late List<_SeriesDraft> _series;
  late List<Exercise> _cooldown;
  late Map<String, int> _cooldownSeconds;
  bool _saving = false;
  bool _importing = false;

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
      _warmupSeconds = {
        for (final ex in _warmup) ex.id: editing.warmupSecondsFor(ex),
      };
      _cooldown = List<Exercise>.from(editing.resolvedCooldown);
      _cooldownSeconds = {
        for (final ex in _cooldown) ex.id: editing.cooldownSecondsFor(ex),
      };
      _includeWarmup = _warmup.isNotEmpty;
      _includeCooldown = _cooldown.isNotEmpty;

      if (editing.seriesGroups.isNotEmpty) {
        _series = [
          for (final (gi, group) in editing.seriesGroups.indexed)
            _SeriesDraft(
              repeatCount: group.repeatCount.clamp(1, 4),
              expanded: gi == 0,
              exercises: [
                for (final spec in group.exercises)
                  if (exerciseById[spec.exerciseId] case final ex?)
                    _DraftSpec(
                      exercise: ex,
                      reps: spec.reps.clamp(1, 100),
                      loadKg: (spec.loadKg ?? 0).clamp(0, 300),
                      seconds: spec.effectiveSeconds(ex).clamp(10, 300),
                    ),
              ],
            ),
        ];
      } else {
        final mainDrafts = [
          for (final ex in editing.resolvedExercises)
            () {
              final spec = editing.specFor(ex.id);
              return _DraftSpec(
                exercise: ex,
                reps: spec.reps.clamp(1, 100),
                loadKg: (spec.loadKg ?? 0).clamp(0, 300),
                seconds: spec.effectiveSeconds(ex).clamp(10, 300),
              );
            }(),
        ];
        _series = [
          _SeriesDraft(
            repeatCount: editing.defaultSets.clamp(1, 4),
            expanded: true,
            exercises: mainDrafts,
          ),
        ];
      }
    } else {
      _location = 'En casa';
      _restSeconds = 60;
      _includeWarmup = false;
      _includeCooldown = false;
      _warmup = [];
      _warmupSeconds = {};
      _series = [_SeriesDraft(repeatCount: 3, expanded: true, exercises: [])];
      _cooldown = [];
      _cooldownSeconds = {};
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }

  _DraftSpec _draftFromExercise(Exercise picked) {
    final isBw =
        picked.usesBodyweight ||
        picked.equipment == 'Calentamiento' ||
        picked.equipment == 'Estiramiento';
    return _DraftSpec(
      exercise: picked,
      reps: 10,
      loadKg: (isBw || picked.isTimed) ? 0 : (_location == 'En casa' ? 10 : 20),
      seconds: picked.isTimed ? picked.defaultHoldSeconds : 40,
    );
  }

  Future<void> _pickExercise(String stage, {int? seriesIndex}) async {
    final excluded = switch (stage) {
      'warmup' => _warmup.map((e) => e.id).toSet(),
      'cooldown' => _cooldown.map((e) => e.id).toSet(),
      _ =>
        (seriesIndex != null && seriesIndex < _series.length)
            ? _series[seriesIndex].exercises.map((e) => e.exercise.id).toSet()
            : const <String>{},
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
        _warmupSeconds[picked.id] = 40;
        _includeWarmup = true;
      } else if (stage == 'cooldown') {
        _cooldown.add(picked);
        _cooldownSeconds[picked.id] = 35;
        _includeCooldown = true;
      } else {
        final idx = (seriesIndex ?? 0).clamp(0, _series.length - 1);
        _series[idx].expanded = true;
        _series[idx].exercises.add(_draftFromExercise(picked));
      }
    });
  }

  Future<void> _removeWarmupStage() async {
    final ok = await showHelpyConfirmDialog(
      context,
      title: '¿Eliminar calentamiento?',
      message: 'Se quitarán los ejercicios de esta fase en la rutina.',
      confirmLabel: 'Eliminar',
      destructive: true,
    );
    if (ok != true || !mounted) return;
    setState(() {
      _includeWarmup = false;
      _warmup.clear();
      _warmupSeconds.clear();
    });
  }

  Future<void> _removeCooldownStage() async {
    final ok = await showHelpyConfirmDialog(
      context,
      title: '¿Eliminar estiramiento?',
      message: 'Se quitarán los ejercicios de esta fase en la rutina.',
      confirmLabel: 'Eliminar',
      destructive: true,
    );
    if (ok != true || !mounted) return;
    setState(() {
      _includeCooldown = false;
      _cooldown.clear();
      _cooldownSeconds.clear();
    });
  }

  Future<void> _removeSeries(int index) async {
    if (_series.length <= 1) return;
    final ok = await showHelpyConfirmDialog(
      context,
      title: '¿Eliminar Serie ${index + 1}?',
      message: 'Se quitarán los ejercicios agrupados en esta serie.',
      confirmLabel: 'Eliminar',
      destructive: true,
    );
    if (ok != true || !mounted) return;
    setState(() => _series.removeAt(index));
  }

  Future<void> _importFromPhoto() async {
    if (_importing) return;
    final app = context.read<AppProvider>();
    final choice =
        await showModalBottomSheet<({ImageSource source, _ImportScope scope})>(
          context: context,
          builder: (sheet) {
            var scope = _ImportScope.all;
            return StatefulBuilder(
              builder: (sheetCtx, setModal) {
                final c = HelpyTokens.of(sheetCtx);
                return SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          'Importar desde foto',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: c.ink,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Elige qué fase actualizar con tu foto o captura.',
                          style: TextStyle(fontSize: 13, color: c.inkSoft),
                        ),
                        const SizedBox(height: 12),
                        DropdownButtonFormField<_ImportScope>(
                          initialValue: scope,
                          isExpanded: true,
                          decoration: const InputDecoration(
                            labelText: 'Destino',
                          ),
                          items: const [
                            DropdownMenuItem(
                              value: _ImportScope.all,
                              child: Text('Toda la rutina'),
                            ),
                            DropdownMenuItem(
                              value: _ImportScope.warmup,
                              child: Text('Solo calentamiento'),
                            ),
                            DropdownMenuItem(
                              value: _ImportScope.main,
                              child: Text('Solo bloque principal'),
                            ),
                            DropdownMenuItem(
                              value: _ImportScope.cooldown,
                              child: Text('Solo estiramiento'),
                            ),
                          ],
                          onChanged: (v) {
                            if (v != null) setModal(() => scope = v);
                          },
                        ),
                        const SizedBox(height: 10),
                        ListTile(
                          leading: const Icon(Icons.photo_camera_outlined),
                          title: const Text('Tomar foto'),
                          onTap: () => Navigator.pop(sheet, (
                            source: ImageSource.camera,
                            scope: scope,
                          )),
                        ),
                        ListTile(
                          leading: const Icon(Icons.photo_library_outlined),
                          title: const Text('Elegir de la galería'),
                          onTap: () => Navigator.pop(sheet, (
                            source: ImageSource.gallery,
                            scope: scope,
                          )),
                        ),
                      ],
                    ),
                  ),
                );
              },
            );
          },
        );
    if (choice == null || !mounted) return;
    setState(() => _importing = true);
    try {
      final file = await ImagePicker().pickImage(
        source: choice.source,
        maxWidth: 2200,
        maxHeight: 2200,
        imageQuality: 95,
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
          : (bytes.length >= 12 &&
                bytes[0] == 0x52 &&
                bytes[1] == 0x49 &&
                bytes[2] == 0x46 &&
                bytes[3] == 0x46 &&
                bytes[8] == 0x57 &&
                bytes[9] == 0x45 &&
                bytes[10] == 0x42 &&
                bytes[11] == 0x50)
          ? 'image/webp'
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
                        'Helpy está analizando tu rutina…',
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
      final WorkoutRoutine? detected;
      try {
        detected = await GeminiService.instance.analyzeRoutineFromImage(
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
      if (detected == null) {
        showToast(
          context,
          'No pudimos detectar ejercicios claros en la imagen.',
          error: true,
        );
        return;
      }
      setState(() {
        if (choice.scope == _ImportScope.all) {
          if (_nameCtrl.text.trim().isEmpty) _nameCtrl.text = detected!.name;
          _location = detected!.location;
          _restSeconds = detected.restSeconds.clamp(15, 240);
        }
        if (choice.scope == _ImportScope.all ||
            choice.scope == _ImportScope.warmup) {
          final w = detected!.resolvedWarmup;
          if (w.isNotEmpty) {
            _includeWarmup = true;
            _warmup = List<Exercise>.from(w);
            _warmupSeconds = {for (final ex in w) ex.id: 40};
          }
        }
        if (choice.scope == _ImportScope.all ||
            choice.scope == _ImportScope.main) {
          final mainDrafts = [
            for (final ex in detected!.resolvedExercises)
              () {
                final spec = detected!.specFor(ex.id);
                return _DraftSpec(
                  exercise: ex,
                  reps: spec.reps.clamp(1, 100),
                  loadKg: (spec.loadKg ?? 0).clamp(0, 300),
                  seconds: spec.effectiveSeconds(ex).clamp(10, 300),
                );
              }(),
          ];
          if (mainDrafts.isNotEmpty) {
            _series = [
              _SeriesDraft(
                repeatCount: detected.defaultSets.clamp(1, 4),
                expanded: true,
                exercises: mainDrafts,
              ),
            ];
          }
        }
        if (choice.scope == _ImportScope.all ||
            choice.scope == _ImportScope.cooldown) {
          final cd = detected!.resolvedCooldown;
          if (cd.isNotEmpty) {
            _includeCooldown = true;
            _cooldown = List<Exercise>.from(cd);
            _cooldownSeconds = {for (final ex in cd) ex.id: 35};
          }
        }
      });
      showToast(context, 'Ejercicios importados.');
    } on FormatException catch (e) {
      if (mounted) showToast(context, e.message, error: true);
    } catch (_) {
      if (mounted) {
        showToast(context, 'No se pudo importar la foto.', error: true);
      }
    } finally {
      if (mounted) setState(() => _importing = false);
    }
  }

  Future<void> _save() async {
    if (_saving) return;
    final name = _nameCtrl.text.trim();
    if (name.isEmpty) {
      showToast(context, 'Escribe un nombre para la rutina.', error: true);
      return;
    }
    final nonEmptySeries = _series
        .where((s) => s.exercises.isNotEmpty)
        .toList();
    if (nonEmptySeries.isEmpty) {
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
      final groups = [
        for (final g in nonEmptySeries)
          RoutineSeriesGroup(
            repeatCount: g.repeatCount.clamp(1, 4),
            exercises: [
              for (final s in g.exercises)
                RoutineExerciseSpec(
                  exerciseId: s.exercise.id,
                  sets: g.repeatCount.clamp(1, 4),
                  reps: s.exercise.isTimed ? s.seconds : s.reps,
                  loadKg: s.exercise.isTimed || s.loadKg <= 0 ? null : s.loadKg,
                  durationSeconds: s.exercise.isTimed ? s.seconds : null,
                ),
            ],
          ),
      ];
      final flatIds = <String>[];
      final flatSpecs = <RoutineExerciseSpec>[];
      final seen = <String>{};
      for (final g in groups) {
        for (final spec in g.exercises) {
          if (seen.add(spec.exerciseId)) {
            flatIds.add(spec.exerciseId);
            flatSpecs.add(spec);
          }
        }
      }
      final firstSpec = flatSpecs.first;
      final maxRepeat = groups
          .map((g) => g.repeatCount)
          .reduce((a, b) => a > b ? a : b);

      final routine = WorkoutRoutine(
        id: (editing != null && !widget.saveAsNewCopy && !editing.isBuiltIn)
            ? editing.id
            : null,
        name: name.length > 60 ? name.substring(0, 60).trim() : name,
        location: _location,
        objective: editing?.objective ?? 'Plan personalizado',
        level: editing?.level ?? 'Personal',
        defaultSets: maxRepeat,
        defaultReps: firstSpec.reps,
        restSeconds: _restSeconds,
        warmupIds: _includeWarmup && _warmup.isNotEmpty
            ? [for (final ex in _warmup) ex.id]
            : const ['__none__'],
        warmupSeconds: {
          for (final ex in _warmup)
            ex.id: (_warmupSeconds[ex.id] ?? 40).clamp(15, 180),
        },
        exerciseIds: flatIds,
        exerciseSpecs: flatSpecs,
        seriesGroups: groups,
        cooldownIds: _includeCooldown && _cooldown.isNotEmpty
            ? [for (final ex in _cooldown) ex.id]
            : const ['__none__'],
        cooldownSeconds: {
          for (final ex in _cooldown)
            ex.id: (_cooldownSeconds[ex.id] ?? 35).clamp(15, 180),
        },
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
      appBar: AppBar(
        title: Text(title),
        actions: [
          IconButton(
            tooltip: 'Importar desde foto',
            onPressed: _importing ? null : _importFromPhoto,
            icon: const Icon(Icons.add_a_photo_outlined),
          ),
          const SizedBox(width: 4),
        ],
      ),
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
                                  'Descanso entre series',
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
                    const SizedBox(height: 20),
                    Text(
                      'Estructura de la rutina',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: c.ink,
                      ),
                    ),
                    const SizedBox(height: 10),
                    // 1. Calentamiento Card
                    if (_includeWarmup)
                      AppCard(
                        color: c.surface,
                        borderColor: c.lime.withValues(alpha: 0.45),
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _StageSectionHeader(
                              icon: Icons.wb_sunny_outlined,
                              iconColor: c.lime,
                              title: 'Calentamiento',
                              subtitle: 'Activación articular y pulso',
                              onAdd: () => _pickExercise('warmup'),
                              onRemoveStage: _removeWarmupStage,
                            ),
                            const SizedBox(height: 10),
                            if (_warmup.isEmpty)
                              _EmptyStageBox(
                                label:
                                    'Agrega movimientos de movilidad o activación',
                                onTap: () => _pickExercise('warmup'),
                              )
                            else
                              for (final (i, ex) in _warmup.indexed) ...[
                                if (i > 0) const SizedBox(height: 8),
                                _TimedStageRow(
                                  exercise: ex,
                                  seconds: (_warmupSeconds[ex.id] ?? 40).clamp(
                                    15,
                                    180,
                                  ),
                                  onChanged: (sec) => setState(
                                    () => _warmupSeconds[ex.id] = sec,
                                  ),
                                  onRemove: () => setState(() {
                                    _warmupSeconds.remove(ex.id);
                                    _warmup.removeAt(i);
                                  }),
                                ),
                              ],
                          ],
                        ),
                      )
                    else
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
                                color: c.lime,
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
                    const SizedBox(height: 14),
                    // 2. Bloque principal grouped into collapsible Serie N cards
                    AppCard(
                      color: c.surface,
                      borderColor: c.accent.withValues(alpha: 0.32),
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 32,
                                height: 32,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: c.accent.withValues(alpha: 0.12),
                                  borderRadius: BorderRadius.circular(9),
                                ),
                                child: Icon(
                                  Icons.fitness_center_rounded,
                                  size: 17,
                                  color: c.accent,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Bloque principal',
                                      style: TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w800,
                                        color: c.ink,
                                      ),
                                    ),
                                    Text(
                                      '${_series.length} ${_series.length == 1 ? 'serie' : 'series'} · organiza por rondas',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: c.inkSoft,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          for (final (si, group) in _series.indexed) ...[
                            Container(
                              decoration: BoxDecoration(
                                color: c.tint,
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(color: c.border),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  InkWell(
                                    borderRadius: BorderRadius.circular(16),
                                    onTap: () => setState(
                                      () => group.expanded = !group.expanded,
                                    ),
                                    child: Padding(
                                      padding: const EdgeInsets.fromLTRB(
                                        14,
                                        10,
                                        8,
                                        10,
                                      ),
                                      child: Row(
                                        children: [
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  'Serie ${si + 1}',
                                                  style: TextStyle(
                                                    fontSize: 14.5,
                                                    fontWeight: FontWeight.w800,
                                                    color: c.ink,
                                                  ),
                                                ),
                                                Text(
                                                  '${group.exercises.length} ejercicios · ×${group.repeatCount}',
                                                  style: TextStyle(
                                                    fontSize: 12,
                                                    color: c.inkSoft,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                          _RepeatChipStepper(
                                            count: group.repeatCount,
                                            onChanged: (next) => setState(
                                              () => group.repeatCount = next,
                                            ),
                                          ),
                                          if (_series.length > 1)
                                            IconButton(
                                              tooltip: 'Eliminar serie',
                                              visualDensity:
                                                  VisualDensity.compact,
                                              onPressed: () =>
                                                  _removeSeries(si),
                                              icon: Icon(
                                                Icons.delete_outline_rounded,
                                                size: 18,
                                                color: c.danger,
                                              ),
                                            ),
                                          Icon(
                                            group.expanded
                                                ? Icons.expand_less_rounded
                                                : Icons.expand_more_rounded,
                                            color: c.inkSoft,
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                  AnimatedCrossFade(
                                    duration: const Duration(milliseconds: 220),
                                    crossFadeState: group.expanded
                                        ? CrossFadeState.showFirst
                                        : CrossFadeState.showSecond,
                                    firstChild: Padding(
                                      padding: const EdgeInsets.fromLTRB(
                                        10,
                                        0,
                                        10,
                                        10,
                                      ),
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.stretch,
                                        children: [
                                          if (group.exercises.isEmpty)
                                            _EmptyStageBox(
                                              label:
                                                  'Añade ejercicios a Serie ${si + 1}',
                                              onTap: () => _pickExercise(
                                                'main',
                                                seriesIndex: si,
                                              ),
                                            )
                                          else
                                            for (final (ei, spec)
                                                in group.exercises.indexed) ...[
                                              if (ei > 0)
                                                const SizedBox(height: 8),
                                              _SeriesExerciseCard(
                                                spec: spec,
                                                canMoveUp: ei > 0,
                                                onMoveUp: () => setState(() {
                                                  final item = group.exercises
                                                      .removeAt(ei);
                                                  group.exercises.insert(
                                                    ei - 1,
                                                    item,
                                                  );
                                                }),
                                                onRemove: () => setState(
                                                  () => group.exercises
                                                      .removeAt(ei),
                                                ),
                                                onChanged: () =>
                                                    setState(() {}),
                                              ),
                                            ],
                                          const SizedBox(height: 8),
                                          OutlinedButton.icon(
                                            onPressed: () => _pickExercise(
                                              'main',
                                              seriesIndex: si,
                                            ),
                                            style: OutlinedButton.styleFrom(
                                              minimumSize: const Size(0, 40),
                                              backgroundColor: c.surface,
                                            ),
                                            icon: const Icon(
                                              Icons.add_rounded,
                                              size: 17,
                                            ),
                                            label: const Text(
                                              'Añadir ejercicio',
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    secondChild: const SizedBox.shrink(),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 10),
                          ],
                          OutlinedButton.icon(
                            onPressed: () => setState(() {
                              _series.add(
                                _SeriesDraft(
                                  repeatCount: 1,
                                  expanded: true,
                                  exercises: [],
                                ),
                              );
                            }),
                            style: OutlinedButton.styleFrom(
                              minimumSize: const Size(0, 44),
                            ),
                            icon: const Icon(Icons.layers_outlined, size: 18),
                            label: const Text('Añadir serie'),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    // 3. Estiramiento Card
                    if (_includeCooldown)
                      AppCard(
                        color: c.surface,
                        borderColor: c.water.withValues(alpha: 0.45),
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _StageSectionHeader(
                              icon: Icons.self_improvement_rounded,
                              iconColor: c.water,
                              title: 'Estiramiento',
                              subtitle: 'Descarga muscular y postura',
                              onAdd: () => _pickExercise('cooldown'),
                              onRemoveStage: _removeCooldownStage,
                            ),
                            const SizedBox(height: 10),
                            if (_cooldown.isEmpty)
                              _EmptyStageBox(
                                label:
                                    'Agrega estiramientos de vuelta a la calma',
                                onTap: () => _pickExercise('cooldown'),
                              )
                            else
                              for (final (i, ex) in _cooldown.indexed) ...[
                                if (i > 0) const SizedBox(height: 8),
                                _TimedStageRow(
                                  exercise: ex,
                                  seconds: (_cooldownSeconds[ex.id] ?? 35)
                                      .clamp(15, 180),
                                  onChanged: (sec) => setState(
                                    () => _cooldownSeconds[ex.id] = sec,
                                  ),
                                  onRemove: () => setState(() {
                                    _cooldownSeconds.remove(ex.id);
                                    _cooldown.removeAt(i);
                                  }),
                                ),
                              ],
                          ],
                        ),
                      )
                    else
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
                                color: c.water,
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
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.onAdd,
    this.onRemoveStage,
  });

  final IconData icon;
  final Color iconColor;
  final String title;
  final String subtitle;
  final VoidCallback onAdd;
  final VoidCallback? onRemoveStage;

  @override
  Widget build(BuildContext context) {
    final c = HelpyTokens.of(context);
    return Row(
      children: [
        Container(
          width: 32,
          height: 32,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: iconColor.withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(9),
          ),
          child: Icon(icon, size: 17, color: iconColor),
        ),
        const SizedBox(width: 10),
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
        IconButton(
          tooltip: 'Añadir ejercicio',
          onPressed: onAdd,
          icon: Icon(Icons.add_circle_outline_rounded, color: c.accent),
        ),
        if (onRemoveStage != null)
          IconButton(
            tooltip: 'Eliminar fase',
            onPressed: onRemoveStage,
            icon: Icon(Icons.delete_outline_rounded, color: c.danger),
          ),
      ],
    );
  }
}

class _TimedStageRow extends StatelessWidget {
  const _TimedStageRow({
    required this.exercise,
    required this.seconds,
    required this.onChanged,
    required this.onRemove,
  });

  final Exercise exercise;
  final int seconds;
  final ValueChanged<int> onChanged;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final c = HelpyTokens.of(context);
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 8, 10),
      decoration: BoxDecoration(
        color: c.tint,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: c.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  exercise.name,
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 13.5,
                    color: c.ink,
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Quitar',
                visualDensity: VisualDensity.compact,
                icon: Icon(Icons.close_rounded, size: 18, color: c.inkSoft),
                onPressed: onRemove,
              ),
            ],
          ),
          const SizedBox(height: 6),
          Align(
            alignment: Alignment.centerLeft,
            child: _LabeledCompactStepper(
              label: 'Duración',
              value: '$seconds s',
              onMinus: seconds <= 15
                  ? null
                  : () => onChanged((seconds - 5).clamp(15, 180)),
              onPlus: seconds >= 180
                  ? null
                  : () => onChanged((seconds + 5).clamp(15, 180)),
            ),
          ),
        ],
      ),
    );
  }
}

class _SeriesExerciseCard extends StatelessWidget {
  const _SeriesExerciseCard({
    required this.spec,
    required this.canMoveUp,
    required this.onMoveUp,
    required this.onRemove,
    required this.onChanged,
  });

  final _DraftSpec spec;
  final bool canMoveUp;
  final VoidCallback onMoveUp;
  final VoidCallback onRemove;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    final c = HelpyTokens.of(context);
    return AppCard(
      padding: const EdgeInsets.fromLTRB(12, 10, 8, 12),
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
                      spec.exercise.name,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: c.ink,
                      ),
                    ),
                    Text(
                      '${spec.exercise.primary.label} · ${spec.exercise.equipment}',
                      style: TextStyle(fontSize: 11.5, color: c.inkSoft),
                    ),
                  ],
                ),
              ),
              if (canMoveUp)
                IconButton(
                  tooltip: 'Subir',
                  visualDensity: VisualDensity.compact,
                  icon: const Icon(Icons.arrow_upward_rounded, size: 17),
                  onPressed: onMoveUp,
                ),
              IconButton(
                tooltip: 'Quitar',
                visualDensity: VisualDensity.compact,
                icon: Icon(
                  Icons.delete_outline_rounded,
                  size: 18,
                  color: c.danger,
                ),
                onPressed: onRemove,
              ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              if (spec.exercise.isTimed)
                _LabeledCompactStepper(
                  label: 'Tiempo',
                  value: '${spec.seconds} s',
                  onMinus: spec.seconds <= 10
                      ? null
                      : () {
                          spec.seconds = (spec.seconds - 5).clamp(10, 300);
                          onChanged();
                        },
                  onPlus: spec.seconds >= 300
                      ? null
                      : () {
                          spec.seconds = (spec.seconds + 5).clamp(10, 300);
                          onChanged();
                        },
                )
              else ...[
                _LabeledCompactStepper(
                  label: 'Reps',
                  value: '${spec.reps}',
                  onMinus: spec.reps <= 1
                      ? null
                      : () {
                          spec.reps--;
                          onChanged();
                        },
                  onPlus: spec.reps >= 60
                      ? null
                      : () {
                          spec.reps++;
                          onChanged();
                        },
                ),
                _LabeledCompactStepper(
                  label: 'Carga',
                  value: spec.loadKg <= 0
                      ? 'Corporal'
                      : '${formatTrainingLoad(spec.loadKg)} kg',
                  onMinus: spec.loadKg <= 0
                      ? null
                      : () {
                          spec.loadKg = (spec.loadKg - 2.5).clamp(0, 300);
                          onChanged();
                        },
                  onPlus: spec.loadKg >= 300
                      ? null
                      : () {
                          spec.loadKg = (spec.loadKg + 2.5).clamp(0, 300);
                          onChanged();
                        },
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _RepeatChipStepper extends StatelessWidget {
  const _RepeatChipStepper({required this.count, required this.onChanged});

  final int count;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = HelpyTokens.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: c.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          InkWell(
            onTap: count <= 1 ? null : () => onChanged(count - 1),
            child: Padding(
              padding: const EdgeInsets.all(4),
              child: Icon(
                Icons.remove_rounded,
                size: 15,
                color: count <= 1 ? c.inkFaint : c.ink,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Text(
              '×$count',
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w800,
                color: c.accent,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
          InkWell(
            onTap: count >= 4 ? null : () => onChanged(count + 1),
            child: Padding(
              padding: const EdgeInsets.all(4),
              child: Icon(
                Icons.add_rounded,
                size: 15,
                color: count >= 4 ? c.inkFaint : c.ink,
              ),
            ),
          ),
        ],
      ),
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
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
        decoration: BoxDecoration(
          color: c.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: c.border),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.add_circle_outline_rounded, size: 18, color: c.accent),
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
