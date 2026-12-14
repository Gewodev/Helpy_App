import 'dart:math' as math;
import 'user_profile.dart';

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

bool isPosteriorPrimaryMuscle(Muscle muscle) => switch (muscle) {
  Muscle.lats ||
  Muscle.upperBack ||
  Muscle.lowerBack ||
  Muscle.glutes ||
  Muscle.hamstrings ||
  Muscle.calves ||
  Muscle.triceps ||
  Muscle.traps => true,
  _ => false,
};

enum MuscleTier {
  unranked('Sin datos', 0xFF8E95A3, 0),
  iron('Hierro', 0xFF6B7280, 1),
  bronze('Bronce', 0xFFB46934, 2),
  silver('Plata', 0xFF94A3B8, 3),
  gold('Oro', 0xFFD99B1E, 4),
  platinum('Platino', 0xFFD93B4E, 5),
  emerald('Esmeralda', 0xFF1F9D6B, 6),
  diamond('Diamante', 0xFF3898E8, 7),
  champion('Campeón', 0xFF7B61D9, 8),
  symmetric('Simétrico', 0xFF2563EB, 9);

  const MuscleTier(this.label, this.colorValue, this.rank);
  final String label;
  final int colorValue;
  final int rank;
}

const List<MuscleTier> allMuscleTiersOrdered = [
  MuscleTier.iron,
  MuscleTier.bronze,
  MuscleTier.silver,
  MuscleTier.gold,
  MuscleTier.platinum,
  MuscleTier.emerald,
  MuscleTier.diamond,
  MuscleTier.champion,
  MuscleTier.symmetric,
];

class MuscleStrengthSummary {
  const MuscleStrengthSummary({
    required this.muscle,
    required this.tier,
    required this.score,
    required this.totalSets,
    required this.progressToNext,
    this.bestLoadKg,
    this.bestReps,
    this.bestOneRepMax,
    this.bestExerciseName,
  });

  final Muscle muscle;
  final MuscleTier tier;
  final double score;
  final int totalSets;
  final double progressToNext;
  final double? bestLoadKg;
  final int? bestReps;
  final double? bestOneRepMax;
  final String? bestExerciseName;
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
      equipment == 'Peso corporal' ||
      equipment == 'Mancuernas' ||
      equipment == 'Calentamiento' ||
      equipment == 'Estiramiento';

  /// Effective bodyweight fraction mobilized on bodyweight movements.
  double get bodyweightFactor => switch (id) {
    'Pullups' || 'Chinups' => 0.95,
    'Single_Leg_Calf_Raise' => 0.85,
    'Burpee' => 0.72,
    'Pike_Pushups' || 'Bench_Dips' => 0.68,
    'Pushups' || 'Decline_Pushups' || 'Diamond_Pushups' => 0.65,
    'Bodyweight_Squat' || 'Reverse_Lunges' => 0.62,
    'Dumbbell_Lunges' ||
    'Bulgarian_Split_Squat' ||
    'Goblet_Squat' ||
    'Barbell_Squat' ||
    'Front_Squat' => 0.60,
    'Inverted_Row' => 0.58,
    'Hanging_Leg_Raise' => 0.55,
    'Glute_Bridge' => 0.48,
    'Jumping_Jacks' || 'High_Knees' => 0.45,
    'Plank_Hold' || 'Side_Plank' || 'Mountain_Climbers' => 0.42,
    'Inchworm' || 'Bird_Dog' => 0.40,
    'Crunches' || 'Bicycle_Crunch' || 'Russian_Twist' || 'Dead_Bug' => 0.35,
    'Arm_Circles' ||
    'Cat_Cow_Stretch' ||
    'Childs_Pose' ||
    'Hamstring_Stretch' ||
    'Standing_Quad_Stretch' ||
    'Kneeling_Hip_Flexor_Stretch' ||
    'Worlds_Greatest_Stretch' => 0.25,
    _ => 0.0,
  };

  String photo(int position) => 'assets/exercises/$id-$position.webp';

  double get met => _biomechanicsById[id]?.met ?? 4.5;
  String get tempo => _biomechanicsById[id]?.tempo ?? '2-1-2';
  String get breathing =>
      _biomechanicsById[id]?.breathing ??
      'Inhala en la bajada controlada y exhala al impulsar.';
  List<String> get commonMistakes =>
      _biomechanicsById[id]?.commonMistakes ?? const [];
}

class _ExerciseBiomechanics {
  const _ExerciseBiomechanics({
    required this.met,
    required this.tempo,
    required this.breathing,
    required this.commonMistakes,
  });

  final double met;
  final String tempo;
  final String breathing;
  final List<String> commonMistakes;
}

