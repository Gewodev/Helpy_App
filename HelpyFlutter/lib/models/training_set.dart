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
    this.steps = const [],
  ]);

  final String id;
  final String name;
  final Muscle primary;
  final String equipment;
  final List<Muscle> secondary;
  final List<String> steps;

  bool get isHomeFriendly =>
      equipment == 'Peso corporal' || equipment == 'Mancuernas';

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
    [
      'Apoya escápulas firmes en el banco y pies estables en el suelo.',
      'Desciende la barra de forma controlada hacia la línea media del pecho.',
      'Empuja en vertical manteniendo codos a ~45 grados respecto al torso.',
    ],
  ),
  Exercise(
    'Barbell_Squat',
    'Sentadilla con barra',
    Muscle.quads,
    'Barra',
    [Muscle.glutes, Muscle.hamstrings],
    [
      'Coloca la barra sobre la parte alta de la espalda y activa el abdomen.',
      'Flexiona cadera y rodillas manteniendo talones apoyados y pecho erguido.',
      'Empuja el suelo con toda la planta hasta volver a extender piernas.',
    ],
  ),
  Exercise(
    'Barbell_Deadlift',
    'Peso muerto',
    Muscle.lowerBack,
    'Barra',
    [Muscle.glutes, Muscle.hamstrings, Muscle.forearms],
    [
      'Acerca las espinillas a la barra con pies al ancho de caderas.',
      'Bloquea espalda neutra, sujeta firme y empuja el suelo con las piernas.',
      'Extiende cadera hasta quedar erguido sin hiperextender la zona lumbar.',
    ],
  ),
  Exercise(
    'Bent_Over_Barbell_Row',
    'Remo con barra',
    Muscle.upperBack,
    'Barra',
    [Muscle.lats, Muscle.biceps],
    [
      'Inclina el torso unos 45 grados con rodillas ligeramente flexionadas.',
      'Lleva la barra hacia la zona baja del abdomen juntando escápulas.',
      'Baja de forma controlada estirando la espalda sin perder postura.',
    ],
  ),
  Exercise(
    'Pullups',
    'Dominadas',
    Muscle.lats,
    'Peso corporal',
    [Muscle.upperBack, Muscle.biceps, Muscle.forearms],
    [
      'Sujeta la barra algo más abierto que los hombros con agarre firme.',
      'Inicia bajando los hombros lejos de las orejas y tira del pecho arriba.',
      'Desciende con control hasta extender casi por completo los brazos.',
    ],
  ),
  Exercise(
    'Dumbbell_Shoulder_Press',
    'Press de hombros',
    Muscle.shoulders,
    'Mancuernas',
    [Muscle.triceps],
    [
      'Eleva las mancuernas a la altura de las orejas con muñecas neutras.',
      'Empuja hacia arriba evitando arquear en exceso la zona lumbar.',
      'Desciende con control hasta formar unos 90 grados en los codos.',
    ],
  ),
  Exercise(
    'Dumbbell_Bicep_Curl',
    'Curl con mancuernas',
    Muscle.biceps,
    'Mancuernas',
    [Muscle.forearms],
    [
      'Mantén los codos pegados a los costados sin balancear el torso.',
      'Flexiona llevando las mancuernas hacia los hombros girando palmas arriba.',
      'Desciende lento manteniendo tensión hasta casi extender el codo.',
    ],
  ),
  Exercise(
    'Triceps_Pushdown',
    'Extensión de tríceps',
    Muscle.triceps,
    'Polea',
    [],
    [
      'Fija los codos junto al torso e inclina apenas el tronco adelante.',
      'Extiende por completo los antebrazos empujando el agarre hacia abajo.',
      'Regresa de manera lenta sin que los codos se desplacen hacia adelante.',
    ],
  ),
  Exercise('Crunches', 'Flexión abdominal', Muscle.core, 'Peso corporal', [], [
    'Acuéstate boca arriba con rodillas flexionadas y lumbar apoyada.',
    'Eleva los hombros enrollando el torso sin tirar del cuello con las manos.',
    'Pausa un segundo arriba exhalando y baja suavemente.',
  ]),
  Exercise(
    'Dumbbell_Side_Bend',
    'Flexión lateral con mancuerna',
    Muscle.obliques,
    'Mancuernas',
    [],
    [
      'Ponte erguido sujetando una mancuerna lateralmente sin inclinar el cuerpo.',
      'Flexiona de lado controlando el descenso hasta sentir estiramiento.',
      'Vuelve a la vertical contrayendo el costado opuesto sin balancearte.',
    ],
  ),
  Exercise(
    'Barbell_Shrug',
    'Encogimientos con barra',
    Muscle.traps,
    'Barra',
    [],
    [
      'Sujeta la barra frente a los muslos con brazos estirados.',
      'Eleva los hombros en dirección vertical hacia las orejas.',
      'Mantén arriba un instante y desciende lento sin girar los hombros.',
    ],
  ),
  Exercise(
    'Thigh_Adductor',
    'Aducción de cadera',
    Muscle.adductors,
    'Máquina',
    [],
    [
      'Ajusta el respaldo y la apertura inicial a un rango cómodo.',
      'Junta las piernas de manera fluida concentrando la fuerza interna.',
      'Regresa despacio resistiendo el peso antes de chocar las placas.',
    ],
  ),
  Exercise(
    'Barbell_Hip_Thrust',
    'Empuje de cadera',
    Muscle.glutes,
    'Barra',
    [Muscle.hamstrings],
    [
      'Apoya la parte baja de las escápulas en el banco con la barra en la cadera.',
      'Empuja con los talones elevando la pelvis hasta alinear torso y muslos.',
      'Aprieta glúteos 1 segundo arriba y baja controlando la cadera.',
    ],
  ),
  Exercise('Lying_Leg_Curls', 'Curl femoral', Muscle.hamstrings, 'Máquina', [], [
    'Alinea tus rodillas con el eje de giro de la máquina y apoya el rodillo.',
    'Flexiona acercando los talones hacia los glúteos sin despegar caderas.',
    'Extiende suavemente resistiendo la fase excéntrica.',
  ]),
  Exercise(
    'Standing_Calf_Raises',
    'Elevación de talones',
    Muscle.calves,
    'Máquina',
    [],
    [
      'Apoya el antepié en el escalón dejando los talones libres.',
      'Desciende por completo para estirar el gemelo en cada repetición.',
      'Sube todo lo posible apoyando la carga sobre la base del dedo gordo.',
    ],
  ),
  Exercise(
    'Pushups',
    'Flexiones',
    Muscle.chest,
    'Peso corporal',
    [Muscle.shoulders, Muscle.triceps],
    [
      'Coloca manos algo más anchas que hombros con abdomen y glúteos firmes.',
      'Baja en bloque llevando codos ligeramente hacia atrás (~45 grados).',
      'Empuja el suelo hasta extender brazos manteniendo línea recta corporal.',
    ],
  ),
  Exercise(
    'Leg_Press',
    'Prensa de piernas',
    Muscle.quads,
    'Máquina',
    [Muscle.glutes],
    [
      'Apoya toda la espalda y coloca pies centrados en la plataforma.',
      'Flexiona rodillas de forma profunda sin despegar glúteos del asiento.',
      'Empuja con los pies sin llegar a bloquear bruscamente las rodillas.',
    ],
  ),
  Exercise(
    'Wide-Grip_Lat_Pulldown',
    'Jalón al pecho',
    Muscle.lats,
    'Polea',
    [Muscle.biceps],
    [
      'Fija los muslos bajo el cojín y agarra la barra más ancho que hombros.',
      'Dirige los codos hacia abajo llevando la barra hacia la parte alta del pecho.',
      'Vuelve arriba con control dejando estirar por completo los dorsales.',
    ],
  ),
  Exercise(
    'Seated_Cable_Rows',
    'Remo sentado',
    Muscle.upperBack,
    'Polea',
    [Muscle.biceps, Muscle.lats],
    [
      'Siéntate con espalda erguida y rodillas semiflexionadas en el apoyo.',
      'Tira del agarre hacia el ombligo juntando escápulas al final.',
      'Extiende brazos hacia adelante con control sin encorvar la zona lumbar.',
    ],
  ),
  Exercise(
    'Dumbbell_Lunges',
    'Zancadas con mancuernas',
    Muscle.quads,
    'Mancuernas',
    [Muscle.glutes],
    [
      'Da un paso largo hacia adelante manteniendo el torso firme y erguido.',
      'Desciende verticalmente hasta acercar la rodilla trasera al suelo.',
      'Empuja con la pierna delantera para volver a la posición inicial.',
    ],
  ),
  Exercise(
    'Incline_Dumbbell_Press',
    'Press inclinado',
    Muscle.chest,
    'Mancuernas',
    [Muscle.shoulders, Muscle.triceps],
    [
      'Ajusta el banco a 30-45 grados y apoya bien hombros y espalda.',
      'Desciende las mancuernas a los lados del pecho superior con control.',
      'Empuja hacia arriba convergiendo suavemente sin chocar las pesas.',
    ],
  ),
  Exercise(
    'Hammer_Curls',
    'Curl martillo',
    Muscle.biceps,
    'Mancuernas',
    [Muscle.forearms],
    [
      'Sujeta las mancuernas con agarre neutro (pulgares mirando arriba).',
      'Flexiona los codos sin mover la parte superior de los brazos.',
      'Desciende de manera pausada manteniendo la postura estable.',
    ],
  ),
  Exercise(
    'Side_Lateral_Raise',
    'Elevación lateral',
    Muscle.shoulders,
    'Mancuernas',
    [Muscle.traps],
    [
      'Inclina apenas el torso y mantén los codos ligeramente flexionados.',
      'Eleva los brazos hacia los lados hasta alinearlos con los hombros.',
      'Baja lento evitando encoger los trapecios durante el movimiento.',
    ],
  ),
  Exercise(
    'Face_Pull',
    'Tirón al rostro',
    Muscle.shoulders,
    'Polea',
    [Muscle.traps],
    [
      'Ajusta la cuerda a la altura del rostro y sujeta con pulgares hacia atrás.',
      'Tira separando la cuerda hacia las orejas con codos altos.',
      'Controla el regreso sintiendo trabajo en hombro posterior y espalda alta.',
    ],
  ),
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

