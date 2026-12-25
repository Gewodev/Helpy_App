import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:wakelock_plus/wakelock_plus.dart';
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
    this.initialSpecs = const [],
    this.routineName,
    this.defaultSets = 3,
    this.defaultReps = 10,
    this.defaultLoadKg = 0.0,
  });

  final List<Exercise> initialExercises;
  final List<RoutineExerciseSpec> initialSpecs;
  final String? routineName;
  final int defaultSets;
  final int defaultReps;
  final double defaultLoadKg;

  @override
  State<WorkoutScreen> createState() => _WorkoutScreenState();
}

class _WorkoutScreenState extends State<WorkoutScreen> {
  final _form = GlobalKey<FormState>();
  final _entries = <_ExerciseDraft>[];
  final _pageCtrl = PageController();
  int _currentPage = 0;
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
    final spec = widget.initialSpecs
        .where((s) => s.exerciseId == exercise.id)
        .firstOrNull;
    return _ExerciseDraft(
      exercise,
      previous,
      best1Rm,
      spec: spec,
      defaultSets: widget.defaultSets,
      defaultReps: widget.defaultReps,
      defaultLoadKg: widget.defaultLoadKg,
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _restTimer?.cancel();
    _pageCtrl.dispose();
    for (final entry in _entries) {
      entry.dispose();
    }
    super.dispose();
  }

