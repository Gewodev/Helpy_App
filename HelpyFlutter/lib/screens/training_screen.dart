import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/training_set.dart';
import '../providers/app_provider.dart';
import '../theme/app_colors.dart';
import '../widgets/common_widgets.dart';
import '../widgets/muscle_map.dart';
import 'exercise_library.dart';
import 'workout_screen.dart';

class TrainingScreen extends StatelessWidget {
  const TrainingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final sets = context.watch<AppProvider>().training;
    final sessions = <({int? id, int day}), List<TrainingSet>>{};
    for (final set in sets) {
      final key = (
        id: set.sessionId,
        day: set.sessionId == null ? AppProvider.dayKey(set.date) : 0,
      );
      sessions.putIfAbsent(key, () => []).add(set);
    }
    final text = Theme.of(context).textTheme;
    return SafeArea(
      child: ResponsiveBody(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(22, 24, 22, 30),
          children: [
            const PageTitle('Entrenamiento'),
            const SizedBox(height: 22),
            AppCard(
              color: fill,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text('Sesión de fuerza', style: text.headlineSmall),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: () => Navigator.push<void>(
                      context,
                      MaterialPageRoute(builder: (_) => const WorkoutScreen()),
                    ),
                    child: const Text('Empezar sesión'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            AppCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(Icons.grid_view_rounded, color: accent),
                    title: const Text('Biblioteca de ejercicios'),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => Navigator.push<void>(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const ExerciseLibrary(),
                      ),
                    ),
                  ),
                  const Divider(indent: 16, endIndent: 16),
                  ListTile(
                    leading: const Icon(
                      Icons.accessibility_new_rounded,
                      color: accent,
                    ),
                    title: const Text('Mapa muscular'),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => Navigator.push<void>(
                      context,
                      MaterialPageRoute(builder: (_) => const _AtlasScreen()),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 26),
            Text('Historial', style: text.headlineSmall),
            const SizedBox(height: 10),
            if (sets.isEmpty)
              Text(
                'Tus sesiones guardadas aparecerán aquí.',
                style: text.bodyMedium,
              ),
            for (final session in sessions.values.take(8)) ...[
              _SessionRow(sets: session),
              const Divider(),
            ],
          ],
        ),
      ),
    );
  }
}

class _SessionRow extends StatelessWidget {
  const _SessionRow({required this.sets});
  final List<TrainingSet> sets;

