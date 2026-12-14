import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/training_set.dart';
import '../providers/app_provider.dart';
import '../services/food_search_service.dart';
import '../theme/app_colors.dart';
import '../widgets/common_widgets.dart';
import '../widgets/exercise_animation.dart';
import '../widgets/muscle_map.dart';

enum _EnvironmentFilter { all, home, gym, warmup, stretch }

const _muscleChips = <({String label, Set<Muscle> muscles})>[
  (label: 'Todos', muscles: {}),
  (label: 'Pecho', muscles: {Muscle.chest}),
  (
    label: 'Espalda',
    muscles: {Muscle.upperBack, Muscle.lats, Muscle.lowerBack, Muscle.traps},
  ),
  (
    label: 'Pierna',
    muscles: {
      Muscle.quads,
      Muscle.glutes,
      Muscle.hamstrings,
      Muscle.adductors,
      Muscle.calves,
    },
  ),
  (label: 'Hombros', muscles: {Muscle.shoulders}),
  (label: 'Brazos', muscles: {Muscle.biceps, Muscle.triceps, Muscle.forearms}),
  (label: 'Core', muscles: {Muscle.core, Muscle.obliques}),
];

class ExerciseLibrary extends StatefulWidget {
  const ExerciseLibrary({
    super.key,
    this.picking = false,
    this.excluded = const {},
    this.muscles = const {},
  });

  final bool picking;
  final Set<String> excluded;
  final Set<Muscle> muscles;

  @override
  State<ExerciseLibrary> createState() => _ExerciseLibraryState();
}

class _ExerciseLibraryState extends State<ExerciseLibrary> {
  String _query = '';
  String? _equipment;
  _EnvironmentFilter _environment = _EnvironmentFilter.all;
  int _muscleGroup = 0;
  AnatomyAtlas? _atlas;