const Map<String, _ExerciseBiomechanics> _biomechanicsById = {
  'Barbell_Bench_Press_-_Medium_Grip': _ExerciseBiomechanics(
    met: 5.0,
    tempo: '3-1-1',
    breathing: 'Inhala al bajar hacia el esternón y exhala al bloquear arriba.',
    commonMistakes: [
      'Abrir codos a 90° en lugar de alinearlos a ~45° del torso.',
      'Despegar la cadera o la cabeza del banco durante el empuje.',
    ],
  ),
  'Barbell_Squat': _ExerciseBiomechanics(
    met: 6.0,
    tempo: '3-1-1',
    breathing:
        'Toma aire en el abdomen arriba, desciende firme y exhala al subir.',
    commonMistakes: [
      'Colapsar las rodillas hacia dentro en el punto más profundo.',
      'Despegar talones del suelo por falta de movilidad de tobillo.',
    ],
  ),
  'Barbell_Deadlift': _ExerciseBiomechanics(
    met: 6.2,
    tempo: '2-1-1',
    breathing: 'Activa el core con aire previo antes de despegar la barra.',
    commonMistakes: [
      'Redondear la espalda baja antes de activar los glúteos y el dorsal.',
      'Alejar la barra de las espinillas al iniciar el despegue.',
    ],
  ),
  'Bent_Over_Barbell_Row': _ExerciseBiomechanics(
    met: 5.2,
    tempo: '2-1-2',
    breathing: 'Exhala al llevar la barra al abdomen e inhala al bajar lento.',
    commonMistakes: [
      'Balancear el torso en vertical para impulsar la carga.',
      'Tirar solo con bíceps sin juntar las escápulas arriba.',
    ],
  ),
  'Pullups': _ExerciseBiomechanics(
    met: 5.8,
    tempo: '2-1-2',
    breathing:
        'Exhala mientras subes el pecho a la barra e inhala al descender.',
    commonMistakes: [
      'Encoger los hombros hacia las orejas antes de iniciar la tracción.',
      'Cortar el recorrido sin extender casi por completo los codos abajo.',
    ],
  ),
  'Dumbbell_Shoulder_Press': _ExerciseBiomechanics(
    met: 4.8,
    tempo: '2-1-2',
    breathing:
        'Inhala al bajar a la altura de orejas y exhala al empujar arriba.',
    commonMistakes: [
      'Hiperextender la zona lumbar en lugar de contraer abdomen y glúteos.',
      'Chocar las mancuernas arriba perdiendo tensión vertical.',
    ],
  ),
  'Dumbbell_Bicep_Curl': _ExerciseBiomechanics(
    met: 3.8,
    tempo: '2-1-2',
    breathing: 'Exhala al flexionar el codo e inhala resistiendo la bajada.',
    commonMistakes: [
      'Adelantar los codos e impulsar el peso con la cadera.',
      'Doblar la muñeca hacia atrás al final de la repetición.',
    ],
  ),
  'Triceps_Pushdown': _ExerciseBiomechanics(
    met: 3.8,
    tempo: '2-1-2',
    breathing: 'Exhala al extender el antebrazo abajo e inhala al subir.',
    commonMistakes: [
      'Despegar los codos de los costados para añadir peso.',
      'Dejar que el cable jale el hombro hacia arriba al final.',
    ],
  ),
  'Crunches': _ExerciseBiomechanics(
    met: 3.8,
    tempo: '2-1-2',
    breathing:
        'Exhala con fuerza al enrollar el torso arriba e inhala al bajar.',
    commonMistakes: [
      'Tirar del cuello con los dedos en lugar de elevar desde el abdomen.',
      'Subir con impulso rápido sin pausa en la contracción superior.',
    ],
  ),
  'Dumbbell_Side_Bend': _ExerciseBiomechanics(
    met: 3.5,
    tempo: '2-1-2',
    breathing:
        'Inhala al inclinar lateralmente y exhala al regresar al centro.',
    commonMistakes: [
      'Sostener dos mancuernas a la vez neutralizando la palanca.',
      'Inclinar el tronco hacia adelante o rotar la cadera.',
    ],
  ),
  'Barbell_Shrug': _ExerciseBiomechanics(
    met: 4.2,
    tempo: '1-2-2',
    breathing: 'Inhala antes de elevar y exhala tras sostener arriba 1-2 s.',
    commonMistakes: [
      'Rotar los hombros en círculos en lugar de elevar verticalmente.',
      'Flexionar los codos cargando el bíceps innecesariamente.',
    ],
  ),
  'Thigh_Adductor': _ExerciseBiomechanics(
    met: 3.5,
    tempo: '2-1-2',
    breathing: 'Exhala al juntar las piernas e inhala al abrir lentamente.',
    commonMistakes: [
      'Usar rebotes para despegar el peso desde la apertura máxima.',
      'Despegar la zona lumbar del respaldo durante el cierre.',
    ],
  ),
  'Barbell_Hip_Thrust': _ExerciseBiomechanics(
    met: 5.2,
    tempo: '2-2-1',
    breathing:
        'Exhala al extender la cadera arriba y sostén con mirada neutra.',
    commonMistakes: [
      'Mirar al techo hiperextendiendo cuello y zona lumbar arriba.',
      'Colocar los pies demasiado cerca o lejos impidiendo ángulo de 90°.',
    ],
  ),
  'Lying_Leg_Curls': _ExerciseBiomechanics(
    met: 4.0,
    tempo: '2-1-2',
    breathing:
        'Exhala al llevar talones a glúteos e inhala al extender despacio.',
    commonMistakes: [
      'Despegar la cadera del banco al buscar los últimos centímetros.',
      'Alinear la rodilla por detrás o delante del eje de la máquina.',
    ],
  ),
  'Standing_Calf_Raises': _ExerciseBiomechanics(
    met: 3.5,
    tempo: '2-2-2',
    breathing: 'Respira fluido haciendo pausa abajo para anular el rebote.',
    commonMistakes: [
      'Rebotar rápido en la parte baja usando el tendón sin estimular gemelo.',
      'Doblar ligeramente las rodillas al final del empuje.',
    ],
  ),
  'Pushups': _ExerciseBiomechanics(
    met: 5.0,
    tempo: '3-1-1',
    breathing: 'Inhala bajando en bloque al suelo y exhala al extender brazos.',
    commonMistakes: [
      'Dejar caer la cadera o levantar los glúteos fuera de la línea recta.',
      'Abrir los codos en T en lugar de mantener ~45° junto al cuerpo.',
    ],
  ),
  'Leg_Press': _ExerciseBiomechanics(
    met: 5.4,
    tempo: '3-1-1',
    breathing:
        'Inhala controlando el descenso y exhala al empujar sin bloquear.',
    commonMistakes: [
      'Despegar el sacro y glúteos del asiento al bajar demasiado.',
      'Hiperextender y bloquear por completo las rodillas al final.',
    ],
  ),
  'Wide-Grip_Lat_Pulldown': _ExerciseBiomechanics(
    met: 4.6,
    tempo: '2-1-2',
    breathing:
        'Exhala al llevar codos abajo y afuera; inhala al estirar arriba.',
    commonMistakes: [
      'Tirar demasiado atrás balanceando el torso con impulso.',
      'Llevar la barra detrás de la nuca forzando los hombros.',
    ],
  ),
  'Seated_Cable_Rows': _ExerciseBiomechanics(
    met: 4.8,
    tempo: '2-1-2',
    breathing:
        'Exhala al juntar escápulas hacia el ombligo e inhala al estirar.',
    commonMistakes: [
      'Encorvar la espalda lumbar hacia adelante en la fase excéntrica.',
      'Elevar los hombros cargando en exceso el trapecio superior.',
    ],
  ),
  'Dumbbell_Lunges': _ExerciseBiomechanics(
    met: 5.6,
    tempo: '2-1-2',
    breathing: 'Inhala al descender vertical y exhala al impulsar el regreso.',
    commonMistakes: [
      'Dar un paso muy estrecho dificultando el equilibrio lateral.',
      'Inclinar el pecho hacia delante cargando en exceso la rodilla frontal.',
    ],
  ),
  'Incline_Dumbbell_Press': _ExerciseBiomechanics(
    met: 4.8,
    tempo: '3-1-1',
    breathing:
        'Inhala al abrir controlado junto al pecho alto y exhala arriba.',
    commonMistakes: [
      'Poner el banco demasiado vertical (>45°) desplazando carga al hombro.',
      'Dejar caer las muñecas por detrás de los antebrazos.',
    ],
  ),
  'Hammer_Curls': _ExerciseBiomechanics(
    met: 3.8,
    tempo: '2-1-2',
    breathing:
        'Exhala al subir en agarre neutro e inhala controlando la bajada.',
    commonMistakes: [
      'Girar las muñecas perdiendo el trabajo del braquiorradial y braquial.',
      'Balancear la espalda en las últimas repeticiones.',
    ],
  ),
  'Side_Lateral_Raise': _ExerciseBiomechanics(
    met: 3.6,
    tempo: '2-1-3',
    breathing: 'Exhala al elevar hasta la altura de hombros e inhala lento.',
    commonMistakes: [
      'Elevar primero con el trapecio encogiendo el cuello.',
      'Subir las manos muy por encima de la línea de los codos.',
    ],
  ),
  'Face_Pull': _ExerciseBiomechanics(
    met: 3.9,
    tempo: '2-2-2',
    breathing: 'Exhala al separar la cuerda junto al rostro y pausa 1 s atrás.',
    commonMistakes: [
      'Usar tanto peso que el torso se inclina hacia atrás para tirar.',
      'Dejar caer los codos por debajo del nivel de los hombros.',
    ],
  ),
  'Decline_Pushups': _ExerciseBiomechanics(
    met: 5.4,
    tempo: '3-1-1',
    breathing: 'Inhala al bajar en bloque y exhala al extender firme.',
    commonMistakes: [
      'Dejar caer la zona lumbar por falta de tensión abdominal.',
      'Abrir los codos en T en lugar de mantener ~45 grados.',
    ],
  ),
  'Diamond_Pushups': _ExerciseBiomechanics(
    met: 5.2,
    tempo: '3-1-1',
    breathing: 'Inhala al acercar el pecho a las manos y exhala arriba.',
    commonMistakes: [
      'Separar los codos hacia afuera quitando carga al tríceps.',
      'Acortar el recorrido sin controlar la bajada.',
    ],
  ),
  'Dumbbell_Bench_Press': _ExerciseBiomechanics(
    met: 5.0,
    tempo: '3-1-1',
    breathing: 'Inhala al descender junto al pecho y exhala al subir.',
    commonMistakes: [
      'Perder la retracción escapular elevando los hombros.',
      'Chocar las mancuernas arriba perdiendo tensión continua.',
    ],
  ),
  'Pec_Deck': _ExerciseBiomechanics(
    met: 4.1,
    tempo: '2-1-2',
    breathing: 'Exhala al juntar los brazos frente al pecho e inhala al abrir.',
    commonMistakes: [
      'Adelantar los hombros al final del cierre.',
      'Dejar caer el peso en la apertura sin control excéntrico.',
    ],
  ),
  'Cable_Fly': _ExerciseBiomechanics(
    met: 4.2,
    tempo: '2-1-2',
    breathing: 'Exhala al cruzar frente al esternón e inhala abriendo amplio.',
    commonMistakes: [
      'Convertir la apertura en un press flexionando demasiado los codos.',
      'Balancear el tronco hacia adelante al superar el peso.',
    ],
  ),
  'Close_Grip_Bench_Press': _ExerciseBiomechanics(
    met: 5.0,
    tempo: '3-1-1',
    breathing: 'Inhala al bajar con codos pegados y exhala al extender.',
    commonMistakes: [
      'Juntar demasiado las manos forzando las muñecas.',
      'Abrir los codos desviando el foco hacia el deltoides.',
    ],
  ),
  'Chinups': _ExerciseBiomechanics(
    met: 6.0,
    tempo: '2-1-2',
    breathing: 'Exhala al llevar la barbilla sobre la barra e inhala al bajar.',
    commonMistakes: [
      'Patear o balancear las piernas para completar el recorrido.',
      'Cortar la bajada antes de extender casi por completo los brazos.',
    ],
  ),
  'One_Arm_Dumbbell_Row': _ExerciseBiomechanics(
    met: 4.8,
    tempo: '2-1-2',
    breathing: 'Exhala al llevar la mancuerna a la cadera e inhala al bajar.',
    commonMistakes: [
      'Rotar todo el torso buscando impulso en cada tirón.',
      'Tirar recto al hombro en lugar de describir arco hacia la cadera.',
    ],
  ),
  'Straight_Arm_Pulldown': _ExerciseBiomechanics(
    met: 4.0,
    tempo: '2-1-2',
    breathing: 'Exhala al bajar la barra hacia los muslos e inhala subiendo.',
    commonMistakes: [
      'Flexionar los codos convirtiendo el gesto en extensión de tríceps.',
      'Arquear la espalda baja al llevar la carga arriba.',
    ],
  ),
  'Chest_Supported_Row': _ExerciseBiomechanics(
    met: 4.7,
    tempo: '2-1-2',
    breathing: 'Exhala al juntar escápulas y sostén 1 s pegado al cojín.',
    commonMistakes: [
      'Despegar el pecho del soporte para ayudarse con la espalda baja.',
      'Encoger los hombros hacia las orejas en la contracción.',
    ],
  ),
  'Inverted_Row': _ExerciseBiomechanics(
    met: 5.0,
    tempo: '2-1-2',
    breathing: 'Exhala al llevar el pecho a la barra e inhala bajando recto.',
    commonMistakes: [
      'Dejar caer la cadera flexionando la línea corporal.',
      'Adelantar la cabeza buscando tocar la barra antes que el pecho.',
    ],
  ),
  'Arnold_Press': _ExerciseBiomechanics(
    met: 4.9,
    tempo: '2-1-2',
    breathing:
        'Exhala al rotar y empujar arriba e inhala al regresar al frente.',
    commonMistakes: [
      'Arquear la zona lumbar al bloquear sobre la cabeza.',
      'Rotar demasiado rápido perdiendo control escapular.',
    ],
  ),
  'Front_Raise': _ExerciseBiomechanics(
    met: 3.7,
    tempo: '2-1-2',
    breathing: 'Exhala al elevar hasta la altura ocular e inhala bajando.',
    commonMistakes: [
      'Impulsar el peso desde la cadera con balanceo del torso.',
      'Subir por encima de la línea de los hombros cerrando el espacio.',
    ],
  ),
  'Rear_Delt_Fly': _ExerciseBiomechanics(
    met: 3.8,
    tempo: '2-1-3',
    breathing: 'Exhala al abrir en cruz desde el hombro posterior e inhala.',
    commonMistakes: [
      'Enderezar el torso para compensar con el trapecio.',
      'Unir primero las escápulas sin abrir desde los codos.',
    ],
  ),
  'Pike_Pushups': _ExerciseBiomechanics(
    met: 5.2,
    tempo: '2-1-2',
    breathing:
        'Inhala al acercar la coronilla por delante y exhala al empujar.',
    commonMistakes: [
      'Bajar verticalmente entre las manos en lugar de formar trípode.',
      'Abrir los codos lateralmente perdiendo estabilidad en hombros.',
    ],
  ),
  'Upright_Row': _ExerciseBiomechanics(
    met: 4.3,
    tempo: '2-1-2',
    breathing: 'Exhala al guiar los codos hacia afuera y arriba e inhala.',
    commonMistakes: [
      'Usar agarre demasiado cerrado comprimiendo los hombros.',
      'Elevar la barra por encima del pecho con muñecas flexionadas.',
    ],
  ),
  'Goblet_Squat': _ExerciseBiomechanics(
    met: 5.5,
    tempo: '3-1-1',
    breathing: 'Inhala al descender entre las rodillas y exhala al subir.',
    commonMistakes: [
      'Dejar caer los codos permitiendo que el torso se incline.',
      'Levantar los talones antes de alcanzar profundidad.',
    ],
  ),
  'Front_Squat': _ExerciseBiomechanics(
    met: 6.0,
    tempo: '3-1-1',
    breathing:
        'Inhala profundo antes de bajar con codos altos y exhala arriba.',
    commonMistakes: [
      'Bajar los codos haciendo que la barra ruede hacia adelante.',
      'Perder la verticalidad del torso cerrando las rodillas hacia adentro.',
    ],
  ),
  'Bulgarian_Split_Squat': _ExerciseBiomechanics(
    met: 5.8,
    tempo: '3-1-1',
    breathing: 'Inhala al bajar la rodilla trasera y exhala impulsando firme.',
    commonMistakes: [
      'Colocar ambos pies en una misma línea dificultando el equilibrio.',
      'Empujar con la pierna trasera apoyada en el banco.',
    ],
  ),
  'Romanian_Deadlift': _ExerciseBiomechanics(
    met: 5.5,
    tempo: '3-1-1',
    breathing:
        'Inhala empujando cadera atrás con barra pegada y exhala arriba.',
    commonMistakes: [
      'Flexionar demasiado las rodillas convirtiéndolo en sentadilla.',
      'Redondear la zona lumbar para bajar más de la movilidad isquial.',
    ],
  ),
  'Sumo_Deadlift': _ExerciseBiomechanics(
    met: 6.0,
    tempo: '2-1-1',
    breathing: 'Inhala activando abdomen y caderas afuera; exhala al bloquear.',
    commonMistakes: [
      'Dejar colapsar las rodillas hacia adentro en el despegue.',
      'Subir la cadera antes de despegar la barra del suelo.',
    ],
  ),
  'Bodyweight_Squat': _ExerciseBiomechanics(
    met: 5.0,
    tempo: '2-1-1',
    breathing: 'Inhala bajando con pecho erguido y exhala al extender piernas.',
    commonMistakes: [
      'Cerrar las rodillas hacia el centro en la subida.',
      'Despegar los talones o encorvar la zona lumbar al fondo.',
    ],
  ),
  'Reverse_Lunges': _ExerciseBiomechanics(
    met: 5.3,
    tempo: '2-1-2',
    breathing: 'Inhala al dar el paso atrás controlado y exhala al subir.',
    commonMistakes: [
      'Golpear la rodilla trasera contra el suelo en cada repetición.',
      'Inclinar demasiado el torso hacia adelante perdiendo estabilidad.',
    ],
  ),
  'Glute_Bridge': _ExerciseBiomechanics(
    met: 4.0,
    tempo: '2-2-1',
    breathing: 'Exhala al elevar la pelvis arriba y mantén 1 s sin arquear.',
    commonMistakes: [
      'Hiperextender la zona lumbar en lugar de retrovertir la pelvis.',
      'Empujar con las puntas levantando los talones del suelo.',
    ],
  ),
  'Leg_Extension': _ExerciseBiomechanics(
    met: 4.0,
    tempo: '2-1-2',
    breathing: 'Exhala al extender las rodillas y desciende lento sin soltar.',
    commonMistakes: [
      'Impulsar con la cadera despegando los glúteos del asiento.',
      'Patear rápido sin sostener la contracción en el cuádriceps.',
    ],
  ),
  'Seated_Calf_Raise': _ExerciseBiomechanics(
    met: 3.4,
    tempo: '2-2-2',
    breathing: 'Respira continuo haciendo pausa completa abajo.',
    commonMistakes: [
      'Rebotar en el estiramiento usando el tendón en lugar del sóleo.',
      'Recortar el recorrido arriba sin extender el tobillo.',
    ],
  ),
  'Single_Leg_Calf_Raise': _ExerciseBiomechanics(
    met: 3.8,
    tempo: '2-2-2',
    breathing: 'Exhala al subir sobre el antepié e inhala estirando talón.',
    commonMistakes: [
      'Doblar la rodilla durante el empuje restando tensión al gemelo.',
      'Hacer repeticiones rápidas sin pausa abajo ni arriba.',
    ],
  ),
  'Concentration_Curl': _ExerciseBiomechanics(
    met: 3.6,
    tempo: '2-1-2',
    breathing: 'Exhala al flexionar contra el muslo e inhala bajando lento.',
    commonMistakes: [
      'Separar el codo de la cara interna del muslo para impulsarse.',
      'Rotar el hombro hacia adelante al llegar arriba.',
    ],
  ),
  'Incline_Dumbbell_Curl': _ExerciseBiomechanics(
    met: 3.8,
    tempo: '2-1-3',
    breathing: 'Exhala al flexionar con codos fijos atrás e inhala al estirar.',
    commonMistakes: [
      'Adelantar los codos al inicio perdiendo el estiramiento largo.',
      'Levantar la cabeza y espalda del banco inclinado.',
    ],
  ),
  'Preacher_Curl': _ExerciseBiomechanics(
    met: 3.8,
    tempo: '2-1-2',
    breathing: 'Exhala al subir hasta casi vertical e inhala controlando.',
    commonMistakes: [
      'Subir demasiado perdiendo tensión mecánica en la parte alta.',
      'Soltar de golpe la última porción excéntrica al final.',
    ],
  ),
  'Overhead_Triceps_Extension': _ExerciseBiomechanics(
    met: 3.9,
    tempo: '2-1-2',
    breathing: 'Inhala al estirar detrás de la cabeza y exhala al extender.',
    commonMistakes: [
      'Abrir los codos lateralmente alejándolos de las orejas.',
      'Arquear las costillas hacia arriba al bajar el peso.',
    ],
  ),
  'Bench_Dips': _ExerciseBiomechanics(
    met: 4.5,
    tempo: '2-1-2',
    breathing: 'Inhala al descender pegado al banco y exhala al extender.',
    commonMistakes: [
      'Alejar demasiado la cadera girando los hombros adelante.',
      'Bajar más allá de 90 grados cargando la cápsula anterior.',
    ],
  ),
  'Plank_Hold': _ExerciseBiomechanics(
    met: 3.8,
    tempo: 'Isométrico',
    breathing: 'Respira lento y profundo por el diafragma sin hundir caderas.',
    commonMistakes: [
      'Hundir la zona lumbar o elevar glúteos en tienda de campaña.',
      'Contener la respiración reduciendo la estabilidad del tronco.',
    ],
  ),
  'Bicycle_Crunch': _ExerciseBiomechanics(
    met: 4.5,
    tempo: '2-1-2',
    breathing:
        'Exhala rotando el torso en cada cruce manteniendo ritmo limpio.',
    commonMistakes: [
      'Tirar del cuello con las manos buscando tocar la rodilla con el codo.',
      'Pedalear apresurado moviendo solo brazos sin rotar hombros.',
    ],
  ),
  'Hanging_Leg_Raise': _ExerciseBiomechanics(
    met: 4.8,
    tempo: '2-1-2',
    breathing:
        'Exhala al enrollar la pelvis arriba e inhala bajando sin péndulo.',
    commonMistakes: [
      'Balancear el cuerpo con impulso para lanzar las piernas.',
      'Subir solo hasta 90 grados flexión de cadera sin retroversión.',
    ],
  ),
  'Russian_Twist': _ExerciseBiomechanics(
    met: 4.2,
    tempo: '2-1-2',
    breathing: 'Exhala al rotar el tronco de lado a lado con pecho abierto.',
    commonMistakes: [
      'Mover solo manos y brazos sin girar realmente la caja torácica.',
      'Redondear por completo la espalda lumbar cargando discos.',
    ],
  ),
  'Mountain_Climbers': _ExerciseBiomechanics(
    met: 6.2,
    tempo: '1-0-1',
    breathing: 'Mantén respiración rítmica continua con hombros sobre manos.',
    commonMistakes: [
      'Elevar las caderas saltando con rebote alto.',
      'Dejar retrasados los hombros detrás de las muñecas.',
    ],
  ),
  'Dead_Bug': _ExerciseBiomechanics(
    met: 3.5,
    tempo: '2-1-2',
    breathing:
        'Exhala largo al extender pierna y brazo opuestos pegando lumbar.',
    commonMistakes: [
      'Despegar la zona lumbar del suelo cuando baja la pierna.',
      'Mover brazo y pierna demasiado rápido perdiendo control.',
    ],
  ),
  'Side_Plank': _ExerciseBiomechanics(
    met: 3.6,
    tempo: 'Isométrico',
    breathing: 'Respira fluido manteniendo cadera alineada y codo bajo hombro.',
    commonMistakes: [
      'Dejar caer la pelvis hacia el suelo o rotarla hacia adelante.',
      'Hundir el hombro superior cargando el trapecio.',
    ],
  ),
  'Arm_Circles': _ExerciseBiomechanics(
    met: 3.2,
    tempo: '1-0-1',
    breathing: 'Respira de forma fluida mientras amplías círculos con control.',
    commonMistakes: [
      'Encoger los hombros hacia las orejas al girar los brazos.',
      'Hacer giros bruscos sin calentar el manguito rotador.',
    ],
  ),
  'Jumping_Jacks': _ExerciseBiomechanics(
    met: 7.0,
    tempo: '1-0-1',
    breathing: 'Mantén exhalaciones rítmicas sincronizadas con cada salto.',
    commonMistakes: [
      'Aterrizar con talones rígidos y rodillas bloqueadas.',
      'Dejar caer las rodillas hacia adentro en la recepción.',
    ],
  ),
  'High_Knees': _ExerciseBiomechanics(
    met: 7.2,
    tempo: '1-0-1',
    breathing: 'Exhala corto en cada elevación manteniendo postura erguida.',
    commonMistakes: [
      'Inclinar el torso hacia atrás para subir más las rodillas.',
      'Golpear pesado con toda la planta en lugar del metatarso.',
    ],
  ),
  'Inchworm': _ExerciseBiomechanics(
    met: 4.5,
    tempo: '2-1-2',
    breathing:
        'Inhala al estirar isquios atrás y exhala en la plancha al frente.',
    commonMistakes: [
      'Dejar caer la pelvis al llegar a la posición de plancha.',
      'Doblar en exceso las rodillas antes de apoyar las manos.',
    ],
  ),
  'Burpee': _ExerciseBiomechanics(
    met: 7.8,
    tempo: '1-0-1',
    breathing: 'Exhala en el salto vertical e inhala al controlar la bajada.',
    commonMistakes: [
      'Hundir la espalda lumbar al saltar atrás hacia la plancha.',
      'Omitir el control escapular en el apoyo de las manos.',
    ],
  ),
  'Bird_Dog': _ExerciseBiomechanics(
    met: 3.4,
    tempo: '2-2-2',
    breathing: 'Exhala al extender brazo y pierna opuestos evitando rotar.',
    commonMistakes: [
      'Arquear la zona lumbar subiendo demasiado la pierna atrás.',
      'Mover rápido perdiendo estabilidad pélvica y abdominal.',
    ],
  ),
  'Cat_Cow_Stretch': _ExerciseBiomechanics(
    met: 2.8,
    tempo: '3-1-3',
    breathing:
        'Inhala al abrir pecho en vaca y exhala profundo al redondear en gato.',
    commonMistakes: [
      'Mover solo el cuello ignorando la flexión dorsal y lumbar.',
      'Bloquear codos o apresurar la transición entre fases.',
    ],
  ),
  'Childs_Pose': _ExerciseBiomechanics(
    met: 2.6,
    tempo: 'Estático',
    breathing:
        'Inhala lento llenando costillas posteriores y suelta al exhalar.',
    commonMistakes: [
      'Mantener los hombros tensos en lugar de alargar las manos al frente.',
      'Forzar flexión de rodillas si existe molestia articular.',
    ],
  ),
  'Hamstring_Stretch': _ExerciseBiomechanics(
    met: 2.7,
    tempo: 'Estático',
    breathing:
        'Exhala largo al inclinar desde la cadera manteniendo espalda recta.',
    commonMistakes: [
      'Encorvar la zona lumbar buscando llegar con manos a la punta del pie.',
      'Hacer rebotes rápidos aumentando tensión refleja muscular.',
    ],
  ),
  'Standing_Quad_Stretch': _ExerciseBiomechanics(
    met: 2.7,
    tempo: 'Estático',
    breathing: 'Respira suave manteniendo rodillas paralelas y abdomen firme.',
    commonMistakes: [
      'Separar lateralmente la rodilla flexionada o arquear la espalda baja.',
      'No sujetarse ligeramente si falta equilibrio.',
    ],
  ),
  'Kneeling_Hip_Flexor_Stretch': _ExerciseBiomechanics(
    met: 2.8,
    tempo: 'Estático',
    breathing: 'Exhala activando el glúteo trasero antes de avanzar la pelvis.',
    commonMistakes: [
      'Arquear en exceso la lumbar en lugar de retrovertir la pelvis.',
      'Dejar que la rodilla delantera rebase muy inestable el tobillo.',
    ],
  ),
  'Worlds_Greatest_Stretch': _ExerciseBiomechanics(
    met: 3.6,
    tempo: '2-2-2',
    breathing:
        'Inhala abajo junto al pie y exhala al abrir el brazo hacia el techo.',
    commonMistakes: [
      'Girar la cadera con el brazo perdiendo la rotación torácica.',
      'Dejar caer la rodilla trasera sin extensión firme de pierna.',
    ],
  ),
};

