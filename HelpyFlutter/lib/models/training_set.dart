import 'dart:math' as math;

const keptTrainingSessions = 12;
const keptLegacySets = 250;

String formatTrainingLoad(double value) => value
    .toStringAsFixed(value.truncateToDouble() == value ? 0 : 2)
    .replaceFirst(RegExp(r'(\.\d)0$'), r'$1')
    .replaceAll('.', ',');

double? estimateOneRepMax(double load, int reps) {
  if (!load.isFinite || load <= 0 || reps < 1 || reps > 12) return null;
  return reps == 1 ? load : load * (1 + reps / 30);
}

enum Muscle {
  chest('Pecho', 44),
  shoulders('Hombros', 38),
  biceps('Bíceps', 28),
  triceps('Tríceps', 28),
  forearms('Antebrazos', 28),
  core('Abdomen', 28),
  obliques('Oblicuos', 28),
  traps('Trapecios', 44),
  lats('Dorsales', 46),
  upperBack('Espalda alta y dorsales', 46),
  lowerBack('Espalda baja', 54),
  glutes('Glúteos', 50),
  quads('Cuádriceps', 54),
  adductors('Aductores', 48),
  hamstrings('Isquiotibiales', 54),
  calves('Gemelos', 28);

  const Muscle(this.label, this.recoveryHours);
  final String label;
  final int recoveryHours;
}

class Exercise {
  const Exercise(
    this.id,
    this.name,
    this.primary,
    this.equipment, [
    this.secondary = const [],
  ]);
  final String id;
  final String name;
  final Muscle primary;
  final String equipment;
  final List<Muscle> secondary;

  String photo(int position) => 'assets/exercises/$id-$position.webp';
}

// Exercise identities and primary muscle groups adapted from free-exercise-db (public domain).
const exercises = [
  Exercise(
    'Barbell_Bench_Press_-_Medium_Grip',
    'Press de banca',
    Muscle.chest,
    'Barra',
    [Muscle.shoulders, Muscle.triceps],
  ),
  Exercise('Barbell_Squat', 'Sentadilla con barra', Muscle.quads, 'Barra', [
    Muscle.glutes,
    Muscle.hamstrings,
  ]),
  Exercise('Barbell_Deadlift', 'Peso muerto', Muscle.lowerBack, 'Barra', [
    Muscle.glutes,
    Muscle.hamstrings,
    Muscle.forearms,
  ]),
  Exercise(
    'Bent_Over_Barbell_Row',
    'Remo con barra',
    Muscle.upperBack,
    'Barra',
    [Muscle.lats, Muscle.biceps],
  ),
  Exercise('Pullups', 'Dominadas', Muscle.lats, 'Peso corporal', [
    Muscle.upperBack,
    Muscle.biceps,
    Muscle.forearms,
  ]),
  Exercise(
    'Dumbbell_Shoulder_Press',
    'Press de hombros',
    Muscle.shoulders,
    'Mancuernas',
    [Muscle.triceps],
  ),
  Exercise(
    'Dumbbell_Bicep_Curl',
    'Curl con mancuernas',
    Muscle.biceps,
    'Mancuernas',
    [Muscle.forearms],
  ),
  Exercise('Triceps_Pushdown', 'Extensión de tríceps', Muscle.triceps, 'Polea'),
  Exercise('Crunches', 'Flexión abdominal', Muscle.core, 'Peso corporal'),
  Exercise(
    'Dumbbell_Side_Bend',
    'Flexión lateral con mancuerna',
    Muscle.obliques,
    'Mancuernas',
  ),
  Exercise('Barbell_Shrug', 'Encogimientos con barra', Muscle.traps, 'Barra'),
  Exercise('Thigh_Adductor', 'Aducción de cadera', Muscle.adductors, 'Máquina'),
  Exercise('Barbell_Hip_Thrust', 'Empuje de cadera', Muscle.glutes, 'Barra', [
    Muscle.hamstrings,
  ]),
  Exercise('Lying_Leg_Curls', 'Curl femoral', Muscle.hamstrings, 'Máquina'),
  Exercise(
    'Standing_Calf_Raises',
    'Elevación de talones',
    Muscle.calves,
    'Máquina',
  ),
  Exercise('Pushups', 'Flexiones', Muscle.chest, 'Peso corporal', [
    Muscle.shoulders,
    Muscle.triceps,
  ]),
  Exercise('Leg_Press', 'Prensa de piernas', Muscle.quads, 'Máquina', [
    Muscle.glutes,
  ]),
  Exercise('Wide-Grip_Lat_Pulldown', 'Jalón al pecho', Muscle.lats, 'Polea', [
    Muscle.biceps,
  ]),
  Exercise('Seated_Cable_Rows', 'Remo sentado', Muscle.upperBack, 'Polea', [
    Muscle.biceps,
    Muscle.lats,
  ]),
  Exercise(
    'Dumbbell_Lunges',
    'Zancadas con mancuernas',
    Muscle.quads,
    'Mancuernas',
    [Muscle.glutes],
  ),
  Exercise(
    'Incline_Dumbbell_Press',
    'Press inclinado',
    Muscle.chest,
    'Mancuernas',
    [Muscle.shoulders, Muscle.triceps],
  ),
  Exercise('Hammer_Curls', 'Curl martillo', Muscle.biceps, 'Mancuernas', [
    Muscle.forearms,
  ]),
  Exercise(
    'Side_Lateral_Raise',
    'Elevación lateral',
    Muscle.shoulders,
    'Mancuernas',
    [Muscle.traps],
  ),
  Exercise('Face_Pull', 'Tirón al rostro', Muscle.shoulders, 'Polea', [
    Muscle.traps,
  ]),
];

class TrainingSet {
  const TrainingSet({
    required this.exerciseId,
    required this.load,
    required this.reps,
    required this.date,
    this.sessionId,
  });
  final String exerciseId;
  final double load;
  final int reps;
  final DateTime date;
  final int? sessionId;

  Exercise? get exercise =>
      exercises.where((item) => item.id == exerciseId).firstOrNull;
  double? get oneRepMax => estimateOneRepMax(load, reps);

  Map<String, Object?> toRow(int userId) => {
    'user_id': userId,
    'exercise_id': exerciseId,
    'load': load,
    'reps': reps,
    'timestamp': date.millisecondsSinceEpoch,
    'session_id': sessionId,
  };

  factory TrainingSet.fromRow(Map<String, Object?> row) => TrainingSet(
    exerciseId: row['exercise_id']! as String,
    load: (row['load']! as num).toDouble(),
    reps: row['reps']! as int,
    date: DateTime.fromMillisecondsSinceEpoch(row['timestamp']! as int),
    sessionId: row['session_id'] as int?,
  );
}

/// Load decays over time. The model describes logged training volume only.
double muscleLoad(
  Muscle muscle,
  Iterable<TrainingSet> sets,
  DateTime now, {
  Muscle? also,
}) {
  var load = 0.0;
  for (final set in sets) {
    final exercise = set.exercise;
    if (exercise == null) continue;
    final share = exercise.primary == muscle || exercise.primary == also
        ? 1.0
        : exercise.secondary.contains(muscle) ||
              exercise.secondary.contains(also)
        ? .4
        : 0.0;
    final hours = now.difference(set.date).inMinutes / 60;
    if (hours < 0 || share == 0) continue;
    load += share * math.exp(-hours / muscle.recoveryHours);
  }
  return load;
}