  @override
  void initState() {
    super.initState();
    AnatomyAtlas.load().then((atlas) {
      if (mounted) setState(() => _atlas = atlas);
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = HelpyTokens.of(context);
    final terms = FoodSearchService.normalizeQuery(_query).split(' ');
    final chipMuscles = _muscleChips[_muscleGroup].muscles;
    final results = exercises.where((exercise) {
      if (widget.excluded.contains(exercise.id)) return false;
      if (_environment == _EnvironmentFilter.home && !exercise.isHomeFriendly) {
        return false;
      }
      if (_environment == _EnvironmentFilter.gym && exercise.isHomeFriendly) {
        return false;
      }
      if (_environment == _EnvironmentFilter.warmup &&
          exercise.equipment != 'Calentamiento') {
        return false;
      }
      if (_environment == _EnvironmentFilter.stretch &&
          exercise.equipment != 'Estiramiento') {
        return false;
      }
      if (_equipment != null && exercise.equipment != _equipment) return false;
      if (widget.muscles.isNotEmpty &&
          !widget.muscles.contains(exercise.primary) &&
          !exercise.secondary.any(widget.muscles.contains)) {
        return false;
      }
      if (chipMuscles.isNotEmpty &&
          !chipMuscles.contains(exercise.primary) &&
          !exercise.secondary.any(chipMuscles.contains)) {
        return false;
      }
      final searchable = FoodSearchService.normalizeQuery(
        '${exercise.name} ${exercise.equipment} ${exercise.primary.label}',
      );
      return terms.every(searchable.contains);
    }).toList();

    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.picking ? 'Añadir ejercicio' : 'Biblioteca de ejercicios',
        ),
      ),
      body: SafeArea(
        top: false,
        child: ResponsiveBody(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        onChanged: (value) => setState(() => _query = value),
                        decoration: const InputDecoration(
                          labelText: 'Ejercicio o músculo',
                          prefixIcon: Icon(Icons.search_rounded),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    PopupMenuButton<String>(
                      tooltip: _equipment == null
                          ? 'Filtrar por equipo'
                          : 'Equipo: $_equipment',
                      icon: Icon(
                        Icons.tune_rounded,
                        color: _equipment == null ? c.ink : c.accent,
                      ),
                      onSelected: (value) => setState(
                        () => _equipment = value.isEmpty ? null : value,
                      ),
                      itemBuilder: (_) => [
                        const PopupMenuItem(
                          value: '',
                          child: Text('Todo el equipo'),
                        ),
                        for (final equipment
                            in exercises
                                .map((exercise) => exercise.equipment)
                                .toSet())
                          CheckedPopupMenuItem(
                            value: equipment,
                            checked: _equipment == equipment,
                            child: Text(equipment),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              SizedBox(
                height: 40,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  children: [
                    for (final item in [
                      (env: _EnvironmentFilter.all, label: 'Todos'),
                      (env: _EnvironmentFilter.home, label: 'En casa'),
                      (env: _EnvironmentFilter.gym, label: 'Gimnasio'),
                      (env: _EnvironmentFilter.warmup, label: 'Calentamiento'),
                      (env: _EnvironmentFilter.stretch, label: 'Estiramiento'),
                    ])
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(item.label),
                          selected: _environment == item.env,
                          onSelected: (_) =>
                              setState(() => _environment = item.env),
                        ),
                      ),
                    if (_equipment != null)
                      InputChip(
                        label: Text(_equipment!),
                        onDeleted: () => setState(() => _equipment = null),
                      ),
                  ],
                ),
              ),
              if (widget.muscles.isEmpty) ...[
                const SizedBox(height: 6),
                SizedBox(
                  height: 36,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    children: [
                      for (final (idx, group) in _muscleChips.indexed)
                        Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: ChoiceChip(
                            label: Text(group.label),
                            selected: _muscleGroup == idx,
                            onSelected: (_) =>
                                setState(() => _muscleGroup = idx),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 6),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 6),
                child: Row(
                  children: [
                    PillBadge(
                      label:
                          '${results.length} ${results.length == 1 ? 'ejercicio' : 'ejercicios'}',
                      background: c.tint,
                      foreground: c.inkSoft,
                      borderColor: c.border,
                    ),
                  ],
                ),
              ),
              Expanded(
                child: results.isEmpty
                    ? const Padding(
                        padding: EdgeInsets.all(20),
                        child: Align(
                          alignment: Alignment.topLeft,
                          child: Text('No hay ejercicios para esta búsqueda.'),
                        ),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                        keyboardDismissBehavior:
                            ScrollViewKeyboardDismissBehavior.onDrag,
                        itemCount: results.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 8),
                        itemBuilder: (context, index) {
                          final exercise = results[index];
                          final isDark =
                              Theme.of(context).brightness == Brightness.dark;
                          return AppCard(
                            onTap: () {
                              if (widget.picking) {
                                Navigator.pop(context, exercise);
                              } else {
                                openExerciseDetail(context, exercise);
                              }
                            },
                            padding: const EdgeInsets.all(10),
                            child: Row(
                              children: [
                                DecoratedBox(
                                  decoration: BoxDecoration(
                                    color: isDark ? c.surfaceElevated : c.tint,
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(color: c.border),
                                  ),
                                  child: Padding(
                                    padding: const EdgeInsets.all(4),
                                    child: ColorFiltered(
                                      colorFilter: ColorFilter.mode(
                                        c.ink,
                                        BlendMode.srcIn,
                                      ),
                                      child: Image.asset(
                                        exercise.photo(0),
                                        width: 64,
                                        height: 54,
                                        fit: BoxFit.contain,
                                        cacheWidth: 180,
                                        excludeFromSemantics: true,
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        exercise.name,
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: Theme.of(
                                          context,
                                        ).textTheme.titleMedium,
                                      ),
                                      const SizedBox(height: 3),
                                      Wrap(
                                        spacing: 8,
                                        runSpacing: 2,
                                        crossAxisAlignment:
                                            WrapCrossAlignment.center,
                                        children: [
                                          Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Container(
                                                width: 6,
                                                height: 6,
                                                decoration: const BoxDecoration(
                                                  color:
                                                      kMusclePrimaryHighlight,
                                                  shape: BoxShape.circle,
                                                ),
                                              ),
                                              const SizedBox(width: 4),
                                              Flexible(
                                                child: Text(
                                                  exercise.primary.label,
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: TextStyle(
                                                    fontSize: 12,
                                                    fontWeight: FontWeight.w700,
                                                    color: c.ink,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                          Text(
                                            exercise.equipment,
                                            style: Theme.of(
                                              context,
                                            ).textTheme.bodyMedium,
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                                if (_atlas != null) ...[
                                  const SizedBox(width: 8),
                                  ExerciseMuscleMiniMap(
                                    exercise: exercise,
                                    atlas: _atlas,
                                    width: 36,
                                    height: 56,
                                  ),
                                ],
                                const SizedBox(width: 4),
                                Icon(
                                  widget.picking
                                      ? Icons.add_rounded
                                      : Icons.chevron_right_rounded,
                                  color: c.accent,
                                ),
                              ],
                            ),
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

void openExerciseDetail(BuildContext context, Exercise exercise) {
  Navigator.push<void>(
    context,
    MaterialPageRoute(builder: (_) => _ExerciseDetail(exercise)),
  );
}

class _ExerciseDetail extends StatelessWidget {
  const _ExerciseDetail(this.exercise);
  final Exercise exercise;

  @override
  Widget build(BuildContext context) {
    final c = HelpyTokens.of(context);
    final text = Theme.of(context).textTheme;
    final provider = context.watch<AppProvider>();
    final history = provider.training.where(
      (set) => set.exerciseId == exercise.id,
    );
    final best = history
        .map((set) => set.oneRepMax ?? 0)
        .fold<double>(0, (a, b) => a > b ? a : b);
    final summary = exerciseStrengthSummary(
      exercise,
      provider.training,
      profile: provider.profile,
    );
    final estKcal = estimatedExerciseKcal(
      exercise: exercise,
      weightKg: provider.profile.weight,
    ).round();
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(title: const Text('Técnica del ejercicio')),
      body: SafeArea(
        top: false,
        child: ResponsiveBody(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
            children: [
              PageTitle(
                exercise.name,
                subtitle: exercise.isHomeFriendly
                    ? 'Apto para casa · ${exercise.equipment}'
                    : exercise.equipment,
              ),
              const SizedBox(height: 16),
              AnimatedExercisePreview(exercise: exercise),
              const SizedBox(height: 14),
              AppCard(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Músculos trabajados',
                            style: text.titleMedium,
                          ),
                        ),
                        if (summary.tier != MuscleTier.unranked) ...[
                          PillBadge(
                            label: summary.tier.label,
                            background: Color(
                              summary.tier.colorValue,
                            ).withValues(alpha: isDark ? 0.22 : 0.14),
                            foreground: Color(summary.tier.colorValue),
                            borderColor: Color(
                              summary.tier.colorValue,
                            ).withValues(alpha: 0.45),
                          ),
                          const SizedBox(width: 6),
                        ],
                        TierEmblemBadge(tier: summary.tier, size: 28),
                      ],
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      height: 156,
                      child: FutureBuilder<AnatomyAtlas>(
                        future: AnatomyAtlas.load(),
                        builder: (context, snapshot) {
                          final atlas = snapshot.data;
                          if (atlas == null) return const SizedBox.shrink();
                          final focusColors = <Muscle, Color>{
                            for (final m in exercise.secondary)
                              m: kMuscleSecondaryHighlight,
                            exercise.primary: kMusclePrimaryHighlight,
                          };
                          return Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Expanded(
                                child: Center(
                                  child: AspectRatio(
                                    aspectRatio: 0.5,
                                    child: MuscleMap(
                                      view: atlas.front,
                                      loads: const {},
                                      customColors: focusColors,
                                      compactOutline: true,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Center(
                                  child: AspectRatio(
                                    aspectRatio: 0.5,
                                    child: MuscleMap(
                                      view: atlas.back,
                                      loads: const {},
                                      customColors: focusColors,
                                      compactOutline: true,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        PillBadge(
                          label: 'Principal: ${exercise.primary.label}',
                          background: kMusclePrimaryHighlight.withValues(
                            alpha: isDark ? 0.24 : 0.12,
                          ),
                          foreground: kMusclePrimaryHighlight,
                          borderColor: kMusclePrimaryHighlight.withValues(
                            alpha: 0.45,
                          ),
                        ),
                        for (final muscle in exercise.secondary)
                          PillBadge(
                            label: muscle.label,
                            background: kMuscleSecondaryHighlight.withValues(
                              alpha: isDark ? 0.24 : 0.12,
                            ),
                            foreground: kMuscleSecondaryHighlight,
                            borderColor: kMuscleSecondaryHighlight.withValues(
                              alpha: 0.45,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Divider(color: c.border, height: 1),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            summary.bestOneRepMax != null
                                ? 'Mejor marca: ${formatTrainingLoad(summary.bestLoadKg ?? 0)} kg × ${summary.bestReps} · 1RM ${formatTrainingLoad(summary.bestOneRepMax!)} kg'
                                : 'Registra tu primera serie para desbloquear rango.',
                            style: TextStyle(
                              fontSize: 12,
                              color: c.inkSoft,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: AppCard(
                      color: c.tint,
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Gasto aprox.', style: text.labelLarge),
                          const SizedBox(height: 2),
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: Text(
                              '~$estKcal kcal',
                              style: text.titleLarge?.copyWith(
                                color: c.accent,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          Text(
                            '3×10 · MET ${exercise.met.toStringAsFixed(1)}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: text.bodyMedium?.copyWith(color: c.inkSoft),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: AppCard(
                      color: c.surface,
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Tempo y equipo', style: text.labelLarge),
                          const SizedBox(height: 2),
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: Text(
                              exercise.tempo,
                              style: text.titleLarge?.copyWith(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          Text(
                            exercise.equipment,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: text.bodyMedium?.copyWith(color: c.inkSoft),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              AppCard(
                color: c.tint,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Respiración recomendada', style: text.titleMedium),
                    const SizedBox(height: 4),
                    Text(exercise.breathing, style: text.bodyMedium),
                  ],
                ),
              ),
              if (exercise.commonMistakes.isNotEmpty) ...[
                const SizedBox(height: 14),
                Text('Errores frecuentes', style: text.titleMedium),
                const SizedBox(height: 8),
                for (final mistake in exercise.commonMistakes)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.info_outline_rounded,
                          size: 18,
                          color: c.warning,
                        ),
                        const SizedBox(width: 8),
                        Expanded(child: Text(mistake, style: text.bodyMedium)),
                      ],
                    ),
                  ),
              ],
              if (exercise.steps.isNotEmpty) ...[
                const SizedBox(height: 18),
                Text('Qué debes hacer', style: text.headlineSmall),
                const SizedBox(height: 10),
                for (final (idx, step) in exercise.steps.indexed) ...[
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        DecoratedBox(
                          decoration: BoxDecoration(
                            color: c.tint,
                            shape: BoxShape.circle,
                          ),
                          child: SizedBox.square(
                            dimension: 26,
                            child: Center(
                              child: Text(
                                '${idx + 1}',
                                style: TextStyle(
                                  fontWeight: FontWeight.w800,
                                  color: c.accent,
                                  fontSize: 12.5,
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(child: Text(step, style: text.bodyLarge)),
                      ],
                    ),
                  ),
                ],
              ],
              if (history.isNotEmpty) ...[
                const SizedBox(height: 14),
                Text('Tus últimas series', style: text.headlineSmall),
                if (best > 0)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(
                      'Mejor 1RM estimada: ${formatTrainingLoad(best)} kg',
                      style: text.bodyMedium,
                    ),
                  ),
                const SizedBox(height: 8),
                for (final set in history.take(6)) ...[
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(
                      '${formatTrainingLoad(set.load)} kg × ${set.reps} rep.',
                    ),
                    trailing: Text('${set.date.day}/${set.date.month}'),
                  ),
                  const Divider(),
                ],
              ],
            ],
          ),
        ),
      ),
    );
  }
}