double estimatedExerciseKcal({
  required Exercise exercise,
  required double weightKg,
  int sets = 3,
  int reps = 10,
  int restSeconds = 75,
}) {
  final clampedWeight = weightKg.clamp(35.0, 220.0).toDouble();
  final clampedSets = sets.clamp(1, 12);
  final clampedReps = reps.clamp(1, 40);
  final workMinutes = (clampedSets * clampedReps * 3.5) / 60.0;
  final restMinutes = ((clampedSets - 1).clamp(0, 11) * restSeconds) / 60.0;
  final activeHours = (workMinutes + restMinutes * 0.35) / 60.0;
  return (exercise.met * clampedWeight * activeHours).clamp(0.0, 600.0);
}

double estimateRoutineKcal({
  required Iterable<Exercise> exercises,
  required double weightKg,
  int setsPerExercise = 3,
  int repsPerSet = 10,
}) {
  var total = 0.0;
  for (final ex in exercises) {
    total += estimatedExerciseKcal(
      exercise: ex,
      weightKg: weightKg,
      sets: setsPerExercise,
      reps: repsPerSet,
    );
  }
  return total;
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
  Exercise(
    'Decline_Pushups',
    'Flexiones declinadas',
    Muscle.chest,
    'Peso corporal',
    [Muscle.shoulders, Muscle.triceps],
    [
      'Apoya los pies en un banco y coloca manos firmes al ancho de hombros.',
      'Desciende en bloque acercando el pecho superior hacia el suelo.',
      'Empuja firme extendiendo los brazos sin hundir la zona lumbar.',
    ],
  ),
  Exercise(
    'Diamond_Pushups',
    'Flexiones diamante',
    Muscle.triceps,
    'Peso corporal',
    [Muscle.chest, Muscle.shoulders],
    [
      'Forma un triángulo con pulgares e índices justo debajo del pecho.',
      'Baja lento pegando los codos cerca de las costillas.',
      'Extiende arriba concentrando la fuerza en la parte posterior del brazo.',
    ],
  ),
  Exercise(
    'Dumbbell_Bench_Press',
    'Press de banca con mancuernas',
    Muscle.chest,
    'Mancuernas',
    [Muscle.shoulders, Muscle.triceps],
    [
      'Acuéstate estable con escápulas juntas y mancuernas alineadas al pecho.',
      'Desciende amplio abriendo antebrazos en vertical hasta notar estiramiento.',
      'Empuja hacia arriba convergiendo suavemente sin chocar las pesas.',
    ],
  ),
  Exercise(
    'Pec_Deck',
    'Aperturas en máquina',
    Muscle.chest,
    'Máquina',
    [Muscle.shoulders],
    [
      'Ajusta el asiento para alinear los agarres a la altura media del pecho.',
      'Junta los brazos en arco manteniendo el pecho alto y codos semiflexionados.',
      'Regresa despacio controlando el estiramiento sin dejar caer las placas.',
    ],
  ),
  Exercise(
    'Cable_Fly',
    'Cruces en polea',
    Muscle.chest,
    'Polea',
    [Muscle.shoulders],
    [
      'Da un paso adelante con poleas altas y torso ligeramente inclinado.',
      'Lleva ambas manos al centro frente al abdomen manteniendo ángulo fijo en codos.',
      'Abre lento hasta estirar el pectoral por delante de los hombros.',
    ],
  ),
  Exercise(
    'Close_Grip_Bench_Press',
    'Press agarre estrecho',
    Muscle.triceps,
    'Barra',
    [Muscle.chest, Muscle.shoulders],
    [
      'Sujeta la barra al ancho de los hombros con escápulas apoyadas.',
      'Baja hacia la parte baja del esternón manteniendo los codos cercanos al cuerpo.',
      'Empuja arriba bloqueando firme sin abrir los codos hacia afuera.',
    ],
  ),
  Exercise(
    'Chinups',
    'Dominadas supinas',
    Muscle.lats,
    'Peso corporal',
    [Muscle.biceps, Muscle.upperBack],
    [
      'Agarra la barra al ancho de los hombros con palmas mirando hacia ti.',
      'Deprime los hombros y tracciona llevando el pecho superior hacia la barra.',
      'Desciende controlado hasta estirar dorsales y flexores del codo.',
    ],
  ),
  Exercise(
    'One_Arm_Dumbbell_Row',
    'Remo unilateral con mancuerna',
    Muscle.lats,
    'Mancuernas',
    [Muscle.upperBack, Muscle.biceps],
    [
      'Apoya una mano y rodilla sobre el banco dejando espalda plana y neutra.',
      'Tira la mancuerna en arco hacia la cadera pegando el codo al costado.',
      'Baja lento permitiendo que la escápula se estire sin girar la columna.',
    ],
  ),
  Exercise(
    'Straight_Arm_Pulldown',
    'Jalón brazos estirados',
    Muscle.lats,
    'Polea',
    [Muscle.core, Muscle.triceps],
    [
      'Sujeta la barra con brazos casi estirados e inclina apenas el tronco.',
      'Lleva la barra en arco hasta los muslos apretando dorsales sin doblar codos.',
      'Controla la subida sintiendo elongación en la espalda lateral.',
    ],
  ),
  Exercise(
    'Chest_Supported_Row',
    'Remo apoyado en pecho',
    Muscle.upperBack,
    'Máquina',
    [Muscle.lats, Muscle.biceps],
    [
      'Apoya todo el esternón en el respaldo regulando la altura del asiento.',
      'Tira hacia atrás juntando escápulas al centro y sostén 1 segundo.',
      'Extiende hacia adelante con control sin despegar el pecho.',
    ],
  ),
  Exercise(
    'Inverted_Row',
    'Remo invertido',
    Muscle.upperBack,
    'Peso corporal',
    [Muscle.lats, Muscle.biceps, Muscle.forearms],
    [
      'Colócate bajo una barra estable con cuerpo recto desde talones a cabeza.',
      'Tira del pecho hacia la barra juntando escápulas y manteniendo glúteos firmes.',
      'Baja de manera pausada hasta extender casi por completo los codos.',
    ],
  ),
  Exercise(
    'Arnold_Press',
    'Press Arnold',
    Muscle.shoulders,
    'Mancuernas',
    [Muscle.triceps],
    [
      'Inicia sentado con mancuernas frente a los hombros y palmas mirando hacia ti.',
      'Empuja arriba mientras rotas las palmas hacia el frente de forma continua.',
      'Desciende invirtiendo la rotación con control frente al pecho alto.',
    ],
  ),
  Exercise(
    'Front_Raise',
    'Elevación frontal',
    Muscle.shoulders,
    'Mancuernas',
    [Muscle.chest],
    [
      'Ponte firme frente a los muslos sujetando las mancuernas con agarre neutro.',
      'Eleva los brazos hacia adelante hasta alinearlos con los hombros.',
      'Desciende despacio evitando balancear el tronco para impulsarte.',
    ],
  ),
  Exercise(
    'Rear_Delt_Fly',
    'Pájaros con mancuernas',
    Muscle.shoulders,
    'Mancuernas',
    [Muscle.upperBack, Muscle.traps],
    [
      'Inclina el torso hacia adelante casi paralelo al suelo con espalda recta.',
      'Abre los brazos hacia los lados liderando con los codos semiflexionados.',
      'Baja lento evitando balanceos o levantar el pecho.',
    ],
  ),
  Exercise(
    'Pike_Pushups',
    'Flexiones en pica',
    Muscle.shoulders,
    'Peso corporal',
    [Muscle.triceps, Muscle.chest],
    [
      'Forma una V invertida elevando las caderas con brazos alineados al tronco.',
      'Flexiona los codos llevando la frente por delante de las manos.',
      'Empuja firme volviendo a alinear hombros, brazos y espalda.',
    ],
  ),
  Exercise(
    'Upright_Row',
    'Remo al mentón',
    Muscle.traps,
    'Barra',
    [Muscle.shoulders, Muscle.biceps],
    [
      'Sujeta la barra al ancho de los hombros por delante de los muslos.',
      'Sube liderando con los codos hacia los lados hasta la parte alta del pecho.',
      'Desciende con control evitando doblar en exceso las muñecas.',
    ],
  ),
  Exercise(
    'Goblet_Squat',
    'Sentadilla copa',
    Muscle.quads,
    'Mancuernas',
    [Muscle.glutes, Muscle.core],
    [
      'Sostén la mancuerna vertical pegada al pecho con codos apuntando abajo.',
      'Baja profundo entre las rodillas manteniendo el torso erguido y talones fijos.',
      'Empuja el suelo con toda la planta hasta extender rodillas y cadera.',
    ],
  ),
  Exercise(
    'Front_Squat',
    'Sentadilla frontal',
    Muscle.quads,
    'Barra',
    [Muscle.glutes, Muscle.core],
    [
      'Apoya la barra sobre los hombros anteriores manteniendo codos bien altos.',
      'Desciende vertical controlando abdomen sin dejar caer los codos.',
      'Sube empujando firme conservando la espalda alta recta.',
    ],
  ),
  Exercise(
    'Bulgarian_Split_Squat',
    'Sentadilla búlgara',
    Muscle.quads,
    'Mancuernas',
    [Muscle.glutes, Muscle.hamstrings],
    [
      'Apoya el empeine trasero en un banco estable y adelanta el pie de trabajo.',
      'Desciende vertical acercando la rodilla trasera al suelo sin perder equilibrio.',
      'Impulsa desde el talón delantero hasta extender la pierna principal.',
    ],
  ),
  Exercise(
    'Romanian_Deadlift',
    'Peso muerto rumano',
    Muscle.hamstrings,
    'Barra',
    [Muscle.glutes, Muscle.lowerBack],
    [
      'Con rodillas levemente flexionadas, lleva las caderas hacia atrás lentamente.',
      'Desliza la barra pegada a los muslos y espinillas hasta estirar isquios.',
      'Contrae glúteos para regresar a la vertical sin encorvar la espalda.',
    ],
  ),
  Exercise(
    'Sumo_Deadlift',
    'Peso muerto sumo',
    Muscle.glutes,
    'Barra',
    [Muscle.adductors, Muscle.quads, Muscle.hamstrings, Muscle.lowerBack],
    [
      'Abre los pies más ancho que hombros con puntas y rodillas apuntando afuera.',
      'Sujeta la barra dentro de las piernas, tensa espalda y empuja el suelo.',
      'Extiende caderas al frente hasta bloquear erguido sin hiperextender lumbar.',
    ],
  ),
  Exercise(
    'Bodyweight_Squat',
    'Sentadilla libre',
    Muscle.quads,
    'Peso corporal',
    [Muscle.glutes],
    [
      'Coloca pies al ancho de hombros y activa el abdomen manteniendo pecho alto.',
      'Flexiona cadera y rodillas bajando por debajo del paralelo cómodamente.',
      'Empuja con talones y planta completa hasta recuperar la vertical.',
    ],
  ),
  Exercise(
    'Reverse_Lunges',
    'Zancadas inversas',
    Muscle.glutes,
    'Peso corporal',
    [Muscle.quads, Muscle.hamstrings],
    [
      'De pie con tronco estable, da un paso controlado hacia atrás.',
      'Desciende flexionando ambas rodillas a ~90 grados manteniendo peso delante.',
      'Empuja con el pie delantero para regresar a la posición inicial.',
    ],
  ),
  Exercise(
    'Glute_Bridge',
    'Puente de glúteos',
    Muscle.glutes,
    'Peso corporal',
    [Muscle.hamstrings, Muscle.core],
    [
      'Acuéstate boca arriba con rodillas dobladas y talones cerca de glúteos.',
      'Eleva la pelvis empujando por los talones hasta alinear hombros y rodillas.',
      'Aprieta glúteos 1 segundo arriba sin arquear en exceso la cintura.',
    ],
  ),
  Exercise(
    'Leg_Extension',
    'Extensión de cuádriceps',
    Muscle.quads,
    'Máquina',
    [],
    [
      'Alinea la articulación de la rodilla con el eje lateral del asiento.',
      'Extiende las piernas de forma fluida contrayendo el cuádriceps arriba.',
      'Regresa despacio resistiendo el peso antes de chocar las placas.',
    ],
  ),
  Exercise('Seated_Calf_Raise', 'Gemelos sentado', Muscle.calves, 'Máquina', [], [
    'Apoya la parte anterior del pie en la plataforma y fija el cojín sobre muslos.',
    'Desciende lentamente los talones buscando estiramiento completo abajo.',
    'Empuja arriba lo máximo posible haciendo una breve pausa superior.',
  ]),
  Exercise(
    'Single_Leg_Calf_Raise',
    'Elevación de talón a una pierna',
    Muscle.calves,
    'Peso corporal',
    [],
    [
      'Apoya el antepié de una pierna en un escalón sujetándote para equilibrarte.',
      'Baja el talón todo lo posible estirando el gemelo sin rebote.',
      'Eleva firme sobre la punta del pie manteniendo la rodilla extendida.',
    ],
  ),
  Exercise(
    'Concentration_Curl',
    'Curl concentrado',
    Muscle.biceps,
    'Mancuernas',
    [Muscle.forearms],
    [
      'Siéntate con piernas abiertas y apoya el tríceps en la cara interna del muslo.',
      'Flexiona llevando la mancuerna hacia el hombro sin despegar el codo.',
      'Baja despacio hasta casi extender todo el brazo manteniendo tensión.',
    ],
  ),
  Exercise(
    'Incline_Dumbbell_Curl',
    'Curl inclinado con mancuernas',
    Muscle.biceps,
    'Mancuernas',
    [Muscle.forearms],
    [
      'Recuéstate en banco a 45 grados dejando colgar los brazos atrás.',
      'Flexiona los codos hacia arriba sin adelantar los hombros.',
      'Desciende muy lento estirando por completo la cabeza larga del bíceps.',
    ],
  ),
  Exercise(
    'Preacher_Curl',
    'Curl en banco Scott',
    Muscle.biceps,
    'Barra',
    [Muscle.forearms],
    [
      'Apoya la parte trasera de los brazos cómodamente sobre el pupitre inclinado.',
      'Sube la barra hasta flexionar el bíceps manteniendo muñecas firmes.',
      'Baja lento evitando estirar de golpe al final del movimiento.',
    ],
  ),
  Exercise(
    'Overhead_Triceps_Extension',
    'Extensión de tríceps sobre cabeza',
    Muscle.triceps,
    'Mancuernas',
    [],
    [
      'Sostén una mancuerna sobre la cabeza con codos apuntando arriba.',
      'Flexiona despacio detrás de la nuca sin abrir los codos hacia afuera.',
      'Extiende hacia arriba contrayendo el tríceps sin arquear la espalda.',
    ],
  ),
  Exercise(
    'Bench_Dips',
    'Fondos en banco',
    Muscle.triceps,
    'Peso corporal',
    [Muscle.shoulders, Muscle.chest],
    [
      'Apoya las manos al borde del banco tras tu espalda con talones delante.',
      'Baja verticalmente pegado al banco hasta flexionar codos a 90 grados.',
      'Empuja extendiendo brazos sin adelantar los hombros.',
    ],
  ),
  Exercise(
    'Plank_Hold',
    'Plancha abdominal',
    Muscle.core,
    'Peso corporal',
    [Muscle.shoulders, Muscle.obliques],
    [
      'Apoya antebrazos alineados bajo los hombros con pies juntos detrás.',
      'Activa abdomen y glúteos manteniendo el cuerpo en línea totalmente recta.',
      'Sostén la postura respirando profundo sin dejar caer la cadera.',
    ],
  ),
  Exercise(
    'Bicycle_Crunch',
    'Abdominales en bicicleta',
    Muscle.obliques,
    'Peso corporal',
    [Muscle.core],
    [
      'Acuéstate con lumbar pegada al suelo, manos ligeras tras la cabeza y piernas arriba.',
      'Rota el hombro opuesto hacia la rodilla flexionada mientras extiendes la otra.',
      'Alterna ambos lados de manera controlada sin tirar del cuello.',
    ],
  ),
  Exercise(
    'Hanging_Leg_Raise',
    'Elevaciones de piernas colgado',
    Muscle.core,
    'Peso corporal',
    [Muscle.obliques, Muscle.forearms],
    [
      'Cuélgate firme de la barra con hombros estables evitando balancearte.',
      'Eleva piernas controladas enrollando ligeramente la pelvis al final.',
      'Baja lento frenando el descenso antes de quedar totalmente en péndulo.',
    ],
  ),
  Exercise(
    'Russian_Twist',
    'Giros rusos',
    Muscle.obliques,
    'Peso corporal',
    [Muscle.core],
    [
      'Siéntate inclinando apenas el torso atrás con espalda firme y pies estables.',
      'Rota toda la caja torácica de un costado al otro con control.',
      'Evita encorvar la zona lumbar moviendo solo manos sin girar.',
    ],
  ),
  Exercise(
    'Mountain_Climbers',
    'Escaladores',
    Muscle.core,
    'Peso corporal',
    [Muscle.shoulders, Muscle.quads],
    [
      'Colócate en posición de flexión alta con manos firmes bajo los hombros.',
      'Lleva una rodilla al pecho alternando rápido sin elevar las caderas.',
      'Mantén el abdomen contraído y el ritmo fluido durante toda la serie.',
    ],
  ),
  Exercise(
    'Dead_Bug',
    'Insecto muerto',
    Muscle.core,
    'Peso corporal',
    [Muscle.obliques],
    [
      'Túmbate boca arriba pegando por completo la zona lumbar contra el suelo.',
      'Extiende simultáneamente pierna y brazo contrarios sin perder el contacto lumbar.',
      'Regresa al centro y alterna el lado opuesto de manera pausada.',
    ],
  ),
  Exercise(
    'Side_Plank',
    'Plancha lateral',
    Muscle.obliques,
    'Peso corporal',
    [Muscle.core, Muscle.glutes],
    [
      'Apoya un antebrazo justo bajo el hombro y apila pies y caderas de lado.',
      'Eleva la pelvis formando una línea recta desde la cabeza hasta los talones.',
      'Sostén firme evitando rotar o dejar caer la cadera al suelo.',
    ],
  ),
  Exercise(
    'Arm_Circles',
    'Círculos de brazos',
    Muscle.shoulders,
    'Calentamiento',
    [Muscle.upperBack, Muscle.chest],
    [
      'Ponte erguido con abdomen activo y extiende brazos a la altura de hombros.',
      'Describe círculos amplios y controlados hacia adelante sin encoger cuello.',
      'Invierte el sentido a mitad del tiempo aumentando movilidad escapular.',
    ],
  ),
  Exercise(
    'Jumping_Jacks',
    'Saltos de tijera',
    Muscle.calves,
    'Calentamiento',
    [Muscle.quads, Muscle.shoulders, Muscle.core],
    [
      'Parte con pies juntos y brazos pegados a los costados.',
      'Salta abriendo piernas al ancho de hombros mientras elevas manos arriba.',
      'Regresa amortiguando suave sobre el antepié con ritmo constante.',
    ],
  ),
  Exercise(
    'High_Knees',
    'Rodillas arriba',
    Muscle.quads,
    'Calentamiento',
    [Muscle.core, Muscle.calves],
    [
      'Corre en el lugar elevando alternadamente cada rodilla hacia la cadera.',
      'Acompaña con braceo enérgico a 90 grados manteniendo pecho alto.',
      'Aterriza ágil sobre el antepié sin inclinar la espalda hacia atrás.',
    ],
  ),
  Exercise(
    'Inchworm',
    'Oruga dinámica',
    Muscle.hamstrings,
    'Calentamiento',
    [Muscle.core, Muscle.shoulders, Muscle.chest],
    [
      'Inclínate hasta apoyar las manos frente a los pies con piernas casi rectas.',
      'Camina con las manos hacia adelante hasta alcanzar una plancha estable.',
      'Camina con los pies o las manos de regreso estirando cadena posterior.',
    ],
  ),
  Exercise(
    'Burpee',
    'Burpees completos',
    Muscle.quads,
    'Calentamiento',
    [Muscle.chest, Muscle.core, Muscle.shoulders],
    [
      'Baja en sentadilla apoyando las manos firmes en el suelo junto a los pies.',
      'Lleva pies atrás a posición de plancha firme y realiza una flexión controlada.',
      'Recoge pies hacia las manos e impulsa un salto vertical con brazos arriba.',
    ],
  ),
  Exercise(
    'Bird_Dog',
    'Perro pájaro',
    Muscle.lowerBack,
    'Calentamiento',
    [Muscle.core, Muscle.glutes, Muscle.shoulders],
    [
      'Colócate en cuadrupedia con manos bajo hombros y rodillas bajo caderas.',
      'Extiende simultáneamente brazo derecho adelante y pierna izquierda atrás.',
      'Sostén 2 segundos manteniendo pelvis estable y alterna ambos lados.',
    ],
  ),
  Exercise(
    'Cat_Cow_Stretch',
    'Gato y vaca',
    Muscle.lowerBack,
    'Estiramiento',
    [Muscle.upperBack, Muscle.core],
    [
      'En cuadrupedia neutra, arquea suave bajando abdomen y abriendo pecho al inhalar.',
      'Al exhalar, redondea toda la espalda empujando el suelo con palmas.',
      'Alterna despacio coordinando respiración y movilidad vértebra a vértebra.',
    ],
  ),
  Exercise(
    'Childs_Pose',
    'Postura del niño',
    Muscle.lats,
    'Estiramiento',
    [Muscle.lowerBack, Muscle.shoulders],
    [
      'Siéntate sobre los talones separando ligeramente las rodillas cómodas.',
      'Desliza las manos lejos hacia el frente apoyando la frente en el suelo.',
      'Respira profundo soltando dorsales, hombros y zona lumbar.',
    ],
  ),
  Exercise(
    'Hamstring_Stretch',
    'Estiramiento de isquiotibiales',
    Muscle.hamstrings,
    'Estiramiento',
    [Muscle.lowerBack, Muscle.calves],
    [
      'Siéntate o adelanta un talón manteniendo la pierna extendida sin bloquear.',
      'Inclina el torso al frente desde las caderas con pecho abierto y espalda larga.',
      'Mantén tensión suave sin rebotes durante 25-30 segundos por lado.',
    ],
  ),
  Exercise(
    'Standing_Quad_Stretch',
    'Estiramiento de cuádriceps',
    Muscle.quads,
    'Estiramiento',
    [Muscle.glutes],
    [
      'De pie erguido, flexiona una rodilla llevando el talón hacia el glúteo.',
      'Sujeta el empeine manteniendo ambas rodillas juntas y cadera neutra.',
      'Activa suave el glúteo para profundizar el estiramiento del muslo anterior.',
    ],
  ),
  Exercise(
    'Kneeling_Hip_Flexor_Stretch',
    'Estiramiento de cadera',
    Muscle.quads,
    'Estiramiento',
    [Muscle.glutes, Muscle.adductors],
    [
      'Apoya una rodilla atrás y coloca el pie contrario firme delante a 90 grados.',
      'Aprieta el glúteo trasero basculando la pelvis antes de avanzar suave.',
      'Sostén abriendo la parte frontal de la cadera sin arquear la lumbar.',
    ],
  ),
  Exercise(
    'Worlds_Greatest_Stretch',
    'Estiramiento completo de movilidad',
    Muscle.glutes,
    'Estiramiento',
    [Muscle.hamstrings, Muscle.upperBack, Muscle.shoulders],
    [
      'Da una zancada amplia adelante y apoya la mano contraria junto al pie.',
      'Acerca el codo interno hacia el tobillo y luego rota abriendo el brazo al cielo.',
      'Apoya ambas manos y extiende suave la pierna delantera antes de cambiar.',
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

final Map<String, Exercise> exerciseById = {
  for (final exercise in exercises) exercise.id: exercise,
};

/// Biomechanical stimulus per set normalized allometrically to user's weight & stature.
double algorithmicSetStimulus({
  required Exercise exercise,
  required double loadKg,
  required int reps,
  required UserProfile profile,
}) {
  final bw = profile.weight.clamp(35.0, 220.0);
  final effectiveLoad = loadKg > 0
      ? loadKg +
            (exercise.equipment == 'Peso corporal'
                ? bw * exercise.bodyweightFactor
                : 0.0)
      : math.max(bw * exercise.bodyweightFactor, bw * 0.28);
  // Allometric strength scaling (M^(2/3)) + stature lever arm adjustment.
  final strengthBaseline = math.pow(bw, 0.67).toDouble() * 1.65;
  final heightLever = (profile.height.clamp(130.0, 220.0) / 172.0).clamp(
    0.88,
    1.16,
  );
  final intensityFactor = ((effectiveLoad / strengthBaseline) * heightLever)
      .clamp(0.45, 1.85);
  final repDensity = (reps.clamp(1, 35) / 10.0).clamp(0.4, 1.45);
  return (intensityFactor * (0.65 + 0.35 * repDensity)).clamp(0.30, 2.20);
}

/// Computes preview muscular load distribution for any routine configuration.
Map<Muscle, double> previewRoutineMuscleLoad({
  required Iterable<Exercise> routineExercises,
  required UserProfile profile,
  int setsPerExercise = 3,
  int repsPerSet = 10,
  double externalLoadKg = 20.0,
}) {
  final map = <Muscle, double>{for (final m in Muscle.values) m: 0.0};
  for (final ex in routineExercises) {
    final load = ex.equipment == 'Peso corporal' ? 0.0 : externalLoadKg;
    final perSet = algorithmicSetStimulus(
      exercise: ex,
      loadKg: load,
      reps: repsPerSet,
      profile: profile,
    );
    final total = perSet * setsPerExercise.clamp(1, 10) * 0.48;
    map[ex.primary] = (map[ex.primary] ?? 0) + total;
    for (final sec in ex.secondary) {
      map[sec] = (map[sec] ?? 0) + total * 0.42;
    }
  }
  return map;
}

/// Load decays over time. Uses anthropometric normalization when [profile] is provided.
double muscleLoad(
  Muscle muscle,
  Iterable<TrainingSet> sets,
  DateTime now, {
  Muscle? also,
  UserProfile? profile,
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
    final weightFactor = profile == null
        ? 1.0
        : algorithmicSetStimulus(
            exercise: exercise,
            loadKg: set.load,
            reps: set.reps,
            profile: profile,
          );
    load += share * weightFactor * math.exp(-hours / muscle.recoveryHours);
  }
  return load;
}

MuscleTier tierForStrengthRatio(double ratio) {
  if (ratio <= 0) return MuscleTier.unranked;
  if (ratio < 0.70) return MuscleTier.iron;
  if (ratio < 0.95) return MuscleTier.bronze;
  if (ratio < 1.22) return MuscleTier.silver;
  if (ratio < 1.50) return MuscleTier.gold;
  if (ratio < 1.80) return MuscleTier.platinum;
  if (ratio < 2.15) return MuscleTier.emerald;
  if (ratio < 2.55) return MuscleTier.diamond;
  if (ratio < 3.00) return MuscleTier.champion;
  return MuscleTier.symmetric;
}

MuscleTier _tierNextThresholdTier(MuscleTier current) {
  final idx = MuscleTier.values.indexOf(current);
  if (idx < 0 || idx >= MuscleTier.values.length - 1) return current;
  return MuscleTier.values[idx + 1];
}

double _tierThreshold(MuscleTier tier) => switch (tier) {
  MuscleTier.unranked => 0.0,
  MuscleTier.iron => 0.01,
  MuscleTier.bronze => 0.70,
  MuscleTier.silver => 0.95,
  MuscleTier.gold => 1.22,
  MuscleTier.platinum => 1.50,
  MuscleTier.emerald => 1.80,
  MuscleTier.diamond => 2.15,
  MuscleTier.champion => 2.55,
  MuscleTier.symmetric => 3.00,
};

MuscleStrengthSummary _computeStrengthSummary({
  required Muscle labelMuscle,
  required Iterable<TrainingSet> sets,
  required bool Function(Exercise ex) matches,
  required double Function(Exercise ex) shareOf,
  UserProfile? profile,
}) {
  final p = profile ?? UserProfile.defaults;
  final bw = p.weight.clamp(35.0, 220.0);
  final strengthBaseline = math.pow(bw, 0.67).toDouble() * 3.1;
  final heightLever = (p.height.clamp(130.0, 220.0) / 172.0).clamp(0.88, 1.16);

  var bestScore = 0.0;
  double? bestLoad;
  int? bestReps;
  double? bestRm1;
  String? bestName;
  var count = 0;

  for (final set in sets) {
    final ex = set.exercise;
    if (ex == null || !matches(ex)) continue;
    final share = shareOf(ex);
    if (share <= 0) continue;
    count++;

    final effectiveLoad = set.load > 0
        ? set.load +
              (ex.equipment == 'Peso corporal' ? bw * ex.bodyweightFactor : 0.0)
        : math.max(bw * ex.bodyweightFactor, bw * 0.28);
    final rm1 = effectiveLoad * (1 + set.reps.clamp(1, 20) / 30.0);
    final rawRatio = (rm1 / strengthBaseline) * heightLever * share;
    if (rawRatio > bestScore) {
      bestScore = rawRatio;
    }
    final displayRm1 = set.oneRepMax ?? rm1;
    if (bestRm1 == null || displayRm1 > bestRm1) {
      bestRm1 = displayRm1;
      bestLoad = set.load > 0 ? set.load : effectiveLoad;
      bestReps = set.reps;
      bestName = ex.name;
    }
  }

  if (count == 0 || bestScore <= 0) {
    return MuscleStrengthSummary(
      muscle: labelMuscle,
      tier: MuscleTier.unranked,
      score: 0,
      totalSets: 0,
      progressToNext: 0,
    );
  }

  final consistencyBonus = math.min(0.24, count * 0.015);
  final finalScore = bestScore + consistencyBonus;
  final tier = tierForStrengthRatio(finalScore);
  final nextTier = _tierNextThresholdTier(tier);
  final lo = _tierThreshold(tier);
  final hi = _tierThreshold(nextTier);
  final progress = tier == MuscleTier.symmetric || hi <= lo
      ? 1.0
      : ((finalScore - lo) / (hi - lo)).clamp(0.0, 1.0);

  return MuscleStrengthSummary(
    muscle: labelMuscle,
    tier: tier,
    score: finalScore,
    totalSets: count,
    progressToNext: progress,
    bestLoadKg: bestLoad,
    bestReps: bestReps,
    bestOneRepMax: bestRm1,
    bestExerciseName: bestName,
  );
}

MuscleStrengthSummary muscleStrengthSummary(
  Muscle muscle,
  Iterable<TrainingSet> sets, {
  UserProfile? profile,
}) => _computeStrengthSummary(
  labelMuscle: muscle,
  sets: sets,
  matches: (ex) => ex.primary == muscle || ex.secondary.contains(muscle),
  shareOf: (ex) => ex.primary == muscle ? 1.0 : 0.45,
  profile: profile,
);

MuscleStrengthSummary exerciseStrengthSummary(
  Exercise exercise,
  Iterable<TrainingSet> sets, {
  UserProfile? profile,
}) => _computeStrengthSummary(
  labelMuscle: exercise.primary,
  sets: sets,
  matches: (ex) => ex.id == exercise.id,
  shareOf: (_) => 1.0,
  profile: profile,
);

Map<Muscle, MuscleTier> allMuscleTiers(
  Iterable<TrainingSet> sets, {
  UserProfile? profile,
}) => {
  for (final m in Muscle.values)
    m: muscleStrengthSummary(m, sets, profile: profile).tier,
};
