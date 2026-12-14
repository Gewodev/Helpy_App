import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/training_set.dart';
import '../providers/app_provider.dart';
import '../services/food_search_service.dart';
import '../theme/app_colors.dart';
import '../widgets/common_widgets.dart';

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

  @override
  Widget build(BuildContext context) {
    final terms = FoodSearchService.normalizeQuery(_query).split(' ');
    final results = exercises.where((exercise) {
      if (widget.excluded.contains(exercise.id)) return false;
      if (_equipment != null && exercise.equipment != _equipment) return false;
      if (widget.muscles.isNotEmpty &&
          !widget.muscles.contains(exercise.primary) &&
          !exercise.secondary.any(widget.muscles.contains)) {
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
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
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
                    const SizedBox(width: 6),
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
                        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                        keyboardDismissBehavior:
                            ScrollViewKeyboardDismissBehavior.onDrag,
                        itemCount: results.length,
                        separatorBuilder: (_, _) => const Divider(),
                        itemBuilder: (context, index) {
                          final exercise = results[index];
                          return ListTile(
                            contentPadding: const EdgeInsets.symmetric(
                              vertical: 6,
                            ),
                            leading: ClipRRect(
                              borderRadius: BorderRadius.circular(7),
                              child: Image.asset(
                                exercise.photo(0),
                                width: 54,
                                height: 49,
                                fit: BoxFit.cover,
                                cacheWidth: 144,
                                excludeFromSemantics: true,
                              ),
                            ),
                            title: Text(
                              exercise.name,
                              style: Theme.of(context).textTheme.titleMedium,
                            ),
                            subtitle: Text(
                              '${exercise.primary.label} · ${exercise.equipment}',
                            ),
                            trailing: Icon(
                              widget.picking
                                  ? Icons.add_rounded
                                  : Icons.chevron_right_rounded,
                              color: accent,
                            ),
                            onTap: () {
                              if (widget.picking) {
                                Navigator.pop(context, exercise);
                              } else {
                                openExerciseDetail(context, exercise);
                              }
                            },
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
      appBar: AppBar(title: const Text('Ejercicio')),
      body: SafeArea(
        top: false,
        child: ResponsiveBody(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 26),
            children: [
              PageTitle(exercise.name, subtitle: exercise.equipment),
              const SizedBox(height: 22),
              LayoutBuilder(
                builder: (context, bounds) {
                  final columns = bounds.maxWidth >= 330;
                  return Wrap(
                    spacing: 10,
                    runSpacing: 12,
                    children: [
                      for (final (index, label) in ['Inicio', 'Final'].indexed)
                        SizedBox(
                          width: columns
                              ? (bounds.maxWidth - 10) / 2
                              : bounds.maxWidth,
                          child: AppCard(
                            padding: const EdgeInsets.all(10),
                            child: Column(
                              children: [
                                AspectRatio(
                                  aspectRatio: 1.42,
                                  child: Image.asset(
                                    exercise.photo(index),
                                    fit: BoxFit.contain,
                                    semanticLabel:
                                        'Posición de ${label.toLowerCase()}',
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(label, style: text.titleMedium),
                              ],
                            ),
                          ),
                        ),
                    ],
                  );
                },
              ),
              const SizedBox(height: 22),
              Text(exercise.primary.label, style: text.titleMedium),
              if (exercise.secondary.isNotEmpty)
                Text(
                  exercise.secondary.map((muscle) => muscle.label).join(' · '),
                  style: text.bodyMedium,
                ),
              if (history.isNotEmpty) ...[
                const SizedBox(height: 24),
                Text('Tus últimas series', style: text.headlineSmall),
                if (best > 0)
                  Text(
                    'Mejor 1RM estimada: ${formatTrainingLoad(best)} kg',
                    style: text.bodyMedium,
                  ),
                const SizedBox(height: 10),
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
