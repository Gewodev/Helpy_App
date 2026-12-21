import 'dart:convert';
import 'training_set.dart';

class RoutineExerciseSpec {
  const RoutineExerciseSpec({
    required this.exerciseId,
    this.sets = 3,
    this.reps = 10,
    this.loadKg,
    this.durationSeconds,
  });

  final String exerciseId;
  final int sets;
  final int reps;
  final double? loadKg;
  final int? durationSeconds;

  int effectiveSeconds(Exercise exercise) =>
      (durationSeconds ?? exercise.defaultHoldSeconds).clamp(10, 300);

  RoutineExerciseSpec copyWith({
    int? sets,
    int? reps,
    double? loadKg,
    bool clearLoad = false,
    int? durationSeconds,
  }) => RoutineExerciseSpec(
    exerciseId: exerciseId,
    sets: sets ?? this.sets,
    reps: reps ?? this.reps,
    loadKg: clearLoad ? null : (loadKg ?? this.loadKg),
    durationSeconds: durationSeconds ?? this.durationSeconds,
  );

  Map<String, Object?> toJson() => {
    'id': exerciseId,
    'sets': sets,
    'reps': reps,
    if (loadKg != null) 'loadKg': loadKg,
    if (durationSeconds != null) 'sec': durationSeconds,
  };

  factory RoutineExerciseSpec.fromJson(Map<String, dynamic> map) =>
      RoutineExerciseSpec(
        exerciseId: map['id']! as String,
        sets: ((map['sets'] as num?)?.toInt() ?? 3).clamp(1, 10),
        reps: ((map['reps'] as num?)?.toInt() ?? 10).clamp(1, 300),
        loadKg: (map['loadKg'] as num?)?.toDouble(),
        durationSeconds: (map['sec'] as num?)?.toInt().clamp(10, 300),
      );
}

class RoutineSeriesGroup {
  const RoutineSeriesGroup({required this.exercises, this.repeatCount = 1});

  final List<RoutineExerciseSpec> exercises;
  final int repeatCount;

  Map<String, Object?> toJson() => {
    'repeat': repeatCount.clamp(1, 6),
    'items': [for (final e in exercises) e.toJson()],
  };

  factory RoutineSeriesGroup.fromJson(Map<String, dynamic> map) {
    final rawItems = map['items'];
    return RoutineSeriesGroup(
      repeatCount: ((map['repeat'] as num?)?.toInt() ?? 1).clamp(1, 6),
      exercises: rawItems is List
          ? rawItems
                .whereType<Map>()
                .map(
                  (e) => RoutineExerciseSpec.fromJson(
                    Map<String, dynamic>.from(e),
                  ),
                )
                .toList()
          : const [],
    );
  }
}

class WorkoutRoutine {
  const WorkoutRoutine({
    this.id,
    required this.name,
    required this.location,
    required this.exerciseIds,
    this.isBuiltIn = false,
    required this.createdAt,
    this.objective = 'Fuerza y técnica',
    this.level = 'General',
    this.defaultSets = 3,
    this.defaultReps = 10,
    this.restSeconds = 60,
    this.warmupIds = const [],
    this.cooldownIds = const [],
    this.warmupSeconds = const {},
    this.cooldownSeconds = const {},
    this.seriesGroups = const [],
    this.exerciseSpecs = const [],
    this.iconKey = 'fitness',
    this.accentColorValue,
    this.scheduledWeekdays = const [],
    this.scheduledTime,
  });

  final int? id;
  final String name;
  final String location; // 'En casa' o 'Gimnasio'
  final List<String> exerciseIds;
  final bool isBuiltIn;
  final int createdAt;
  final String objective;
  final String level;
  final int defaultSets;
  final int defaultReps;
  final int restSeconds;
  final List<String> warmupIds;
  final List<String> cooldownIds;
  final Map<String, int> warmupSeconds;
  final Map<String, int> cooldownSeconds;
  final List<RoutineSeriesGroup> seriesGroups;
  final List<RoutineExerciseSpec> exerciseSpecs;
  final String iconKey;
  final int? accentColorValue;
  final List<int> scheduledWeekdays;
  final String? scheduledTime;

