import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/training_set.dart';
import '../providers/app_provider.dart';
import '../services/food_search_service.dart';
import '../theme/app_colors.dart';
import '../widgets/common_widgets.dart';
import '../widgets/exercise_animation.dart';

enum _EnvironmentFilter { all, home, gym }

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

  @override
  Widget build(BuildContext context) {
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
                        color: _equipment == null ? ink : accent,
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
              const SizedBox(height: 8),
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
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(10),
                                  child: Image.asset(
                                    exercise.photo(0),
                                    width: 62,
                                    height: 52,
                                    fit: BoxFit.cover,
                                    cacheWidth: 160,
                                    excludeFromSemantics: true,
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
                                        style: Theme.of(
                                          context,
                                        ).textTheme.titleMedium,
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        '${exercise.primary.label} · ${exercise.equipment}',
                                        style: Theme.of(
                                          context,
                                        ).textTheme.bodyMedium,
                                      ),
                                    ],
                                  ),
                                ),
                                Icon(
                                  widget.picking
                                      ? Icons.add_rounded
                                      : Icons.chevron_right_rounded,
                                  color: accent,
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
    final text = Theme.of(context).textTheme;
    final history = context.watch<AppProvider>().training.where(
      (set) => set.exerciseId == exercise.id,
    );
    final best = history
        .map((set) => set.oneRepMax ?? 0)
        .fold<double>(0, (a, b) => a > b ? a : b);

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
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  PillBadge(
                    label: exercise.primary.label,
                    icon: Icons.accessibility_new_rounded,
                    background: lime,
                    foreground: accent,
                    borderColor: limeBorder,
                  ),
                  for (final muscle in exercise.secondary)
                    PillBadge(label: muscle.label),
                ],
              ),
              const SizedBox(height: 14),
              AppCard(
                color: fill,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Material necesario', style: text.titleMedium),
                    const SizedBox(height: 4),
                    Text(
                      exercise.equipment == 'Peso corporal'
                          ? 'Sin material adicional (solo tu peso corporal).'
                          : exercise.equipment,
                      style: text.bodyMedium,
                    ),
                  ],
                ),
              ),
              if (exercise.steps.isNotEmpty) ...[
                const SizedBox(height: 18),
                Text('Ejecución paso a paso', style: text.headlineSmall),
                const SizedBox(height: 10),
                for (final (idx, step) in exercise.steps.indexed) ...[
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        DecoratedBox(
                          decoration: const BoxDecoration(
                            color: fill,
                            shape: BoxShape.circle,
                          ),
                          child: SizedBox.square(
                            dimension: 26,
                            child: Center(
                              child: Text(
                                '${idx + 1}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  color: accent,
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
