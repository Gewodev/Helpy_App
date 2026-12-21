import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:helpy_flutter/models/training_set.dart';
import 'package:helpy_flutter/models/user_profile.dart';
import 'package:helpy_flutter/models/workout_routine.dart';
import 'package:helpy_flutter/providers/app_provider.dart';
import 'package:helpy_flutter/screens/exercise_library.dart';
import 'package:helpy_flutter/widgets/exercise_character.dart';
import 'package:provider/provider.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'Recommended exercises honor equipment while the full library stays available',
    (tester) async {
      final provider = AppProvider();
      await provider.saveTrainingSetup(
        sports: ['Running / Cardio', 'Ciclismo'],
        weeklyDays: 3,
        equipment: {'bands'},
      );
      await tester.pumpWidget(
        ChangeNotifierProvider.value(
          value: provider,
          child: const MaterialApp(
            home: ExerciseLibrary(showRecommendations: true),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Remo sentado con liga'), findsOneWidget);
      expect(find.textContaining('Dominadas'), findsNothing);
      await tester.tap(find.widgetWithText(ChoiceChip, 'Todos').first);
      await tester.enterText(find.byType(TextField), 'dominadas');
      await tester.pumpAndSettle();
      expect(find.textContaining('Dominadas'), findsWidgets);
      await tester.pumpWidget(const SizedBox.shrink());
      provider.dispose();
    },
  );

  test(
    'exercise library bundles three frames for each animated exercise',
    () async {
      expect(exercises.length, greaterThanOrEqualTo(580));
      expect(exerciseById['Captains_Chair_Knee_Raise']!.usesBodyweight, isTrue);
      expect(exerciseById['Assisted_Dips']!.usesAssistance, isTrue);
      expect(exerciseById['Arm_Circles']!.isHomeFriendly, isTrue);
      expect(exerciseById['Cat_Cow_Stretch']!.isHomeFriendly, isTrue);
      expect(exerciseById['Chair_Dips']!.isHomeFriendly, isTrue);
      expect(exerciseById['Ab_Wheel_Rollout']!.isHomeFriendly, isTrue);
      expect(exerciseById['Wall_Sit']!.isTimed, isTrue);
      expect(exerciseById['Plank_Hold']!.isTimed, isTrue);
      expect(exerciseById['Plank_Hold']!.defaultHoldSeconds, 45);
      final ids = <String>{};
      for (final exercise in exercises) {
        expect(
          ids.add(exercise.id),
          isTrue,
          reason: 'duplicate ${exercise.id}',
        );
        expect(exercise.steps, isNotEmpty, reason: exercise.id);
        if (!exercise.hasAnimatedPreview) continue;
        for (final frame in [0, 1, 2]) {
          final asset = await rootBundle.load(exercise.photo(frame));
          expect(
            asset.lengthInBytes,
            greaterThan(1000),
            reason: '${exercise.id} frame $frame',
          );
          if (kFullColorAnatomyExerciseIds.contains(exercise.id)) {
            final darkPath = exercise
                .photo(frame)
                .replaceFirst('-$frame.webp', '-dark-$frame.webp');
            final darkAsset = await rootBundle.load(darkPath);
            expect(
              darkAsset.lengthInBytes,
              greaterThan(1000),
              reason: '${exercise.id} dark frame $frame',
            );
          }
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
        expect(exercise.met, greaterThanOrEqualTo(2.0), reason: exercise.id);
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
    'MuscleIntensity, weeklyMuscleSummary and builtInRoutines phases stay consistent',
    () {
      expect(isPosteriorPrimaryMuscle(Muscle.chest), isFalse);
      expect(isPosteriorPrimaryMuscle(Muscle.lats), isTrue);
      expect(isPosteriorPrimaryMuscle(Muscle.glutes), isTrue);
      expect(isPosteriorPrimaryMuscle(Muscle.quads), isFalse);

      final bench = exerciseById['Barbell_Bench_Press_-_Medium_Grip']!;
      final profile = UserProfile.defaults.copyWith(weight: 72, height: 175);
      final now = DateTime(2026, 6, 12, 12);
      final emptySummary = weeklyMuscleSummary(
        Muscle.chest,
        const [],
        now: now,
        profile: profile,
      );
      expect(emptySummary.intensity, MuscleIntensity.none);
      expect(emptySummary.weeklySets, 0);

      final sets = [
        for (var i = 0; i < 4; i++)
          TrainingSet(
            exerciseId: bench.id,
            load: 90,
            reps: 5,
            date: DateTime(2026, 6, 10, 10 + i),
          ),
        TrainingSet(
          exerciseId: 'Pushups',
          load: 0,
          reps: 15,
          date: DateTime(2026, 6, 11),
        ),
      ];
      final chestSummary = weeklyMuscleSummary(
        Muscle.chest,
        sets,
        now: now,
        profile: profile,
      );
      expect(chestSummary.intensity, MuscleIntensity.moderate);
      expect(chestSummary.weeklySets, 5);
      expect(chestSummary.weeklyVolumeKg, greaterThan(0));
      expect(chestSummary.bestOneRepMax, greaterThan(100));

      final exSummary = exerciseWeeklySummary(
        bench,
        sets,
        now: now,
        profile: profile,
      );
      expect(exSummary.weeklySets, 4);
      expect(exSummary.bestExerciseName, bench.name);

      final intensities = allWeeklyIntensities(
        sets,
        now: now,
        profile: profile,
      );
      expect(intensities[Muscle.chest]!.level, greaterThan(0));
      expect(intensities[Muscle.triceps]!.level, greaterThan(0));
      expect(intensities[Muscle.calves], MuscleIntensity.none);

      final weekdays = RegExp(
        r'\b(lunes|martes|mi[eé]rcoles|jueves|viernes|s[aá]bado|domingo)\b',
        caseSensitive: false,
      );
      for (final routine in builtInRoutines) {
        expect(weekdays.hasMatch(routine.name), isFalse, reason: routine.name);
        expect(routine.phases, isNotEmpty, reason: routine.name);
        expect(routine.resolvedExercises, isNotEmpty, reason: routine.name);
      }
      expect(builtInRoutines.first.resolvedWarmup, isNotEmpty);
      expect(builtInRoutines.first.resolvedCooldown, isNotEmpty);

      expect(kFullColorAnatomyExerciseIds.length, 29);
      for (final id in kFullColorAnatomyExerciseIds) {
        expect(exerciseById[id], isNotNull, reason: 'missing $id');
      }

      final routineV2 = WorkoutRoutine(
        id: 7,
        name: 'Fuerza v2',
        location: 'Gimnasio',
        warmupIds: const ['Arm_Circles'],
        exerciseIds: const ['Barbell_Bench_Press_-_Medium_Grip', 'Pushups'],
        cooldownIds: const ['Childs_Pose'],
        exerciseSpecs: const [
          RoutineExerciseSpec(
            exerciseId: 'Barbell_Bench_Press_-_Medium_Grip',
            sets: 4,
            reps: 8,
            loadKg: 60,
          ),
          RoutineExerciseSpec(
            exerciseId: 'Plank_Hold',
            sets: 3,
            reps: 45,
            durationSeconds: 45,
          ),
        ],
        iconKey: 'bolt',
        accentColorValue: 0xFF0A84FF,
        scheduledWeekdays: const [1, 3, 5],
        scheduledTime: '18:30',
        createdAt: 1000,
      );
      final decodedV2 = WorkoutRoutine.fromRow({
        ...routineV2.toRow(1),
        'id': 7,
      });
      expect(decodedV2.warmupIds, ['Arm_Circles']);
      expect(decodedV2.cooldownIds, ['Childs_Pose']);
      expect(decodedV2.exerciseSpecs.first.loadKg, 60);
      expect(decodedV2.exerciseSpecs[1].durationSeconds, 45);
      expect(decodedV2.scheduledWeekdays, [1, 3, 5]);
      expect(decodedV2.scheduledTime, '18:30');
      expect(decodedV2.iconKey, 'bolt');
      expect(decodedV2.specFor('Pushups').loadKg, isNull);

      for (final id in [
        'Side_Lateral_Raise',
        'Barbell_Bench_Press_-_Medium_Grip',
        'Pullups',
        'Pushups',
        'Barbell_Squat',
        'Chair_Dips',
      ]) {
        final ex = exerciseById[id]!;
        expect(ex.variants, isNotEmpty, reason: id);
        expect(ex.variants.first.emphasis, isNotEmpty, reason: id);
      }
    },
  );

  testWidgets(
    'helpyExerciseArtwork loads native -dark.webp sprite in Dark Mode and 1-color legend',
    (tester) async {
      final ex = exerciseById['Barbell_Bench_Press_-_Medium_Grip']!;
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.dark(),
          home: Scaffold(
            body: Builder(
              builder: (context) => Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  helpyExerciseArtwork(context, ex, 0, height: 100),
                  ExerciseMuscleLegend(exercise: ex),
                ],
              ),
            ),
          ),
        ),
      );
      final image = tester.widget<Image>(find.byType(Image));
      final provider = image.image as AssetImage;
      expect(provider.assetName, endsWith('-dark-0.webp'));
      expect(find.textContaining('Músculo principal: Pecho'), findsOneWidget);
      expect(find.textContaining('Secundarios'), findsNothing);
      expect(find.textContaining('Estab.'), findsNothing);
    },
  );
}