  int warmupSecondsFor(Exercise ex) =>
      (warmupSeconds[ex.id] ?? 40).clamp(15, 180);

  int cooldownSecondsFor(Exercise ex) =>
      (cooldownSeconds[ex.id] ?? 35).clamp(15, 180);

  List<RoutineSeriesGroup> get effectiveSeriesGroups {
    if (seriesGroups.isNotEmpty) return seriesGroups;
    final items = resolvedExercises;
    if (items.isEmpty) return const [];
    return [
      RoutineSeriesGroup(
        repeatCount: defaultSets.clamp(1, 6),
        exercises: [for (final ex in items) specFor(ex.id)],
      ),
    ];
  }

  String get scheduleKey =>
      id != null ? 'custom_$id' : 'builtin_${name.toLowerCase()}';

  bool isScheduledFor(DateTime day) => scheduledWeekdays.contains(day.weekday);

  RoutineExerciseSpec specFor(String exerciseId) {
    for (final spec in exerciseSpecs) {
      if (spec.exerciseId == exerciseId) return spec;
    }
    final ex = exerciseById[exerciseId];
    if (ex != null && ex.isTimed) {
      final sec = ex.defaultHoldSeconds;
      return RoutineExerciseSpec(
        exerciseId: exerciseId,
        sets: defaultSets,
        reps: sec,
        durationSeconds: sec,
      );
    }
    final isBodyweight =
        ex == null ||
        ex.equipment == 'Peso corporal' ||
        ex.equipment == 'Calentamiento' ||
        ex.equipment == 'Estiramiento';
    return RoutineExerciseSpec(
      exerciseId: exerciseId,
      sets: defaultSets,
      reps: defaultReps,
      loadKg: isBodyweight ? null : (location == 'En casa' ? 10.0 : 20.0),
    );
  }

  WorkoutRoutine copyWith({
    int? id,
    String? name,
    String? location,
    List<String>? exerciseIds,
    bool? isBuiltIn,
    int? createdAt,
    String? objective,
    String? level,
    int? defaultSets,
    int? defaultReps,
    int? restSeconds,
    List<String>? warmupIds,
    List<String>? cooldownIds,
    Map<String, int>? warmupSeconds,
    Map<String, int>? cooldownSeconds,
    List<RoutineSeriesGroup>? seriesGroups,
    List<RoutineExerciseSpec>? exerciseSpecs,
    String? iconKey,
    int? accentColorValue,
    List<int>? scheduledWeekdays,
    String? scheduledTime,
    bool clearScheduleTime = false,
  }) => WorkoutRoutine(
    id: id ?? this.id,
    name: name ?? this.name,
    location: location ?? this.location,
    exerciseIds: exerciseIds ?? this.exerciseIds,
    isBuiltIn: isBuiltIn ?? this.isBuiltIn,
    createdAt: createdAt ?? this.createdAt,
    objective: objective ?? this.objective,
    level: level ?? this.level,
    defaultSets: defaultSets ?? this.defaultSets,
    defaultReps: defaultReps ?? this.defaultReps,
    restSeconds: restSeconds ?? this.restSeconds,
    warmupIds: warmupIds ?? this.warmupIds,
    cooldownIds: cooldownIds ?? this.cooldownIds,
    warmupSeconds: warmupSeconds ?? this.warmupSeconds,
    cooldownSeconds: cooldownSeconds ?? this.cooldownSeconds,
    seriesGroups: seriesGroups ?? this.seriesGroups,
    exerciseSpecs: exerciseSpecs ?? this.exerciseSpecs,
    iconKey: iconKey ?? this.iconKey,
    accentColorValue: accentColorValue ?? this.accentColorValue,
    scheduledWeekdays: scheduledWeekdays ?? this.scheduledWeekdays,
    scheduledTime: clearScheduleTime
        ? null
        : (scheduledTime ?? this.scheduledTime),
  );

  List<Exercise> get resolvedExercises => [
    for (final exerciseId in exerciseIds)
      ?exercises.where((e) => e.id == exerciseId).firstOrNull,
  ];

  bool get _hasLowerFocus => resolvedExercises.any(
    (e) =>
        e.primary == Muscle.quads ||
        e.primary == Muscle.glutes ||
        e.primary == Muscle.hamstrings ||
        e.primary == Muscle.calves ||
        e.primary == Muscle.adductors,
  );