int trainingDayKey(DateTime day) =>
    DateTime(day.year, day.month, day.day).millisecondsSinceEpoch;

int weeklySessionCount(Iterable<TrainingSet> sets, DateTime now) {
  final cutoff = DateTime(now.year, now.month, now.day - 6);
  final sessions = <String>{};
  for (final set in sets) {
    if (set.date.isBefore(cutoff)) continue;
    sessions.add(
      set.sessionId != null
          ? 's:${set.sessionId}'
          : 'd:${trainingDayKey(set.date)}',
    );
  }
  return sessions.length;
}

double weeklyTrainingVolume(Iterable<TrainingSet> sets, DateTime now) {
  final cutoff = DateTime(now.year, now.month, now.day - 6);
  var total = 0.0;
  for (final set in sets) {
    if (set.date.isBefore(cutoff)) continue;
    total += set.load * set.reps;
  }
  return total;
}

/// Counts consecutive active weeks (including current week, or ending last week)
/// with at least one logged workout.
int trainingWeeklyStreak(Iterable<TrainingSet> sets, DateTime now) {
  if (sets.isEmpty) return 0;
  DateTime weekStart(DateTime d) {
    final clean = DateTime(d.year, d.month, d.day);
    return clean.subtract(Duration(days: clean.weekday - 1));
  }

  final trainedWeeks = {
    for (final set in sets) weekStart(set.date).millisecondsSinceEpoch,
  };
  var cursor = weekStart(now);
  if (!trainedWeeks.contains(cursor.millisecondsSinceEpoch)) {
    cursor = cursor.subtract(const Duration(days: 7));
  }
  var streak = 0;
  while (trainedWeeks.contains(cursor.millisecondsSinceEpoch)) {
    streak++;
    cursor = cursor.subtract(const Duration(days: 7));
  }
  return streak;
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
