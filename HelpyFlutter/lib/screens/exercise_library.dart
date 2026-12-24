import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/training_set.dart';
import '../providers/app_provider.dart';
import '../services/food_search_service.dart';
import '../theme/app_colors.dart';
import '../widgets/common_widgets.dart';
import '../widgets/exercise_animation.dart';
import '../widgets/exercise_character.dart';
import '../widgets/muscle_map.dart';

enum _EnvironmentFilter { all, recommended, home, gym, warmup, stretch }

// Catalog equipment categories also describe the movement type. For example,
// dominadas are listed as bodyweight exercises but still require a fixed bar.
const _suggestedWithEquipment = {
  'chair': 'Chair_Dips',
  'backpack': 'Backpack_Squat',
  'bands': 'Resistance_Band_Row',
  'dumbbells': 'Goblet_Squat',
  'pullupBar': 'Pullups',
  'gym': 'Leg_Press',
};

const _suggestedBySport = {
  'fuerza y fitness': ['Bodyweight_Squat', 'Pushups', 'Glute_Bridge'],
  'calistenia casa': ['Pushups', 'Plank_Hold', 'Bodyweight_Squat'],
  'calistenia': ['Pushups', 'Plank_Hold', 'Bodyweight_Squat'],
  'running cardio': ['Glute_Bridge', 'Single_Leg_Calf_Raise', 'Bird_Dog'],
  'running': ['Glute_Bridge', 'Single_Leg_Calf_Raise', 'Bird_Dog'],
  'futbol equipo': ['Reverse_Lunges', 'Side_Plank', 'Glute_Bridge'],
  'futbol': ['Reverse_Lunges', 'Side_Plank', 'Glute_Bridge'],
  'ciclismo': ['Bird_Dog', 'Side_Plank', 'Glute_Bridge'],
  'natacion': ['Superman_Hold', 'Wall_Pushups', 'Dead_Bug'],
  'baloncesto': ['Reverse_Lunges', 'Bodyweight_Squat', 'Side_Plank'],
  'basquet': ['Reverse_Lunges', 'Bodyweight_Squat', 'Side_Plank'],
  'voleibol': ['Wall_Pushups', 'Glute_Bridge', 'Bird_Dog'],
  'voley': ['Wall_Pushups', 'Glute_Bridge', 'Bird_Dog'],
  'artes marciales': ['Side_Plank', 'Reverse_Lunges', 'Pushups'],
  'yoga': ['Bird_Dog', 'Dead_Bug', 'Glute_Bridge'],
  'pilates': ['Dead_Bug', 'Glute_Bridge', 'Side_Plank'],
};

List<String> _suggestedExerciseIds(
  List<String> selectedSports,
  Set<String> selectedEquipment,
  int days,
) {
  final sports = selectedSports
      .map(FoodSearchService.normalizeQuery)
      .map((sport) => _suggestedBySport[sport])
      .nonNulls
      .toList();
  final equipment = _suggestedWithEquipment.entries
      .where((entry) => selectedEquipment.contains(entry.key))
      .map((entry) => entry.value)
      .toList();
  return {
    if (sports.isNotEmpty) sports.first.first,
    if (equipment.isNotEmpty) equipment.first,
    for (final sport in sports.skip(1).take(2)) sport.first,
    ...equipment.skip(1),
    for (final sport in sports) ...sport.skip(1),
    if (selectedEquipment.contains('bands')) 'Resistance_Band_Curl',
    'Bodyweight_Squat',
    'Pushups',
    'Glute_Bridge',
    'Bird_Dog',
    'Dead_Bug',
    'Plank_Hold',
  }.take(days <= 2 ? 5 : 7).toList();
}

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
    this.showRecommendations = false,
  });

  final bool picking;
  final Set<String> excluded;
  final Set<Muscle> muscles;
  final bool showRecommendations;

  @override
  State<ExerciseLibrary> createState() => _ExerciseLibraryState();
}

class _ExerciseLibraryState extends State<ExerciseLibrary> {
  String _query = '';
  String? _equipment;
  late _EnvironmentFilter _environment = widget.showRecommendations
      ? _EnvironmentFilter.recommended
      : _EnvironmentFilter.all;
  int _muscleGroup = 0;
  late Set<Muscle> _selectedMuscles = Set<Muscle>.from(widget.muscles);