  List<Exercise> get resolvedWarmup {
    if (warmupIds.contains('__none__')) return const [];
    if (warmupIds.isNotEmpty) {
      return [for (final id in warmupIds) ?exerciseById[id]];
    }
    final items = resolvedExercises;
    if (items.isNotEmpty &&
        items.every(
          (e) =>
              e.equipment == 'Calentamiento' || e.equipment == 'Estiramiento',
        )) {
      return const [];
    }
    final fallbackIds = _hasLowerFocus
        ? const ['Jumping_Jacks', 'High_Knees', 'Worlds_Greatest_Stretch']
        : const ['Arm_Circles', 'Inchworm', 'Cat_Cow_Stretch'];
    return [for (final id in fallbackIds) ?exerciseById[id]];
  }

  List<Exercise> get resolvedCooldown {
    if (cooldownIds.contains('__none__')) return const [];
    if (cooldownIds.isNotEmpty) {
      return [for (final id in cooldownIds) ?exerciseById[id]];
    }
    final items = resolvedExercises;
    if (items.isNotEmpty && items.every((e) => e.equipment == 'Estiramiento')) {
      return const [];
    }
    final fallbackIds = _hasLowerFocus
        ? const ['Hamstring_Stretch', 'Standing_Quad_Stretch', 'Childs_Pose']
        : const ['Childs_Pose', 'Cat_Cow_Stretch'];
    return [for (final id in fallbackIds) ?exerciseById[id]];
  }

  List<({String title, String subtitle, List<Exercise> items, bool timed})>
  get phases {
    final warmup = resolvedWarmup;
    final main = resolvedExercises;
    final cooldown = resolvedCooldown;
    return [
      if (warmup.isNotEmpty)
        (
          title: 'Calentamiento',
          subtitle: '40 s por movimiento · movilidad y pulso',
          items: warmup,
          timed: true,
        ),
      if (main.isNotEmpty)
        (
          title: 'Bloque principal',
          subtitle: '$defaultSets×$defaultReps · ${restSeconds}s descanso',
          items: main,
          timed: false,
        ),
      if (cooldown.isNotEmpty)
        (
          title: 'Vuelta a la calma',
          subtitle: '35 s por estiramiento · descarga muscular',
          items: cooldown,
          timed: true,
        ),
    ];
  }

  int get estimatedMinutes {
    final warmupSec = resolvedWarmup.length * 40;
    final mainSec = resolvedExercises.fold<int>(0, (sum, ex) {
      final spec = specFor(ex.id);
      final workPerSet = ex.isTimed ? spec.effectiveSeconds(ex) : 35;
      return sum + spec.sets * (workPerSet + restSeconds);
    });
    final cooldownSec = resolvedCooldown.length * 35;
    return ((warmupSec + mainSec + cooldownSec) / 60).round().clamp(5, 180);
  }

  Set<String> get requiredEquipment => {
    for (final exercise in resolvedExercises) exercise.equipment,
  };

  Map<String, Object?> toRow(int userId) {
    final useV2 =
        warmupIds.isNotEmpty ||
        cooldownIds.isNotEmpty ||
        warmupSeconds.isNotEmpty ||
        cooldownSeconds.isNotEmpty ||
        seriesGroups.isNotEmpty ||
        exerciseSpecs.isNotEmpty ||
        iconKey != 'fitness' ||
        accentColorValue != null ||
        scheduledWeekdays.isNotEmpty ||
        scheduledTime != null ||
        defaultSets != 3 ||
        defaultReps != 10 ||
        restSeconds != 60;
    final encoded = useV2
        ? jsonEncode({
            'v': 2,
            'ids': exerciseIds,
            if (warmupIds.isNotEmpty) 'warmup': warmupIds,
            if (cooldownIds.isNotEmpty) 'cooldown': cooldownIds,
            if (warmupSeconds.isNotEmpty) 'wSec': warmupSeconds,
            if (cooldownSeconds.isNotEmpty) 'cSec': cooldownSeconds,
            if (seriesGroups.isNotEmpty)
              'series': [for (final g in seriesGroups) g.toJson()],
            if (exerciseSpecs.isNotEmpty)
              'specs': [for (final s in exerciseSpecs) s.toJson()],
            if (iconKey != 'fitness') 'icon': iconKey,
            if (accentColorValue != null) 'color': accentColorValue,
            if (scheduledWeekdays.isNotEmpty) 'days': scheduledWeekdays,
            if (scheduledTime != null) 'time': scheduledTime,
            if (defaultSets != 3) 'sets': defaultSets,
            if (defaultReps != 10) 'reps': defaultReps,
            if (restSeconds != 60) 'rest': restSeconds,
          })
        : jsonEncode(exerciseIds);
    return {
      'user_id': userId,
      'name': name,
      'location': location,
      'exercise_ids': encoded,
      'created_at': createdAt,
    };
  }

