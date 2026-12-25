import 'dart:math' as math;
import 'exercise_catalog_extra.dart';
import 'exercise_catalog_imported.dart';
import 'user_profile.dart';

const keptTrainingSessions = 12;
const keptLegacySets = 250;

String formatTrainingLoad(double value) => value
    .toStringAsFixed(value.truncateToDouble() == value ? 0 : 2)
    .replaceFirstMapped(RegExp(r'(\.\d)0$'), (match) => match[1]!)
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

enum MuscleIntensity {
  none('Sin estímulo', 0xFFCBD2DC, 0, '0 series'),
  low('Baja', 0xFF60A5FA, 1, '1-3 series'),
  moderate('Moderada', 0xFF2563EB, 2, '4-7 series'),
  high('Alta', 0xFFF59E0B, 3, '8-11 series'),
  peak('Máxima', 0xFFE03146, 4, '12+ series');

  const MuscleIntensity(
    this.label,
    this.colorValue,
    this.level,
    this.rangeHint,
  );
  final String label;
  final int colorValue;
  final int level;
  final String rangeHint;
}

const List<MuscleIntensity> allMuscleIntensitiesOrdered = [
  MuscleIntensity.none,
  MuscleIntensity.low,
  MuscleIntensity.moderate,
  MuscleIntensity.high,
  MuscleIntensity.peak,
];

class WeeklyMuscleSummary {
  const WeeklyMuscleSummary({
    required this.muscle,
    required this.intensity,
    required this.weeklySets,
    required this.weeklyEffectiveSets,
    required this.weeklyVolumeKg,
    required this.totalSets,
    required this.recoveryPct,
    this.bestLoadKg,
    this.bestReps,
    this.bestOneRepMax,
    this.bestExerciseName,
  });

  final Muscle muscle;
  final MuscleIntensity intensity;
  final int weeklySets;
  final double weeklyEffectiveSets;
  final double weeklyVolumeKg;
  final int totalSets;
  final int recoveryPct;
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

  bool get usesBodyweight =>
      equipment == 'Peso corporal' ||
      id == 'Captains_Chair_Knee_Raise' ||
      id == 'Hanging_Knee_Raise';

  bool get usesAssistance => id == 'Assisted_Dips' || id == 'Assisted_Chinups';

  static const _textOnlyExerciseIds = <String>{
    'Clap_Pushups',
    'Spiderman_Pushups',
    'Pseudo_Planche_Pushups',
    'Tempo_Pushups',
    'Single_Arm_Elevated_Pushup',
    'Deficit_Pushups',
    'T_Pushups',
    'Dive_Bomber_Pushups',
    'Box_Pistol_Squat',
    'Sissy_Squat',
    'Cossack_Squat',
    'Sumo_Bodyweight_Squat',
    'Split_Squat_Pulse',
    'Single_Leg_Glute_Bridge',
    'Frog_Pumps',
    'Donkey_Kicks',
    'Fire_Hydrants',
    'Broad_Jump',
    'Lateral_Skater_Jump',
    'Burpee_No_Pushup',
    'Towel_Row',
    'Doorway_Chest_Fly_Hold',
    'Prone_YTW_Raise',
    'Wall_Angels',
    'Table_Tricep_Extension',
    'KB_Swing',
    'KB_Goblet_Squat',
    'KB_Romanian_Deadlift',
    'KB_Clean_Press',
    'KB_Halos',
    'DB_Floor_Press',
    'DB_Renegade_Row',
    'DB_Romanian_Deadlift',
    'DB_Step_Up',
    'DB_Thruster',
    'DB_Pullover',
    'DB_Zottman_Curl',
    'DB_Arnold_Press',
    'DB_Rear_Delt_Fly',
    'DB_Calf_Raise',
    'Band_Chest_Press',
    'Band_Face_Pull',
    'Band_Lateral_Walk',
    'Band_Overhead_Tricep',
    'Band_Deadlift',
    'Band_Good_Morning',
    'Neutral_Grip_Pullups',
    'Commando_Pullups',
    'Dead_Hang',
    'Scapular_Pullups',
    'Pigeon_Stretch',
    'Thoracic_Rotation',
    'Ankle_Mobility_Circles',
    'Hip_90_90_Flow',
    'Wrist_Warmup',
    'Shoulder_Dislocates',
    'Cobra_Stretch',
    'Glute_Figure_Four_Stretch',
  };

  bool get hasAnimatedPreview =>
      !_textOnlyExerciseIds.contains(id) &&
      !extraNoImageExerciseIds.contains(id) &&
      !importedExerciseIds.contains(id) &&
      !usesAssistance &&
      id != 'Captains_Chair_Knee_Raise' &&
      id != 'Hanging_Knee_Raise' &&
      id != 'Ab_Coaster_Knee_Tuck' &&
      equipment != 'Ligas' &&
      equipment != 'Mochila';

  bool get isHomeFriendly =>
      usesBodyweight ||
      equipment == 'Mancuernas' ||
      equipment == 'Kettlebell' ||
      equipment == 'Ligas' ||
      equipment == 'Mochila' ||
      equipment == 'Calentamiento' ||
      equipment == 'Estiramiento';

  /// Effective bodyweight fraction mobilized on bodyweight movements.
  double get bodyweightFactor =>
      extraBodyweightFactorById[id] ??
      switch (id) {
        'Pullups' || 'Chinups' || 'Assisted_Chinups' => 0.95,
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
        'Hanging_Leg_Raise' ||
        'Hanging_Knee_Raise' ||
        'Captains_Chair_Knee_Raise' => 0.55,
        'Glute_Bridge' => 0.48,
        'Jumping_Jacks' || 'High_Knees' => 0.45,
        'Plank_Hold' || 'Side_Plank' || 'Mountain_Climbers' => 0.42,
        'Inchworm' || 'Bird_Dog' => 0.40,
        'Chair_Dips' || 'Parallel_Bar_Dips' || 'Assisted_Dips' => 0.70,
        'Handstand_Pushups' || 'Elevated_Pike_Pushups' => 0.72,
        'Incline_Pushups' ||
        'Wide_Pushups' ||
        'Archer_Pushups' ||
        'Explosive_Pushups' ||
        'Hindu_Pushups' ||
        'Pushup_Shoulder_Tap' ||
        'Typewriter_Pushups' => 0.64,
        'Knee_Pushups' || 'Scapular_Pushups' => 0.50,
        'Wall_Pushups' => 0.35,
        'Jump_Squats' => 0.65,
        'Ab_Wheel_Rollout' || 'L_Sit_Hold' => 0.52,
        'Wall_Sit' ||
        'Hollow_Body_Hold' ||
        'Bear_Plank' ||
        'Plank_Shoulder_Tap' ||
        'Plank_Jacks' ||
        'V_Ups' => 0.44,
        'Superman_Hold' || 'Flutter_Kicks' => 0.36,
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

  bool get isTimed =>
      extraTimedSecondsById.containsKey(id) ||
      switch (id) {
        'Plank_Hold' ||
        'Side_Plank' ||
        'Wall_Sit' ||
        'Hollow_Body_Hold' ||
        'Superman_Hold' ||
        'Bear_Plank' ||
        'Plank_Shoulder_Tap' ||
        'Plank_Jacks' ||
        'Flutter_Kicks' ||
        'L_Sit_Hold' ||
        'Mountain_Climbers' ||
        'Jumping_Jacks' ||
        'High_Knees' ||
        'Arm_Circles' ||
        'Cat_Cow_Stretch' ||
        'Childs_Pose' ||
        'Hamstring_Stretch' ||
        'Standing_Quad_Stretch' ||
        'Kneeling_Hip_Flexor_Stretch' ||
        'Worlds_Greatest_Stretch' ||
        'Dead_Hang' ||
        'Doorway_Chest_Fly_Hold' ||
        'Pigeon_Stretch' ||
        'Cobra_Stretch' ||
        'Glute_Figure_Four_Stretch' ||
        'Burpee' ||
        'Burpee_No_Pushup' ||
        'Jump_Rope' => true,
        _ => false,
      };

  int get defaultHoldSeconds =>
      extraTimedSecondsById[id] ??
      switch (id) {
        'Jump_Rope' => 60,
        'Plank_Hold' || 'Wall_Sit' || 'Burpee' || 'Burpee_No_Pushup' => 45,
        'Bear_Plank' ||
        'Plank_Shoulder_Tap' ||
        'Dead_Hang' ||
        'Pigeon_Stretch' ||
        'Doorway_Chest_Fly_Hold' ||
        'Glute_Figure_Four_Stretch' => 40,
        'Side_Plank' ||
        'Hollow_Body_Hold' ||
        'Superman_Hold' ||
        'Plank_Jacks' ||
        'Flutter_Kicks' ||
        'Cobra_Stretch' => 35,
        'Mountain_Climbers' || 'Jumping_Jacks' || 'High_Knees' => 30,
        'L_Sit_Hold' => 25,
        'Arm_Circles' ||
        'Cat_Cow_Stretch' ||
        'Childs_Pose' ||
        'Hamstring_Stretch' ||
        'Standing_Quad_Stretch' ||
        'Kneeling_Hip_Flexor_Stretch' ||
        'Worlds_Greatest_Stretch' => 35,
        _ => 40,
      };

  String photo(int position) => 'assets/exercises/$id-$position.webp';

  double get met =>
      _biomechanicsById[id]?.met ?? extraBiomechanicsById[id]?.met ?? 4.5;
  String get tempo =>
      _biomechanicsById[id]?.tempo ??
      extraBiomechanicsById[id]?.tempo ??
      '2-1-2';
  String get breathing =>
      _biomechanicsById[id]?.breathing ??
      extraBiomechanicsById[id]?.breathing ??
      'Inhala en la bajada controlada y exhala al impulsar.';
  List<String> get commonMistakes =>
      _biomechanicsById[id]?.commonMistakes ??
      extraBiomechanicsById[id]?.commonMistakes ??
      _defaultCommonMistakesFor(primary);

  List<ExerciseVariant> get variants =>
      _variantsById[id] ?? _defaultVariantsFor(primary);

  /// Real clickable variant exercises resolved from [exerciseById].
  List<Exercise> get resolvedVariantExercises {
    final out = <Exercise>[];
    final seen = <String>{id};
    final explicitIds = extraVariantIdsById[id];
    if (explicitIds != null) {
      for (final vid in explicitIds) {
        if (!seen.add(vid)) continue;
        final ex = exerciseById[vid];
        if (ex != null) out.add(ex);
        if (out.length >= 4) return out;
      }
    }
    for (final ex in exercises) {
      if (out.length >= 4) break;
      if (ex.primary == primary && seen.add(ex.id)) {
        out.add(ex);
      }
    }
    return out;
  }
}

class ExerciseVariant {
  const ExerciseVariant({
    required this.title,
    required this.emphasis,
    required this.cue,
  });

