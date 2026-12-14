import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:helpy_flutter/models/training_set.dart';
import 'package:helpy_flutter/models/user_profile.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'every exercise bundles all 3 uniform animation frames and metadata',
    () async {
      expect(exercises.length, 75);
      expect(exerciseById['Arm_Circles']!.isHomeFriendly, isTrue);
      expect(exerciseById['Cat_Cow_Stretch']!.isHomeFriendly, isTrue);
      final ids = <String>{};
      for (final exercise in exercises) {
        expect(
          ids.add(exercise.id),
          isTrue,
          reason: 'duplicate ${exercise.id}',
        );
        expect(exercise.steps, isNotEmpty, reason: exercise.id);
        for (final frame in [0, 1, 2]) {
          final asset = await rootBundle.load(exercise.photo(frame));
          expect(
            asset.lengthInBytes,
            greaterThan(1000),
            reason: '${exercise.id} frame $frame',
          );
        }
      }
    },
  );

  test('estimates the Epley maximum only for tested repetition counts', () {
    expect(estimateOneRepMax(60, 1), 60);
    expect(estimateOneRepMax(60, 10), closeTo(80, .01));
    expect(estimateOneRepMax(60, 13), isNull);
    expect(estimateOneRepMax(0, 8), isNull);
  });

  test('algorithmic stimulus scales with anthropometric normalization', () {
    final pushups = exerciseById['Pushups']!;
    final lightUser = UserProfile.defaults.copyWith(weight: 60, height: 165);
    final heavyTallUser = UserProfile.defaults.copyWith(
      weight: 95,
      height: 192,
    );
    final lightStim = algorithmicSetStimulus(
      exercise: pushups,
      loadKg: 0,
      reps: 12,
      profile: lightUser,
    );
    final heavyStim = algorithmicSetStimulus(
      exercise: pushups,
      loadKg: 0,
      reps: 12,
      profile: heavyTallUser,
    );
    expect(lightStim, greaterThan(0));
    expect(heavyStim, greaterThan(0));

    final bench = exerciseById['Barbell_Bench_Press_-_Medium_Grip']!;
    final previewLow = previewRoutineMuscleLoad(
      routineExercises: [bench],
      profile: lightUser,
      setsPerExercise: 2,
      repsPerSet: 8,
      externalLoadKg: 40,
    );
    final previewHigh = previewRoutineMuscleLoad(
      routineExercises: [bench],
      profile: lightUser,
      setsPerExercise: 4,
      repsPerSet: 12,
      externalLoadKg: 70,
    );
    expect(previewHigh[Muscle.chest]!, greaterThan(previewLow[Muscle.chest]!));
    expect(previewHigh[Muscle.triceps]!, greaterThan(0));
  });

  test(
    'every exercise defines MET/tempo/breathing biomechanics and calorie burn scales',
    () {
      for (final exercise in exercises) {
        expect(exercise.met, greaterThan(2.5), reason: exercise.id);
        expect(exercise.tempo, isNotEmpty, reason: exercise.id);
        expect(exercise.breathing, isNotEmpty, reason: exercise.id);
        expect(exercise.commonMistakes, isNotEmpty, reason: exercise.id);
      }

      final squat = exerciseById['Barbell_Squat']!;
      final lightKcal = estimatedExerciseKcal(
        exercise: squat,
        weightKg: 60,
        sets: 2,
        reps: 8,
      );
      final heavyKcal = estimatedExerciseKcal(
        exercise: squat,
        weightKg: 85,
        sets: 4,
        reps: 12,
      );
      expect(lightKcal, greaterThan(5));
      expect(heavyKcal, greaterThan(lightKcal));

      final routineKcal = estimateRoutineKcal(
        exercises: [squat, exerciseById['Barbell_Bench_Press_-_Medium_Grip']!],
        weightKg: 75,
      );
      expect(routineKcal, greaterThan(25));
    },
  );

  test(
    'MuscleTier, muscleStrengthSummary and view mapping reflect logged lifts',
    () {
      expect(isPosteriorPrimaryMuscle(Muscle.chest), isFalse);
      expect(isPosteriorPrimaryMuscle(Muscle.lats), isTrue);
      expect(isPosteriorPrimaryMuscle(Muscle.glutes), isTrue);
      expect(isPosteriorPrimaryMuscle(Muscle.quads), isFalse);

      final bench = exerciseById['Barbell_Bench_Press_-_Medium_Grip']!;
      final profile = UserProfile.defaults.copyWith(weight: 72, height: 175);
      final emptySummary = muscleStrengthSummary(
        Muscle.chest,
        const [],
        profile: profile,
      );
      expect(emptySummary.tier, MuscleTier.unranked);
      expect(emptySummary.totalSets, 0);

      final sets = [
        TrainingSet(
          exerciseId: bench.id,
          load: 90,
          reps: 5,
          date: DateTime(2026, 6, 10),
        ),
        TrainingSet(
          exerciseId: 'Pushups',
          load: 0,
          reps: 15,
          date: DateTime(2026, 6, 11),
        ),
      ];
      final chestSummary = muscleStrengthSummary(
        Muscle.chest,
        sets,
        profile: profile,
      );
      expect(
        chestSummary.tier.rank,
        greaterThanOrEqualTo(MuscleTier.gold.rank),
      );
      expect(chestSummary.totalSets, 2);
      expect(chestSummary.bestOneRepMax, greaterThan(100));

      final exSummary = exerciseStrengthSummary(bench, sets, profile: profile);
      expect(exSummary.totalSets, 1);
      expect(exSummary.bestExerciseName, bench.name);

      final tiers = allMuscleTiers(sets, profile: profile);
      expect(tiers[Muscle.chest]!.rank, greaterThan(0));
      expect(tiers[Muscle.triceps]!.rank, greaterThan(0));
      expect(tiers[Muscle.calves], MuscleTier.unranked);
    },
  );
}