  factory WorkoutRoutine.fromRow(Map<String, Object?> row) {
    final decoded = jsonDecode(row['exercise_ids']! as String);
    if (decoded is Map) {
      final map = Map<String, dynamic>.from(decoded);
      final rawIds = map['ids'];
      final rawWarmup = map['warmup'];
      final rawCooldown = map['cooldown'];
      final rawWSec = map['wSec'];
      final rawCSec = map['cSec'];
      final rawSeries = map['series'];
      final rawSpecs = map['specs'];
      final rawDays = map['days'];
      Map<String, int> parseSecMap(Object? raw) {
        if (raw is! Map) return const {};
        return {
          for (final entry in raw.entries)
            if (entry.value is num)
              entry.key.toString(): (entry.value as num).toInt().clamp(15, 180),
        };
      }

      return WorkoutRoutine(
        id: row['id'] as int?,
        name: row['name']! as String,
        location: row['location']! as String,
        exerciseIds: rawIds is List ? rawIds.cast<String>() : const [],
        warmupIds: rawWarmup is List ? rawWarmup.cast<String>() : const [],
        cooldownIds: rawCooldown is List
            ? rawCooldown.cast<String>()
            : const [],
        warmupSeconds: parseSecMap(rawWSec),
        cooldownSeconds: parseSecMap(rawCSec),
        seriesGroups: rawSeries is List
            ? rawSeries
                  .whereType<Map>()
                  .map(
                    (g) => RoutineSeriesGroup.fromJson(
                      Map<String, dynamic>.from(g),
                    ),
                  )
                  .toList()
            : const [],
        exerciseSpecs: rawSpecs is List
            ? rawSpecs
                  .whereType<Map>()
                  .map(
                    (e) => RoutineExerciseSpec.fromJson(
                      Map<String, dynamic>.from(e),
                    ),
                  )
                  .toList()
            : const [],
        iconKey: (map['icon'] as String?) ?? 'fitness',
        accentColorValue: (map['color'] as num?)?.toInt(),
        scheduledWeekdays: rawDays is List
            ? rawDays.whereType<num>().map((e) => e.toInt()).toList()
            : const [],
        scheduledTime: map['time'] as String?,
        defaultSets: (map['sets'] as num?)?.toInt() ?? 3,
        defaultReps: (map['reps'] as num?)?.toInt() ?? 10,
        restSeconds: (map['rest'] as num?)?.toInt() ?? 60,
        isBuiltIn: false,
        createdAt: row['created_at']! as int,
      );
    }
    return WorkoutRoutine(
      id: row['id'] as int?,
      name: row['name']! as String,
      location: row['location']! as String,
      exerciseIds: decoded is List ? decoded.cast<String>() : const [],
      isBuiltIn: false,
      createdAt: row['created_at']! as int,
    );
  }
}

