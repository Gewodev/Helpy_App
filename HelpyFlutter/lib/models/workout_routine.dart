import 'dart:convert';
import 'training_set.dart';

class WorkoutRoutine {
  const WorkoutRoutine({
    this.id,
    required this.name,
    required this.location,
    required this.exerciseIds,
    this.isBuiltIn = false,
    required this.createdAt,
  });

  final int? id;
  final String name;
  final String location; // 'En casa' o 'Gimnasio'
  final List<String> exerciseIds;
  final bool isBuiltIn;
  final int createdAt;

  List<Exercise> get resolvedExercises => [
    for (final exerciseId in exerciseIds)
      ?exercises.where((e) => e.id == exerciseId).firstOrNull,
  ];

  Set<String> get requiredEquipment => {
    for (final exercise in resolvedExercises) exercise.equipment,
  };

  Map<String, Object?> toRow(int userId) => {
    'user_id': userId,
    'name': name,
    'location': location,
    'exercise_ids': jsonEncode(exerciseIds),
    'created_at': createdAt,
  };

  factory WorkoutRoutine.fromRow(Map<String, Object?> row) {
    final decoded = jsonDecode(row['exercise_ids']! as String);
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
    name: 'En casa sin equipo',
    location: 'En casa',
    exerciseIds: [
      'Pushups',
      'Bodyweight_Squat',
      'Reverse_Lunges',
      'Glute_Bridge',
      'Plank_Hold',
      'Mountain_Climbers',
    ],
    isBuiltIn: true,
    createdAt: 0,
  ),
  WorkoutRoutine(
    name: 'En casa con mancuernas',
    location: 'En casa',
    exerciseIds: [
      'Dumbbell_Bench_Press',
      'One_Arm_Dumbbell_Row',
      'Arnold_Press',
      'Goblet_Squat',
      'Bulgarian_Split_Squat',
      'Hammer_Curls',
    ],
    isBuiltIn: true,
    createdAt: 0,
  ),
  WorkoutRoutine(
    name: 'Core y estabilidad en casa',
    location: 'En casa',
    exerciseIds: [
      'Plank_Hold',
      'Dead_Bug',
      'Bicycle_Crunch',
      'Side_Plank',
      'Russian_Twist',
    ],
    isBuiltIn: true,
    createdAt: 0,
  ),
  WorkoutRoutine(
    name: 'Empuje · Pecho y hombro',
    location: 'Gimnasio',
    exerciseIds: [
      'Barbell_Bench_Press_-_Medium_Grip',
      'Incline_Dumbbell_Press',
      'Side_Lateral_Raise',
      'Triceps_Pushdown',
    ],
    isBuiltIn: true,
    createdAt: 0,
  ),
  WorkoutRoutine(
    name: 'Tirón · Espalda y bíceps',
    location: 'Gimnasio',
    exerciseIds: [
      'Wide-Grip_Lat_Pulldown',
      'Bent_Over_Barbell_Row',
      'Seated_Cable_Rows',
      'Face_Pull',
      'Hammer_Curls',
    ],
    isBuiltIn: true,
    createdAt: 0,
  ),
  WorkoutRoutine(
    name: 'Pierna y glúteo',
    location: 'Gimnasio',
    exerciseIds: [
      'Barbell_Squat',
      'Barbell_Hip_Thrust',
      'Leg_Press',
      'Lying_Leg_Curls',
      'Standing_Calf_Raises',
    ],
    isBuiltIn: true,
    createdAt: 0,
  ),
  WorkoutRoutine(
    name: 'Torso completo · Gimnasio',
    location: 'Gimnasio',
    exerciseIds: [
      'Dumbbell_Bench_Press',
      'Chest_Supported_Row',
      'Arnold_Press',
      'Cable_Fly',
      'Preacher_Curl',
      'Overhead_Triceps_Extension',
    ],
    isBuiltIn: true,
    createdAt: 0,
  ),
  WorkoutRoutine(
    name: 'Calentamiento en casa',
    location: 'En casa',
    exerciseIds: [
      'Arm_Circles',
      'Jumping_Jacks',
      'High_Knees',
      'Inchworm',
      'Bird_Dog',
    ],
    isBuiltIn: true,
    createdAt: 0,
  ),
  WorkoutRoutine(
    name: 'Estiramiento y movilidad',
    location: 'En casa',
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
];