  void _goToPage(int index) {
    if (_entries.isEmpty) return;
    final clamped = index.clamp(0, _entries.length - 1);
    setState(() => _currentPage = clamped);
    if (_pageCtrl.hasClients) {
      _pageCtrl.animateToPage(
        clamped,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
      );
    }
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
    if (_entries.length > 1) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _goToPage(_entries.length - 1);
      });
    }
  }

  void _remove(_ExerciseDraft entry, _SetDraft row) {
    setState(() {
      entry.rows.remove(row);
      if (entry.rows.isEmpty) _entries.remove(entry);
      if (_currentPage >= _entries.length && _entries.isNotEmpty) {
        _currentPage = _entries.length - 1;
      } else if (_entries.isEmpty) {
        _currentPage = 0;
      }
    });
    if (_pageCtrl.hasClients && _entries.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _pageCtrl.hasClients) {
          _pageCtrl.jumpToPage(_currentPage.clamp(0, _entries.length - 1));
        }
      });
    }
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
    final discard = await showHelpyConfirmDialog(
      context,
      title: '¿Descartar la sesión?',
      message: 'Las series de esta sesión aún no se han guardado.',
      confirmLabel: 'Descartar',
      cancelLabel: 'Seguir entrenando',
      destructive: true,
      icon: Icons.warning_amber_rounded,
    );
    if (!mounted) return;
    _discarding = false;
    if (discard == true) Navigator.pop(context);
  }

  Future<void> _save() async {
    if (_saving || _entries.isEmpty) return;
    final setsToSave = <TrainingSet>[];
    final finished = DateTime.now();
    for (var entryIdx = 0; entryIdx < _entries.length; entryIdx++) {
      final entry = _entries[entryIdx];
      final maxCount = entry.exercise.isTimed ? 600 : 100;
      for (var rowIdx = 0; rowIdx < entry.rows.length; rowIdx++) {
        final row = entry.rows[rowIdx];
        final kg = row.kg;
        final count = row.count;
        if (kg == null ||
            !kg.isFinite ||
            kg < 0 ||
            kg > 300 ||
            count == null ||
            count < 1 ||
            count > maxCount) {
          if (_entries.length > 1 && _currentPage != entryIdx) {
            _goToPage(entryIdx);
          }
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) _form.currentState?.validate();
          });
          showToast(
            context,
            'Revisa ${entry.exercise.name} · Serie ${rowIdx + 1}',
            error: true,
          );
          return;
        }
        setsToSave.add(
          TrainingSet(
            exerciseId: entry.exercise.id,
            load: kg,
            reps: count,
            date: finished,
            sessionId: _started.microsecondsSinceEpoch,
          ),
        );
      }
    }
    if (setsToSave.isEmpty) return;
    FocusScope.of(context).unfocus();
    setState(() => _saving = true);
    try {
      await context.read<AppProvider>().addTrainingSession(setsToSave);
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
              child: _entries.length > 1
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Padding(
                          padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              if (_seconds > 0) ...[
                                _buildRestBanner(c, rest),
                                const SizedBox(height: 10),
                              ],
                              _buildLiveSummaryPill(c),
                              const SizedBox(height: 10),
                              SizedBox(
                                height: 38,
                                child: ListView.separated(
                                  scrollDirection: Axis.horizontal,
                                  itemCount: _entries.length,
                                  separatorBuilder: (_, _) =>
                                      const SizedBox(width: 8),
                                  itemBuilder: (_, idx) {
                                    final entry = _entries[idx];
                                    final selected = idx == _currentPage;
                                    final allDone =
                                        entry.rows.isNotEmpty &&
                                        entry.rows.every((r) => r.done);
                                    return Material(
                                      color: selected
                                          ? c.accent
                                          : (allDone
                                                ? c.success.withValues(
                                                    alpha: 0.14,
                                                  )
                                                : c.surface),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(12),
                                        side: BorderSide(
                                          color: selected
                                              ? c.accent
                                              : (allDone
                                                    ? c.success.withValues(
                                                        alpha: 0.45,
                                                      )
                                                    : c.border),
                                        ),
                                      ),
                                      clipBehavior: Clip.antiAlias,
                                      child: InkWell(
                                        onTap: () => _goToPage(idx),
                                        child: Padding(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 13,
                                          ),
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Text(
                                                '${idx + 1}',
                                                style: TextStyle(
                                                  fontFamily: 'Inter',
                                                  fontSize: 13,
                                                  fontWeight: FontWeight.w800,
                                                  color: selected
                                                      ? c.onAccent
                                                      : (allDone
                                                            ? c.success
                                                            : c.ink),
                                                  fontFeatures: const [
                                                    FontFeature.tabularFigures(),
                                                  ],
                                                ),
                                              ),
                                              if (allDone) ...[
                                                const SizedBox(width: 4),
                                                Icon(
                                                  Icons.check_rounded,
                                                  size: 14,
                                                  color: selected
                                                      ? c.onAccent
                                                      : c.success,
                                                ),
                                              ],
                                            ],
                                          ),
                                        ),
                                      ),
                                    );
                                  },
                                ),
                              ),
                              const SizedBox(height: 8),
                            ],
                          ),
                        ),
                        Expanded(
                          child: PageView.builder(
                            controller: _pageCtrl,
                            itemCount: _entries.length,
                            onPageChanged: (idx) =>
                                setState(() => _currentPage = idx),
                            itemBuilder: (_, idx) {
                              final entry = _entries[idx];
                              return SingleChildScrollView(
                                keyboardDismissBehavior:
                                    ScrollViewKeyboardDismissBehavior.onDrag,
                                padding: const EdgeInsets.fromLTRB(
                                  20,
                                  4,
                                  20,
                                  16,
                                ),
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    _ExerciseBlock(
                                      key: ObjectKey(entry),
                                      entry: entry,
                                      saving: _saving,
                                      onAdd: () =>
                                          setState(() => entry.addRow()),
                                      onRemove: (row) => _remove(entry, row),
                                      onToggleDone: _toggleSetDone,
                                      onValueChanged: () => setState(() {}),
                                    ),
                                    const SizedBox(height: 12),
                                    OutlinedButton.icon(
                                      onPressed:
                                          _saving || _entries.length >= 12
                                          ? null
                                          : _pickExercise,
                                      icon: const Icon(Icons.add_rounded),
                                      label: const Text('Añadir ejercicio'),
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                        ),
                        DecoratedBox(
                          decoration: BoxDecoration(
                            color: c.surface,
                            border: Border(top: BorderSide(color: c.border)),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(20, 10, 20, 14),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: OutlinedButton.icon(
                                        onPressed: _currentPage <= 0
                                            ? null
                                            : () => _goToPage(_currentPage - 1),
                                        icon: const Icon(
                                          Icons.chevron_left_rounded,
                                          size: 18,
                                        ),
                                        label: const FitLabel('Anterior'),
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: OutlinedButton.icon(
                                        onPressed:
                                            _currentPage >= _entries.length - 1
                                            ? null
                                            : () => _goToPage(_currentPage + 1),
                                        iconAlignment: IconAlignment.end,
                                        icon: const Icon(
                                          Icons.chevron_right_rounded,
                                          size: 18,
                                        ),
                                        label: const FitLabel('Siguiente'),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                FilledButton(
                                  onPressed: _saving ? null : _save,
                                  child: Text(
                                    _saving ? 'Guardando…' : 'Guardar sesión',
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    )
                  : SingleChildScrollView(
                      keyboardDismissBehavior:
                          ScrollViewKeyboardDismissBehavior.onDrag,
                      padding: const EdgeInsets.fromLTRB(20, 10, 20, 28),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (_seconds > 0) ...[
                            _buildRestBanner(c, rest),
                            const SizedBox(height: 14),
                          ],
                          if (_entries.isEmpty) ...[
                            const PageTitle(
                              'Tu rutina',
                              subtitle:
                                  'Elige el primer ejercicio de esta sesión.',
                            ),
                            const SizedBox(height: 20),
                          ] else ...[
                            _buildLiveSummaryPill(c),
                            const SizedBox(height: 12),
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
                              child: Text(
                                _saving ? 'Guardando…' : 'Guardar sesión',
                              ),
                            ),
                          ],
                          if (_entries.isEmpty) ...[
                            const SizedBox(height: 14),
                            Text(
                              'Consejo: al marcar una serie se inicia automáticamente el temporizador de descanso.',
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

  Widget _buildLiveSummaryPill(HelpyTokens c) {
    var totalSets = 0;
    var doneSets = 0;
    var liveVolume = 0.0;
    for (final e in _entries) {
      for (final r in e.rows) {
        totalSets++;
        if (r.done) doneSets++;
        final kg = r.kg;
        final reps = r.count;
        if (!e.exercise.usesAssistance && kg != null && reps != null) {
          liveVolume += kg * reps;
        }
      }
    }
    return AppCard(
      color: c.tint,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: Wrap(
        spacing: 14,
        runSpacing: 6,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          PillBadge(
            label: '$doneSets/$totalSets series',
            background: c.surface,
            borderColor: c.border,
          ),
          Text(
            'Volumen: ${liveVolume.round()} kg',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: c.accent,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRestBanner(HelpyTokens c, String rest) {
    return BezelCard(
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
              Icon(Icons.timer_outlined, color: c.lime, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Descanso · $rest',
                  style: TextStyle(
                    color: c.ink,
                    fontWeight: FontWeight.w800,
                    fontSize: 16,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
              TextButton(
                onPressed: () => _adjustRest(-15),
                style: TextButton.styleFrom(
                  foregroundColor: c.lime,
                  minimumSize: const Size(44, 34),
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                ),
                child: const Text('-15s'),
              ),
              TextButton(
                onPressed: () => _adjustRest(15),
                style: TextButton.styleFrom(
                  foregroundColor: c.lime,
                  minimumSize: const Size(44, 34),
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                ),
                child: const Text('+15s'),
              ),
              TextButton(
                onPressed: _stopRest,
                style: TextButton.styleFrom(
                  foregroundColor: c.ink,
                  minimumSize: const Size(48, 34),
                  padding: const EdgeInsets.symmetric(horizontal: 6),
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
                  : (_seconds / _restPresetSeconds).clamp(0.0, 1.0),
              minHeight: 4.5,
              backgroundColor: c.tint,
              valueColor: AlwaysStoppedAnimation<Color>(c.lime),
            ),
          ),
        ],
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
          const SizedBox(height: 10),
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
                final maxCount = entry.exercise.isTimed ? 600 : 100;
                return Container(
                  key: ObjectKey(row),
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.fromLTRB(12, 10, 10, 12),
                  decoration: BoxDecoration(
                    color: row.done ? c.tint : c.canvas.withValues(alpha: 0.7),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: row.done ? c.success : c.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: row.done
                                  ? c.success.withValues(alpha: 0.14)
                                  : c.tint,
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(
                                color: row.done
                                    ? c.success.withValues(alpha: 0.45)
                                    : c.border,
                              ),
                            ),
                            child: Text(
                              'Serie ${index + 1}',
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                                color: row.done ? c.success : c.accent,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          if (index < entry.previous.length)
                            Expanded(
                              child: Text(
                                'Previa · ${formatTrainingLoad(entry.previous[index].load)} kg × ${entry.previous[index].reps}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 11.5,
                                  color: c.inkSoft,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                              ),
                            )
                          else
                            const Spacer(),
                          if (isPr) ...[
                            PillBadge(
                              label: 'PR',
                              background: c.accent,
                              foreground: c.onAccent,
                              borderColor: c.border,
                            ),
                            const SizedBox(width: 4),
                          ],
                          IconButton(
                            tooltip: 'Completar serie ${index + 1}',
                            onPressed: saving ? null : () => onToggleDone(row),
                            style: IconButton.styleFrom(
                              backgroundColor: row.done ? c.success : c.surface,
                              foregroundColor: row.done
                                  ? contrastOnColor(c.success)
                                  : c.accent,
                              minimumSize: const Size.square(34),
                              padding: EdgeInsets.zero,
                              side: BorderSide(
                                color: row.done ? c.success : c.border,
                              ),
                            ),
                            icon: const Icon(Icons.check_rounded, size: 17),
                          ),
                          const SizedBox(width: 2),
                          IconButton(
                            tooltip: 'Quitar serie ${index + 1}',
                            onPressed: saving ? null : () => onRemove(row),
                            style: IconButton.styleFrom(
                              minimumSize: const Size.square(32),
                              padding: EdgeInsets.zero,
                            ),
                            icon: Icon(
                              Icons.close_rounded,
                              size: 17,
                              color: c.inkFaint,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: TextFormField(
                              enabled: !saving,
                              controller: row.weight,
                              onChanged: (_) => onValueChanged(),
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                    decimal: true,
                                  ),
                              decoration: InputDecoration(
                                labelText: entry.exercise.usesAssistance
                                    ? 'Asistencia (kg)'
                                    : 'Carga (kg)',
                                isDense: true,
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 12,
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
                          const SizedBox(width: 10),
                          Expanded(
                            child: TextFormField(
                              enabled: !saving,
                              controller: row.reps,
                              onChanged: (_) => onValueChanged(),
                              keyboardType: TextInputType.number,
                              decoration: InputDecoration(
                                labelText: entry.exercise.isTimed
                                    ? 'Seg.'
                                    : 'Reps',
                                isDense: true,
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 12,
                                ),
                                errorMaxLines: 2,
                              ),
                              validator: (_) =>
                                  row.count == null ||
                                      row.count! < 1 ||
                                      row.count! > maxCount
                                  ? (entry.exercise.isTimed
                                        ? '1–600 s'
                                        : '1–100 rep.')
                                  : null,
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
  _ExerciseDraft(
    this.exercise,
    this.previous,
    this.previousBest1Rm, {
    this.spec,
    this.defaultSets = 3,
    this.defaultReps = 10,
    this.defaultLoadKg = 0.0,
  }) {
    final targetSets = (spec?.sets ?? defaultSets).clamp(1, 8);
    for (var i = 0; i < targetSets; i++) {
      addRow();
    }
  }

  final Exercise exercise;
  final List<TrainingSet> previous;
  final double previousBest1Rm;
  final RoutineExerciseSpec? spec;
  final int defaultSets;
  final int defaultReps;
  final double defaultLoadKg;
  final rows = <_SetDraft>[];

  void addRow() {
    final index = rows.length;
    final last = rows.lastOrNull;
    final prior = index < previous.length ? previous[index] : null;
    final fallbackLoad = exercise.usesBodyweight ? 0.0 : defaultLoadKg;
    final specLoad = spec?.loadKg ?? fallbackLoad;
    final specReps = spec == null
        ? (exercise.isTimed ? exercise.defaultHoldSeconds : defaultReps)
        : (exercise.isTimed ? spec!.effectiveSeconds(exercise) : spec!.reps);
    rows.add(
      _SetDraft(
        weight: prior != null
            ? formatTrainingLoad(prior.load)
            : (last?.weight.text ?? formatTrainingLoad(specLoad)),
        reps: prior != null
            ? '${prior.reps}'
            : (last?.reps.text ?? '$specReps'),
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

enum GuidedStage { countdown, warmup, prep, exercise, rest, cooldown, summary }

enum _ExitChoice { resume, later, cancel }

class LoggedSetDraft {
  LoggedSetDraft({
    required this.exercise,
    required this.loadKg,
    required this.reps,
    required this.date,
    required this.sessionId,
    this.roundIndex = 1,
  });

  final Exercise exercise;
  double loadKg;
  int reps;
  final DateTime date;
  final int sessionId;
  final int roundIndex;
}

class GuidedWorkoutScreen extends StatefulWidget {
  const GuidedWorkoutScreen({
    super.key,
    required this.routineName,
    required this.exercises,
    this.warmupExercises = const [],
    this.cooldownExercises = const [],
    this.warmupSeconds = const {},
    this.cooldownSeconds = const {},
    this.seriesGroups = const [],
    this.exerciseSpecs = const [],
    this.targetSets = 3,
    this.targetReps = 10,
    this.defaultLoadKg = 0.0,
    this.restSeconds = 60,
    this.showCountdown = true,
    this.draft,
  });

  /// Reabre un entrenamiento guardado. Devuelve null si el borrador no sirve
  /// (dañado o con ejercicios que ya no están en el catálogo).
  static GuidedWorkoutScreen? fromDraft(String? raw) {
    if (raw == null || raw.isEmpty) return null;
    try {
      final d = jsonDecode(raw) as Map<String, dynamic>;
      List<Exercise> list(String key) => [
        for (final id in d[key] as List) exerciseById[id as String]!,
      ];
      Map<String, int> seconds(String key) =>
          Map<String, int>.from(d[key] as Map);
      for (final s in d['logged'] as List) {
        exerciseById[(s as Map)['id']]!;
      }
      return GuidedWorkoutScreen(
        routineName: d['name'] as String,
        exercises: list('exercises'),
        warmupExercises: list('warmups'),
        cooldownExercises: list('cooldowns'),
        warmupSeconds: seconds('warmupSeconds'),
        cooldownSeconds: seconds('cooldownSeconds'),
        seriesGroups: [
          for (final g in d['groups'] as List)
            RoutineSeriesGroup.fromJson(Map<String, dynamic>.from(g as Map)),
        ],
        exerciseSpecs: [
          for (final s in d['specs'] as List)
            RoutineExerciseSpec.fromJson(Map<String, dynamic>.from(s as Map)),
        ],
        targetSets: d['targetSets'] as int,
        targetReps: d['targetReps'] as int,
        defaultLoadKg: (d['defaultLoadKg'] as num).toDouble(),
        restSeconds: d['restSeconds'] as int,
        draft: d,
      );
    } catch (_) {
      return null;
    }
  }

  final String routineName;
  final List<Exercise> exercises;
  final List<Exercise> warmupExercises;
  final List<Exercise> cooldownExercises;
  final Map<String, int> warmupSeconds;
  final Map<String, int> cooldownSeconds;
  final List<RoutineSeriesGroup> seriesGroups;
  final List<RoutineExerciseSpec> exerciseSpecs;
  final int targetSets;
  final int targetReps;
  final double defaultLoadKg;
  final int restSeconds;
  final bool showCountdown;
  final Map<String, dynamic>? draft;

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
  late final int _sessionId;
  Future<void> Function(String)? _writeDraft;
  int? _draftStamp;
  bool _draftClosed = false;
  final _loggedSets = <LoggedSetDraft>[];
  Timer? _timer;
  bool _saving = false;
  bool _allowPop = false;
  bool _exitPromptOpen = false;
  bool _countdownChecked = false;
  late final AppLifecycleListener _lifecycle;
  GuidedStage _stage = GuidedStage.countdown;
  int _countdownValue = 5;
  int _phaseIndex = 0;
  int _exerciseIndex = 0;
  int _pendingExerciseIndex = 0;
  int _planIndex = 0;
  int _pendingPlanIndex = 0;
  int _pendingPhaseIndex = 0;
  GuidedStage _prepTargetStage = GuidedStage.exercise;
  bool _restLeadsToCooldown = false;
  int _setIndex = 1;
  int _secondsLeft = 40;
  int _totalStageSeconds = 40;
  int _exerciseSeconds = 0;
  int _targetExerciseSeconds = 40;
  bool _paused = false;
  DateTime? _pausedAt;
  Duration _accumulatedPause = Duration.zero;
  bool _finishedEarly = false;
  bool _completedWarmup = false;
  final Map<String, int> _completedWarmupDurations = {};
  double _loadKg = 0.0;
  int _reps = 10;

  late final List<
    ({
      Exercise exercise,
      RoutineExerciseSpec spec,
      int seriesNumber,
      int repeatIndex,
      int repeatTotal,
      int exIndexInGroup,
      int groupLen,
    })
  >
  _seriesPlan = [
    for (final (gi, group) in widget.seriesGroups.indexed)
      for (var rep = 1; rep <= group.repeatCount.clamp(1, 6); rep++)
        for (final (ei, spec) in group.exercises.indexed)
          if (exerciseById[spec.exerciseId] case final ex?)
            (
              exercise: ex,
              spec: spec,
              seriesNumber: gi + 1,
              repeatIndex: rep,
              repeatTotal: group.repeatCount.clamp(1, 6),
              exIndexInGroup: ei,
              groupLen: group.exercises.length,
            ),
  ];

  bool get _hasSeriesPlan => _seriesPlan.isNotEmpty;

  Exercise get _activeExercise => _hasSeriesPlan
      ? _seriesPlan[_planIndex.clamp(0, _seriesPlan.length - 1)].exercise
      : (widget.exercises.isNotEmpty
            ? widget.exercises[_exerciseIndex]
            : exercises.first);

  int _warmupDurationFor(Exercise ex) =>
      (widget.warmupSeconds[ex.id] ?? 40).clamp(15, 180);

  int _cooldownDurationFor(Exercise ex) =>
      (widget.cooldownSeconds[ex.id] ?? 35).clamp(15, 180);

  void _setPaused(bool next) {
    if (_paused == next) return;
    if (next) {
      _pausedAt = DateTime.now();
    } else if (_pausedAt != null) {
      _accumulatedPause += DateTime.now().difference(_pausedAt!);
      _pausedAt = null;
    }
    _paused = next;
  }

  int get _activeElapsedSeconds {
    final now = DateTime.now();
    final currentPause = _paused && _pausedAt != null
        ? now.difference(_pausedAt!)
        : Duration.zero;
    final total = now.difference(_started) - _accumulatedPause - currentPause;
    return total.inSeconds.clamp(1, 240 * 60);
  }

  late final List<Exercise> _warmups = widget.warmupExercises.isNotEmpty
      ? widget.warmupExercises
      : [for (final id in _defaultWarmupIds) ?exerciseById[id]];
  late final List<Exercise> _cooldowns = widget.cooldownExercises;

  @override
  void initState() {
    super.initState();
    final d = widget.draft;
    if (d == null) {
      _started = DateTime.now();
      _sessionId = _started.microsecondsSinceEpoch;
    } else {
      // El tiempo con la app cerrada no cuenta como entrenamiento.
      _started = DateTime.now().subtract(
        Duration(seconds: d['elapsed'] as int),
      );
      _sessionId = d['sessionId'] as int;
      _loggedSets.addAll([
        for (final s in d['logged'] as List)
          LoggedSetDraft(
            exercise: exerciseById[(s as Map)['id']]!,
            loadKg: (s['load'] as num).toDouble(),
            reps: s['reps'] as int,
            date: DateTime.fromMillisecondsSinceEpoch(s['at'] as int),
            sessionId: _sessionId,
            roundIndex: s['round'] as int,
          ),
      ]);
      _stage = GuidedStage.values.byName(d['stage'] as String);
      _prepTargetStage = GuidedStage.values.byName(d['prepTarget'] as String);
      _countdownValue = d['countdown'] as int;
      _phaseIndex = d['phaseIndex'] as int;
      _exerciseIndex = d['exerciseIndex'] as int;
      _pendingExerciseIndex = d['pendingExerciseIndex'] as int;
      _planIndex = d['planIndex'] as int;
      _pendingPlanIndex = d['pendingPlanIndex'] as int;
      _pendingPhaseIndex = d['pendingPhaseIndex'] as int;
      _restLeadsToCooldown = d['restLeadsToCooldown'] as bool;
      _setIndex = d['setIndex'] as int;
      _secondsLeft = d['secondsLeft'] as int;
      _totalStageSeconds = d['totalStageSeconds'] as int;
      _exerciseSeconds = d['exerciseSeconds'] as int;
      _targetExerciseSeconds = d['targetExerciseSeconds'] as int;
      _finishedEarly = d['finishedEarly'] as bool;
      _completedWarmup = d['completedWarmup'] as bool;
      _completedWarmupDurations.addAll(
        Map<String, int>.from(d['warmupDone'] as Map),
      );
      _loadKg = (d['loadKg'] as num).toDouble();
      _reps = d['reps'] as int;
    }
    _lifecycle = AppLifecycleListener(
      onInactive: () => _saveDraft(force: true),
    );
    // La pantalla no se apaga mientras se entrena.
    WakelockPlus.enable().catchError((Object _) {});
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_countdownChecked) {
      _countdownChecked = true;
      _writeDraft = context.read<AppProvider>().workoutDraftWriter();
      if (widget.draft != null) {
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
      _saveDraft();
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _lifecycle.dispose();
    WakelockPlus.disable().catchError((Object _) {});
    super.dispose();
  }

  @override
  void setState(VoidCallback fn) {
    super.setState(fn);
    _saveDraft();
  }

  /// Guarda el avance en disco al cambiar algo y cada 10 s de cronómetro.
  void _saveDraft({bool force = false}) {
    final write = _writeDraft;
    if (write == null || _draftClosed) return;
    final stamp = Object.hash(
      _stage,
      _phaseIndex,
      _exerciseIndex,
      _planIndex,
      _setIndex,
      _loadKg,
      _reps,
      _secondsLeft ~/ 10,
      _exerciseSeconds ~/ 10,
      Object.hashAll([
        for (final s in _loggedSets) Object.hash(s.loadKg, s.reps),
      ]),
    );
    if (!force && stamp == _draftStamp) return;
    _draftStamp = stamp;
    write(
      jsonEncode({
        'name': widget.routineName,
        'exercises': [for (final e in widget.exercises) e.id],
        'warmups': [for (final e in widget.warmupExercises) e.id],
        'cooldowns': [for (final e in widget.cooldownExercises) e.id],
        'warmupSeconds': widget.warmupSeconds,
        'cooldownSeconds': widget.cooldownSeconds,
        'groups': [for (final g in widget.seriesGroups) g.toJson()],
        'specs': [for (final s in widget.exerciseSpecs) s.toJson()],
        'targetSets': widget.targetSets,
        'targetReps': widget.targetReps,
        'defaultLoadKg': widget.defaultLoadKg,
        'restSeconds': widget.restSeconds,
        'elapsed': _activeElapsedSeconds,
        'sessionId': _sessionId,
        'logged': [
          for (final s in _loggedSets)
            {
              'id': s.exercise.id,
              'load': s.loadKg,
              'reps': s.reps,
              'at': s.date.millisecondsSinceEpoch,
              'round': s.roundIndex,
            },
        ],
        'stage': _stage.name,
        'prepTarget': _prepTargetStage.name,
        'countdown': _countdownValue,
        'phaseIndex': _phaseIndex,
        'exerciseIndex': _exerciseIndex,
        'pendingExerciseIndex': _pendingExerciseIndex,
        'planIndex': _planIndex,
        'pendingPlanIndex': _pendingPlanIndex,
        'pendingPhaseIndex': _pendingPhaseIndex,
        'restLeadsToCooldown': _restLeadsToCooldown,
        'setIndex': _setIndex,
        'secondsLeft': _secondsLeft,
        'totalStageSeconds': _totalStageSeconds,
        'exerciseSeconds': _exerciseSeconds,
        'targetExerciseSeconds': _targetExerciseSeconds,
        'finishedEarly': _finishedEarly,
        'completedWarmup': _completedWarmup,
        'warmupDone': _completedWarmupDurations,
        'loadKg': _loadKg,
        'reps': _reps,
      }),
    ).catchError((Object _) {});
  }

  void _clearDraft() {
    _draftClosed = true;
    _writeDraft?.call('').catchError((Object _) {});
  }

  RoutineExerciseSpec? _specFor(Exercise ex) {
    if (_hasSeriesPlan && _planIndex < _seriesPlan.length) {
      final step = _seriesPlan[_planIndex];
      if (step.exercise.id == ex.id) return step.spec;
    }
    for (final s in widget.exerciseSpecs) {
      if (s.exerciseId == ex.id) return s;
    }
    return null;
  }

  int _targetSetsForIndex(int idx) {
    if (idx < 0 || idx >= widget.exercises.length) return widget.targetSets;
    return _specFor(widget.exercises[idx])?.sets ?? widget.targetSets;
  }

  int get _maxRounds {
    if (widget.exercises.isEmpty) return widget.targetSets;
    var best = 1;
    for (var i = 0; i < widget.exercises.length; i++) {
      final s = _targetSetsForIndex(i);
      if (s > best) best = s;
    }
    return best;
  }

  int get _currentTargetSets => _maxRounds;

  int? _nextExerciseInRound(int fromIdx, int round) {
    for (var i = fromIdx + 1; i < widget.exercises.length; i++) {
      if (_targetSetsForIndex(i) >= round) return i;
    }
    return null;
  }

  int? _firstExerciseForRound(int round) {
    for (var i = 0; i < widget.exercises.length; i++) {
      if (_targetSetsForIndex(i) >= round) return i;
    }
    return null;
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
    // Al repetir un ejercicio se conserva lo que ajustaste en su serie anterior.
    final last = repeat && !ex.isTimed
        ? _loggedSets.where((s) => s.exercise.id == ex.id).lastOrNull
        : null;
    _loadKg = last?.loadKg ?? _initialLoadFor(ex);
    _reps = last?.reps ?? _initialRepsFor(ex);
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
        final wSec = _warmupDurationFor(_warmups.first);
        _stage = GuidedStage.warmup;
        _phaseIndex = 0;
        _secondsLeft = wSec;
        _totalStageSeconds = wSec;
      } else if (_hasSeriesPlan) {
        _stage = GuidedStage.exercise;
        _planIndex = 0;
        _setIndex = _seriesPlan.first.seriesNumber;
        _prepareExerciseState(_seriesPlan.first.exercise);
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
        final current = _activeExercise;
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
      if (_secondsLeft <= 4 && _secondsLeft > 1) {
        HapticFeedback.selectionClick();
      }
      if (_secondsLeft <= 1) {
        if (_stage == GuidedStage.warmup || _stage == GuidedStage.cooldown) {
          _advanceTimedPhase();
        } else if (_stage == GuidedStage.prep) {
          _advanceAfterPrep();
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
      final finished = _warmups[_phaseIndex];
      _completedWarmupDurations[finished.id] = _warmupDurationFor(finished);
      if (_phaseIndex + 1 < _warmups.length) {
        setState(() {
          _prepTargetStage = GuidedStage.warmup;
          _pendingPhaseIndex = _phaseIndex + 1;
          _stage = GuidedStage.prep;
          _secondsLeft = 10;
          _totalStageSeconds = 10;
        });
        _startTicker();
      } else {
        _skipTimedPhase();
      }
    } else if (_stage == GuidedStage.cooldown) {
      if (_phaseIndex + 1 < _cooldowns.length) {
        setState(() {
          _prepTargetStage = GuidedStage.cooldown;
          _pendingPhaseIndex = _phaseIndex + 1;
          _stage = GuidedStage.prep;
          _secondsLeft = 10;
          _totalStageSeconds = 10;
        });
        _startTicker();
      } else {
        _skipTimedPhase();
      }
    }
  }

  void _skipTimedPhase() {
    if (_stage == GuidedStage.warmup) {
      _completedWarmup = true;
      for (final ex in _warmups) {
        _completedWarmupDurations.putIfAbsent(
          ex.id,
          () => _warmupDurationFor(ex),
        );
      }
      if (!_hasSeriesPlan && widget.exercises.isEmpty) {
        _enterCooldownOrSummary();
        return;
      }
      setState(() {
        _prepTargetStage = GuidedStage.exercise;
        _pendingExerciseIndex = 0;
        _pendingPlanIndex = 0;
        _setIndex = _hasSeriesPlan ? _seriesPlan.first.seriesNumber : 1;
        _stage = GuidedStage.prep;
        _secondsLeft = 10;
        _totalStageSeconds = 10;
      });
      _startTicker();
    } else {
      _enterSummary();
    }
  }

  void _completeSet() {
    HapticFeedback.mediumImpact();
    if (_hasSeriesPlan) {
      final step = _seriesPlan[_planIndex.clamp(0, _seriesPlan.length - 1)];
      _loggedSets.add(
        LoggedSetDraft(
          exercise: step.exercise,
          loadKg: _loadKg,
          reps: step.exercise.isTimed ? _targetExerciseSeconds : _reps,
          date: DateTime.now(),
          sessionId: _sessionId,
          roundIndex: step.seriesNumber,
        ),
      );
      if (_planIndex + 1 >= _seriesPlan.length) {
        _enterCooldownOrSummary(withTransitionRest: true);
        return;
      }
      final nextStep = _seriesPlan[_planIndex + 1];
      final sameRound =
          nextStep.seriesNumber == step.seriesNumber &&
          nextStep.repeatIndex == step.repeatIndex;
      setState(() {
        _pendingPlanIndex = _planIndex + 1;
        if (sameRound) {
          _prepTargetStage = GuidedStage.exercise;
          _stage = GuidedStage.prep;
          _secondsLeft = 10;
          _totalStageSeconds = 10;
        } else {
          _restLeadsToCooldown = false;
          _stage = GuidedStage.rest;
          _secondsLeft = widget.restSeconds;
          _totalStageSeconds = widget.restSeconds;
        }
      });
      _startTicker();
      return;
    }
    final current = widget.exercises[_exerciseIndex];
    _loggedSets.add(
      LoggedSetDraft(
        exercise: current,
        loadKg: _loadKg,
        reps: current.isTimed ? _targetExerciseSeconds : _reps,
        date: DateTime.now(),
        sessionId: _sessionId,
        roundIndex: _setIndex,
      ),
    );
    final nextInRound = _nextExerciseInRound(_exerciseIndex, _setIndex);
    if (nextInRound != null) {
      setState(() {
        _prepTargetStage = GuidedStage.exercise;
        _pendingExerciseIndex = nextInRound;
        _stage = GuidedStage.prep;
        _secondsLeft = 10;
        _totalStageSeconds = 10;
      });
      _startTicker();
      return;
    }
    final firstNextRound = _firstExerciseForRound(_setIndex + 1);
    if (firstNextRound == null) {
      _enterCooldownOrSummary(withTransitionRest: true);
      return;
    }
    setState(() {
      _restLeadsToCooldown = false;
      _pendingExerciseIndex = firstNextRound;
      _stage = GuidedStage.rest;
      _secondsLeft = widget.restSeconds;
      _totalStageSeconds = widget.restSeconds;
    });
    _startTicker();
  }

  void _advanceAfterPrep() {
    setState(() {
      if (_prepTargetStage == GuidedStage.warmup && _warmups.isNotEmpty) {
        _phaseIndex = _pendingPhaseIndex.clamp(0, _warmups.length - 1);
        final wSec = _warmupDurationFor(_warmups[_phaseIndex]);
        _stage = GuidedStage.warmup;
        _secondsLeft = wSec;
        _totalStageSeconds = wSec;
      } else if (_prepTargetStage == GuidedStage.cooldown &&
          _cooldowns.isNotEmpty) {
        _phaseIndex = _pendingPhaseIndex.clamp(0, _cooldowns.length - 1);
        final cSec = _cooldownDurationFor(_cooldowns[_phaseIndex]);
        _stage = GuidedStage.cooldown;
        _secondsLeft = cSec;
        _totalStageSeconds = cSec;
      } else if (_hasSeriesPlan) {
        final prevSeries = _planIndex < _seriesPlan.length
            ? _seriesPlan[_planIndex].seriesNumber
            : 1;
        final prevRepeat = _planIndex < _seriesPlan.length
            ? _seriesPlan[_planIndex].repeatIndex
            : 1;
        _planIndex = _pendingPlanIndex.clamp(0, _seriesPlan.length - 1);
        final step = _seriesPlan[_planIndex];
        _setIndex = step.seriesNumber;
        _stage = GuidedStage.exercise;
        _prepareExerciseState(
          step.exercise,
          repeat:
              step.seriesNumber == prevSeries && step.repeatIndex > prevRepeat,
        );
      } else if (widget.exercises.isNotEmpty) {
        _exerciseIndex = _pendingExerciseIndex.clamp(
          0,
          widget.exercises.length - 1,
        );
        _stage = GuidedStage.exercise;
        _prepareExerciseState(
          widget.exercises[_exerciseIndex],
          repeat: _setIndex > 1,
        );
      } else {
        _enterSummary();
        return;
      }
    });
    _startTicker();
  }

  void _advanceAfterRest() {
    if (_restLeadsToCooldown) {
      _restLeadsToCooldown = false;
      if (_cooldowns.isNotEmpty) {
        final cSec = _cooldownDurationFor(_cooldowns.first);
        setState(() {
          _stage = GuidedStage.cooldown;
          _phaseIndex = 0;
          _secondsLeft = cSec;
          _totalStageSeconds = cSec;
        });
        _startTicker();
      } else {
        _enterSummary();
      }
      return;
    }
    if (_hasSeriesPlan) {
      if (_pendingPlanIndex >= _seriesPlan.length) {
        _enterCooldownOrSummary(withTransitionRest: true);
        return;
      }
      final prev = _seriesPlan[_planIndex.clamp(0, _seriesPlan.length - 1)];
      final next = _seriesPlan[_pendingPlanIndex];
      setState(() {
        _planIndex = _pendingPlanIndex;
        _setIndex = next.seriesNumber;
        _stage = GuidedStage.exercise;
        _prepareExerciseState(
          next.exercise,
          repeat:
              next.seriesNumber == prev.seriesNumber &&
              next.repeatIndex > prev.repeatIndex,
        );
      });
      _startTicker();
      return;
    }
    final targetIdx = _firstExerciseForRound(_setIndex + 1);
    if (targetIdx == null) {
      _enterCooldownOrSummary(withTransitionRest: true);
      return;
    }
    setState(() {
      _setIndex++;
      _exerciseIndex = targetIdx;
      _stage = GuidedStage.exercise;
      _prepareExerciseState(widget.exercises[_exerciseIndex], repeat: true);
    });
    _startTicker();
  }

  void _enterCooldownOrSummary({bool withTransitionRest = false}) {
    if (_cooldowns.isNotEmpty) {
      if (withTransitionRest) {
        final transitionSec = (widget.restSeconds / 2).round().clamp(30, 60);
        setState(() {
          _restLeadsToCooldown = true;
          _stage = GuidedStage.rest;
          _secondsLeft = transitionSec;
          _totalStageSeconds = transitionSec;
        });
        _startTicker();
        return;
      }
      final cSec = _cooldownDurationFor(_cooldowns.first);
      setState(() {
        _restLeadsToCooldown = false;
        _stage = GuidedStage.cooldown;
        _phaseIndex = 0;
        _secondsLeft = cSec;
        _totalStageSeconds = cSec;
      });
      _startTicker();
    } else {
      _enterSummary();
    }
  }

  void _enterSummary({bool early = false}) {
    _timer?.cancel();
    if (_paused && _pausedAt != null) {
      _accumulatedPause += DateTime.now().difference(_pausedAt!);
      _pausedAt = null;
      _paused = false;
    }
    if (_loggedSets.isEmpty) {
      _clearDraft();
      _allowPop = true;
      Navigator.pop(context);
      return;
    }
    setState(() {
      _finishedEarly = early;
      _stage = GuidedStage.summary;
    });
  }

  Future<void> _confirmFinishEarly() async {
    if (_saving || _loggedSets.isEmpty) return;
    _setPaused(true);
    final ok = await showHelpyConfirmDialog(
      context,
      title: 'Finalizar rutina',
      message: '¿Finalizar hasta donde has avanzado?',
      confirmLabel: 'Finalizar',
    );
    if (!mounted) return;
    if (ok == true) {
      _enterSummary(early: true);
    } else {
      setState(() => _setPaused(false));
    }
  }

  Future<void> _confirmDiscardFromSummary() async {
    if (_saving) return;
    final ok = await showHelpyConfirmDialog(
      context,
      title: '¿Descartar la sesión?',
      message: 'Los ejercicios registrados en esta sesión no se guardarán.',
      confirmLabel: 'Descartar',
      destructive: true,
      icon: Icons.delete_outline_rounded,
    );
    if (!mounted || ok != true) return;
    _clearDraft();
    setState(() => _allowPop = true);
    Navigator.pop(context);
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
                const SizedBox(height: 6),
                Text(
                  'Puedes salir y retomarlo después desde Entreno, o descartar el avance.',
                  style: text.bodyMedium?.copyWith(color: c.inkSoft),
                ),
                const SizedBox(height: 16),
                ActionPillButton(
                  label: 'Seguir entrenando',
                  icon: Icons.play_arrow_rounded,
                  onPressed: () => Navigator.pop(sheet, _ExitChoice.resume),
                ),
                const SizedBox(height: 8),
                OutlinedButton(
                  onPressed: () => Navigator.pop(sheet, _ExitChoice.later),
                  child: const Text('Salir y seguir luego'),
                ),
                const SizedBox(height: 8),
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
    if (choice == _ExitChoice.later) {
      _saveDraft(force: true);
      _draftClosed = true;
    } else {
      _clearDraft();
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
      _clearDraft();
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
    final currentExercise = _activeExercise;

    return PopScope(
      canPop: _allowPop || _saving,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && !_saving) {
          if (_stage == GuidedStage.summary) {
            _confirmDiscardFromSummary();
          } else {
            _confirmExitOrMinimize();
          }
        }
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(widget.routineName),
          actions: [
            if (_loggedSets.isNotEmpty && _stage != GuidedStage.summary)
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: TextButton(
                  onPressed: _saving ? null : _confirmFinishEarly,
                  child: const Text('Finalizar'),
                ),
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
                GuidedStage.prep => _buildPrep(c, text),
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
    final ratio = (_countdownValue / 5.0).clamp(0.0, 1.0);
    final phaseAccent = c.accent;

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
        Text(
          'PREPARADOS',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontFamily: 'Inter',
            fontSize: 26,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.5,
            color: phaseAccent,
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
              color: phaseAccent,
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
          style: TextStyle(
            fontFamily: 'Inter',
            fontSize: 25,
            height: 1.18,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.5,
            color: HelpyTokens.of(context).ink,
          ),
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
            const SizedBox(height: 14),
            titleWidget,
            const SizedBox(height: 8),
            Expanded(child: figWidget),
            const SizedBox(height: 12),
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
              child: const FitLabel('Siguiente paso'),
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

  /// Serie más reciente de este ejercicio guardada en sesiones anteriores.
  TrainingSet? _previousSet(Exercise ex) => context
      .read<AppProvider>()
      .training
      .where((s) => s.exerciseId == ex.id)
      .firstOrNull;

  Widget _setValue(
    HelpyTokens c,
    String value, {
    required VoidCallback? onMinus,
    required VoidCallback? onPlus,
    required String minusTooltip,
    required String plusTooltip,
  }) => Row(
    children: [
      Expanded(
        child: Text(
          value,
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ),
      HelpyStepper(
        onMinus: onMinus,
        onPlus: onPlus,
        minusTooltip: minusTooltip,
        plusTooltip: plusTooltip,
      ),
    ],
  );

  Widget _buildExercise(HelpyTokens c, Exercise exercise) {
    final planStep = _hasSeriesPlan
        ? _seriesPlan[_planIndex.clamp(0, _seriesPlan.length - 1)]
        : null;
    final setsTotal = _currentTargetSets;
    final seriesLabel = planStep != null
        ? (planStep.repeatTotal > 1
              ? 'Serie ${planStep.seriesNumber} · Vuelta ${planStep.repeatIndex}/${planStep.repeatTotal}'
              : 'Serie ${planStep.seriesNumber}')
        : 'Serie $_setIndex de $setsTotal';
    final ejBadgeLabel = planStep != null
        ? 'Ej. ${planStep.exIndexInGroup + 1}/${planStep.groupLen}'
        : 'Ej. ${_exerciseIndex + 1}/${widget.exercises.length}';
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
                  label: ejBadgeLabel,
                  background: c.tint,
                  foreground: c.accent,
                  borderColor: c.border,
                ),
                PillBadge(
                  label: seriesLabel,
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
                        : () => setState(() => _setPaused(!_paused)),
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
            _setValue(
              c,
              '$_reps reps',
              onMinus: _reps > 1 ? () => setState(() => _reps--) : null,
              onPlus: _reps < 300 ? () => setState(() => _reps++) : null,
              minusTooltip: 'Una repetición menos',
              plusTooltip: 'Una repetición más',
            ),
            if (!exercise.usesBodyweight || _loadKg > 0) ...[
              const SizedBox(height: 8),
              _setValue(
                c,
                exercise.usesAssistance
                    ? 'Asist. ${formatTrainingLoad(_loadKg)} kg'
                    : '${formatTrainingLoad(_loadKg)} kg',
                onMinus: _loadKg > 0
                    ? () => setState(() => _loadKg = math.max(0, _loadKg - 2.5))
                    : null,
                onPlus: _loadKg < 500
                    ? () => setState(() => _loadKg += 2.5)
                    : null,
                minusTooltip: 'Bajar peso',
                plusTooltip: 'Subir peso',
              ),
            ],
            if (_previousSet(exercise) case final previous?) ...[
              const SizedBox(height: 8),
              Text(
                'Última vez: ${previous.reps} reps'
                '${previous.load > 0 ? ' · ${formatTrainingLoad(previous.load)} kg' : ''}',
                textAlign: TextAlign.center,
                style: Theme.of(
                  context,
                ).textTheme.bodySmall?.copyWith(color: c.inkSoft),
              ),
            ],
            const SizedBox(height: 14),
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

  Widget _buildPrep(HelpyTokens c, TextTheme text) {
    final ratio = _totalStageSeconds <= 0
        ? 0.0
        : (_secondsLeft / _totalStageSeconds).clamp(0.0, 1.0);
    final Exercise upcoming;
    final String badge;
    final String meta;
    final Color ringColor;
    if (_prepTargetStage == GuidedStage.warmup && _warmups.isNotEmpty) {
      final nextIdx = _pendingPhaseIndex.clamp(0, _warmups.length - 1);
      upcoming = _warmups[nextIdx];
      badge = 'Calentamiento · ${nextIdx + 1}/${_warmups.length}';
      meta = '${_warmupDurationFor(upcoming)} s';
      ringColor = c.lime;
    } else if (_prepTargetStage == GuidedStage.cooldown &&
        _cooldowns.isNotEmpty) {
      final nextIdx = _pendingPhaseIndex.clamp(0, _cooldowns.length - 1);
      upcoming = _cooldowns[nextIdx];
      badge = 'Estiramiento · ${nextIdx + 1}/${_cooldowns.length}';
      meta = '${_cooldownDurationFor(upcoming)} s';
      ringColor = c.water;
    } else if (_hasSeriesPlan) {
      final step =
          _seriesPlan[_pendingPlanIndex.clamp(0, _seriesPlan.length - 1)];
      upcoming = step.exercise;
      final load = step.spec.loadKg ?? 0.0;
      final reps = upcoming.isTimed
          ? step.spec.effectiveSeconds(upcoming)
          : step.spec.reps;
      final sLbl = step.repeatTotal > 1
          ? 'Serie ${step.seriesNumber} · Vuelta ${step.repeatIndex}/${step.repeatTotal}'
          : 'Serie ${step.seriesNumber}';
      badge = '$sLbl · Siguiente ${step.exIndexInGroup + 1}/${step.groupLen}';
      meta = upcoming.isTimed
          ? '$reps s'
          : (load > 0
                ? '$reps reps · ${formatTrainingLoad(load)} kg'
                : '$reps reps');
      ringColor = c.accent;
    } else {
      final nextIdx = _pendingExerciseIndex.clamp(
        0,
        widget.exercises.length - 1,
      );
      upcoming = widget.exercises[nextIdx];
      final load = _initialLoadFor(upcoming);
      final reps = _initialRepsFor(upcoming);
      badge =
          'Serie $_setIndex/$_maxRounds · Siguiente ${nextIdx + 1}/${widget.exercises.length}';
      meta = upcoming.isTimed
          ? '$reps s'
          : (load > 0
                ? '$reps reps · ${formatTrainingLoad(load)} kg'
                : '$reps reps');
      ringColor = c.accent;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: Center(
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  PillBadge(
                    label: badge,
                    background: c.tint,
                    foreground: ringColor,
                    borderColor: c.border,
                  ),
                  const SizedBox(height: 14),
                  Text(
                    'Prepárate',
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                      color: c.ink,
                    ),
                  ),
                  const SizedBox(height: 22),
                  CircularProgressRing(
                    progress: ratio,
                    size: 164,
                    strokeWidth: 9,
                    color: ringColor,
                    trackColor: c.tint,
                    child: Text(
                      '$_secondsLeft',
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 52,
                        fontWeight: FontWeight.w800,
                        color: c.ink,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                  const SizedBox(height: 22),
                  Text(
                    upcoming.name,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 24,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.4,
                      color: c.ink,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    meta,
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 14.5,
                      fontWeight: FontWeight.w500,
                      color: c.inkSoft,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 14),
        ActionPillButton(
          label: 'Empezar ahora',
          icon: Icons.play_arrow_rounded,
          onPressed: _advanceAfterPrep,
        ),
      ],
    );
  }

  Widget _buildRest(HelpyTokens c, TextTheme text, Exercise current) {
    final ratio = _totalStageSeconds <= 0
        ? 0.0
        : (_secondsLeft / _totalStageSeconds).clamp(0.0, 1.0);
    final toCooldown = _restLeadsToCooldown && _cooldowns.isNotEmpty;
    final nextIdx = _firstExerciseForRound(_setIndex + 1) ?? 0;
    final upcoming = toCooldown
        ? _cooldowns.first
        : (widget.exercises.isNotEmpty ? widget.exercises[nextIdx] : current);
    final ringColor = toCooldown ? c.water : c.accent;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: Center(
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  PillBadge(
                    label: toCooldown
                        ? 'Bloque principal completado'
                        : 'Serie $_setIndex de $_maxRounds completada',
                    background: c.tint,
                    foreground: ringColor,
                    borderColor: c.border,
                  ),
                  const SizedBox(height: 14),
                  Text(
                    toCooldown
                        ? 'Transición a estiramiento'
                        : 'Descanso entre series',
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                      color: c.ink,
                    ),
                  ),
                  const SizedBox(height: 28),
                  Semantics(
                    label: 'Temporizador $_secondsLeft segundos',
                    child: CircularProgressRing(
                      progress: ratio,
                      size: 184,
                      strokeWidth: 10,
                      color: ringColor,
                      trackColor: c.tint,
                      child: Text(
                        _formatClock(_secondsLeft),
                        style: TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 40,
                          fontWeight: FontWeight.w800,
                          color: c.ink,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 28),
                  Text(
                    toCooldown
                        ? 'Siguiente · ${upcoming.name}'
                        : 'Siguiente serie ${_setIndex + 1} · ${upcoming.name}',
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: c.inkSoft,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: () => _adjustClock(-10),
                child: const Text('-10 s'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: OutlinedButton(
                onPressed: () => _adjustClock(10),
                child: const Text('+10 s'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        ActionPillButton(
          label: toCooldown ? 'Empezar estiramiento' : 'Saltar descanso',
          icon: Icons.skip_next_rounded,
          onPressed: _advanceAfterRest,
        ),
      ],
    );
  }

  Widget _buildSummary(HelpyTokens c, TextTheme text) {
    final weightKg = context.read<AppProvider>().profile.weight;
    final elapsedSec = _activeElapsedSeconds;
    final durationMin = (elapsedSec / 60).floor();
    final remSec = elapsedSec % 60;
    final durationLabel = durationMin > 0
        ? '$durationMin:${remSec.toString().padLeft(2, '0')} min'
        : '$elapsedSec s';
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
    final kcalGoalRef = ((elapsedSec / 60).clamp(1, 240) * 8).clamp(150, 600);

    final rawRounds = <int, List<int>>{};
    for (var i = 0; i < _loggedSets.length; i++) {
      final roundNum = _loggedSets[i].roundIndex.clamp(1, 99);
      rawRounds.putIfAbsent(roundNum, () => []).add(i);
    }
    final sortedRoundKeys = rawRounds.keys.toList()..sort();
    final rounds = <int, List<int>>{
      for (final k in sortedRoundKeys) k: rawRounds[k]!,
    };
    final useRoundDropdowns = rounds.length >= 2;

    Widget buildSetRow(int idx) {
      final s = _loggedSets[idx];
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    s.exercise.name,
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: c.ink,
                    ),
                  ),
                  Text(
                    s.exercise.isTimed
                        ? '${s.reps} s completados'
                        : s.loadKg > 0
                        ? '${s.reps} reps · ${formatTrainingLoad(s.loadKg)} kg'
                        : '${s.reps} reps · Peso corporal',
                    style: TextStyle(
                      fontSize: 12,
                      color: c.inkSoft,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
            ),
            if (s.exercise.isTimed)
              IconButton(
                tooltip: 'Ajustar segundos',
                icon: Icon(Icons.edit_outlined, size: 17, color: c.inkSoft),
                onPressed: () => setState(
                  () => _loggedSets[idx].reps = (_loggedSets[idx].reps + 5)
                      .clamp(5, 300),
                ),
              ),
          ],
        ),
      );
    }

    return ListView(
      padding: const EdgeInsets.only(bottom: 12),
      children: [
        PageTitle(
          'Resumen de la rutina',
          subtitle: _finishedEarly
              ? 'Sesión finalizada antes de completar todas las rondas.'
              : 'Revisa tus series antes de guardar.',
        ),
        const SizedBox(height: 12),
        TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: 1),
          duration: const Duration(milliseconds: 700),
          curve: Curves.easeOutCubic,
          builder: (context, t, _) {
            final kcalRatio = (totalKcal / kcalGoalRef).clamp(0.08, 1.0) * t;
            return BezelCard(
              outerColor: c.bezelOuter,
              outerBorderColor: c.border,
              color: c.heroBg,
              innerBorderColor: c.heroBorder,
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Gasto estimado',
                              style: TextStyle(
                                fontFamily: 'Inter',
                                fontSize: 12.5,
                                fontWeight: FontWeight.w500,
                                color: c.heroInk.withValues(alpha: 0.72),
                              ),
                            ),
                            const SizedBox(height: 2),
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: Text(
                                '~${(totalKcal * t).round()} kcal',
                                style: TextStyle(
                                  fontFamily: 'Inter',
                                  fontSize: 32,
                                  height: 1.05,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: -1.0,
                                  color: c.heroInk,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      SizedBox(
                        width: 42,
                        height: 60,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: c.heroInk.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Align(
                            alignment: Alignment.bottomCenter,
                            child: FractionallySizedBox(
                              heightFactor: kcalRatio,
                              widthFactor: 1,
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  color: c.carbs,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      _SummaryStat(
                        icon: Icons.schedule_rounded,
                        label: 'Tiempo real',
                        value: durationLabel,
                        c: c,
                      ),
                      const SizedBox(width: 8),
                      _SummaryStat(
                        icon: Icons.layers_rounded,
                        label: 'Series',
                        value: '${_loggedSets.length}',
                        c: c,
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      _SummaryStat(
                        icon: Icons.fitness_center_rounded,
                        label: 'Volumen',
                        value: '${totalVolume.round()} kg',
                        c: c,
                      ),
                      const SizedBox(width: 8),
                      _SummaryStat(
                        icon: Icons.repeat_rounded,
                        label: 'Rondas',
                        value: '${rounds.length}/$_maxRounds',
                        c: c,
                      ),
                    ],
                  ),
                ],
              ),
            );
          },
        ),
        if (_completedWarmup && _warmups.isNotEmpty) ...[
          const SizedBox(height: 14),
          AppCard(
            borderRadius: 16,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              children: [
                Icon(Icons.check_circle_rounded, size: 18, color: c.lime),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Calentamiento · ${_warmups.length} movimientos completados',
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: c.ink,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 14),
        if (useRoundDropdowns)
          for (final entry in rounds.entries) ...[
            AppCard(
              borderRadius: 16,
              padding: EdgeInsets.zero,
              child: Theme(
                data: Theme.of(
                  context,
                ).copyWith(dividerColor: Colors.transparent),
                child: ExpansionTile(
                  initiallyExpanded: entry.key == rounds.keys.last,
                  tilePadding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 2,
                  ),
                  title: Text(
                    'Serie ${entry.key}',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: c.ink,
                    ),
                  ),
                  subtitle: Text(
                    '${entry.value.length} ejercicios',
                    style: TextStyle(fontSize: 12, color: c.inkSoft),
                  ),
                  children: [
                    for (final (pos, idx) in entry.value.indexed) ...[
                      if (pos > 0) Divider(height: 1, color: c.border),
                      buildSetRow(idx),
                    ],
                    if (_finishedEarly && entry.key == rounds.keys.last)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(14, 4, 14, 12),
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: PillBadge(
                            label: 'Finalizado aquí',
                            background: c.warning.withValues(alpha: 0.16),
                            foreground: c.warning,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 8),
          ]
        else
          AppCard(
            borderRadius: 16,
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 6, 14, 4),
                  child: Text(
                    'Bloque principal',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: c.ink,
                    ),
                  ),
                ),
                for (final (pos, idx)
                    in (rounds.values.firstOrNull ?? const <int>[])
                        .indexed) ...[
                  if (pos > 0) Divider(height: 1, color: c.border),
                  buildSetRow(idx),
                ],
                if (_finishedEarly)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(14, 4, 14, 8),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: PillBadge(
                        label: 'Finalizado aquí',
                        background: c.warning.withValues(alpha: 0.16),
                        foreground: c.warning,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        const SizedBox(height: 18),
        ActionPillButton(
          label: _saving ? 'Guardando…' : 'Guardar y salir',
          busy: _saving,
          icon: Icons.check_rounded,
          onPressed: _saving ? null : _saveSummary,
        ),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: _saving ? null : () => _openEditSessionSheet(weightKg),
          style: OutlinedButton.styleFrom(
            minimumSize: const Size.fromHeight(48),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
            side: BorderSide(color: c.border),
          ),
          icon: const Icon(Icons.edit_outlined, size: 18),
          label: const Text('Editar sesión'),
        ),
        const SizedBox(height: 8),
        TextButton(
          onPressed: _saving ? null : _confirmDiscardFromSummary,
          style: TextButton.styleFrom(
            foregroundColor: c.danger,
            minimumSize: const Size.fromHeight(44),
          ),
          child: const Text('Descartar sesión'),
        ),
      ],
    );
  }

  Future<void> _openEditSessionSheet(double weightKg) async {
    final draft = [
      for (final s in _loggedSets)
        LoggedSetDraft(
          exercise: s.exercise,
          loadKg: s.loadKg,
          reps: s.reps,
          date: s.date,
          sessionId: s.sessionId,
          roundIndex: s.roundIndex,
        ),
    ];
    final warmupDraft = <String, int>{
      for (final ex in _warmups)
        ex.id: (_completedWarmupDurations[ex.id] ?? _warmupDurationFor(ex))
            .clamp(15, 180),
    };
    var dirty = false;

    final saved = await showModalBottomSheet<({List<LoggedSetDraft> sets, Map<String, int> warmupSec})>(
      context: context,
      isScrollControlled: true,
      enableDrag: false,
      isDismissible: false,
      builder: (sheet) => StatefulBuilder(
        builder: (sheetCtx, setModal) {
          final c = HelpyTokens.of(sheetCtx);
          final liveVol = draft.fold<double>(
            0,
            (sum, s) =>
                sum + (s.exercise.usesAssistance ? 0 : s.loadKg * s.reps),
          );
          final liveKcal = draft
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
          final groupedRounds = <int, List<int>>{};
          for (var i = 0; i < draft.length; i++) {
            final r = draft[i].roundIndex.clamp(1, 99);
            groupedRounds.putIfAbsent(r, () => []).add(i);
          }
          final sortedRounds = groupedRounds.keys.toList()..sort();

          Future<void> handleDiscard() async {
            if (dirty) {
              final ok = await showHelpyConfirmDialog(
                sheetCtx,
                title: '¿Descartar ediciones?',
                message: 'Se perderán los cambios hechos en esta sesión.',
                confirmLabel: 'Descartar',
                destructive: true,
              );
              if (ok != true || !sheet.mounted) return;
            }
            if (sheet.mounted) Navigator.pop(sheet);
          }

          Widget buildDraftItemCard(int idx) {
            final item = draft[idx];
            final timed = item.exercise.isTimed;
            final showLoad = !timed && !item.exercise.usesBodyweight;
            return AppCard(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          item.exercise.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            color: c.ink,
                          ),
                        ),
                      ),
                      if (draft.length > 1)
                        IconButton(
                          tooltip: 'Quitar registro',
                          visualDensity: VisualDensity.compact,
                          onPressed: () => setModal(() {
                            dirty = true;
                            draft.removeAt(idx);
                          }),
                          icon: Icon(
                            Icons.delete_outline_rounded,
                            size: 18,
                            color: c.danger,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 10,
                    runSpacing: 8,
                    children: [
                      if (showLoad)
                        _EditValueStepper(
                          label: 'Carga',
                          value: '${formatTrainingLoad(item.loadKg)} kg',
                          onMinus: item.loadKg <= 0
                              ? null
                              : () => setModal(() {
                                  dirty = true;
                                  item.loadKg = (item.loadKg - 2.5).clamp(
                                    0,
                                    300,
                                  );
                                }),
                          onPlus: item.loadKg >= 300
                              ? null
                              : () => setModal(() {
                                  dirty = true;
                                  item.loadKg = (item.loadKg + 2.5).clamp(
                                    0,
                                    300,
                                  );
                                }),
                        ),
                      _EditValueStepper(
                        label: timed ? 'Tiempo' : 'Reps',
                        value: timed ? '${item.reps} s' : '${item.reps}',
                        onMinus: item.reps <= (timed ? 5 : 1)
                            ? null
                            : () => setModal(() {
                                dirty = true;
                                item.reps = (item.reps - (timed ? 5 : 1)).clamp(
                                  1,
                                  timed ? 600 : 100,
                                );
                              }),
                        onPlus: item.reps >= (timed ? 600 : 100)
                            ? null
                            : () => setModal(() {
                                dirty = true;
                                item.reps = (item.reps + (timed ? 5 : 1)).clamp(
                                  1,
                                  timed ? 600 : 100,
                                );
                              }),
                      ),
                    ],
                  ),
                ],
              ),
            );
          }

          return PopScope(
            canPop: false,
            onPopInvokedWithResult: (didPop, _) {
              if (!didPop) handleDiscard();
            },
            child: SafeArea(
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight: MediaQuery.sizeOf(sheetCtx).height * 0.86,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 14, 20, 10),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Editar sesión',
                                  style: TextStyle(
                                    fontFamily: 'Inter',
                                    fontSize: 19,
                                    fontWeight: FontWeight.w800,
                                    color: c.ink,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '~$liveKcal kcal · ${liveVol.round()} kg · ${draft.length} registros',
                                  style: TextStyle(
                                    fontSize: 12.5,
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
                        ],
                      ),
                    ),
                    Divider(height: 1, color: c.border),
                    Flexible(
                      child: ListView(
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                        children: [
                          if (_completedWarmup && _warmups.isNotEmpty) ...[
                            AppCard(
                              borderRadius: 16,
                              padding: EdgeInsets.zero,
                              child: Theme(
                                data: Theme.of(
                                  sheetCtx,
                                ).copyWith(dividerColor: Colors.transparent),
                                child: ExpansionTile(
                                  initiallyExpanded: false,
                                  tilePadding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 2,
                                  ),
                                  title: Text(
                                    'Calentamiento',
                                    style: TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w800,
                                      color: c.ink,
                                    ),
                                  ),
                                  subtitle: Text(
                                    '${_warmups.length} ejercicios completados',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: c.inkSoft,
                                    ),
                                  ),
                                  children: [
                                    for (final ex in _warmups)
                                      Padding(
                                        padding: const EdgeInsets.fromLTRB(
                                          14,
                                          0,
                                          14,
                                          10,
                                        ),
                                        child: Row(
                                          children: [
                                            Expanded(
                                              child: Text(
                                                ex.name,
                                                style: TextStyle(
                                                  fontSize: 13.5,
                                                  fontWeight: FontWeight.w700,
                                                  color: c.ink,
                                                ),
                                              ),
                                            ),
                                            _EditValueStepper(
                                              label: 'Tiempo',
                                              value:
                                                  '${warmupDraft[ex.id] ?? 40} s',
                                              onMinus:
                                                  (warmupDraft[ex.id] ?? 40) <=
                                                      15
                                                  ? null
                                                  : () => setModal(() {
                                                      dirty = true;
                                                      warmupDraft[ex.id] =
                                                          ((warmupDraft[ex.id] ??
                                                                      40) -
                                                                  5)
                                                              .clamp(15, 180);
                                                    }),
                                              onPlus:
                                                  (warmupDraft[ex.id] ?? 40) >=
                                                      180
                                                  ? null
                                                  : () => setModal(() {
                                                      dirty = true;
                                                      warmupDraft[ex.id] =
                                                          ((warmupDraft[ex.id] ??
                                                                      40) +
                                                                  5)
                                                              .clamp(15, 180);
                                                    }),
                                            ),
                                          ],
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(height: 10),
                          ],
                          for (final roundNum in sortedRounds) ...[
                            AppCard(
                              borderRadius: 16,
                              padding: EdgeInsets.zero,
                              child: Theme(
                                data: Theme.of(
                                  sheetCtx,
                                ).copyWith(dividerColor: Colors.transparent),
                                child: ExpansionTile(
                                  initiallyExpanded:
                                      roundNum == sortedRounds.last,
                                  tilePadding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 2,
                                  ),
                                  title: Text(
                                    'Serie $roundNum',
                                    style: TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w800,
                                      color: c.ink,
                                    ),
                                  ),
                                  subtitle: Text(
                                    '${groupedRounds[roundNum]!.length} ejercicios registrados',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: c.inkSoft,
                                    ),
                                  ),
                                  children: [
                                    for (final idx in groupedRounds[roundNum]!)
                                      Padding(
                                        padding: const EdgeInsets.fromLTRB(
                                          10,
                                          0,
                                          10,
                                          8,
                                        ),
                                        child: buildDraftItemCard(idx),
                                      ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(height: 8),
                          ],
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
                      decoration: BoxDecoration(
                        color: c.surface,
                        border: Border(top: BorderSide(color: c.border)),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: handleDiscard,
                              child: const Text('Descartar ediciones'),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: FilledButton(
                              onPressed: () => Navigator.pop(sheet, (
                                sets: draft,
                                warmupSec: warmupDraft,
                              )),
                              child: const Text('Guardar cambios'),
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
        },
      ),
    );
    if (!mounted || saved == null) return;
    setState(() {
      _loggedSets
        ..clear()
        ..addAll(saved.sets);
      _completedWarmupDurations
        ..clear()
        ..addAll(saved.warmupSec);
    });
  }
}

class _EditValueStepper extends StatelessWidget {
  const _EditValueStepper({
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
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: c.tint,
        borderRadius: BorderRadius.circular(11),
        border: Border.all(color: c.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: c.inkSoft,
            ),
          ),
          const SizedBox(width: 6),
          IconButton(
            onPressed: onMinus,
            visualDensity: VisualDensity.compact,
            constraints: const BoxConstraints.tightFor(width: 28, height: 28),
            padding: EdgeInsets.zero,
            icon: const Icon(Icons.remove_rounded, size: 16),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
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
          IconButton(
            onPressed: onPlus,
            visualDensity: VisualDensity.compact,
            constraints: const BoxConstraints.tightFor(width: 28, height: 28),
            padding: EdgeInsets.zero,
            icon: const Icon(Icons.add_rounded, size: 16),
          ),
        ],
      ),
    );
  }
}

class _SummaryStat extends StatelessWidget {
  const _SummaryStat({
    required this.icon,
    required this.label,
    required this.value,
    required this.c,
  });

  final IconData icon;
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
              Icon(icon, size: 16, color: c.accent),
              const SizedBox(height: 4),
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