const builtInRoutines = <WorkoutRoutine>[
  WorkoutRoutine(
    name: 'Cuerpo completo sin equipo',
    location: 'En casa',
    objective: 'Fuerza funcional',
    level: 'Inicial',
    defaultSets: 3,
    defaultReps: 12,
    restSeconds: 45,
    warmupIds: ['Arm_Circles', 'Jumping_Jacks', 'Worlds_Greatest_Stretch'],
    exerciseIds: [
      'Pushups',
      'Bodyweight_Squat',
      'Reverse_Lunges',
      'Glute_Bridge',
      'Plank_Hold',
      'Mountain_Climbers',
    ],
    cooldownIds: ['Hamstring_Stretch', 'Childs_Pose'],
    isBuiltIn: true,
    createdAt: 0,
  ),
  WorkoutRoutine(
    name: 'Fuerza en casa con mancuernas',
    location: 'En casa',
    objective: 'Hipertrofia general',
    level: 'Intermedio',
    defaultSets: 3,
    defaultReps: 10,
    restSeconds: 60,
    warmupIds: ['Arm_Circles', 'Inchworm', 'Bird_Dog'],
    exerciseIds: [
      'Dumbbell_Bench_Press',
      'One_Arm_Dumbbell_Row',
      'Arnold_Press',
      'Goblet_Squat',
      'Bulgarian_Split_Squat',
      'Hammer_Curls',
    ],
    cooldownIds: ['Childs_Pose', 'Standing_Quad_Stretch'],
    isBuiltIn: true,
    createdAt: 0,
  ),
  WorkoutRoutine(
    name: 'Core y estabilidad postural',
    location: 'En casa',
    objective: 'Control abdominal',
    level: 'General',
    defaultSets: 3,
    defaultReps: 12,
    restSeconds: 45,
    warmupIds: ['Cat_Cow_Stretch', 'Bird_Dog'],
    exerciseIds: [
      'Plank_Hold',
      'Dead_Bug',
      'Bicycle_Crunch',
      'Side_Plank',
      'Russian_Twist',
    ],
    cooldownIds: ['Childs_Pose', 'Kneeling_Hip_Flexor_Stretch'],
    isBuiltIn: true,
    createdAt: 0,
  ),
  WorkoutRoutine(
    name: 'Empuje: pecho, hombro y tríceps',
    location: 'Gimnasio',
    objective: 'Tren superior empuje',
    level: 'Intermedio',
    defaultSets: 4,
    defaultReps: 10,
    restSeconds: 75,
    warmupIds: ['Arm_Circles', 'Inchworm', 'Cat_Cow_Stretch'],
    exerciseIds: [
      'Barbell_Bench_Press_-_Medium_Grip',
      'Incline_Dumbbell_Press',
      'Side_Lateral_Raise',
      'Triceps_Pushdown',
    ],
    cooldownIds: ['Childs_Pose', 'Worlds_Greatest_Stretch'],
    isBuiltIn: true,
    createdAt: 0,
  ),
  WorkoutRoutine(
    name: 'Tirón: espalda y bíceps',
    location: 'Gimnasio',
    objective: 'Tren superior tracción',
    level: 'Intermedio',
    defaultSets: 4,
    defaultReps: 10,
    restSeconds: 75,
    warmupIds: ['Arm_Circles', 'Cat_Cow_Stretch', 'Bird_Dog'],
    exerciseIds: [
      'Wide-Grip_Lat_Pulldown',
      'Bent_Over_Barbell_Row',
      'Seated_Cable_Rows',
      'Face_Pull',
      'Hammer_Curls',
    ],
    cooldownIds: ['Childs_Pose', 'Hamstring_Stretch'],
    isBuiltIn: true,
    createdAt: 0,
  ),
  WorkoutRoutine(
    name: 'Pierna y glúteo completos',
    location: 'Gimnasio',
    objective: 'Tren inferior fuerza',
    level: 'Intermedio',
    defaultSets: 4,
    defaultReps: 10,
    restSeconds: 90,
    warmupIds: ['High_Knees', 'Jumping_Jacks', 'Worlds_Greatest_Stretch'],
    exerciseIds: [
      'Barbell_Squat',
      'Barbell_Hip_Thrust',
      'Leg_Press',
      'Lying_Leg_Curls',
      'Standing_Calf_Raises',
    ],
    cooldownIds: [
      'Hamstring_Stretch',
      'Standing_Quad_Stretch',
      'Kneeling_Hip_Flexor_Stretch',
    ],
    isBuiltIn: true,
    createdAt: 0,
  ),
  WorkoutRoutine(
    name: 'Torso completo de fuerza',
    location: 'Gimnasio',
    objective: 'Equilibrio empuje-tirón',
    level: 'Intermedio',
    defaultSets: 3,
    defaultReps: 10,
    restSeconds: 75,
    warmupIds: ['Arm_Circles', 'Inchworm', 'Bird_Dog'],
    exerciseIds: [
      'Dumbbell_Bench_Press',
      'Chest_Supported_Row',
      'Arnold_Press',
      'Cable_Fly',
      'Preacher_Curl',
      'Overhead_Triceps_Extension',
    ],
    cooldownIds: ['Childs_Pose', 'Cat_Cow_Stretch'],
    isBuiltIn: true,
    createdAt: 0,
  ),
  WorkoutRoutine(
    name: 'Activación y movilidad rápida',
    location: 'En casa',
    objective: 'Calentamiento dinámico',
    level: 'Inicial',
    defaultSets: 2,
    defaultReps: 12,
    restSeconds: 30,
    exerciseIds: [
      'Arm_Circles',
      'Jumping_Jacks',
      'High_Knees',
      'Inchworm',
      'Bird_Dog',
    ],
    cooldownIds: ['Cat_Cow_Stretch', 'Childs_Pose'],
    isBuiltIn: true,
    createdAt: 0,
  ),
  WorkoutRoutine(
    name: 'Estiramiento y descarga muscular',
    location: 'En casa',
    objective: 'Movilidad y recuperación',
    level: 'General',
    defaultSets: 2,
    defaultReps: 1,
    restSeconds: 20,
    exerciseIds: [
      'Cat_Cow_Stretch',
      'Worlds_Greatest_Stretch',
      'Kneeling_Hip_Flexor_Stretch',
      'Hamstring_Stretch',
      'Standing_Quad_Stretch',
      'Childs_Pose',
    ],
    isBuiltIn: true,
    createdAt: 0,
  ),
  WorkoutRoutine(
    name: 'Calistenia y core en casa',
    location: 'En casa',
    objective: 'Empuje, abdomen y control corporal',
    level: 'Intermedio',
    defaultSets: 3,
    defaultReps: 10,
    restSeconds: 50,
    warmupIds: ['Arm_Circles', 'Jumping_Jacks', 'Bird_Dog'],
    exerciseIds: [
      'Chair_Dips',
      'Pushups',
      'Pike_Pushups',
      'Ab_Wheel_Rollout',
      'Wall_Sit',
      'Hollow_Body_Hold',
      'Plank_Hold',
    ],
    cooldownIds: ['Cat_Cow_Stretch', 'Childs_Pose'],
    isBuiltIn: true,
    createdAt: 0,
  ),
  WorkoutRoutine(
    name: 'Progresión de flexiones en casa',
    location: 'En casa',
    objective: 'Pecho, hombros y tríceps sin equipo',
    level: 'Progresivo',
    defaultSets: 3,
    defaultReps: 10,
    restSeconds: 60,
    warmupIds: ['Arm_Circles', 'Scapular_Pushups'],
    exerciseIds: [
      'Incline_Pushups',
      'Pushups',
      'Wide_Pushups',
      'Diamond_Pushups',
      'Pike_Pushups',
      'Archer_Pushups',
    ],
    cooldownIds: ['Childs_Pose', 'Cat_Cow_Stretch'],
    isBuiltIn: true,
    createdAt: 0,
  ),
  WorkoutRoutine(
    name: 'Empuje calisténico (Hombros 3D + Tríceps)',
    location: 'En casa',
    objective: 'Anchura en V y grosor de tríceps',
    level: 'Intermedio',
    defaultSets: 4,
    defaultReps: 10,
    restSeconds: 75,
    warmupIds: [
      'Skip_Rope_Toes',
      'Towel_Shoulder_Rotations',
      'Wall_Slides_Mobility',
      'Pushup_Plus_Serratus',
    ],
    exerciseIds: [
      'Chair_Elevated_Pike_Pushup',
      'Decline_Backpack_Pushup',
      'Pseudo_Planche_Pushup',
      'Chair_Bodyweight_Skullcrusher',
      'Chair_Dips_Backpack',
      'Diamond_Pushup_Pause',
    ],
    cooldownIds: [
      'Decompression_Hang_Chair',
      'Cobra_Posture_Stretch',
      'Doorway_Chest_Stretch',
      'Wall_Chin_Tucks',
    ],
    isBuiltIn: true,
    createdAt: 0,
  ),
  WorkoutRoutine(
    name: 'Tirón calisténico (Espalda + Bíceps)',
    location: 'En casa',
    objective: 'Fuerza de tracción y postura escapular',
    level: 'Intermedio',
    defaultSets: 4,
    defaultReps: 10,
    restSeconds: 75,
    warmupIds: [
      'Towel_Shoulder_Rotations',
      'Wall_Slides_Mobility',
      'Floor_YWT_Raises',
    ],
    exerciseIds: [
      'Table_Inverted_Row_Pronated',
      'Table_Inverted_Row_Supinated',
      'Door_Towel_Row',
      'Band_Assisted_Pullups',
      'Towel_Stepped_Curl',
      'Backpack_DB_Shrugs',
      'Bar_Grip_Dead_Hang',
    ],
    cooldownIds: [
      'Decompression_Hang_Chair',
      'Doorway_Chest_Stretch',
      'Wall_Chin_Tucks',
    ],
    isBuiltIn: true,
    createdAt: 0,
  ),
  WorkoutRoutine(
    name: 'Piernas explosivas + Core de acero',
    location: 'En casa',
    objective: 'Potencia vertical, glúteo y abdomen',
    level: 'Intermedio',
    defaultSets: 4,
    defaultReps: 10,
    restSeconds: 75,
    warmupIds: [
      'Skip_Rope_Toes',
      'Hip_Swings_Dynamic',
      'Ankle_Mobility_Wall',
      'Lunge_Squat_Mobility_Flow',
    ],
    exerciseIds: [
      'Line_Hops_Timed',
      'Pogo_Jumps',
      'Skater_Jumps_Single_Leg',
      'Bulgarian_Split_Squat_Chair',
      'Single_Leg_Glute_Bridge_Pause',
      'Single_Leg_Step_Calf_Raise',
      'Hollow_Body_Hold_Core',
      'Plank_RKC_Hold',
    ],
    cooldownIds: [
      'Hip_Hamstring_Mobility_Stretch',
      'Cobra_Posture_Stretch',
      'Standing_Calf_Wall_Stretch',
    ],
    isBuiltIn: true,
    createdAt: 0,
  ),
  WorkoutRoutine(
    name: '100 % Solo Piso (Sin equipo)',
    location: 'En casa',
    objective: 'Cuerpo completo en 2 m²',
    level: 'General',
    defaultSets: 3,
    defaultReps: 10,
    restSeconds: 60,
    warmupIds: [
      'Skip_Rope_Toes',
      'Towel_Shoulder_Rotations',
      'Wall_Slides_Mobility',
      'Pushup_Plus_Serratus',
    ],
    exerciseIds: [
      'Floor_Pike_Pushup',
      'Archer_Floor_Pushup',
      'Diamond_Pushup_Pause',
      'Floor_YWT_Raises',
      'Supinated_Floor_Planche_Hold',
      'Split_Jump_Lunges',
      'Single_Leg_Glute_Bridge_Pause',
      'Hollow_Body_Hold_Core',
    ],
    cooldownIds: [
      'Cobra_Posture_Stretch',
      'Hip_Hamstring_Mobility_Stretch',
      'Wall_Chin_Tucks',
    ],
    isBuiltIn: true,
    createdAt: 0,
  ),
  WorkoutRoutine(
    name: 'Full Body Esencial (Gimnasio)',
    location: 'Gimnasio',
    objective: 'Fuerza e hipertrofia (3 días)',
    level: 'General',
    defaultSets: 3,
    defaultReps: 10,
    restSeconds: 90,
    warmupIds: ['Arm_Circles', 'Lunge_Squat_Mobility_Flow'],
    exerciseIds: [
      'Barbell_Squat',
      'Barbell_Bench_Press_-_Medium_Grip',
      'Lat_Pulldown_Neutral_Grip',
      'Hip_Thrust_Barbell',
      'Seated_Chair_Shoulder_Press',
      'Cable_Tricep_Pushdown_Rope',
    ],
    cooldownIds: ['Hip_Hamstring_Mobility_Stretch', 'Doorway_Chest_Stretch'],
    isBuiltIn: true,
    createdAt: 0,
  ),
];