  final String title;
  final String emphasis;
  final String cue;
}

List<String> _defaultCommonMistakesFor(Muscle primary) => switch (primary) {
  Muscle.chest => const [
    'Abrir demasiado los codos sobrecargando el hombro.',
    'Perder la retracción escapular o rebotar al bajar.',
  ],
  Muscle.shoulders => const [
    'Compensar elevando el trapecio o arqueando la espalda baja.',
    'Usar inercia en lugar de controlar el descenso.',
  ],
  Muscle.biceps => const [
    'Balancear el torso para impulsar la carga.',
    'Adelantar los codos reduciendo la tensión en el bíceps.',
  ],
  Muscle.triceps => const [
    'Abrir los codos hacia afuera perdiendo alineación.',
    'Acortar el recorrido en la extensión completa.',
  ],
  Muscle.forearms => const [
    'Usar demasiado peso comprometiendo el control de muñeca.',
    'Acelerar las repeticiones sin pausa en el punto de tensión.',
  ],
  Muscle.core || Muscle.obliques => const [
    'Arquear la zona lumbar al perder activación abdominal.',
    'Contener la respiración en vez de exhalar de forma constante.',
  ],
  Muscle.traps || Muscle.lats || Muscle.upperBack => const [
    'Encoger los hombros hacia las orejas antes de iniciar el tirón.',
    'Tirar con inercia de la espalda baja en lugar de las escápulas.',
  ],
  Muscle.lowerBack => const [
    'Hiperextender la columna al subir en lugar de alinear cadera.',
    'Redondear la espalda perdiendo control del tronco.',
  ],
  Muscle.glutes => const [
    'Arquear la zona lumbar en lugar de extender desde la cadera.',
    'Desactivar el glúteo al bajar demasiado rápido.',
  ],
  Muscle.quads => const [
    'Dejar caer las rodillas hacia adentro en el empuje.',
    'Despegar los talones perdiendo estabilidad del apoyo.',
  ],
  Muscle.adductors => const [
    'Rebotar en el estiramiento interno sin control muscular.',
    'Perder la alineación pélvica durante la fase concéntrica.',
  ],
  Muscle.hamstrings => const [
    'Flexionar la espalda baja en lugar de llevar la cadera atrás.',
    'Dejar caer el peso sin controlar la fase excéntrica.',
  ],
  Muscle.calves => const [
    'Rebotar abajo aprovechando el tendón sin pausa controlada.',
    'Recortar el rango sin llegar a la máxima extensión.',
  ],
};

List<ExerciseVariant> _defaultVariantsFor(Muscle primary) => switch (primary) {
  Muscle.chest => const [
    ExerciseVariant(
      title: 'Agarre amplio (~1.5× hombros)',
      emphasis: 'Pectoral medio',
      cue: 'Maximiza el estiramiento horizontal de las fibras pectorales.',
    ),
    ExerciseVariant(
      title: 'Codos a ~45° vs cerrados',
      emphasis: 'Tríceps y pecho interno',
      cue: 'Acercar brazos al torso traslada parte del empuje al tríceps.',
    ),
  ],
  Muscle.shoulders => const [
    ExerciseVariant(
      title: 'Plano escapular (30° al frente)',
      emphasis: 'Deltoides medio',
      cue: 'Alinea el húmero con la escápula protegiendo el manguito rotador.',
    ),
    ExerciseVariant(
      title: 'Subir por encima de 90°',
      emphasis: 'Trapecio superior',
      cue: 'Rotar escápulas arriba involucra más el trapecio superior.',
    ),
  ],
  Muscle.lats || Muscle.upperBack => const [
    ExerciseVariant(
      title: 'Agarre prono amplio',
      emphasis: 'Dorsal ancho superior',
      cue: 'Codos abiertos enfatizan ancho de espalda y redondo mayor.',
    ),
    ExerciseVariant(
      title: 'Agarre neutro o supino cerrado',
      emphasis: 'Dorsal inferior y bíceps',
      cue:
          'Mantener codos cerca de costillas aumenta el rango del dorsal bajo.',
    ),
  ],
  Muscle.biceps => const [
    ExerciseVariant(
      title: 'Supinación completa al subir',
      emphasis: 'Bíceps braquial',
      cue: 'Girar el meñique arriba activa al máximo ambas cabezas del bíceps.',
    ),
    ExerciseVariant(
      title: 'Agarre neutro (martillo)',
      emphasis: 'Braquial y antebrazo',
      cue:
          'Pulgares arriba desplazan la carga hacia el braquial y braquiorradial.',
    ),
  ],
  Muscle.triceps => const [
    ExerciseVariant(
      title: 'Codos fijos al costado',
      emphasis: 'Cabeza lateral y medial',
      cue: 'Bloquea hombro quieto para aislar la extensión pura del codo.',
    ),
    ExerciseVariant(
      title: 'Brazo elevado sobre cabeza',
      emphasis: 'Cabeza larga del tríceps',
      cue: 'Flexionar el hombro estira la cabeza larga para mayor estímulo.',
    ),
  ],
  Muscle.quads || Muscle.glutes || Muscle.hamstrings => const [
    ExerciseVariant(
      title: 'Postura estrecha / talón elevado',
      emphasis: 'Cuádriceps',
      cue: 'Más flexión de rodilla desplaza el trabajo hacia el cuádriceps.',
    ),
    ExerciseVariant(
      title: 'Postura amplia / mayor inclinación de cadera',
      emphasis: 'Glúteos e isquiotibiales',
      cue: 'Llevar cadera más atrás enfatiza glúteo mayor e isquios.',
    ),
  ],
  _ => const [
    ExerciseVariant(
      title: 'Tempo controlado (3-1-1)',
      emphasis: 'Hipertrofia y técnica',
      cue: 'Frena la fase excéntrica 3 segundos para evitar rebotes e inercia.',
    ),
    ExerciseVariant(
      title: 'Pausa isométrica en pico',
      emphasis: 'Control postural',
      cue: 'Mantén 1-2 segundos arriba sin compensar con la zona lumbar.',
    ),
  ],
};

const Map<String, List<ExerciseVariant>> _variantsById = {
  'Side_Lateral_Raise': [
    ExerciseVariant(
      title: 'Plano escapular (30° adelante)',
      emphasis: 'Deltoides lateral puro',
      cue:
          'Lleva los brazos ligeramente al frente para alinear fibras sin pinzamiento.',
    ),
    ExerciseVariant(
      title: 'Inclinado lateral ~20° (a una mano)',
      emphasis: 'Tensión en estiramiento',
      cue:
          'Inclinarte alejándote del apoyo carga el deltoides medio desde abajo.',
    ),
    ExerciseVariant(
      title: 'Elevación >90° con rotación',
      emphasis: 'Trapecio superior',
      cue:
          'Subir por encima de la horizontal suma rotación escapular y trapecio.',
    ),
  ],
  'Barbell_Bench_Press_-_Medium_Grip': [
    ExerciseVariant(
      title: 'Agarre ancho (1.5× hombros)',
      emphasis: 'Pectoral mayor',
      cue:
          'Reduce recorrido del codo y maximiza tensión directa sobre el pecho.',
    ),
    ExerciseVariant(
      title: 'Agarre cerrado al ancho de hombros',
      emphasis: 'Tríceps y pecho interno',
      cue:
          'Mantiene codos pegados transfiriendo carga al tríceps en el empuje.',
    ),
  ],
  'Dumbbell_Bench_Press': [
    ExerciseVariant(
      title: 'Codos a 45° con giro neutro',
      emphasis: 'Pectoral medio y hombro sano',
      cue: 'Rotar suavemente palmas hacia adentro protege la cápsula anterior.',
    ),
    ExerciseVariant(
      title: 'Banco a 30° vs 45°',
      emphasis: '30° Haz clavicular · 45° Deltoides',
      cue:
          'Más de 45° traslada protagonismo del pectoral superior al hombro frontal.',
    ),
  ],
  'Incline_Dumbbell_Press': [
    ExerciseVariant(
      title: 'Inclinación baja (25°–30°)',
      emphasis: 'Pectoral superior',
      cue:
          'Ángulo óptimo para reclutar fibras claviculares sin dominar con hombro.',
    ),
    ExerciseVariant(
      title: 'Inclinación alta (45°)',
      emphasis: 'Deltoides anterior',
      cue: 'Aumenta la exigencia sobre la parte frontal del deltoides.',
    ),
  ],
  'Pullups': [
    ExerciseVariant(
      title: 'Agarre prono amplio',
      emphasis: 'Dorsal superior y redondo mayor',
      cue:
          'Enfatiza la amplitud lateral de la espalda llevando pecho a la barra.',
    ),
    ExerciseVariant(
      title: 'Agarre neutro paralelo',
      emphasis: 'Dorsal + braquiorradial',
      cue:
          'Posición más amigable para muñecas y hombros manteniendo carga alta.',
    ),
    ExerciseVariant(
      title: 'Agarre supino (Chin-up)',
      emphasis: 'Bíceps y dorsal bajo',
      cue:
          'Permite mayor flexión de codo aumentando la participación del bíceps.',
    ),
  ],
  'Chinups': [
    ExerciseVariant(
      title: 'Agarre supino estrecho',
      emphasis: 'Bíceps braquial',
      cue: 'Codos al frente colocan al bíceps en palanca directa de tracción.',
    ),
    ExerciseVariant(
      title: 'Agarre supino al ancho de hombros',
      emphasis: 'Dorsal inferior y bíceps',
      cue: 'Balancea espalda media-baja y fuerza de tracción vertical.',
    ),
  ],
  'Wide-Grip_Lat_Pulldown': [
    ExerciseVariant(
      title: 'Agarre prono amplio al pecho alto',
      emphasis: 'Dorsal superior',
      cue: 'Jala codos hacia abajo y afuera inclinando apenas 10° el torso.',
    ),
    ExerciseVariant(
      title: 'Agarre neutro cerrado',
      emphasis: 'Dorsal ancho completo',
      cue: 'Codos rasantes a las costillas maximizan la extensión vertical.',
    ),
  ],
  'Bent_Over_Barbell_Row': [
    ExerciseVariant(
      title: 'Codos pegados jalando al ombligo',
      emphasis: 'Dorsal ancho',
      cue:
          'Con barra al abdomen bajo trabajas más el dorsal y la extensión de hombro.',
    ),
    ExerciseVariant(
      title: 'Codos 45°–60° hacia pecho alto',
      emphasis: 'Romboides, trapecio medio y deltoides post.',
      cue:
          'Retrae escápulas arriba para construir densidad en la espalda alta.',
    ),
  ],
  'Seated_Cable_Rows': [
    ExerciseVariant(
      title: 'Triángulo neutro bajo al abdomen',
      emphasis: 'Dorsal ancho',
      cue:
          'Hombros descendidos jalando hacia las caderas estiran al máximo el dorsal.',
    ),
    ExerciseVariant(
      title: 'Barra ancha alta hacia el esternón',
      emphasis: 'Espalda alta y deltoides posterior',
      cue: 'Codos elevados a 60° focalizan trapecio medio y romboides.',
    ),
  ],
  'One_Arm_Dumbbell_Row': [
    ExerciseVariant(
      title: 'Trayectoria en arco hacia la cadera',
      emphasis: 'Dorsal ancho unilateral',
      cue: 'Llevar la mancuerna al bolsillo trasero aísla la fibra del dorsal.',
    ),
    ExerciseVariant(
      title: 'Codo abierto 45° hacia el pecho',
      emphasis: 'Trapecio medio y deltoides posterior',
      cue: 'Desplaza el foco hacia escápula media y hombro posterior.',
    ),
  ],
  'Chest_Supported_Row': [
    ExerciseVariant(
      title: 'Agarre neutro bajo',
      emphasis: 'Dorsal medio',
      cue: 'Aprovecha el soporte del pecho para jalar sin impulso lumbar.',
    ),
    ExerciseVariant(
      title: 'Agarre prono abierto',
      emphasis: 'Espalda alta y romboides',
      cue: 'Foco directo en retracción escapular y deltoides posterior.',
    ),
  ],
  'Inverted_Row': [
    ExerciseVariant(
      title: 'Cuerpo más horizontal / pies elevados',
      emphasis: 'Espalda alta máxima carga',
      cue:
          'Bajar el ángulo del torso eleva el porcentaje de peso corporal levantado.',
    ),
    ExerciseVariant(
      title: 'Agarre supino cerrado',
      emphasis: 'Dorsal y bíceps',
      cue: 'Aumenta tracción de brazos cuando fatigan los romboides.',
    ),
  ],
  'Barbell_Squat': [
    ExerciseVariant(
      title: 'Postura estrecha + barra alta',
      emphasis: 'Cuádriceps',
      cue:
          'Torso más erguido y mayor avance de rodillas cargan el muslo anterior.',
    ),
    ExerciseVariant(
      title: 'Postura amplia (sumo) + barra baja',
      emphasis: 'Glúteos y aductores',
      cue:
          'Puntas ligeramente abiertas aumentan el reclutamiento de cadera y glúteo.',
    ),
  ],
  'Leg_Press': [
    ExerciseVariant(
      title: 'Pies bajos juntos en plataforma',
      emphasis: 'Cuádriceps',
      cue: 'Incrementa flexión de rodilla sin despegar el sacro del respaldo.',
    ),
    ExerciseVariant(
      title: 'Pies altos y abiertos',
      emphasis: 'Glúteos e isquiotibiales',
      cue: 'Mayor flexión de cadera enfatiza la cadena posterior.',
    ),
  ],
  'Dumbbell_Bicep_Curl': [
    ExerciseVariant(
      title: 'Supinación activa al subir',
      emphasis: 'Bíceps braquial (pico)',
      cue:
          'Rotar la muñeca hacia afuera en el primer tercio activa la cabeza corta.',
    ),
    ExerciseVariant(
      title: 'Codo ligeramente detrás del costado',
      emphasis: 'Cabeza larga del bíceps',
      cue: 'Mantiene el estiramiento proximal aumentando el estímulo global.',
    ),
  ],
  'Incline_Dumbbell_Curl': [
    ExerciseVariant(
      title: 'Banco a 45° brazos colgando atrás',
      emphasis: 'Cabeza larga del bíceps',
      cue:
          'Estira al máximo el bíceps desde hombro extendido evitando trampas.',
    ),
    ExerciseVariant(
      title: 'Banco a 60° con rotación neutra-supina',
      emphasis: 'Bíceps y braquial equilibrado',
      cue: 'Opción más cómoda para hombros rígidos manteniendo gran rango.',
    ),
  ],
  'Hammer_Curls': [
    ExerciseVariant(
      title: 'Agarre neutro estricto',
      emphasis: 'Braquial y braquiorradial',
      cue: 'Aumenta grosor del brazo y fuerza de agarre desde el antebrazo.',
    ),
    ExerciseVariant(
      title: 'Cruzado frente al pecho',
      emphasis: 'Braquial y cabeza corta',
      cue: 'Trayectoria diagonal facilita enfoque unilateral pesado y limpio.',
    ),
  ],
  'Triceps_Pushdown': [
    ExerciseVariant(
      title: 'Cuerda abriendo abajo',
      emphasis: 'Cabeza lateral del tríceps',
      cue: 'Separar los extremos al final completa la extensión de codo.',
    ),
    ExerciseVariant(
      title: 'Barra recta prono estricto',
      emphasis: 'Tríceps medial y lateral',
      cue: 'Permite mayor carga estable manteniendo muñecas firmes y neutras.',
    ),
  ],
  'Overhead_Triceps_Extension': [
    ExerciseVariant(
      title: 'Codos apuntando arriba (180°)',
      emphasis: 'Cabeza larga del tríceps',
      cue: 'Estiramiento máximo con peso bajo el cráneo en la parte posterior.',
    ),
    ExerciseVariant(
      title: 'Un brazo por vez',
      emphasis: 'Simetría y rango',
      cue: 'Evita compensaciones de hombro y corrige diferencias lado a lado.',
    ),
  ],
  'Pushups': [
    ExerciseVariant(
      title: 'Manos cerradas / diamante',
      emphasis: 'Tríceps y pecho interno',
      cue:
          'Mayor flexión de codo transforma la flexión en constructor de tríceps.',
    ),
    ExerciseVariant(
      title: 'Manos anchas / pies elevados',
      emphasis: 'Pectoral externo y haz superior',
      cue: 'Ampliar apoyo y elevar pies eleva la carga hacia clavicular.',
    ),
  ],
  'Chair_Dips': [
    ExerciseVariant(
      title: 'Rodillas dobladas (pies cerca)',
      emphasis: 'Tríceps asistido (progresivo)',
      cue:
          'Reduce porcentaje corporal para dominar técnica sin adelantar hombros.',
    ),
    ExerciseVariant(
      title: 'Piernas extendidas (talones lejos)',
      emphasis: 'Tríceps carga completa',
      cue: 'Aumenta peso vertical sobre codos y tríceps en todo el descenso.',
    ),
  ],
  'Pike_Pushups': [
    ExerciseVariant(
      title: 'Cadera alta y cabeza al frente en triángulo',
      emphasis: 'Deltoides anterior y medio',
      cue:
          'Proyectar la coronilla delante de las manos imita el press vertical.',
    ),
    ExerciseVariant(
      title: 'Pies elevados en banco',
      emphasis: 'Hombros y trapecio superior',
      cue: 'Pone el torso casi vertical disparando la exigencia de hombro.',
    ),
  ],
};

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
  'Resistance_Band_Row': _ExerciseBiomechanics(
    met: 4.5,
    tempo: '2-1-2',
    breathing: 'Exhala al tirar de la liga e inhala al extender los codos.',
    commonMistakes: [
      'Balancear la espalda.',
      'Dejar que la liga se suelte de los pies.',
    ],
  ),
  'Resistance_Band_Curl': _ExerciseBiomechanics(
    met: 4.0,
    tempo: '2-1-2',
    breathing: 'Exhala al flexionar los codos e inhala al bajar.',
    commonMistakes: [
      'Balancear el cuerpo.',
      'Dejar que los codos se adelanten.',
    ],
  ),
  'Backpack_Squat': _ExerciseBiomechanics(
    met: 4.5,
    tempo: '2-1-2',
    breathing: 'Inhala al descender y exhala al volver a ponerte de pie.',
    commonMistakes: [
      'Usar una mochila que no cierra.',
      'Añadir carga antes de dominar el movimiento.',
    ],
  ),
  'Captains_Chair_Knee_Raise': _ExerciseBiomechanics(
    met: 4.5,
    tempo: '2-1-2',
    breathing: 'Exhala al subir las rodillas e inhala durante el descenso.',
    commonMistakes: [
      'Balancear las piernas.',
      'Perder el apoyo de los antebrazos.',
    ],
  ),
  'Hanging_Knee_Raise': _ExerciseBiomechanics(
    met: 4.5,
    tempo: '2-1-2',
    breathing: 'Exhala al elevar las rodillas e inhala al bajar con control.',
    commonMistakes: [
      'Usar impulso.',
      'Arquear la zona lumbar para ganar altura.',
    ],
  ),
  'Ab_Coaster_Knee_Tuck': _ExerciseBiomechanics(
    met: 4.5,
    tempo: '2-1-2',
    breathing: 'Exhala al acercar la plataforma e inhala al regresar.',
    commonMistakes: [
      'Tirar con los brazos.',
      'Soltar la plataforma de golpe al bajar.',
    ],
  ),
  'Assisted_Dips': _ExerciseBiomechanics(
    met: 4.5,
    tempo: '2-1-2',
    breathing: 'Inhala al descender y exhala al subir.',
    commonMistakes: [
      'Dejar caer el cuerpo.',
      'Forzar la profundidad si incomoda el hombro.',
    ],
  ),
  'Assisted_Chinups': _ExerciseBiomechanics(
    met: 4.5,
    tempo: '2-1-2',
    breathing: 'Exhala al subir e inhala al extender los brazos.',
    commonMistakes: [
      'Impulsarse con las piernas.',
      'Soltar el agarre antes de apoyar los pies.',
    ],
  ),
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
  'Chair_Dips': _ExerciseBiomechanics(
    met: 4.5,
    tempo: '2-1-1',
    breathing:
        'Inhala al bajar verticalmente pegado a la silla y exhala al subir.',
    commonMistakes: [
      'Alejar demasiado la cadera de la silla forzando el hombro adelante.',
      'Encoger los hombros hacia las orejas al descender.',
    ],
  ),
  'Parallel_Bar_Dips': _ExerciseBiomechanics(
    met: 5.5,
    tempo: '2-1-1',
    breathing:
        'Inhala controlando la bajada y exhala al bloquear codos arriba.',
    commonMistakes: [
      'Balancear las piernas para impulsarse en las repeticiones finales.',
      'Dejar caer los hombros sin deprimir las escápulas.',
    ],
  ),
  'Ab_Wheel_Rollout': _ExerciseBiomechanics(
    met: 5.0,
    tempo: '3-1-2',
    breathing:
        'Toma aire bloqueando el abdomen antes de rodar y exhala al volver.',
    commonMistakes: [
      'Arquear la zona lumbar al llegar al punto más extendido.',
      'Tirar con la cadera atrás en vez de contraer el abdomen.',
    ],
  ),
  'Incline_Pushups': _ExerciseBiomechanics(
    met: 3.8,
    tempo: '2-1-1',
    breathing: 'Inhala bajando el pecho al borde elevado y exhala al empujar.',
    commonMistakes: [
      'Dejar caer la cadera o mirar el techo cargando el cuello.',
      'Abrir demasiado los codos a 90 grados respecto al torso.',
    ],
  ),
  'Knee_Pushups': _ExerciseBiomechanics(
    met: 3.6,
    tempo: '2-1-1',
    breathing: 'Inhala al acercar el pecho al suelo y exhala al extender.',
    commonMistakes: [
      'Dejar los glúteos atrás formando un ángulo cerrado en la cadera.',
      'Acortar el recorrido antes de acercar el pecho al suelo.',
    ],
  ),
  'Wall_Pushups': _ExerciseBiomechanics(
    met: 2.8,
    tempo: '2-1-2',
    breathing: 'Inhala acercando la nariz a la pared y exhala al alejarte.',
    commonMistakes: [
      'Elevar los talones en exceso perdiendo tensión del cuerpo.',
      'Flexionar solo el cuello sin acercar pecho y bloque completo.',
    ],
  ),
  'Wide_Pushups': _ExerciseBiomechanics(
    met: 4.8,
    tempo: '2-1-1',
    breathing: 'Inhala al abrir y descender controlado y exhala al empujar.',
    commonMistakes: [
      'Colapsar la zona lumbar perdiendo la línea de plancha.',
      'Colocar las manos demasiado adelantadas frente al rostro.',
    ],
  ),
  'Archer_Pushups': _ExerciseBiomechanics(
    met: 5.6,
    tempo: '3-1-1',
    breathing:
        'Inhala desplazando el peso a un brazo y exhala al volver al centro.',
    commonMistakes: [
      'Doblar el codo del brazo asistente que debe permanecer extendido.',
      'Rotar la cadera hacia arriba durante el descenso unilateral.',
    ],
  ),
  'Explosive_Pushups': _ExerciseBiomechanics(
    met: 6.2,
    tempo: '2-0-X',
    breathing: 'Inhala al bajar y exhala explosivo al despegar las manos.',
    commonMistakes: [
      'Aterrizar con los codos bloqueados en vez de absorber con flexión.',
      'Perder la alineación del core en el impulso aéreo.',
    ],
  ),
  'Hindu_Pushups': _ExerciseBiomechanics(
    met: 5.4,
    tempo: '2-1-2',
    breathing:
        'Inhala al deslizarte al frente en arco y exhala al volver en V.',
    commonMistakes: [
      'Dejar caer la pelvis bruscamente antes de extender los codos.',
      'Realizar un tirón cervical al elevar la mirada.',
    ],
  ),
  'Elevated_Pike_Pushups': _ExerciseBiomechanics(
    met: 5.4,
    tempo: '3-1-1',
    breathing:
        'Inhala bajando la coronilla delante de las manos y exhala al subir.',
    commonMistakes: [
      'Abrir codos hacia los lados en vez de proyectarlos atrás.',
      'Perder el ángulo vertical del torso por miedo a inclinarse.',
    ],
  ),
  'Handstand_Pushups': _ExerciseBiomechanics(
    met: 6.4,
    tempo: '3-1-1',
    breathing:
        'Inhala con el core tenso al descender y exhala firme al empujar.',
    commonMistakes: [
      'Hiperextender la zona lumbar en forma de banana contra el apoyo.',
      'Bajar la cabeza entre las manos en línea en vez de formar triángulo.',
    ],
  ),
  'Pushup_Shoulder_Tap': _ExerciseBiomechanics(
    met: 4.8,
    tempo: '2-1-2',
    breathing: 'Inhala en la flexión y exhala al estabilizar un brazo arriba.',
    commonMistakes: [
      'Balancear la pelvis lateralmente cada vez que sueltas una mano.',
      'Apurar el toque de hombro sin estabilizar el tronco.',
    ],
  ),
  'Scapular_Pushups': _ExerciseBiomechanics(
    met: 3.2,
    tempo: '2-2-2',
    breathing:
        'Inhala juntando escápulas y exhala empujando el suelo al máximo.',
    commonMistakes: [
      'Flexionar los codos en lugar de mover únicamente los omóplatos.',
      'Hundir el cuello hacia abajo cuando las escápulas se juntan.',
    ],
  ),
  'Typewriter_Pushups': _ExerciseBiomechanics(
    met: 5.8,
    tempo: '3-1-2',
    breathing:
        'Mantén respiración corta y firme al desplazarte lateralmente abajo.',
    commonMistakes: [
      'Subir la cadera al cruzar de un lado al otro para aliviar carga.',
      'No mantener el pecho cerca del suelo durante la traslación.',
    ],
  ),
  'Wall_Sit': _ExerciseBiomechanics(
    met: 4.0,
    tempo: 'Isométrico',
    breathing:
        'Respira profundo y rítmico manteniendo espalda pegada a la pared.',
    commonMistakes: [
      'Apoyar las manos sobre los muslos quitando tensión a las piernas.',
      'Quedar por encima o muy por debajo de los 90 grados en rodilla.',
    ],
  ),
  'Hollow_Body_Hold': _ExerciseBiomechanics(
    met: 4.0,
    tempo: 'Isométrico',
    breathing:
        'Respiración abdominal corta sin despegar nunca la lumbar del suelo.',
    commonMistakes: [
      'Crear un hueco entre la espalda baja y la colchoneta.',
      'Encoger los hombros sin extender por completo brazos y puntas.',
    ],
  ),
  'Superman_Hold': _ExerciseBiomechanics(
    met: 3.4,
    tempo: 'Isométrico',
    breathing:
        'Inhala elevando pecho y muslos y respira suave sosteniendo arriba.',
    commonMistakes: [
      'Mirar al frente tensando las cervicales en lugar de mirar al suelo.',
      'Doblar rodillas para elevar los pies sin activar glúteos ni lumbar.',
    ],
  ),
  'Bear_Plank': _ExerciseBiomechanics(
    met: 4.2,
    tempo: 'Isométrico',
    breathing:
        'Exhala suave empujando el suelo con abdomen firme y rodillas bajas.',
    commonMistakes: [
      'Elevar demasiado las rodillas convirtiendo la postura en pirámide.',
      'Dejar colgar la cabeza o arquear la parte baja de la espalda.',
    ],
  ),
  'Plank_Shoulder_Tap': _ExerciseBiomechanics(
    met: 4.4,
    tempo: 'Isométrico',
    breathing:
        'Exhala con abdomen firme cada vez que llevas la mano al hombro.',
    commonMistakes: [
      'Rotar la cadera lateralmente con cada cambio de apoyo.',
      'Juntar demasiado los pies reduciendo la base estable.',
    ],
  ),
  'Plank_Jacks': _ExerciseBiomechanics(
    met: 5.8,
    tempo: 'Rítmico',
    breathing:
        'Mantén respiración constante mientras abres y cierras pies rápido.',
    commonMistakes: [
      'Hundir o rebotar la zona lumbar en cada salto de apertura.',
      'Desplazar los hombros por detrás de las muñecas.',
    ],
  ),
  'Flutter_Kicks': _ExerciseBiomechanics(
    met: 4.2,
    tempo: 'Rítmico',
    breathing: 'Respira continuo manteniendo el ombligo presionando el suelo.',
    commonMistakes: [
      'Despegar la espalda baja por bajar en exceso las piernas.',
      'Flexionar rodillas en lugar de alternar piernas firmes desde cadera.',
    ],
  ),
  'L_Sit_Hold': _ExerciseBiomechanics(
    met: 4.8,
    tempo: 'Isométrico',
    breathing: 'Respira corto empuñando firme hacia abajo sin encoger hombros.',
    commonMistakes: [
      'Dejar caer los hombros arriba con codos semiflexionados.',
      'Permitir que los talones caigan por debajo de la línea paralela.',
    ],
  ),
  'Jump_Squats': _ExerciseBiomechanics(
    met: 7.2,
    tempo: '2-0-X',
    breathing: 'Inhala al flexionar la cadera y exhala potente en el salto.',
    commonMistakes: [
      'Aterrizar con las rodillas rígidas en lugar de amortiguar suave.',
      'Juntar las rodillas hacia adentro en el despegue o recepción.',
    ],
  ),
  'V_Ups': _ExerciseBiomechanics(
    met: 4.8,
    tempo: '2-1-2',
    breathing: 'Exhala al unir manos con pies arriba e inhala al descender.',
    commonMistakes: [
      'Flexionar demasiado las rodillas perdiendo palanca abdominal.',
      'Azotar las piernas y la espalda contra el suelo en la bajada.',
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
  final clampedReps = reps.clamp(1, 300);
  final workMinutes = exercise.isTimed
      ? (clampedSets * clampedReps) / 60.0
      : (clampedSets * clampedReps.clamp(1, 40) * 3.5) / 60.0;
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
  // Hong Kong Shue Yan University: https://osa.hksyu.edu/sports/simple-home-exercises/
  Exercise(
    'Resistance_Band_Row',
    'Remo sentado con liga',
    Muscle.lats,
    'Ligas',
    [Muscle.biceps],
    [
      'Siéntate y coloca el centro de una liga intacta alrededor de ambos pies.',
      'Mantén el torso erguido y lleva los codos hacia atrás con control.',
      'Estira los brazos despacio, manteniendo la liga fijada en los pies.',
    ],
  ),
  // University of Illinois Extension: https://eat-move-save.extension.illinois.edu/move/exercise
  Exercise(
    'Resistance_Band_Curl',
    'Flexión de bíceps con liga',
    Muscle.biceps,
    'Ligas',
    [Muscle.forearms],
    [
      'Pisa el centro de una liga intacta y sujeta ambos extremos.',
      'Con los codos cerca del torso, eleva las manos al flexionar los brazos.',
      'Vuelve despacio sin levantar los hombros ni mover el torso.',
    ],
  ),
  // University of Michigan, InPACT: https://inpactathome.umich.edu/short-bouts-backpack-waterbottles/
  Exercise(
    'Backpack_Squat',
    'Sentadilla con mochila',
    Muscle.quads,
    'Mochila',
    [Muscle.glutes],
    [
      'Practica el movimiento sin carga antes de usar una mochila ligera y bien cerrada.',
      'Sujeta la mochila junto al pecho y baja en un rango cómodo, con los pies firmes.',
      'Vuelve a ponerte de pie con control y sin inclinarte hacia delante.',
    ],
  ),
  // Body-Solid BFVK10 exercise sheet: https://bodysolid.com/content/BFVK10_PDS.pdf
  Exercise(
    'Captains_Chair_Knee_Raise',
    'Elevación de rodillas en silla romana',
    Muscle.core,
    'Torre con respaldo',
    [Muscle.obliques],
    [
      'Apoya los antebrazos en las almohadillas y la espalda en el respaldo.',
      'Eleva las rodillas flexionadas hacia el pecho sin balancearte.',
      'Baja lentamente hasta la posición inicial.',
    ],
  ),
  // CrossFit movement standard: https://games-assets.crossfit.com/s3fs-public/2025-05/CFG25%20CC%20Workout%202%20Scorecard_V3_jioenvag_0.pdf#page=4
  Exercise(
    'Hanging_Knee_Raise',
    'Elevación de rodillas colgado',
    Muscle.core,
    'Barra fija',
    [Muscle.obliques, Muscle.forearms],
    [
      'Cuélgate de una barra fija con los hombros activos.',
      'Lleva las rodillas flexionadas hacia el pecho sin tomar impulso.',
      'Baja las piernas de forma controlada.',
    ],
  ),
  // The Abs Company: https://theabscompany.com/pages/ab-coaster-ps500
  Exercise(
    'Ab_Coaster_Knee_Tuck',
    'Elevación de rodillas en Ab Coaster',
    Muscle.core,
    'Ab Coaster',
    [Muscle.obliques],
    [
      'Apoya los antebrazos en las almohadillas y arrodíllate sobre el carro.',
      'Eleva el carro hacia el pecho con el abdomen y mantén el torso estable.',
      'Desciende despacio sin golpear el tope.',
    ],
  ),
  // Life Fitness: https://shop.lifefitness.com/products/hammer-strength-select-assist-dip-chin
  Exercise(
    'Assisted_Dips',
    'Fondos asistidos en máquina',
    Muscle.triceps,
    'Máquina de fondos y dominadas asistidos',
    [Muscle.chest, Muscle.shoulders],
    [
      'Selecciona el contrapeso y apoya las rodillas según las instrucciones de la máquina.',
      'Sujeta las barras paralelas y flexiona los codos en un rango cómodo.',
      'Empuja de forma controlada para volver a subir.',
    ],
  ),
  Exercise(
    'Assisted_Chinups',
    'Dominadas supinas asistidas en máquina',
    Muscle.lats,
    'Máquina de fondos y dominadas asistidos',
    [Muscle.biceps, Muscle.forearms],
    [
      'Selecciona el contrapeso y apoya las rodillas según las instrucciones de la máquina.',
      'Sujeta las empuñaduras con las palmas hacia ti y tira llevando los codos hacia abajo.',
      'Desciende lentamente sin soltar las empuñaduras.',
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
  Exercise(
    'Chair_Dips',
    'Fondos en silla',
    Muscle.triceps,
    'Peso corporal',
    [Muscle.shoulders, Muscle.chest],
    [
      'Apoya las manos al borde de una silla estable con piernas estiradas o dobladas.',
      'Desciende la cadera cerca del borde doblando codos hacia atrás a 90°.',
      'Empuja firme extendiendo los brazos sin encoger los hombros.',
    ],
  ),
  Exercise(
    'Parallel_Bar_Dips',
    'Fondos en paralelas',
    Muscle.chest,
    'Peso corporal',
    [Muscle.triceps, Muscle.shoulders],
    [
      'Sostente sobre barras paralelas con brazos estirados y pecho firme.',
      'Desciende controlado inclinando levemente el torso hasta romper paralelo.',
      'Empuja hacia arriba contrayendo pecho y tríceps sin balancear piernas.',
    ],
  ),
  Exercise(
    'Ab_Wheel_Rollout',
    'Rueda abdominal',
    Muscle.core,
    'Peso corporal',
    [Muscle.shoulders, Muscle.lats],
    [
      'Arrodíllate sujetando la rueda abdominal justo debajo de los hombros.',
      'Rueda al frente manteniendo glúteos apretados y abdomen bloqueado.',
      'Regresa arrastrando desde el abdomen y dorsales sin quebrar la lumbar.',
    ],
  ),
  Exercise(
    'Incline_Pushups',
    'Flexiones inclinadas',
    Muscle.chest,
    'Peso corporal',
    [Muscle.triceps, Muscle.shoulders],
    [
      'Apoya las manos sobre un banco o superficie firme formando línea recta.',
      'Baja llevando la parte inferior del pecho hacia el borde de apoyo.',
      'Empuja de regreso manteniendo codos a 45° y abdomen activo.',
    ],
  ),
  Exercise(
    'Knee_Pushups',
    'Flexiones con rodillas',
    Muscle.chest,
    'Peso corporal',
    [Muscle.triceps, Muscle.shoulders],
    [
      'Apoya manos bajo hombros y rodillas en suelo formando línea desde cabeza a rodilla.',
      'Desciende el pecho controlado casi hasta tocar la superficie.',
      'Extiende brazos manteniendo la pelvis alineada sin sacar cadera atrás.',
    ],
  ),
  Exercise(
    'Wall_Pushups',
    'Flexiones en pared',
    Muscle.chest,
    'Peso corporal',
    [Muscle.triceps, Muscle.shoulders],
    [
      'Colócate frente a una pared con manos apoyadas a la altura del pecho.',
      'Flexiona los codos acercando el pecho en bloque hacia la pared.',
      'Empuja suave regresando a posición inicial manteniendo talones firmes.',
    ],
  ),
  Exercise(
    'Wide_Pushups',
    'Flexiones abiertas',
    Muscle.chest,
    'Peso corporal',
    [Muscle.shoulders, Muscle.triceps],
    [
      'Coloca las manos más anchas que los hombros en posición de plancha firme.',
      'Desciende abriendo suavemente el pecho sin hundir la cadera.',
      'Empuja juntando visualmente los brazos para activar el pectoral.',
    ],
  ),
  Exercise(
    'Archer_Pushups',
    'Flexiones arqueras',
    Muscle.chest,
    'Peso corporal',
    [Muscle.triceps, Muscle.shoulders, Muscle.core],
    [
      'Abre manos ampliamente girando ligeramente los dedos hacia afuera.',
      'Baja cargando un lado mientras el otro brazo queda extendido lateralmente.',
      'Empuja con el lado dominante y alterna en la siguiente repetición.',
    ],
  ),
  Exercise(
    'Explosive_Pushups',
    'Flexiones explosivas',
    Muscle.chest,
    'Peso corporal',
    [Muscle.triceps, Muscle.shoulders],
    [
      'Colócate en plancha firme con manos justo fuera del ancho de hombros.',
      'Baja controlado el pecho hacia el suelo acumulando tensión elástica.',
      'Empuja con máxima velocidad despegando brevemente las manos y amortigua.',
    ],
  ),
  Exercise(
    'Hindu_Pushups',
    'Flexiones hindú',
    Muscle.shoulders,
    'Peso corporal',
    [Muscle.chest, Muscle.triceps, Muscle.core],
    [
      'Inicia en V invertida con cadera alta y pies separados al ancho de hombros.',
      'Desliza pecho al frente rozando el suelo y extiende en arco suave.',
      'Empuja cadera arriba regresando a la posición inicial fluida.',
    ],
  ),
  Exercise(
    'Elevated_Pike_Pushups',
    'Flexiones en pica elevadas',
    Muscle.shoulders,
    'Peso corporal',
    [Muscle.triceps, Muscle.core],
    [
      'Apoya pies elevados sobre banco o caja formando V cerrada con cadera alta.',
      'Baja la cabeza en ángulo diagonal delante de tus manos.',
      'Empuja verticalmente hacia atrás manteniendo hombros fuertes arriba.',
    ],
  ),
  Exercise(
    'Handstand_Pushups',
    'Flexiones en pino',
    Muscle.shoulders,
    'Peso corporal',
    [Muscle.triceps, Muscle.traps, Muscle.core],
    [
      'Colócate invertido en equilibrio firme con abdomen y glúteos apretados.',
      'Desciende lento en triángulo hasta acercar la cabeza con control total.',
      'Empuja verticalmente extendiendo hombros hasta el bloqueo seguro.',
    ],
  ),
  Exercise(
    'Pushup_Shoulder_Tap',
    'Flexiones con toque de hombro',
    Muscle.chest,
    'Peso corporal',
    [Muscle.core, Muscle.shoulders, Muscle.triceps],
    [
      'Ejecuta una flexión limpia con pies ligeramente más separados.',
      'Arriba bloquea el abdomen y toca el hombro contrario con una mano.',
      'Alterna sin permitir que la cadera balancee hacia los lados.',
    ],
  ),
  Exercise(
    'Scapular_Pushups',
    'Flexiones escapulares',
    Muscle.upperBack,
    'Peso corporal',
    [Muscle.shoulders, Muscle.core],
    [
      'Adopta plancha alta con codos totalmente bloqueados durante todo el movimiento.',
      'Junta las escápulas dejando bajar el pecho unos centímetros.',
      'Empuja el suelo separando omóplatos al máximo redondeando alto suave.',
    ],
  ),
  Exercise(
    'Typewriter_Pushups',
    'Flexiones máquina de escribir',
    Muscle.chest,
    'Peso corporal',
    [Muscle.triceps, Muscle.shoulders, Muscle.core],
    [
      'Parte con agarre amplio y desciende hacia una mano manteniendo tensión.',
      'Permanece abajo cerca del suelo y trasládate lateralmente a la otra mano.',
      'Empuja hacia arriba o vuelve cruzando controlado sin elevar cadera.',
    ],
  ),
  Exercise(
    'Wall_Sit',
    'Sentadilla isométrica en pared',
    Muscle.quads,
    'Peso corporal',
    [Muscle.glutes, Muscle.calves],
    [
      'Apoya espalda completa en pared y desliza hasta formar 90° en rodillas.',
      'Mantén talones firmes bajo rodillas sin apoyar manos en los muslos.',
      'Sostén respirando continuo durante todo el tiempo objetivo.',
    ],
  ),
  Exercise(
    'Hollow_Body_Hold',
    'Plancha hueca',
    Muscle.core,
    'Peso corporal',
    [Muscle.quads, Muscle.obliques],
    [
      'Recuéstate boca arriba presionando con fuerza la lumbar contra el suelo.',
      'Eleva hombros y piernas extendidas en arco bajo formando una cuna estable.',
      'Sostén manteniendo el abdomen contraído sin arquear la espalda.',
    ],
  ),
  Exercise(
    'Superman_Hold',
    'Extensión lumbar Superman',
    Muscle.lowerBack,
    'Peso corporal',
    [Muscle.glutes, Muscle.upperBack],
    [
      'Acuéstate boca abajo con brazos al frente y mirada neutra hacia el piso.',
      'Eleva simultáneamente pecho y muslos contrayendo glúteos y lumbar.',
      'Sostén la posición alta con respiración fluida sin tensar cuello.',
    ],
  ),
  Exercise(
    'Bear_Plank',
    'Plancha oso',
    Muscle.core,
    'Peso corporal',
    [Muscle.shoulders, Muscle.quads],
    [
      'Apoya manos bajo hombros y rodillas dobladas a 90° flotando 3 cm del suelo.',
      'Empuja el suelo activando abdomen firme con espalda totalmente plana.',
      'Sostén sin subir cadera ni girar la pelvis durante todo el reloj.',
    ],
  ),
  Exercise(
    'Plank_Shoulder_Tap',
    'Plancha con toque de hombro',
    Muscle.core,
    'Peso corporal',
    [Muscle.obliques, Muscle.shoulders],
    [
      'Ponte en plancha alta con pies al ancho de hombros para mayor base.',
      'Despega una mano tocando el hombro opuesto en silencio y sin rotar.',
      'Alterna brazos manteniendo glúteos y abdomen estables todo el tiempo.',
    ],
  ),
  Exercise(
    'Plank_Jacks',
    'Plancha con saltos',
    Muscle.core,
    'Peso corporal',
    [Muscle.shoulders, Muscle.quads],
    [
      'Colócate en plancha alta firme sobre manos con espalda alineada.',
      'Salta abriendo y cerrando ambos pies con ligereza rítmica.',
      'Mantén el tronco estable impidiendo que la cadera rebote arriba o abajo.',
    ],
  ),
  Exercise(
    'Flutter_Kicks',
    'Patadas de aleteo',
    Muscle.core,
    'Peso corporal',
    [Muscle.quads],
    [
      'Recuéstate presionando la lumbar en el suelo con piernas extendidas.',
      'Alterna elevaciones cortas y controladas como tijera vertical.',
      'Mantén tensión en abdomen bajo durante toda la duración de la serie.',
    ],
  ),
  Exercise(
    'L_Sit_Hold',
    'Isométrico en L',
    Muscle.core,
    'Peso corporal',
    [Muscle.triceps, Muscle.quads, Muscle.shoulders],
    [
      'Apoya manos en suelo o paralelas bajas empujando hombros hacia abajo.',
      'Eleva ambas piernas estiradas al frente formando ángulo de 90°.',
      'Sostén con punteras tensas y codos bloqueados el tiempo programado.',
    ],
  ),
  Exercise(
    'Jump_Squats',
    'Sentadillas con salto',
    Muscle.quads,
    'Peso corporal',
    [Muscle.glutes, Muscle.calves],
    [
      'Desciende en sentadilla fluida manteniendo pecho alto y rodillas firmes.',
      'Impúlsate verticalmente con fuerza extendiendo tobillos y cadera.',
      'Aterriza suave flexionando rodillas directo a la siguiente repetición.',
    ],
  ),
  Exercise(
    'V_Ups',
    'Abdominales en V',
    Muscle.core,
    'Peso corporal',
    [Muscle.obliques, Muscle.quads],
    [
      'Inicia tumbado completamente extendido con brazos por encima de la cabeza.',
      'Eleva simultáneamente piernas rectas y torso buscando tocar puntas.',
      'Desciende lento hasta casi rozar el suelo manteniendo control abdominal.',
    ],
  ),
  // --- Catálogo ampliado (casa, calistenia, kettlebell, mancuernas, ligas, movilidad) ---
  Exercise(
    'Clap_Pushups',
    'Flexiones con palmada',
    Muscle.chest,
    'Peso corporal',
    [Muscle.triceps, Muscle.shoulders],
    [
      'Baja en flexión controlada con core firme.',
      'Empuja explosivo para despegar manos del suelo y da una palmada.',
      'Aterriza con codos flexionados amortiguando hacia la siguiente rep.',
    ],
  ),
  Exercise(
    'Spiderman_Pushups',
    'Flexiones spiderman',
    Muscle.chest,
    'Peso corporal',
    [Muscle.obliques, Muscle.triceps],
    [
      'Adopta plancha alta y baja el pecho hacia el suelo.',
      'Al descender, acerca una rodilla hacia el codo del mismo lado.',
      'Empuja de vuelta extendiendo la pierna y alterna lado.',
    ],
  ),
  Exercise(
    'Pseudo_Planche_Pushups',
    'Flexiones pseudo planche',
    Muscle.shoulders,
    'Peso corporal',
    [Muscle.chest, Muscle.core],
    [
      'Coloca manos a la altura de la cadera con dedos hacia fuera.',
      'Inclina los hombros hacia delante y baja lento manteniendo la línea.',
      'Empuja fuerte manteniendo protracción escapular arriba.',
    ],
  ),
  Exercise(
    'Tempo_Pushups',
    'Flexiones tempo lento (3-1-1)',
    Muscle.chest,
    'Peso corporal',
    [Muscle.triceps, Muscle.core],
    [
      'Baja en 3 segundos continuos manteniendo codos a 45°.',
      'Pausa 1 segundo cerca del suelo sin apoyar el pecho.',
      'Sube con firmeza manteniendo abdomen contraído.',
    ],
  ),
  Exercise(
    'Single_Arm_Elevated_Pushup',
    'Flexiones asistidas a un brazo',
    Muscle.chest,
    'Peso corporal',
    [Muscle.triceps, Muscle.obliques],
    [
      'Apoya una mano en una superficie elevada estable y abre los pies.',
      'Baja manteniendo cadera cuadrada sin rotar el torso.',
      'Empuja firme con el brazo principal y repite del otro lado.',
    ],
  ),
  Exercise(
    'Deficit_Pushups',
    'Flexiones con déficit',
    Muscle.chest,
    'Peso corporal',
    [Muscle.shoulders, Muscle.triceps],
    [
      'Apoya las manos sobre libros firmes o soportes paralelos.',
      'Baja el pecho más allá del nivel de las manos para mayor estiramiento.',
      'Empuja hasta bloquear suavemente arriba.',
    ],
  ),
  Exercise(
    'T_Pushups',
    'Flexiones en T con rotación',
    Muscle.chest,
    'Peso corporal',
    [Muscle.obliques, Muscle.shoulders],
    [
      'Ejecuta una flexión limpia desde plancha alta.',
      'Al subir, gira el torso y extiende un brazo hacia el techo en T.',
      'Regresa controlado y alterna el lado en cada repetición.',
    ],
  ),
  Exercise(
    'Dive_Bomber_Pushups',
    'Flexiones hindú / dive bomber',
    Muscle.shoulders,
    'Peso corporal',
    [Muscle.chest, Muscle.triceps],
    [
      'Inicia en V invertida con cadera alta y talones bajos.',
      'Desliza el pecho cerca del suelo pasando hacia extensión de columna.',
      'Vuelve por el mismo recorrido elevando la cadera.',
    ],
  ),
  Exercise(
    'Box_Pistol_Squat',
    'Sentadilla pistol a silla',
    Muscle.quads,
    'Peso corporal',
    [Muscle.glutes, Muscle.core],
    [
      'Párate frente a una silla con una pierna extendida al frente.',
      'Baja controlado hasta sentarte suave en el borde con una pierna.',
      'Empuja con el talón de apoyo para volver arriba sin impulso.',
    ],
  ),
  Exercise(
    'Sissy_Squat',
    'Sentadilla sissy controlada',
    Muscle.quads,
    'Peso corporal',
    [Muscle.core],
    [
      'Sujétate ligeramente de un soporte firme con los pies al ancho de cadera.',
      'Inclina rodillas hacia delante y torso hacia atrás en bloque recto.',
      'Empuja con los cuádriceps para volver a vertical.',
    ],
  ),
  Exercise(
    'Cossack_Squat',
    'Sentadilla cosaca',
    Muscle.adductors,
    'Peso corporal',
    [Muscle.quads, Muscle.glutes],
    [
      'Abre los pies mucho más que el ancho de hombros.',
      'Desplaza el peso a una pierna bajando profundo mientras la otra queda extendida.',
      'Sube por el centro y alterna hacia el otro lado.',
    ],
  ),
  Exercise(
    'Sumo_Bodyweight_Squat',
    'Sentadilla sumo',
    Muscle.adductors,
    'Peso corporal',
    [Muscle.glutes, Muscle.quads],
    [
      'Coloca pies anchos con puntas apuntando a 40°.',
      'Desciende con pecho alto alineando rodillas con la punta de los pies.',
      'Aprieta glúteos y aductores al subir.',
    ],
  ),
  Exercise(
    'Split_Squat_Pulse',
    'Sentadilla dividida con pulso',
    Muscle.quads,
    'Peso corporal',
    [Muscle.glutes, Muscle.hamstrings],
    [
      'Adopta zancada estática amplia con torso erguido.',
      'Desciende casi hasta rozar la rodilla trasera y haz un pulso corto.',
      'Empuja fuerte con la pierna delantera sin perder el equilibrio.',
    ],
  ),
  Exercise(
    'Single_Leg_Glute_Bridge',
    'Puente de glúteo unilateral',
    Muscle.glutes,
    'Peso corporal',
    [Muscle.hamstrings, Muscle.core],
    [
      'Tumbado boca arriba, apoya un talón firme y eleva la otra pierna.',
      'Empuja cadera hacia arriba contrayendo el glúteo del lado de apoyo.',
      'Baja despacio sin que caiga la pelvis de costado.',
    ],
  ),
  Exercise(
    'Frog_Pumps',
    'Frog pumps de glúteo',
    Muscle.glutes,
    'Peso corporal',
    [Muscle.adductors],
    [
      'Junta las plantas de los pies abriendo rodillas hacia los lados.',
      'Apoya firmemente la parte alta de la espalda y eleva la pelvis.',
      'Aprieta glúteos arriba un segundo antes de descender.',
    ],
  ),
  Exercise(
    'Donkey_Kicks',
    'Patada de glúteo en cuadrupedia',
    Muscle.glutes,
    'Peso corporal',
    [Muscle.hamstrings, Muscle.core],
    [
      'En cuatro apoyos, mantén la espalda neutra y el abdomen tenso.',
      'Eleva una pierna flexionada a 90° empujando el talón al techo.',
      'Baja sin arquear la zona lumbar y alterna.',
    ],
  ),
  Exercise(
    'Fire_Hydrants',
    'Apertura lateral de cadera (hidrante)',
    Muscle.glutes,
    'Peso corporal',
    [Muscle.core],
    [
      'En cuadrupedia con muñecas bajo hombros.',
      'Abre una rodilla lateralmente hasta nivel de la cadera sin girar el torso.',
      'Retorna con control y completa todas las repeticiones por lado.',
    ],
  ),
  Exercise(
    'Broad_Jump',
    'Salto horizontal de potencia',
    Muscle.quads,
    'Peso corporal',
    [Muscle.glutes, Muscle.calves],
    [
      'Carga cadera y brazos hacia atrás en media sentadilla.',
      'Proyecta el cuerpo hacia delante con extensión explosiva.',
      'Aterriza suave con pies completos absorbiendo con rodillas.',
    ],
  ),
  Exercise(
    'Lateral_Skater_Jump',
    'Saltos laterales de patinador',
    Muscle.glutes,
    'Peso corporal',
    [Muscle.quads, Muscle.calves],
    [
      'Salta lateralmente de un pie al otro manteniendo tronco inclinado.',
      'Estabiliza un segundo sobre la pierna de aterrizaje sin colapsar rodilla.',
      'Alterna de forma continua y rítmica.',
    ],
  ),
  Exercise(
    'Burpee_No_Pushup',
    'Burpee rápido sin flexión',
    Muscle.quads,
    'Peso corporal',
    [Muscle.core, Muscle.shoulders],
    [
      'Apoya manos en el suelo y lleva pies atrás a plancha alta firme.',
      'Recoge los pies hacia las manos en un salto corto.',
      'Incorpora el torso y haz un pequeño salto vertical.',
    ],
  ),
  Exercise(
    'Towel_Row',
    'Remo isométrico con toalla',
    Muscle.upperBack,
    'Peso corporal',
    [Muscle.biceps, Muscle.forearms],
    [
      'Envuelve una toalla firme alrededor de un poste o marco seguro.',
      'Inclina el cuerpo hacia atrás con pies estables y espalda recta.',
      'Tira acercando costillas al soporte apretando escápulas.',
    ],
  ),
  Exercise(
    'Doorway_Chest_Fly_Hold',
    'Isometría de pecho en marco',
    Muscle.chest,
    'Peso corporal',
    [Muscle.shoulders],
    [
      'Coloca antebrazos contra el marco de una puerta con un paso al frente.',
      'Empuja hacia el centro activando pectorales de forma sostenida.',
      'Mantén respiración constante sin encoger hombros.',
    ],
  ),
  Exercise(
    'Prone_YTW_Raise',
    'Elevaciones Y-T-W boca abajo',
    Muscle.upperBack,
    'Peso corporal',
    [Muscle.shoulders, Muscle.traps],
    [
      'Tumbado boca abajo, mantén mirada neutra al suelo.',
      'Eleva brazos formando Y, luego T y finalmente W apretando escápulas.',
      'Controla cada descenso sin despegar el pecho bruscamente.',
    ],
  ),
  Exercise(
    'Wall_Angels',
    'Ángeles en pared',
    Muscle.upperBack,
    'Calentamiento',
    [Muscle.shoulders, Muscle.traps],
    [
      'Apoya sacro, espalda alta y nuca contra una pared.',
      'Desliza brazos en forma de W a Y manteniendo codos cerca de la pared.',
      'Respira profundo al subir sin arquear zona lumbar.',
    ],
  ),
  Exercise(
    'Table_Tricep_Extension',
    'Extensión de tríceps en borde',
    Muscle.triceps,
    'Peso corporal',
    [Muscle.core],
    [
      'Apoya manos al borde de una mesa o banco alto con cuerpo recto.',
      'Flexiona codos bajando la frente cerca del borde.',
      'Extiende codos empujando con los tríceps manteniendo abdomen firme.',
    ],
  ),
  Exercise(
    'KB_Swing',
    'Swing con kettlebell',
    Muscle.glutes,
    'Kettlebell',
    [Muscle.hamstrings, Muscle.lowerBack, Muscle.core],
    [
      'Inicia con bisagra de cadera profunda y espalda completamente neutra.',
      'Impulsa la pesa hacia delante con extensión explosiva de glúteos.',
      'Deja flotar hasta el pecho y absorbe la caída de vuelta en bisagra.',
    ],
  ),
  Exercise(
    'KB_Goblet_Squat',
    'Sentadilla goblet kettlebell',
    Muscle.quads,
    'Kettlebell',
    [Muscle.glutes, Muscle.core],
    [
      'Sujeta la kettlebell pegada al pecho por las asas.',
      'Desciende entre las rodillas manteniendo el torso erguido.',
      'Empuja con todo el pie hasta extender completamente.',
    ],
  ),
  Exercise(
    'KB_Romanian_Deadlift',
    'Peso muerto rumano kettlebell',
    Muscle.hamstrings,
    'Kettlebell',
    [Muscle.glutes, Muscle.lowerBack],
    [
      'Sostén la pesa cerca del cuerpo con rodillas semiflexionadas.',
      'Empuja la cadera hacia atrás sintiendo tensión en isquiotibiales.',
      'Vuelve arriba apretando glúteos sin hiperextender la espalda.',
    ],
  ),
  Exercise(
    'KB_Clean_Press',
    'Clean y press con kettlebell',
    Muscle.shoulders,
    'Kettlebell',
    [Muscle.glutes, Muscle.core, Muscle.triceps],
    [
      'Realiza un impulso de cadera llevando la pesa a posición rack.',
      'Activa abdomen y empuja verticalmente alineando bíceps con la oreja.',
      'Baja controlado a rack antes de la siguiente repetición.',
    ],
  ),
  Exercise(
    'KB_Halos',
    'Halos con kettlebell',
    Muscle.shoulders,
    'Kettlebell',
    [Muscle.core, Muscle.traps],
    [
      'Sujeta la pesa al frente del rostro con codos cerrados.',
      'Rodea la cabeza despacio manteniendo costillas bajas y torso quieto.',
      'Alterna sentido en cada repetición o serie.',
    ],
  ),
  Exercise(
    'DB_Floor_Press',
    'Press en suelo con mancuernas',
    Muscle.chest,
    'Mancuernas',
    [Muscle.triceps, Muscle.shoulders],
    [
      'Tumbado en el suelo, rodillas flexionadas y escápulas retraídas.',
      'Baja mancuernas hasta que los tríceps rocen suavemente el suelo.',
      'Pausa un instante y empuja firme hacia arriba.',
    ],
  ),
  Exercise(
    'DB_Renegade_Row',
    'Remo renegado con mancuernas',
    Muscle.upperBack,
    'Mancuernas',
    [Muscle.core, Muscle.biceps],
    [
      'Desde plancha alta sobre mancuernas, abre los pies para estabilidad.',
      'Tira una mancuerna hacia la cadera evitando rotar la pelvis.',
      'Baja con control y alterna lado.',
    ],
  ),
  Exercise(
    'DB_Romanian_Deadlift',
    'Peso muerto rumano mancuernas',
    Muscle.hamstrings,
    'Mancuernas',
    [Muscle.glutes, Muscle.lowerBack],
    [
      'Mantén mancuernas rozando muslos y hombros firmes atrás.',
      'Lleva cadera atrás manteniendo columna neutra.',
      'Asciende contrayendo glúteos hasta bloquear erguido.',
    ],
  ),
  Exercise(
    'DB_Step_Up',
    'Subida al cajón con mancuernas',
    Muscle.quads,
    'Mancuernas',
    [Muscle.glutes, Muscle.calves],
    [
      'Apoya un pie completo sobre banco o escalón firme.',
      'Empuja principalmente con la pierna elevada sin impulsarte desde abajo.',
      'Desciende en 2 segundos controlando la rodilla.',
    ],
  ),
  Exercise(
    'DB_Thruster',
    'Thruster con mancuernas',
    Muscle.quads,
    'Mancuernas',
    [Muscle.shoulders, Muscle.glutes, Muscle.core],
    [
      'Sostén mancuernas sobre hombros y baja en sentadilla completa.',
      'Sube con fuerza aprovechando el impulso para presionar verticalmente.',
      'Amortigua bajando de nuevo hacia los hombros y repite fluido.',
    ],
  ),
  Exercise(
    'DB_Pullover',
    'Pullover con mancuerna',
    Muscle.lats,
    'Mancuernas',
    [Muscle.chest, Muscle.triceps],
    [
      'Apoya espalda en banco o suelo sujetando una mancuerna vertical.',
      'Lleva brazos atrás con codos semiflexionados sintiendo estiramiento dorsal.',
      'Regresa sobre el pecho contrayendo dorsales.',
    ],
  ),
  Exercise(
    'DB_Zottman_Curl',
    'Curl Zottman con mancuernas',
    Muscle.biceps,
    'Mancuernas',
    [Muscle.forearms],
    [
      'Sube en curl supino tradicional apretando bíceps arriba.',
      'Gira muñecas a agarre prono en la cima.',
      'Desciende lento en 3 segundos trabajando antebrazos y braquial.',
    ],
  ),
  Exercise(
    'DB_Arnold_Press',
    'Press Arnold con mancuernas',
    Muscle.shoulders,
    'Mancuernas',
    [Muscle.triceps],
    [
      'Inicia con palmas mirando hacia ti frente a la barbilla.',
      'Rota las palmas al frente mientras empujas verticalmente.',
      'Invierte la rotación controlando el descenso.',
    ],
  ),
  Exercise(
    'DB_Rear_Delt_Fly',
    'Pájaros posteriores con mancuernas',
    Muscle.shoulders,
    'Mancuernas',
    [Muscle.upperBack, Muscle.traps],
    [
      'Inclina el torso a 45° con espalda recta y rodillas suaves.',
      'Abre los brazos hacia los lados liderando con los codos.',
      'Pausa arriba sintiendo deltoides posteriores y baja lento.',
    ],
  ),
  Exercise(
    'DB_Calf_Raise',
    'Elevación de gemelos con mancuernas',
    Muscle.calves,
    'Mancuernas',
    [Muscle.forearms],
    [
      'De pie con mancuernas a los lados, apoya puntas sobre un borde.',
      'Sube hasta extensión máxima sosteniendo un segundo arriba.',
      'Baja lento sintiendo estiramiento completo en gemelos.',
    ],
  ),
  Exercise(
    'Band_Chest_Press',
    'Press de pecho con liga',
    Muscle.chest,
    'Ligas',
    [Muscle.triceps, Muscle.shoulders],
    [
      'Ancla la liga detrás de ti a altura media de la espalda.',
      'Da un paso al frente para estabilidad y empuja al frente.',
      'Regresa despacio manteniendo tensión continua.',
    ],
  ),
  Exercise(
    'Band_Face_Pull',
    'Face pull con liga',
    Muscle.shoulders,
    'Ligas',
    [Muscle.upperBack, Muscle.traps],
    [
      'Ancla la liga a altura del rostro y sujeta ambos extremos.',
      'Tira hacia la frente separando las manos y rotando hombros fuera.',
      'Aprieta espalda alta 1 segundo antes de volver.',
    ],
  ),
  Exercise(
    'Band_Lateral_Walk',
    'Caminata lateral con minibanda',
    Muscle.glutes,
    'Ligas',
    [Muscle.quads],
    [
      'Coloca minibanda sobre rodillas o tobillos en media sentadilla.',
      'Da pasos laterales controlados manteniendo tensión constante.',
      'Evita que las rodillas colapsen hacia adentro.',
    ],
  ),
  Exercise(
    'Band_Overhead_Tricep',
    'Extensión de tríceps sobre cabeza con liga',
    Muscle.triceps,
    'Ligas',
    [Muscle.core],
    [
      'Pisa la liga por detrás y sujeta el extremo tras la nuca.',
      'Extiende codos verticalmente manteniendo brazos pegados a la cabeza.',
      'Baja controlado sintiendo el estiramiento del tríceps.',
    ],
  ),
  Exercise(
    'Band_Deadlift',
    'Peso muerto con liga',
    Muscle.hamstrings,
    'Ligas',
    [Muscle.glutes, Muscle.lowerBack],
    [
      'Pisa el centro de la liga y toma ambos extremos.',
      'Mantén columna neutra y empuja cadera atrás al descender.',
      'Extiende cadera apretando glúteos contra la resistencia creciente.',
    ],
  ),
  Exercise(
    'Band_Good_Morning',
    'Buenos días con liga',
    Muscle.hamstrings,
    'Ligas',
    [Muscle.glutes, Muscle.lowerBack],
    [
      'Pisa la liga y pasa la banda sobre la parte alta de la espalda.',
      'Flexiona cadera hacia atrás con rodillas suaves y torso recto.',
      'Regresa contrayendo isquiotibiales y glúteos.',
    ],
  ),
  Exercise(
    'Neutral_Grip_Pullups',
    'Dominadas agarre neutro',
    Muscle.lats,
    'Peso corporal',
    [Muscle.biceps, Muscle.forearms, Muscle.upperBack],
    [
      'Sujeta las barras paralelas con palmas enfrentadas.',
      'Tira llevando el pecho hacia la altura de tus manos.',
      'Desciende controlado hasta estirar dorsales sin balanceo.',
    ],
  ),
  Exercise(
    'Commando_Pullups',
    'Dominadas comando',
    Muscle.lats,
    'Peso corporal',
    [Muscle.biceps, Muscle.obliques],
    [
      'Agarra la barra en línea recta con una mano delante de la otra.',
      'Tira alternando llevar cada hombro hacia un lado de la barra.',
      'Cambia la mano líder en la siguiente serie.',
    ],
  ),
  Exercise(
    'Dead_Hang',
    'Colgado pasivo en barra',
    Muscle.forearms,
    'Peso corporal',
    [Muscle.lats, Muscle.shoulders],
    [
      'Sujeta la barra con agarre completo y relaja ligeramente el torso.',
      'Respira lento descomprimiendo columna y hombros.',
      'Mantén el agarre firme todo el tiempo asignado.',
    ],
  ),
  Exercise(
    'Scapular_Pullups',
    'Dominadas escapulares',
    Muscle.upperBack,
    'Peso corporal',
    [Muscle.lats, Muscle.traps],
    [
      'Cuelga con brazos estirados completamente.',
      'Sin doblar codos, deprime y retrae las escápulas subiendo unos cm.',
      'Pausa un segundo y vuelve con control.',
    ],
  ),
  Exercise(
    'Pigeon_Stretch',
    'Estiramiento paloma (glúteo)',
    Muscle.glutes,
    'Estiramiento',
    [Muscle.hamstrings],
    [
      'Coloca una espinilla cruzada al frente y estira la otra pierna atrás.',
      'Mantén cadera nivelada y respira profundo inclinando suave el torso.',
      'Sostén 30–40 segundos por lado.',
    ],
  ),
  Exercise(
    'Thoracic_Rotation',
    'Rotación torácica en cuadrupedia',
    Muscle.upperBack,
    'Calentamiento',
    [Muscle.obliques, Muscle.shoulders],
    [
      'Apoya una mano tras la nuca en cuatro apoyos.',
      'Gira el codo hacia el brazo contrario y luego abre hacia el techo.',
      'Sigue el movimiento con la mirada manteniendo cadera fija.',
    ],
  ),
  Exercise(
    'Ankle_Mobility_Circles',
    'Movilidad de tobillos',
    Muscle.calves,
    'Calentamiento',
    [Muscle.quads],
    [
      'Sentado o en apoyo de rodilla, realiza círculos amplios de tobillo.',
      'Inclina rodilla al frente sin despegar talón para ganar dorsiflexión.',
      'Alterna ambos pies de forma suave.',
    ],
  ),
  Exercise(
    'Hip_90_90_Flow',
    'Movilidad de cadera 90/90',
    Muscle.glutes,
    'Calentamiento',
    [Muscle.adductors, Muscle.lowerBack],
    [
      'Siéntate con ambas rodillas flexionadas a 90° formando una Z.',
      'Rota lentamente las rodillas hacia el lado contrario manteniendo pecho erguido.',
      'Haz transiciones fluidas durante el tiempo indicado.',
    ],
  ),
  Exercise(
    'Wrist_Warmup',
    'Movilidad y apoyo de muñecas',
    Muscle.forearms,
    'Calentamiento',
    [],
    [
      'En cuadrupedia apoya palmas al frente y balancea suave hacia delante.',
      'Rota dedos hacia los lados y atrás sin forzar dolor.',
      'Realiza círculos lentos preparando muñecas para empuje.',
    ],
  ),
  Exercise(
    'Shoulder_Dislocates',
    'Pases de hombro con palo o liga',
    Muscle.shoulders,
    'Calentamiento',
    [Muscle.chest, Muscle.upperBack],
    [
      'Sujeta una liga o palo con agarre amplio frente al muslo.',
      'Eleva brazos rectos por encima de la cabeza hacia la espalda.',
      'Vuelve al frente controlando el arco sin encoger hombros.',
    ],
  ),
  Exercise(
    'Cobra_Stretch',
    'Estiramiento cobra (abdomen)',
    Muscle.core,
    'Estiramiento',
    [Muscle.lowerBack],
    [
      'Tumbado boca abajo, coloca manos bajo hombros.',
      'Empuja suavemente extendiendo el torso y elevando el pecho.',
      'Mantén hombros lejos de orejas y respira profundo.',
    ],
  ),
  Exercise(
    'Glute_Figure_Four_Stretch',
    'Estiramiento figura cuatro',
    Muscle.glutes,
    'Estiramiento',
    [Muscle.hamstrings],
    [
      'Tumbado boca arriba, cruza un tobillo sobre la rodilla opuesta.',
      'Tira suavemente del muslo de apoyo hacia el pecho.',
      'Mantén cuello relajado y cambia de pierna al completar el tiempo.',
    ],
  ),
  ...extraExercises,
  ...importedExercises,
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
  double? get oneRepMax =>
      exercise?.usesAssistance == true ? null : estimateOneRepMax(load, reps);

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
    if (set.exercise?.usesAssistance == true) continue;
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
  final effectiveLoad = _effectiveTrainingLoad(exercise, bw, loadKg);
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

double _effectiveTrainingLoad(
  Exercise exercise,
  double bodyweight,
  double loadKg,
) {
  final bodyLoad = bodyweight * exercise.bodyweightFactor;
  if (exercise.usesAssistance) return math.max(0.0, bodyLoad - loadKg);
  if (loadKg > 0) return loadKg + (exercise.usesBodyweight ? bodyLoad : 0.0);
  return math.max(bodyLoad, bodyweight * 0.28);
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
    final load = ex.usesBodyweight ? 0.0 : externalLoadKg;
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

MuscleIntensity intensityForWeeklySets(double effectiveSets) {
  if (effectiveSets <= 0) return MuscleIntensity.none;
  if (effectiveSets < 4) return MuscleIntensity.low;
  if (effectiveSets < 8) return MuscleIntensity.moderate;
  if (effectiveSets < 12) return MuscleIntensity.high;
  return MuscleIntensity.peak;
}

WeeklyMuscleSummary _computeWeeklySummary({
  required Muscle labelMuscle,
  required Iterable<TrainingSet> sets,
  required double Function(Exercise ex) shareOf,
  required DateTime now,
  Muscle? also,
  UserProfile? profile,
}) {
  final p = profile ?? UserProfile.defaults;
  final bw = p.weight.clamp(35.0, 220.0);
  final weekStart = now.subtract(const Duration(days: 7));

  double? bestLoad;
  int? bestReps;
  double? bestRm1;
  String? bestName;
  var totalCount = 0;
  var weeklyCount = 0;
  var weeklyEffective = 0.0;
  var weeklyVolume = 0.0;

  for (final set in sets) {
    final ex = set.exercise;
    if (ex == null) continue;
    final share = shareOf(ex);
    if (share <= 0) continue;
    totalCount++;

    final effectiveLoad = _effectiveTrainingLoad(ex, bw, set.load);

    if (!set.date.isBefore(weekStart) && !set.date.isAfter(now)) {
      weeklyCount++;
      weeklyEffective += share;
      weeklyVolume += effectiveLoad * set.reps * share;
    }

    final rm1 = effectiveLoad * (1 + set.reps.clamp(1, 20) / 30.0);
    final displayRm1 = set.oneRepMax ?? rm1;
    if (bestRm1 == null || displayRm1 > bestRm1) {
      bestRm1 = displayRm1;
      bestLoad = set.load > 0 && !ex.usesAssistance ? set.load : effectiveLoad;
      bestReps = set.reps;
      bestName = ex.name;
    }
  }

  final zoneLoad = muscleLoad(labelMuscle, sets, now, also: also, profile: p);
  final recoveryPct = (math.exp(-zoneLoad / 2.5) * 100).round().clamp(0, 100);

  return WeeklyMuscleSummary(
    muscle: labelMuscle,
    intensity: intensityForWeeklySets(weeklyEffective),
    weeklySets: weeklyCount,
    weeklyEffectiveSets: weeklyEffective,
    weeklyVolumeKg: weeklyVolume,
    totalSets: totalCount,
    recoveryPct: recoveryPct,
    bestLoadKg: bestLoad,
    bestReps: bestReps,
    bestOneRepMax: bestRm1,
    bestExerciseName: bestName,
  );
}

WeeklyMuscleSummary weeklyMuscleSummary(
  Muscle muscle,
  Iterable<TrainingSet> sets, {
  DateTime? now,
  UserProfile? profile,
}) {
  final also = muscle == Muscle.upperBack ? Muscle.lats : null;
  return _computeWeeklySummary(
    labelMuscle: muscle,
    sets: sets,
    now: now ?? DateTime.now(),
    also: also,
    shareOf: (ex) {
      if (ex.primary == muscle || ex.primary == also) return 1.0;
      if (ex.secondary.contains(muscle) ||
          (also != null && ex.secondary.contains(also))) {
        return 0.5;
      }
      return 0.0;
    },
    profile: profile,
  );
}

WeeklyMuscleSummary exerciseWeeklySummary(
  Exercise exercise,
  Iterable<TrainingSet> sets, {
  DateTime? now,
  UserProfile? profile,
}) => _computeWeeklySummary(
  labelMuscle: exercise.primary,
  sets: sets,
  now: now ?? DateTime.now(),
  shareOf: (ex) => ex.id == exercise.id ? 1.0 : 0.0,
  profile: profile,
);

Map<Muscle, MuscleIntensity> allWeeklyIntensities(
  Iterable<TrainingSet> sets, {
  DateTime? now,
  UserProfile? profile,
}) {
  final refNow = now ?? DateTime.now();
  return {
    for (final m in Muscle.values)
      m: weeklyMuscleSummary(m, sets, now: refNow, profile: profile).intensity,
  };
}