  @override
  Widget build(BuildContext context) {
    final date = sets.first.date;
    final count = sets.map((set) => set.exerciseId).toSet().length;
    final title = '${date.day} de ${kSpanishMonths[date.month - 1]}';
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: const Icon(Icons.history_rounded, color: accent),
      title: Text(title),
      subtitle: Text(
        '$count ${count == 1 ? 'ejercicio' : 'ejercicios'} · ${sets.length} ${sets.length == 1 ? 'serie' : 'series'}',
      ),
      trailing: const Icon(Icons.chevron_right_rounded),
      onTap: () => Navigator.push<void>(
        context,
        MaterialPageRoute(
          builder: (_) => Scaffold(
            appBar: AppBar(title: Text(title)),
            body: SafeArea(
              top: false,
              child: ResponsiveBody(
                child: ListView.separated(
                  padding: const EdgeInsets.all(20),
                  itemCount: sets.length,
                  separatorBuilder: (_, _) => const Divider(),
                  itemBuilder: (_, index) {
                    final set = sets[sets.length - 1 - index];
                    final estimate = set.oneRepMax;
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(set.exercise?.name ?? 'Ejercicio'),
                      subtitle: Text(
                        '${formatTrainingLoad(set.load)} kg × ${set.reps} rep.',
                      ),
                      trailing: estimate == null
                          ? null
                          : Text('${estimate.round()} kg 1RM'),
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _AtlasScreen extends StatefulWidget {
  const _AtlasScreen();
  @override
  State<_AtlasScreen> createState() => _AtlasScreenState();
}

class _AtlasScreenState extends State<_AtlasScreen> {
  final _atlas = AnatomyAtlas.load();
  Muscle _selected = Muscle.chest;
  bool _back = false;

  @override
  Widget build(BuildContext context) {
    final sets = context.watch<AppProvider>().training;
    final now = DateTime.now();
    final load = {
      for (final muscle in Muscle.values)
        muscle: muscleLoad(
          muscle,
          sets,
          now,
          also: muscle == Muscle.upperBack ? Muscle.lats : null,
        ),
    };
    final selectedGroup = {
      _selected,
      if (_selected == Muscle.upperBack) Muscle.lats,
    };
    final count = sets.where((set) {
      final exercise = set.exercise;
      return selectedGroup.contains(exercise?.primary) ||
          (exercise?.secondary.any(selectedGroup.contains) ?? false);
    }).length;
    final text = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Mapa muscular'),
        actions: [
          IconButton(
            tooltip: _back ? 'Vista anterior' : 'Vista posterior',
            onPressed: () => setState(() {
              _back = !_back;
              _selected = _back ? Muscle.upperBack : Muscle.chest;
            }),
            icon: const Icon(Icons.flip_camera_android_outlined),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        top: false,
        child: ResponsiveBody(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
            children: [
              AppCard(
                color: const Color(0xFF17241D),
                child: Column(
                  children: [
                    Text(
                      _back ? 'Vista posterior' : 'Vista anterior',
                      style: const TextStyle(
                        color: surface,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 10),
                    FutureBuilder<AnatomyAtlas>(
                      future: _atlas,
                      builder: (context, snapshot) {
                        final atlas = snapshot.data;
                        if (atlas == null) {
                          return SizedBox(
                            height: 320,
                            child: Center(
                              child: snapshot.hasError
                                  ? const Text(
                                      'Mapa no disponible.',
                                      style: TextStyle(color: surface),
                                    )
                                  : const CircularProgressIndicator(
                                      color: surface,
                                    ),
                            ),
                          );
                        }
                        final view = _back ? atlas.back : atlas.front;
                        return Column(
                          children: [
                            SizedBox(
                              height: 344,
                              child: AspectRatio(
                                aspectRatio: .5,
                                child: MuscleMap(
                                  view: view,
                                  selected: _selected,
                                  loads: load,
                                  onSelected: (muscle) =>
                                      setState(() => _selected = muscle),
                                ),
                              ),
                            ),
                            const SizedBox(height: 12),
                            DropdownButtonHideUnderline(
                              child: DropdownButton<Muscle>(
                                isExpanded: true,
                                value: view.muscles.contains(_selected)
                                    ? _selected
                                    : null,
                                hint: const Text(
                                  'Elegir zona muscular',
                                  style: TextStyle(color: surface),
                                ),
                                dropdownColor: const Color(0xFF17241D),
                                iconEnabledColor: surface,
                                style: const TextStyle(
                                  color: surface,
                                  fontSize: 14,
                                ),
                                items: [
                                  for (final muscle in view.muscles)
                                    DropdownMenuItem(
                                      value: muscle,
                                      child: Text(
                                        muscle.label,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                ],
                                onChanged: (muscle) {
                                  if (muscle != null) {
                                    setState(() => _selected = muscle);
                                  }
                                },
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Text('Actividad de la zona', style: text.headlineSmall),
              const SizedBox(height: 6),
              Text(
                count == 0
                    ? 'Sin series registradas para esta zona.'
                    : '$count ${count == 1 ? 'serie registrada' : 'series registradas'} · carga reciente ${load[_selected]!.toStringAsFixed(1)}',
                style: text.bodyMedium,
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: () => Navigator.push<void>(
                  context,
                  MaterialPageRoute(
                    builder: (_) => ExerciseLibrary(muscles: selectedGroup),
                  ),
                ),
                icon: const Icon(Icons.grid_view_rounded),
                label: const Text('Ver ejercicios de esta zona'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