  @override
  void initState() {
    super.initState();
    if (_selectedMuscles.isNotEmpty) {
      final matchIdx = _muscleChips.indexWhere(
        (g) =>
            g.muscles.isNotEmpty && _selectedMuscles.every(g.muscles.contains),
      );
      if (matchIdx > 0) _muscleGroup = matchIdx;
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = HelpyTokens.of(context);
    final List<String> recommendations;
    if (_environment == _EnvironmentFilter.recommended) {
      final (sports, equipment, days) = context
          .select<AppProvider, (List<String>, Set<String>, int)>(
            (app) =>
                (app.sports, app.trainingEquipment, app.weeklyTrainingDays),
          );
      recommendations = _suggestedExerciseIds(sports, equipment, days);
    } else {
      recommendations = const [];
    }
    final terms = FoodSearchService.normalizeQuery(
      _query,
    ).split(' ').where((t) => t.isNotEmpty).toList();
    final activeMuscles = _selectedMuscles.isNotEmpty
        ? _selectedMuscles
        : _muscleChips[_muscleGroup].muscles;
    bool matchesBase(Exercise exercise) {
      if (widget.excluded.contains(exercise.id)) return false;
      if (_environment == _EnvironmentFilter.recommended &&
          !recommendations.contains(exercise.id)) {
        return false;
      }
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
      if (terms.isNotEmpty) {
        final searchable = FoodSearchService.normalizeQuery(
          '${exercise.name} ${exercise.equipment} ${exercise.primary.label}',
        );
        if (!terms.every(searchable.contains)) return false;
      }
      return true;
    }

    final primaryResults = <Exercise>[];
    final secondaryResults = <Exercise>[];
    for (final exercise in exercises) {
      if (!matchesBase(exercise)) continue;
      if (activeMuscles.isEmpty) {
        primaryResults.add(exercise);
      } else if (activeMuscles.contains(exercise.primary)) {
        primaryResults.add(exercise);
      } else if (exercise.secondary.any(activeMuscles.contains)) {
        secondaryResults.add(exercise);
      }
    }
    if (recommendations.isNotEmpty) {
      primaryResults.sort(
        (a, b) => recommendations
            .indexOf(a.id)
            .compareTo(recommendations.indexOf(b.id)),
      );
      secondaryResults.sort(
        (a, b) => recommendations
            .indexOf(a.id)
            .compareTo(recommendations.indexOf(b.id)),
      );
    }
    final hasAnyResult =
        primaryResults.isNotEmpty || secondaryResults.isNotEmpty;

    final muscleLabel = _selectedMuscles.isNotEmpty
        ? (_selectedMuscles.length == 1
              ? _selectedMuscles.first.label
              : '${_selectedMuscles.length} zonas')
        : (_muscleGroup == 0 ? 'Músculo' : _muscleChips[_muscleGroup].label);
    final equipmentList = exercises.map((e) => e.equipment).toSet().toList()
      ..sort();

    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.picking
              ? 'Añadir ejercicio'
              : _selectedMuscles.length == 1
              ? _selectedMuscles.first.label
              : 'Biblioteca de ejercicios',
        ),
      ),
      body: SafeArea(
        top: false,
        child: ResponsiveBody(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 6),
                child: TextField(
                  onChanged: (value) => setState(() => _query = value),
                  decoration: InputDecoration(
                    labelText: 'Buscar ejercicio, músculo o equipo',
                    prefixIcon: const Icon(Icons.search_rounded),
                    isDense: true,
                    suffixIcon: _query.isEmpty
                        ? null
                        : IconButton(
                            tooltip: 'Limpiar',
                            onPressed: () => setState(() => _query = ''),
                            icon: const Icon(Icons.close_rounded, size: 18),
                          ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
                child: Row(
                  children: [
                    Expanded(
                      child: PopupMenuButton<int>(
                        position: PopupMenuPosition.under,
                        color: c.surface,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                          side: BorderSide(color: c.border),
                        ),
                        onSelected: (value) => setState(() {
                          _muscleGroup = value;
                          _selectedMuscles = <Muscle>{};
                        }),
                        itemBuilder: (_) => [
                          for (final (idx, group) in _muscleChips.indexed)
                            CheckedPopupMenuItem(
                              value: idx,
                              checked:
                                  _selectedMuscles.isEmpty &&
                                  _muscleGroup == idx,
                              child: Text(group.label),
                            ),
                        ],
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 9,
                          ),
                          decoration: BoxDecoration(
                            color:
                                (_muscleGroup == 0 && _selectedMuscles.isEmpty)
                                ? c.surface
                                : c.accent.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color:
                                  (_muscleGroup == 0 &&
                                      _selectedMuscles.isEmpty)
                                  ? c.border
                                  : c.accent,
                            ),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                Icons.accessibility_new_rounded,
                                size: 16,
                                color:
                                    (_muscleGroup == 0 &&
                                        _selectedMuscles.isEmpty)
                                    ? c.inkSoft
                                    : c.accent,
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  muscleLabel,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color:
                                        (_muscleGroup == 0 &&
                                            _selectedMuscles.isEmpty)
                                        ? c.ink
                                        : c.accent,
                                  ),
                                ),
                              ),
                              Icon(
                                Icons.keyboard_arrow_down_rounded,
                                size: 17,
                                color: c.inkSoft,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: PopupMenuButton<String>(
                        position: PopupMenuPosition.under,
                        color: c.surface,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                          side: BorderSide(color: c.border),
                        ),
                        onSelected: (value) => setState(
                          () => _equipment = value.isEmpty ? null : value,
                        ),
                        itemBuilder: (_) => [
                          const PopupMenuItem(
                            value: '',
                            child: Text('Todo el equipo'),
                          ),
                          for (final equipment in equipmentList)
                            CheckedPopupMenuItem(
                              value: equipment,
                              checked: _equipment == equipment,
                              child: Text(equipment),
                            ),
                        ],
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 9,
                          ),
                          decoration: BoxDecoration(
                            color: _equipment == null
                                ? c.surface
                                : c.accent.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: _equipment == null ? c.border : c.accent,
                            ),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                Icons.tune_rounded,
                                size: 16,
                                color: _equipment == null
                                    ? c.inkSoft
                                    : c.accent,
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  _equipment ?? 'Equipo',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: _equipment == null
                                        ? c.ink
                                        : c.accent,
                                  ),
                                ),
                              ),
                              Icon(
                                Icons.keyboard_arrow_down_rounded,
                                size: 17,
                                color: c.inkSoft,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(
                height: 46,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 3,
                  ),
                  children: [
                    for (final item in [
                      if (widget.showRecommendations)
                        (env: _EnvironmentFilter.recommended, label: 'Para ti'),
                      (env: _EnvironmentFilter.all, label: 'Todos'),
                      (env: _EnvironmentFilter.home, label: 'En casa'),
                      (env: _EnvironmentFilter.gym, label: 'Gimnasio'),
                      (env: _EnvironmentFilter.warmup, label: 'Calentamiento'),
                      (env: _EnvironmentFilter.stretch, label: 'Estiramiento'),
                    ])
                      Padding(
                        padding: const EdgeInsets.only(right: 10),
                        child: ChoiceChip(
                          label: Text(item.label),
                          selected: _environment == item.env,
                          onSelected: (_) =>
                              setState(() => _environment = item.env),
                        ),
                      ),
                    if (_muscleGroup != 0 && widget.muscles.isEmpty)
                      Padding(
                        padding: const EdgeInsets.only(right: 10),
                        child: InputChip(
                          label: Text(_muscleChips[_muscleGroup].label),
                          onDeleted: () => setState(() => _muscleGroup = 0),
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
              const SizedBox(height: 8),
              Expanded(
                child: !hasAnyResult
                    ? const Padding(
                        padding: EdgeInsets.all(20),
                        child: Align(
                          alignment: Alignment.topLeft,
                          child: Text('No hay ejercicios para esta búsqueda.'),
                        ),
                      )
                    : ListView(
                        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                        keyboardDismissBehavior:
                            ScrollViewKeyboardDismissBehavior.onDrag,
                        children: [
                          if (activeMuscles.isEmpty) ...[
                            for (final (idx, exercise)
                                in primaryResults.indexed) ...[
                              if (idx > 0) const SizedBox(height: 8),
                              _buildExerciseTile(
                                context,
                                c,
                                exercise,
                                isSecondary: false,
                              ),
                            ],
                          ] else ...[
                            SectionHeader('Principales · $muscleLabel'),
                            const SizedBox(height: 8),
                            if (primaryResults.isEmpty)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 6),
                                child: Text(
                                  'No hay ejercicios principales con estos filtros.',
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: c.inkSoft,
                                  ),
                                ),
                              )
                            else
                              for (final (idx, exercise)
                                  in primaryResults.indexed) ...[
                                if (idx > 0) const SizedBox(height: 8),
                                _buildExerciseTile(
                                  context,
                                  c,
                                  exercise,
                                  isSecondary: false,
                                ),
                              ],
                            if (secondaryResults.isNotEmpty) ...[
                              const SizedBox(height: 14),
                              SectionHeader(
                                'Trabajo secundario · $muscleLabel',
                              ),
                              const SizedBox(height: 8),
                              for (final (idx, exercise)
                                  in secondaryResults.indexed) ...[
                                if (idx > 0) const SizedBox(height: 8),
                                _buildExerciseTile(
                                  context,
                                  c,
                                  exercise,
                                  isSecondary: true,
                                ),
                              ],
                            ],
                          ],
                        ],
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildExerciseTile(
    BuildContext context,
    HelpyTokens c,
    Exercise exercise, {
    required bool isSecondary,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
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
              color: isDark ? const Color(0xFF252A35) : const Color(0xFFF2F4F8),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: c.border),
            ),
            child: Padding(
              padding: const EdgeInsets.all(4),
              child: SizedBox(
                width: 80,
                height: 68,
                child: helpyExerciseArtwork(
                  context,
                  exercise,
                  1,
                  cacheWidth: 240,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  exercise.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 4),
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 7,
                          height: 7,
                          decoration: BoxDecoration(
                            color: isSecondary
                                ? const Color(0xFFF59E0B)
                                : kMusclePrimaryHighlight,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 5),
                        Flexible(
                          child: Text(
                            exercise.primary.label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: c.ink,
                            ),
                          ),
                        ),
                      ],
                    ),
                    Text(switch (exercise.id) {
                      'Chair_Dips' => 'Silla estable',
                      'Pullups' => 'Barra de dominadas',
                      _ => exercise.equipment,
                    }, style: Theme.of(context).textTheme.bodyMedium),
                    if (isSecondary)
                      PillBadge(
                        label: 'Secundario',
                        background: const Color(
                          0xFFF59E0B,
                        ).withValues(alpha: 0.14),
                        foreground: const Color(0xFFD97706),
                      ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 4),
          Icon(
            widget.picking ? Icons.add_rounded : Icons.chevron_right_rounded,
            color: c.accent,
          ),
        ],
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
    final summary = exerciseWeeklySummary(
      exercise,
      provider.training,
      profile: provider.profile,
    );
    final estKcal = estimatedExerciseKcal(
      exercise: exercise,
      weightKg: provider.profile.weight,
    ).round();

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
              if (exercise.hasAnimatedPreview) ...[
                AnimatedExercisePreview(exercise: exercise),
                const SizedBox(height: 14),
              ] else ...[
                AppCard(
                  color: c.tint,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 14,
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 46,
                        height: 46,
                        decoration: BoxDecoration(
                          color: c.surface,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: c.border),
                        ),
                        child: Icon(
                          exercise.isTimed
                              ? Icons.timer_outlined
                              : Icons.fitness_center_rounded,
                          color: c.accent,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              exercise.isTimed
                                  ? 'Por tiempo · ${exercise.defaultHoldSeconds} s'
                                  : 'Por repeticiones · Tempo ${exercise.tempo}',
                              style: text.titleSmall?.copyWith(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'MET ${exercise.met.toStringAsFixed(1)} (Compendio Ainsworth) · ${exercise.equipment}',
                              style: text.bodySmall?.copyWith(color: c.inkSoft),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
              ],
              AppCard(
                padding: const EdgeInsets.all(14),
                child: LayoutBuilder(
                  builder: (_, box) {
                    final sideBySide = box.maxWidth >= 310;
                    final atlasPanel = Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        SizedBox(
                          height: sideBySide ? 186 : 196,
                          child: FutureBuilder<AnatomyAtlas>(
                            future: AnatomyAtlas.load(
                              sex: context.read<AppProvider>().profile.sex,
                            ),
                            builder: (_, snap) {
                              final atlas = snap.data;
                              if (atlas == null) {
                                return const Center(
                                  child: CupertinoActivityIndicator(),
                                );
                              }
                              final colors = <Muscle, Color>{
                                exercise.primary: kMusclePrimaryHighlight,
                                for (final sec in exercise.secondary)
                                  sec: const Color(0xFFF59E0B),
                              };
                              return Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceEvenly,
                                children: [
                                  for (final view in [atlas.front, atlas.back])
                                    Expanded(
                                      child: Center(
                                        child: AspectRatio(
                                          aspectRatio:
                                              AnatomyView.width /
                                              AnatomyView.height,
                                          child: MuscleMap(
                                            view: view,
                                            loads: const {},
                                            customColors: colors,
                                          ),
                                        ),
                                      ),
                                    ),
                                ],
                              );
                            },
                          ),
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 10,
                          runSpacing: 4,
                          alignment: WrapAlignment.center,
                          children: [
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  width: 8,
                                  height: 8,
                                  decoration: const BoxDecoration(
                                    color: kMusclePrimaryHighlight,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  'Primario',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: c.inkSoft,
                                  ),
                                ),
                              ],
                            ),
                            if (exercise.secondary.isNotEmpty)
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Container(
                                    width: 8,
                                    height: 8,
                                    decoration: const BoxDecoration(
                                      color: Color(0xFFF59E0B),
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    'Secundario',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                      color: c.inkSoft,
                                    ),
                                  ),
                                ],
                              ),
                          ],
                        ),
                      ],
                    );
                    final progressPanel = Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                'Músculos y progreso',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: text.titleSmall?.copyWith(
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: 6,
                          runSpacing: 4,
                          children: [
                            PillBadge(
                              label: exercise.primary.label,
                              background: kMusclePrimaryHighlight.withValues(
                                alpha: 0.14,
                              ),
                              foreground: kMusclePrimaryHighlight,
                            ),
                            PillBadge(
                              label: summary.intensity.label,
                              background: c.tint,
                              foreground: c.accent,
                              borderColor: c.border,
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        _ExerciseMetricBox(
                          label: 'Series (7 d)',
                          value: '${summary.weeklySets}',
                          c: c,
                        ),
                        const SizedBox(height: 6),
                        _ExerciseMetricBox(
                          label: 'Mejor marca',
                          value: summary.bestLoadKg == null
                              ? '—'
                              : '${formatTrainingLoad(summary.bestLoadKg!)}×${summary.bestReps}',
                          c: c,
                        ),
                        const SizedBox(height: 6),
                        _ExerciseMetricBox(
                          label: '1RM est.',
                          value: summary.bestOneRepMax == null
                              ? '—'
                              : '${formatTrainingLoad(summary.bestOneRepMax!)} kg',
                          c: c,
                        ),
                      ],
                    );
                    if (!sideBySide) {
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          atlasPanel,
                          const SizedBox(height: 14),
                          Divider(height: 1, color: c.border),
                          const SizedBox(height: 14),
                          progressPanel,
                        ],
                      );
                    }
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Expanded(flex: 6, child: atlasPanel),
                        const SizedBox(width: 12),
                        Expanded(flex: 5, child: progressPanel),
                      ],
                    );
                  },
                ),
              ),
              const SizedBox(height: 12),
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      child: AppCard(
                        color: c.tint,
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  width: 28,
                                  height: 28,
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    color: c.carbs.withValues(alpha: 0.14),
                                    borderRadius: BorderRadius.circular(9),
                                  ),
                                  child: Icon(
                                    Icons.local_fire_department_rounded,
                                    size: 16,
                                    color: c.carbs,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    'Gasto aprox.',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: text.labelLarge,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: Text(
                                '~$estKcal kcal',
                                style: text.titleLarge?.copyWith(
                                  color: c.ink,
                                  fontWeight: FontWeight.w800,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              exercise.isTimed
                                  ? '${exercise.defaultHoldSeconds} s · MET ${exercise.met.toStringAsFixed(1)}'
                                  : '3×10 · MET ${exercise.met.toStringAsFixed(1)}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: text.bodySmall?.copyWith(color: c.inkSoft),
                            ),
                            const Spacer(),
                            const SizedBox(height: 10),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(999),
                              child: LinearProgressIndicator(
                                value: (exercise.met / 10.5).clamp(0.15, 1.0),
                                minHeight: 6,
                                backgroundColor: c.border,
                                color: exercise.met >= 7.5
                                    ? kMusclePrimaryHighlight
                                    : exercise.met >= 5.0
                                    ? const Color(0xFFF59E0B)
                                    : c.accent,
                              ),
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
                            Row(
                              children: [
                                Container(
                                  width: 28,
                                  height: 28,
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    color: c.accent.withValues(alpha: 0.12),
                                    borderRadius: BorderRadius.circular(9),
                                  ),
                                  child: Icon(
                                    Icons.speed_rounded,
                                    size: 16,
                                    color: c.accent,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    'Tempo y equipo',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: text.labelLarge,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: Text(
                                exercise.tempo,
                                style: text.titleLarge?.copyWith(
                                  fontWeight: FontWeight.w800,
                                  color: c.ink,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              exercise.equipment,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: text.bodySmall?.copyWith(color: c.inkSoft),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              AppCard(
                color: c.surface,
                padding: const EdgeInsets.all(14),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Container(
                      width: 38,
                      height: 38,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: c.water.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(11),
                      ),
                      child: Icon(Icons.air_rounded, size: 20, color: c.water),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Respiración',
                            style: text.titleSmall?.copyWith(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(exercise.breathing, style: text.bodyMedium),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              if (exercise.commonMistakes.isNotEmpty) ...[
                const SizedBox(height: 12),
                AppCard(
                  color: c.warning.withValues(alpha: 0.08),
                  borderColor: c.warning.withValues(alpha: 0.28),
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Errores frecuentes',
                        style: text.titleSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 10),
                      for (final (idx, mistake)
                          in exercise.commonMistakes.indexed)
                        Padding(
                          padding: EdgeInsets.only(
                            bottom: idx == exercise.commonMistakes.length - 1
                                ? 0
                                : 8,
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              Container(
                                width: 26,
                                height: 26,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: c.warning.withValues(alpha: 0.16),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Icon(
                                  Icons.warning_amber_rounded,
                                  size: 16,
                                  color: c.warning,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(mistake, style: text.bodyMedium),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              ],
              if (exercise.resolvedVariantExercises.isNotEmpty) ...[
                const SizedBox(height: 14),
                Text('Variantes relacionadas', style: text.titleMedium),
                const SizedBox(height: 8),
                GroupedSurface(
                  children: [
                    for (final variant in exercise.resolvedVariantExercises)
                      ListTile(
                        onTap: () => openExerciseDetail(context, variant),
                        leading: Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            color: c.tint,
                            borderRadius: BorderRadius.circular(11),
                            border: Border.all(color: c.border),
                          ),
                          child: Icon(
                            variant.isTimed
                                ? Icons.timer_outlined
                                : Icons.fitness_center_rounded,
                            size: 18,
                            color: c.accent,
                          ),
                        ),
                        title: Text(
                          variant.name,
                          style: const TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        subtitle: Text(
                          '${variant.equipment} · ${variant.isTimed ? '${variant.defaultHoldSeconds} s' : 'MET ${variant.met.toStringAsFixed(1)}'}',
                          style: TextStyle(fontSize: 12, color: c.inkSoft),
                        ),
                        trailing: Icon(
                          Icons.chevron_right_rounded,
                          color: c.inkSoft,
                        ),
                      ),
                  ],
                ),
              ],
              if (exercise.steps.isNotEmpty) ...[
                const SizedBox(height: 18),
                Text('Qué debes hacer', style: text.headlineSmall),
                const SizedBox(height: 10),
                AppCard(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (final (idx, step) in exercise.steps.indexed) ...[
                        if (idx > 0) ...[
                          const SizedBox(height: 10),
                          Divider(height: 1, color: c.border),
                          const SizedBox(height: 10),
                        ],
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Container(
                              width: 28,
                              height: 28,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: c.tint,
                                shape: BoxShape.circle,
                                border: Border.all(color: c.border),
                              ),
                              child: Text(
                                '${idx + 1}',
                                style: TextStyle(
                                  fontWeight: FontWeight.w800,
                                  color: c.accent,
                                  fontSize: 12.5,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(child: Text(step, style: text.bodyLarge)),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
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

class _ExerciseMetricBox extends StatelessWidget {
  const _ExerciseMetricBox({
    required this.label,
    required this.value,
    required this.c,
  });

  final String label;
  final String value;
  final HelpyTokens c;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: c.tint,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: c.border),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
        child: Column(
          children: [
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 11, color: c.inkSoft),
            ),
            const SizedBox(height: 3),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                value,
                style: TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w800,
                  color: c.ink,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
