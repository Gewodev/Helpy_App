import 'dart:async';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:helpy_flutter/database/database_helper.dart';
import 'package:helpy_flutter/models/focus_session.dart';
import 'package:helpy_flutter/models/food_log.dart';
import 'package:helpy_flutter/models/habit.dart';
import 'package:helpy_flutter/models/training_set.dart';
import 'package:helpy_flutter/models/user_profile.dart';
import 'package:helpy_flutter/models/workout_routine.dart';
import 'package:helpy_flutter/providers/app_provider.dart';
import 'package:helpy_flutter/providers/auth_provider.dart';
import 'package:helpy_flutter/screens/home_screen.dart';
import 'package:helpy_flutter/screens/onboarding_screen.dart';
import 'package:helpy_flutter/screens/profile_screen.dart';
import 'package:helpy_flutter/screens/training_screen.dart';
import 'package:helpy_flutter/screens/workout_screen.dart';
import 'package:helpy_flutter/services/health_service.dart';
import 'package:helpy_flutter/theme/app_theme.dart';
import 'package:provider/provider.dart';

void main() {
  test(
    'Training setup persists multiple sports, days and known equipment per account',
    () async {
      final db = _FakeDatabase();
      final provider = AppProvider(db: db)..bindUser(1);
      await provider.retryLoad();
      await provider.saveTrainingSetup(
        sports: ['Running', 'Calistenia', 'Running'],
        weeklyDays: 4,
        equipment: {'chair', 'bands', 'unknown'},
      );
      provider.dispose();

      final reopened = AppProvider(db: db)..bindUser(1);
      await reopened.retryLoad();
      expect(reopened.sports, ['Running', 'Calistenia']);
      expect(reopened.weeklyTrainingDays, 4);
      expect(reopened.trainingEquipment, {'chair', 'bands'});
      reopened.bindUser(2);
      await reopened.retryLoad();
      expect(reopened.trainingEquipment, isEmpty);
      expect(reopened.sports, ['Fuerza y fitness']);
      reopened.dispose();
    },
  );

  test(
    'Activity streak includes diary dates outside the visible history',
    () async {
      final now = DateTime.now();
      final db = _FakeDatabase()..profiles[1] = UserProfile.defaults;
      for (var offset = 0; offset < 42; offset++) {
        final day = DateTime(now.year, now.month, now.day - offset, 12);
        db.foods[1]!.add((
          log: FoodLog(
            name: 'Comida',
            calories: 100,
            protein: 3,
            carbs: 11,
            fat: 5,
            timestamp: day.millisecondsSinceEpoch,
          ),
          photo: null,
        ));
      }
      final app = AppProvider(
        db: db,
        readSteps: ({bool requestPermission = false}) async =>
            const StepsReading(StepsStatus.noData),
      )..bindUser(1);
      await app.retryLoad();
      expect(app.activityStreakDays(now), 42);
      app.dispose();
    },
  );

  FoodLog mealOn(DateTime day, int calories) => FoodLog(
    name: 'Comida',
    calories: calories,
    protein: 3,
    carbs: 11,
    fat: 5,
    timestamp: day.millisecondsSinceEpoch,
  );

  Future<StepsReading> noSteps({bool requestPermission = false}) async =>
      const StepsReading(StepsStatus.noData);

  test('Week dots follow the same rule as the streak number', () async {
    final now = DateTime.now();
    final db = _FakeDatabase()..profiles[1] = UserProfile.defaults;
    // Ayer solo agua y anteayer solo comida: ambos cuentan. Hoy, nada.
    db.water[1] = {
      AppProvider.dayKey(DateTime(now.year, now.month, now.day - 1)): 2,
    };
    db.foods[1]!.add((
      log: mealOn(DateTime(now.year, now.month, now.day - 2, 12), 400),
      photo: null,
    ));
    final app = AppProvider(db: db, readSteps: noSteps)..bindUser(1);
    await app.retryLoad();
    expect(app.activeWeek(now), [
      false,
      false,
      false,
      false,
      true,
      true,
      false,
    ]);
    expect(app.activityStreakDays(now), 2);
    app.dispose();
  });

  test('Older totals cover only the days that are not in memory', () async {
    final now = DateTime.now();
    final db = _FakeDatabase()..profiles[1] = UserProfile.defaults;
    DateTime ago(int days) => DateTime(now.year, now.month, now.day - days, 12);
    for (final (days, calories) in const [(2, 900), (80, 700), (80, 500)]) {
      db.foods[1]!.add((log: mealOn(ago(days), calories), photo: null));
    }
    db.water[1] = {AppProvider.dayKey(ago(80)): 6};
    final app = AppProvider(db: db, readSteps: noSteps)..bindUser(1);
    await app.retryLoad();
    final older = await app.loadOlderTotals(ago(89));
    expect(older.calories, {AppProvider.dayKey(ago(80)): 1200});
    expect(older.water, {AppProvider.dayKey(ago(80)): 6});
    final recent = await app.loadOlderTotals(ago(6));
    expect(recent.calories, isEmpty);
    expect(recent.water, isEmpty);
    app.dispose();
  });

  Future<void> pumpScreen(
    WidgetTester tester,
    AppProvider app,
    Widget home,
  ) async {
    final auth = AuthProvider(db: _FakeDatabase());
    addTearDown(auth.dispose);
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<AppProvider>.value(value: app),
          ChangeNotifierProvider<AuthProvider>.value(value: auth),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          home: Scaffold(body: home),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('Editing the birth date changes the age used by the plan', (
    tester,
  ) async {
    final now = DateTime.now();
    final db = _FakeDatabase()
      ..profiles[1] = UserProfile.defaults.copyWith(
        age: 24,
        birthDate: DateTime(now.year - 24, 1, 1),
      );
    final app = AppProvider(db: db, readSteps: noSteps)..bindUser(1);
    addTearDown(app.dispose);
    await app.retryLoad();
    await pumpScreen(tester, app, const ProfileScreen());

    await tester.scrollUntilVisible(
      find.text('Edad'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(find.text('Edad'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Edad'));
    await tester.pumpAndSettle();
    await tester.drag(find.text('${now.year - 24}'), const Offset(0, 80));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Guardar'));
    await tester.pumpAndSettle();

    final saved = db.profiles[1]!;
    expect(saved.birthDate!.year, lessThan(now.year - 24));
    expect(saved.effectiveAge, greaterThan(24));
    expect(saved.age, saved.effectiveAge);
    expect(find.text('${saved.effectiveAge.round()} años'), findsOneWidget);
  });

  testWidgets('Diary uses the step goal from the profile', (tester) async {
    final now = DateTime.now();
    final db = _FakeDatabase()
      ..profiles[1] = UserProfile.defaults.copyWith(stepGoal: 6500);
    final app = AppProvider(
      db: db,
      readSteps: ({bool requestPermission = false}) async =>
          const StepsReading(StepsStatus.ok, 3250),
    )..bindUser(1);
    addTearDown(app.dispose);
    await app.retryLoad();
    await pumpScreen(
      tester,
      app,
      HomeScreen(day: now, today: now, onDateChanged: (_) {}),
    );
    await tester.scrollUntilVisible(
      find.textContaining('6500'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.textContaining('6500'), findsOneWidget);
  });

  testWidgets('Starting from the preview keeps rounds and stage times', (
    tester,
  ) async {
    final ids = exerciseById.keys.take(2).toList();
    final db = _FakeDatabase()..profiles[1] = UserProfile.defaults;
    db.routines[1] = [
      WorkoutRoutine(
        id: 7,
        name: 'Rondas',
        location: 'Gimnasio',
        exerciseIds: ids,
        createdAt: 1,
        warmupIds: ids,
        warmupSeconds: {ids.first: 25},
        seriesGroups: [
          RoutineSeriesGroup(
            repeatCount: 4,
            exercises: [RoutineExerciseSpec(exerciseId: ids.first)],
          ),
        ],
      ),
    ];
    final app = AppProvider(db: db, readSteps: noSteps)..bindUser(1);
    addTearDown(app.dispose);
    await app.retryLoad();
    await pumpScreen(tester, app, const TrainingScreen());
    await tester.tap(find.byTooltip('Opciones y rutinas'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Rondas').hitTestable().last);
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 400));
    }
    await tester.tap(find.text('Comenzar rutina'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    final session = tester.widget<GuidedWorkoutScreen>(
      find.byType(GuidedWorkoutScreen),
    );
    expect(session.seriesGroups.single.repeatCount, 4);
    expect(session.warmupSeconds, {ids.first: 25});
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('Goal weight ruler moves one kilogram every ten marks', (
    tester,
  ) async {
    final app = AppProvider(
      db: _FakeDatabase()..profiles[1] = UserProfile.defaults,
      readSteps: noSteps,
    )..bindUser(1);
    addTearDown(app.dispose);
    await app.retryLoad();
    await pumpScreen(tester, app, const OnboardingScreen());
    Future<void> next(String label) async {
      await tester.tap(find.text(label));
      await tester.pumpAndSettle();
    }

    await next('Masculino');
    for (var i = 0; i < 4; i++) {
      await next('Continuar');
    }
    await next('Bajar grasa corporal');
    await next('Continuar');
    double shown() => double.parse(
      tester
          .widgetList<Text>(find.textContaining(RegExp(r'^\d+,\d kg$')))
          .first
          .data!
          .replaceAll(' kg', '')
          .replaceAll(',', '.'),
    );
    final before = shown();
    final ruler = tester
        .widgetList<ListView>(find.byType(ListView))
        .firstWhere((list) => list.scrollDirection == Axis.horizontal)
        .controller!;
    ruler.jumpTo(ruler.offset - 80);
    await tester.pumpAndSettle();
    expect(before - shown(), closeTo(1, 0.05));
  });

  test('DatabaseHelper rejects oversized food thumbnails before DB access', () {
    final db = DatabaseHelper.forTest();
    final oversized = Uint8List(DatabaseHelper.maxPhotoBytes + 1);
    expect(
      () => db.insertFoodLog(
        1,
        FoodLog(
          name: 'Foto enorme',
          calories: 100,
          protein: 5,
          carbs: 10,
          fat: 2,
        ),
        photo: oversized,
      ),
      throwsArgumentError,
    );
  });

  test(
    'DatabaseHelper exposes schema v14 and rejects oversized avatars before DB access',
    () {
      expect(DatabaseHelper.schemaVersion, 14);
      final db = DatabaseHelper.forTest();
      final oversizedAvatar = Uint8List(DatabaseHelper.maxAvatarBytes + 1);
      expect(
        () => db.saveProfilePhoto(1, oversizedAvatar),
        throwsArgumentError,
      );
    },
  );

  test(
    'AppProvider computes effectiveCalorieGoalForDay rollover and adaptive check-in',
    () async {
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day, 12);
      final db = _FakeDatabase()
        ..profiles[1] = UserProfile.defaults.copyWith(
          age: 26,
          weight: 76,
          height: 176,
          sex: 'M',
          mainGoal: 'Bajar Grasa',
          activityLevel: 'Moderadamente Activo',
          includeBurnedCalories: true,
          calorieRollover: true,
        );
      // 14 days of intake logs (2100 kcal/day)
      for (var d = 1; d <= 14; d++) {
        final day = DateTime(today.year, today.month, today.day - d, 12);
        db.foods[1]!.add((
          log: FoodLog(
            id: d,
            name: 'Comida día $d',
            calories: 2100,
            protein: 140,
            carbs: 220,
            fat: 70,
            timestamp: day.millisecondsSinceEpoch,
          ),
          photo: null,
        ));
      }
      db.weights[1] = [
        (
          date: DateTime(today.year, today.month, today.day - 14, 8),
          weight: 77.0,
        ),
        (date: today, weight: 76.0),
      ];
      final app = AppProvider(
        db: db,
        readSteps: ({bool requestPermission = false}) async =>
            const StepsReading(StepsStatus.ok, 5000, 300),
      )..bindUser(1);
      await app.retryLoad();

      // Burned calories (300) added + rollover capped in [-250, 250] from yesterday.
      final goal = app.effectiveCalorieGoalForDay(today);
      expect(goal, greaterThan(app.targetCalories));
      final expectedRollover = (app.targetCalories - 2100).clamp(-250, 250);
      expect(goal, app.targetCalories + 300 + expectedRollover);

      final checkIn = app.computeAdaptiveCheckIn(now: today);
      expect(checkIn, isNotNull);
      expect(checkIn!.observedDays, 14);
      expect(checkIn.adjustmentKcal, inInclusiveRange(-150, 150));
      app.dispose();
    },
  );

  test(
    'saveNutritionPlan applies forward-only from effectiveFrom without rewriting past days',
    () async {
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day, 12);
      final dayMinus3 = DateTime(today.year, today.month, today.day - 3, 12);
      final dayMinus1 = DateTime(today.year, today.month, today.day - 1, 12);
      final dayPlus2 = DateTime(today.year, today.month, today.day + 2, 12);
      final dayPlus5 = DateTime(today.year, today.month, today.day + 5, 12);

      final db = _FakeDatabase()..profiles[1] = UserProfile.defaults;
      db.foods[1]!.add((
        log: FoodLog(
          id: 1,
          name: 'Almuerzo pasado',
          calories: 650,
          protein: 35,
          carbs: 70,
          fat: 20,
          timestamp: dayMinus3.millisecondsSinceEpoch,
        ),
        photo: null,
      ));

      final app = AppProvider(db: db)..bindUser(1);
      await app.retryLoad();
      final baseline = app.profile.targetCalories;
      expect(app.nutritionGoalsForDay(dayMinus3).calories, baseline);
      expect(app.nutritionGoalsForDay(dayMinus1).calories, baseline);

      await app.saveNutritionPlan(
        dietType: DietType.altaProteina,
        customCalories: 1950,
        customProtein: 155,
        customCarbs: 185,
        customFat: 65,
        effectiveFrom: today,
      );
      expect(app.nutritionGoalsForDay(dayMinus3).calories, baseline);
      expect(app.nutritionGoalsForDay(dayMinus1).calories, baseline);
      expect(app.nutritionGoalsForDay(today).calories, 1950);
      expect(app.nutritionGoalsForDay(dayPlus2).calories, 1950);

      await app.saveNutritionPlan(
        dietType: DietType.variada,
        customCalories: 2050,
        customProtein: 140,
        customCarbs: 220,
        customFat: 68,
        effectiveFrom: dayPlus2,
      );
      app.dispose();

      final reloaded = AppProvider(db: db)..bindUser(1);
      await reloaded.retryLoad();
      expect(reloaded.nutritionGoalsForDay(dayMinus3).calories, baseline);
      expect(reloaded.nutritionGoalsForDay(today).calories, 1950);
      expect(reloaded.nutritionGoalsForDay(dayPlus2).calories, 2050);
      expect(reloaded.nutritionGoalsForDay(dayPlus5).calories, 2050);
      reloaded.dispose();
    },
  );

  test(
    'AppProvider isolates state and discards late loads when user changes',
    () async {
      final db = _FakeDatabase();
      db.profiles[1] = UserProfile.defaults.copyWith(weight: 72);
      db.profiles[2] = UserProfile.defaults.copyWith(weight: 60);
      final now = DateTime.now().millisecondsSinceEpoch;
      db.foods[1] = [
        (
          log: FoodLog(
            id: 10,
            name: 'Desayuno Cuenta 1',
            calories: 320,
            protein: 20,
            carbs: 35,
            fat: 10,
            timestamp: now,
            hasPhoto: true,
          ),
          photo: Uint8List.fromList([1, 2, 3]),
        ),
      ];
      db.foods[2] = [
        (
          log: FoodLog(
            id: 20,
            name: 'Desayuno Cuenta 2',
            calories: 450,
            protein: 30,
            carbs: 40,
            fat: 15,
            timestamp: now,
            hasPhoto: false,
          ),
          photo: null,
        ),
      ];

      final gateUser1 = Completer<void>();
      db.holdFoodLogsForUser[1] = gateUser1.future;

      final app = AppProvider(
        db: db,
        readSteps: ({bool requestPermission = false}) async =>
            const StepsReading(StepsStatus.ok, 1200),
      );
      app.bindUser(1);
      await Future<void>.delayed(Duration.zero);

      app.bindUser(2);
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(app.ready, isTrue);
      expect(app.profile.weight, 60);
      expect(app.recentFoods.map((e) => e.name), ['Desayuno Cuenta 2']);

      gateUser1.complete();
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(app.profile.weight, 60);
      expect(app.recentFoods.map((e) => e.name), ['Desayuno Cuenta 2']);

      app.dispose();
    },
  );

  test(
    'AppProvider deduplicates, caches, evicts LRU and invalidates food photos',
    () async {
      final db = _FakeDatabase();
      db.profiles[1] = UserProfile.defaults;
      final now = DateTime.now().millisecondsSinceEpoch;
      for (var i = 1; i <= 50; i++) {
        db.foods[1]!.add((
          log: FoodLog(
            id: i,
            name: 'Plato $i',
            calories: 200 + i,
            protein: 10,
            carbs: 20,
            fat: 5,
            timestamp: now - i * 1000,
            hasPhoto: true,
          ),
          photo: Uint8List.fromList([i]),
        ));
      }

      final app = AppProvider(
        db: db,
        readSteps: ({bool requestPermission = false}) async =>
            const StepsReading(StepsStatus.noData),
      );
      app.bindUser(1);
      await Future<void>.delayed(const Duration(milliseconds: 20));

      // Concurrent calls for the same id share a single DB lookup.
      final pair = await (app.foodPhoto(1), app.foodPhoto(1)).wait;
      expect(pair.$1, Uint8List.fromList([1]));
      expect(pair.$2, Uint8List.fromList([1]));
      expect(db.photoReads[1], 1);

      // Hit stays cached without touching DB.
      expect(await app.foodPhoto(1), Uint8List.fromList([1]));
      expect(db.photoReads[1], 1);

      // Load 48 additional photos (ids 2..49) -> cache size 48 (id 1 evicted because 2..49 are newer, wait: id 1 was touched first, so id 1 is evicted when 49 loads).
      for (var i = 2; i <= 49; i++) {
        await app.foodPhoto(i);
      }
      // Refresh id 2 so id 3 becomes LRU, then load id 50 -> id 3 evicted, id 2 stays cached.
      await app.foodPhoto(2);
      await app.foodPhoto(50);
      expect(db.photoReads[2], 1);
      await app.foodPhoto(2);
      expect(db.photoReads[2], 1);
      await app.foodPhoto(3);
      expect(db.photoReads[3], 2);

      // Deleting removes from cache as well.
      await app.deleteFood(2);
      db.foods[1]!.add((
        log: FoodLog(
          id: 2,
          name: 'Plato 2 reinsertado',
          calories: 202,
          protein: 10,
          carbs: 20,
          fat: 5,
          timestamp: now,
          hasPhoto: true,
        ),
        photo: Uint8List.fromList([99]),
      ));
      expect(await app.foodPhoto(2), Uint8List.fromList([99]));
      expect(db.photoReads[2], 2);

      // Switching account clears photo cache.
      db.profiles[2] = UserProfile.defaults;
      app.bindUser(2);
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(await app.foodPhoto(50), isNull);

      app.dispose();
    },
  );

  test(
    'AppProvider syncSteps recovers from error and preserves queued permission request',
    () async {
      final db = _FakeDatabase()..profiles[1] = UserProfile.defaults;
      var throwOnInitial = true;
      final passiveGate = Completer<StepsReading>();
      final calls = <bool>[];

      final app = AppProvider(
        db: db,
        readSteps: ({bool requestPermission = false}) async {
          calls.add(requestPermission);
          if (throwOnInitial && !requestPermission) {
            throwOnInitial = false;
            throw StateError('health crash');
          }
          if (!requestPermission) {
            return passiveGate.future;
          }
          return const StepsReading(StepsStatus.ok, 5432);
        },
      );

      app.bindUser(1);
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(app.stepsLoading, isFalse);
      expect(app.steps.status, StepsStatus.unavailable);

      final passive = app.syncSteps(requestPermission: false);
      await Future<void>.delayed(Duration.zero);
      expect(app.stepsLoading, isTrue);

      // User taps connect while passive sync is in flight.
      await app.syncSteps(requestPermission: true);
      passiveGate.complete(const StepsReading(StepsStatus.notGranted));
      await passive;

      expect(calls, [false, false, true]);
      expect(app.stepsLoading, isFalse);
      expect(app.steps.status, StepsStatus.ok);
      expect(app.steps.steps, 5432);

      app.dispose();
    },
  );

  test(
    'AppProvider loadDay retries when concurrent addFood bumps revision',
    () async {
      final db = _FakeDatabase()..profiles[1] = UserProfile.defaults;
      final oldDay = DateTime.now().subtract(const Duration(days: 60));
      final oldMs = DateTime(
        oldDay.year,
        oldDay.month,
        oldDay.day,
        12,
      ).millisecondsSinceEpoch;
      db.foods[1]!.add((
        log: FoodLog(
          id: 100,
          name: 'Comida previa',
          calories: 300,
          protein: 15,
          carbs: 30,
          fat: 10,
          timestamp: oldMs,
        ),
        photo: null,
      ));

      final app = AppProvider(
        db: db,
        readSteps: ({bool requestPermission = false}) async =>
            const StepsReading(StepsStatus.ok, 100),
      );
      app.bindUser(1);
      await Future<void>.delayed(const Duration(milliseconds: 20));

      final gate = Completer<void>();
      db.holdFoodLogsForUser[1] = gate.future;
      final loading = app.loadDay(oldDay);
      await Future<void>.delayed(Duration.zero);

      await app.addFood(
        'Comida nueva en día antiguo',
        420,
        25,
        45,
        12,
        at: DateTime(oldDay.year, oldDay.month, oldDay.day, 14),
      );
      db.holdFoodLogsForUser.remove(1);
      gate.complete();
      await loading;

      final dayLogs = app.logsForDay(oldDay).map((e) => e.name).toList();
      expect(
        dayLogs,
        containsAll(['Comida previa', 'Comida nueva en día antiguo']),
      );

      app.dispose();
    },
  );

  test(
    'refreshing an older diary cannot replace a new date selection',
    () async {
      final db = _FakeDatabase()..profiles[1] = UserProfile.defaults;
      final first = DateTime(2022, 1, 9);
      final second = DateTime(2022, 1, 10);
      final app = AppProvider(
        db: db,
        readSteps: ({bool requestPermission = false}) async =>
            const StepsReading(StepsStatus.ok, 100),
      );
      app.bindUser(1);
      await Future<void>.delayed(Duration.zero);
      await app.addFood('Comida A', 100, 0, 0, 0, at: first);
      await app.addFood('Comida B', 200, 0, 0, 0, at: second);
      await app.loadDay(first);

      final gate = Completer<void>();
      db.holdProfileForUser[1] = gate.future;
      final refreshing = app.refreshAll(day: first);
      await app.loadDay(second);
      gate.complete();
      await refreshing;

      expect(app.logsForDay(second).single.name, 'Comida B');
      app.dispose();
    },
  );

  test(
    'AuthProvider rejects concurrent auth calls and avoids stale name update on failure',
    () async {
      final db = _FakeDatabase();
      final loginGate = Completer<Map<String, Object?>?>();
      db.nextAuthenticateResult = loginGate.future;

      final auth = AuthProvider(db: db);
      final first = auth.login('ana@helpy.test', '123456');
      final second = await auth.login('ana@helpy.test', '123456');
      expect(second, 'Hay una operación en curso. Espera un momento.');

      loginGate.complete({
        'id': 1,
        'name': 'Ana',
        'email': 'ana@helpy.test',
        'created_at': DateTime.now().millisecondsSinceEpoch,
      });
      expect(await first, isNull);
      expect(auth.isLoggedIn, isTrue);
      expect(auth.userName, 'Ana');

      db.throwOnUpdateName = true;
      await expectLater(auth.updateName('Ana María'), throwsStateError);
      expect(auth.userName, 'Ana');

      await auth.logout();
      expect(auth.isLoggedIn, isFalse);
      expect(auth.userId, isNull);

      auth.dispose();
    },
  );

  testWidgets(
    'HomeScreen renders food row safely when hasPhoto is true and id is null',
    (tester) async {
      final app = _NullIdPhotoProvider();
      final auth = AuthProvider(db: _FakeDatabase());
      final now = DateTime.now();

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<AppProvider>.value(value: app),
            ChangeNotifierProvider<AuthProvider>.value(value: auth),
          ],
          child: MaterialApp(
            theme: AppTheme.light,
            home: Scaffold(
              body: HomeScreen(day: now, today: now, onDateChanged: (_) {}),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.text('Ensalada sin id'),
        180,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Ensalada sin id'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  test(
    'AppProvider persists and isolates habits, focus sessions and custom routines',
    () async {
      final db = _FakeDatabase()
        ..profiles[1] = UserProfile.defaults
        ..profiles[2] = UserProfile.defaults;
      final app = AppProvider(
        db: db,
        readSteps: ({bool requestPermission = false}) async =>
            const StepsReading(StepsStatus.noData),
      );
      app.bindUser(1);
      await Future<void>.delayed(const Duration(milliseconds: 20));

      await app.addHabit(
        'Leer 20 min',
        iconKey: 'book',
        colorValue: 0xFF19382D,
      );
      expect(app.habits.length, 1);
      final habitId = app.habits.single.id!;
      final today = DateTime.now();
      final yesterday = DateTime(
        today.year,
        today.month,
        today.day - 1,
        23,
        59,
      );
      await app.addFood('Cena anterior', 320, 18, 30, 14, at: yesterday);
      await app.addFood('Desayuno', 210, 10, 27, 7, at: today);
      await app.addWater(yesterday);
      await app.addWater(yesterday);
      await app.addWater(today);
      expect(await app.toggleHabit(habitId, today), isTrue);
      expect(app.habitsDoneCountOn(today), 1);
      expect(habitCurrentStreak(app.habitDaysFor(habitId), today), 1);

      await app.addFocusSession(label: 'Estudio', durationMinutes: 25);
      expect(app.focusMinutesForDay(today), 25);

      await app.addWorkoutRoutine(
        name: 'Casa express',
        location: 'En casa',
        exerciseIds: ['Pushups', 'Pullups'],
      );
      expect(app.customRoutines.single.name, 'Casa express');

      // Switch to user 2: zero leakage from user 1.
      app.bindUser(2);
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(app.habits, isEmpty);
      expect(app.focusSessions, isEmpty);
      expect(app.customRoutines, isEmpty);

      app.dispose();
      final reopened = AppProvider(
        db: db,
        readSteps: ({bool requestPermission = false}) async =>
            const StepsReading(StepsStatus.noData),
      );
      reopened.bindUser(1);
      await reopened.retryLoad();
      expect(reopened.habitsDoneCountOn(today), 1);
      expect(
        reopened.habitsDoneCountOn(
          DateTime(today.year, today.month, today.day + 1),
        ),
        0,
      );
      expect(reopened.focusMinutesForDay(today), 25);
      expect(reopened.customRoutines.single.name, 'Casa express');
      expect(reopened.logsForDay(today).single.name, 'Desayuno');
      expect(reopened.caloriesForDay(yesterday), 320);
      expect(reopened.caloriesForDay(today), 210);
      expect(reopened.waterForDay(yesterday), 2);
      expect(reopened.waterForDay(today), 1);
      final tomorrow = DateTime(today.year, today.month, today.day + 1);
      expect(reopened.activityStreakDays(today), 2);
      expect(reopened.activityStreakDays(tomorrow), 2);
      expect(
        reopened.activityStreakDays(
          DateTime(today.year, today.month, today.day + 2),
        ),
        0,
      );
      reopened.dispose();
    },
  );

  test(
    'AppProvider persists and isolates v7 avatar photo, height history and reminders',
    () async {
      final db = _FakeDatabase()
        ..profiles[1] = UserProfile.defaults
        ..profiles[2] = UserProfile.defaults;
      final app = AppProvider(
        db: db,
        readSteps: ({bool requestPermission = false}) async =>
            const StepsReading(StepsStatus.noData),
      );
      app.bindUser(1);
      await Future<void>.delayed(const Duration(milliseconds: 20));

      final photo = Uint8List.fromList([0xff, 0xd8, 0xff, 0x01, 0x02]);
      await app.saveProfilePhoto(photo);
      expect(app.profilePhoto, photo);

      await app.logBodyMetrics(weight: 74.5, height: 179);
      expect(app.profile.weight, 74.5);
      expect(app.profile.height, 179);
      expect(app.weightHistory.last.weight, 74.5);
      expect(app.heightHistory.last.height, 179);

      await app.addHabit(
        'Tomar creatina',
        iconKey: 'water',
        colorValue: 0xFF0071E3,
        reminderTime: '08:00',
      );
      final id = app.habits.single.id!;
      expect(app.habits.single.reminderTime, '08:00');
      await app.updateHabitReminder(id, '20:30');
      expect(app.habits.single.reminderTime, '20:30');

      expect(
        () => db.saveProfilePhoto(
          1,
          Uint8List(DatabaseHelper.maxAvatarBytes + 1),
        ),
        throwsArgumentError,
      );

      app.bindUser(2);
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(app.profilePhoto, isNull);
      expect(app.heightHistory, isEmpty);
      expect(app.habits, isEmpty);

      app.dispose();
    },
  );

  test(
    'v8 models preserve meal slots, targetWeight, weeklyRate and estimatedWeeksToGoal',
    () async {
      final db = _FakeDatabase();
      final app = AppProvider(db: db);
      app.bindUser(1);
      await Future<void>.delayed(const Duration(milliseconds: 20));

      final profile = UserProfile.defaults.copyWith(
        mainGoal: 'Bajar Grasa',
        weight: 80,
        targetWeight: 72,
        weeklyRate: 0.75,
      );
      await app.saveProfile(profile);
      final loadedProfile = await db.getProfile(1);
      expect(loadedProfile?.targetWeight, 72);
      expect(loadedProfile?.weeklyRate, 0.75);
      expect(loadedProfile?.caloricAdjustment, -750);
      expect(loadedProfile?.estimatedWeeksToGoal, 11);

      final roundTripProfile = UserProfile.fromMap(profile.toMap(1));
      expect(roundTripProfile.targetWeight, 72);
      expect(roundTripProfile.weeklyRate, 0.75);

      await app.addFood('Yogur y fruta', 210, 12, 24, 6, mealType: 'merienda');
      expect(app.logsForDay(DateTime.now()).single.mealType, 'merienda');
      expect(
        FoodLog.fromMap({
          ...app.logsForDay(DateTime.now()).single.toMap(),
          'meal_type': 'desayuno',
        }).mealType,
        'desayuno',
      );
      expect(
        FoodLog.fromMap({
          ...app.logsForDay(DateTime.now()).single.toMap(),
          'meal_type': 'otro_invalido',
        }).mealType,
        'almuerzo',
      );

      app.dispose();
    },
  );

  test(
    'v9 supports Recomposición Corporal, burned watch calories, Focus workspace notes and routine schedules',
    () async {
      final db = _FakeDatabase();
      final app = AppProvider(
        db: db,
        readSteps: ({bool requestPermission = false}) async =>
            const StepsReading(StepsStatus.ok, 6000, 320),
      );
      app.bindUser(1);
      await Future<void>.delayed(const Duration(milliseconds: 20));

      final recomp = UserProfile.defaults.copyWith(
        mainGoal: 'Recomposición Corporal',
        weight: 70,
      );
      await app.saveProfile(recomp);
      expect(recomp.caloricAdjustment, -150);
      expect(recomp.proteinGoal, greaterThanOrEqualTo(130));
      expect(
        app.burnedCaloriesForDay(DateTime.now()),
        greaterThanOrEqualTo(320),
      );

      await app.saveFocusWorkspace(
        title: 'Estudio anatomía',
        note: 'Repasar manguito rotador y déficit calórico.',
      );
      await app.saveTrainingPreferences(
        discipline: 'Calistenia / Casa',
        weeklyDays: 4,
      );
      final targetRoutine = app.allRoutines.first;
      final today = DateTime.now();
      await app.scheduleRoutine(
        targetRoutine,
        weekdays: [today.weekday],
        time: '19:00',
      );
      expect(app.routineScheduledFor(today)?.name, targetRoutine.name);

      await app.addWorkoutRoutine(
        name: 'Custom V2',
        location: 'Gimnasio',
        warmupIds: ['Arm_Circles'],
        exerciseIds: ['Barbell_Squat'],
        cooldownIds: ['Hamstring_Stretch'],
        iconKey: 'bolt',
        scheduledWeekdays: [today.weekday],
        scheduledTime: '07:30',
      );
      final custom = app.customRoutines.first;
      await app.scheduleRoutine(custom, weekdays: [2, 4], time: '20:00');
      expect(app.customRoutines.first.scheduledWeekdays, [2, 4]);

      // Account isolation resets workspace notes & preferences cleanly.
      db.profiles[2] = UserProfile.defaults;
      app.bindUser(2);
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(app.focusTitle, isEmpty);
      expect(app.focusNote, isEmpty);
      expect(app.sportDiscipline, 'Fuerza y fitness');
      expect(app.weeklyTrainingDays, 3);

      // Switch back to user 1: persisted values reload from DB.
      app.bindUser(1);
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(app.focusTitle, 'Estudio anatomía');
      expect(app.focusNote, contains('manguito rotador'));
      expect(app.sportDiscipline, 'Calistenia / Casa');
      expect(app.weeklyTrainingDays, 4);

      app.dispose();
    },
  );
}

class _NullIdPhotoProvider extends AppProvider {
  _NullIdPhotoProvider() : super(db: _FakeDatabase());

  @override
  List<FoodLog> logsForDay(DateTime day) => [
    FoodLog(
      id: null,
      name: 'Ensalada sin id',
      calories: 250,
      protein: 10,
      carbs: 15,
      fat: 12,
      hasPhoto: true,
    ),
  ];
}

class _FakeDatabase extends DatabaseHelper {
  _FakeDatabase() : super.forTest();

  final profiles = <int, UserProfile>{};
  final profilePhotos = <int, Uint8List>{};
  final weights = <int, List<({DateTime date, double weight})>>{};
  final heights = <int, List<({DateTime date, double height})>>{};
  final foods = <int, List<({FoodLog log, Uint8List? photo})>>{1: [], 2: []};
  final water = <int, Map<int, int>>{};
  final habits = <int, List<Habit>>{};
  final habitLogs = <int, List<HabitLog>>{};
  final focusSessions = <int, List<FocusSession>>{};
  final routines = <int, List<WorkoutRoutine>>{};
  final settings = <String, String>{};
  final photoReads = <int, int>{};
  final holdFoodLogsForUser = <int, Future<void>>{};
  final holdProfileForUser = <int, Future<void>>{};
  Future<Map<String, Object?>?>? nextAuthenticateResult;
  bool throwOnUpdateName = false;
  int _nextFoodId = 1000;
  int _nextId = 2000;
  int _sessionUserId = 0;

  @override
  Future<UserProfile?> getProfile(int userId) async {
    await holdProfileForUser[userId];
    return profiles[userId];
  }

  @override
  Future<void> saveProfile(
    int userId,
    UserProfile profile, {
    bool logWeight = true,
    bool logHeight = false,
    DateTime? weightDate,
  }) async {
    profiles[userId] = profile;
    final now = weightDate ?? DateTime.now();
    if (logWeight) {
      (weights[userId] ??= []).add((date: now, weight: profile.weight));
    }
    if (logHeight) {
      (heights[userId] ??= []).add((
        date: DateTime.now(),
        height: profile.height,
      ));
    }
  }

  @override
  Future<Uint8List?> getProfilePhoto(int userId) async => profilePhotos[userId];

  @override
  Future<void> saveProfilePhoto(int userId, Uint8List? photo) async {
    if (photo != null && photo.length > DatabaseHelper.maxAvatarBytes) {
      throw ArgumentError('La imagen de perfil supera el tamaño permitido.');
    }
    if (photo == null) {
      profilePhotos.remove(userId);
    } else {
      profilePhotos[userId] = photo;
    }
  }

  @override
  Future<List<FoodLog>> getFoodLogs(
    int userId, {
    required int fromMs,
    int? untilMs,
  }) async {
    final hold = holdFoodLogsForUser[userId];
    if (hold != null) await hold;
    return (foods[userId] ?? const [])
        .map((entry) => entry.log)
        .where(
          (log) =>
              log.timestamp >= fromMs &&
              (untilMs == null || log.timestamp < untilMs),
        )
        .toList()
      ..sort((a, b) => b.timestamp.compareTo(a.timestamp));
  }

  @override
  Future<int> insertFoodLog(int userId, FoodLog log, {Uint8List? photo}) async {
    final id = ++_nextFoodId;
    (foods[userId] ??= []).add((log: log.copyWith(id: id), photo: photo));
    return id;
  }

  @override
  Future<Uint8List?> getFoodPhoto(int userId, int id) async {
    photoReads[id] = (photoReads[id] ?? 0) + 1;
    for (final entry
        in foods[userId] ?? const <({FoodLog log, Uint8List? photo})>[]) {
      if (entry.log.id == id) return entry.photo;
    }
    return null;
  }

  @override
  Future<int> deleteFoodLog(int userId, int id) async {
    foods[userId]?.removeWhere((entry) => entry.log.id == id);
    return 1;
  }

  @override
  Future<Set<int>> getArchivedActivityDays(int userId, int beforeMs) async => {
    for (final entry in foods[userId] ?? const [])
      if (entry.log.timestamp < beforeMs)
        AppProvider.dayKey(
          DateTime.fromMillisecondsSinceEpoch(entry.log.timestamp),
        ),
  };

  @override
  Future<Map<int, int>> getCaloriesByDay(
    int userId, {
    required int fromMs,
    int? untilMs,
  }) async {
    final out = <int, int>{};
    for (final log in await getFoodLogs(
      userId,
      fromMs: fromMs,
      untilMs: untilMs,
    )) {
      final day = AppProvider.dayKey(
        DateTime.fromMillisecondsSinceEpoch(log.timestamp),
      );
      out[day] = (out[day] ?? 0) + log.calories;
    }
    return out;
  }

  @override
  Future<Map<int, int>> getWaterByDay(
    int userId, {
    required int fromMs,
    int? untilMs,
  }) async => {
    for (final entry in (water[userId] ?? const <int, int>{}).entries)
      if (entry.key >= fromMs && (untilMs == null || entry.key < untilMs))
        entry.key: entry.value,
  };

  @override
  Future<void> addWater(int userId, int glasses, DateTime at) async {
    water
        .putIfAbsent(userId, () => {})
        .update(
          AppProvider.dayKey(at),
          (current) => current + glasses,
          ifAbsent: () => glasses,
        );
  }

  @override
  Future<List<({DateTime date, double weight})>> getWeightHistory(
    int userId, {
    int limit = 90,
  }) async => weights[userId] ?? const [];

  @override
  Future<List<({DateTime date, double height})>> getHeightHistory(
    int userId, {
    int limit = 90,
  }) async => heights[userId] ?? const [];

  @override
  Future<List<TrainingSet>> getTrainingSets(int userId) async => const [];

  @override
  Future<Map<String, Object?>?> authenticateUser(
    String email,
    String password,
  ) async {
    if (nextAuthenticateResult != null) return nextAuthenticateResult!;
    return null;
  }

  @override
  Future<String> createSession(int userId) async {
    _sessionUserId = userId;
    return 'tok-$_sessionUserId';
  }

  @override
  Future<void> clearSession() async {
    _sessionUserId = 0;
  }

  @override
  Future<void> updateUserName(int userId, String name) async {
    if (throwOnUpdateName) throw StateError('db write error');
  }

  @override
  Future<List<Habit>> getHabits(int userId) async => habits[userId] ?? const [];

  @override
  Future<int> insertHabit(int userId, Habit habit) async {
    final id = ++_nextId;
    (habits[userId] ??= []).add(
      Habit(
        id: id,
        title: habit.title,
        iconKey: habit.iconKey,
        colorValue: habit.colorValue,
        targetDaysPerWeek: habit.targetDaysPerWeek,
        createdAt: habit.createdAt,
        reminderTime: habit.reminderTime,
      ),
    );
    return id;
  }

  @override
  Future<void> updateHabitReminder(
    int userId,
    int habitId,
    String? reminderTime,
  ) async {
    final list = habits[userId];
    if (list == null) return;
    final idx = list.indexWhere((h) => h.id == habitId);
    if (idx >= 0) {
      list[idx] = list[idx].copyWith(reminderTime: reminderTime);
    }
  }

  @override
  Future<void> deleteHabit(int userId, int habitId) async {
    habits[userId]?.removeWhere((h) => h.id == habitId);
    habitLogs[userId]?.removeWhere((l) => l.habitId == habitId);
  }

  @override
  Future<List<HabitLog>> getHabitLogs(
    int userId, {
    required int fromDayKey,
  }) async => (habitLogs[userId] ?? const [])
      .where((l) => l.dayKey >= fromDayKey)
      .toList();

  @override
  Future<bool> toggleHabitLog(int userId, int habitId, int dayKey) async {
    final list = habitLogs[userId] ??= [];
    final idx = list.indexWhere(
      (l) => l.habitId == habitId && l.dayKey == dayKey,
    );
    if (idx >= 0) {
      list.removeAt(idx);
      return false;
    }
    list.add(
      HabitLog(
        habitId: habitId,
        dayKey: dayKey,
        completedAt: DateTime.now().millisecondsSinceEpoch,
      ),
    );
    return true;
  }

  @override
  Future<List<FocusSession>> getFocusSessions(
    int userId, {
    required int fromMs,
  }) async => (focusSessions[userId] ?? const [])
      .where((s) => s.completedAt >= fromMs)
      .toList();

  @override
  Future<int> insertFocusSession(int userId, FocusSession session) async {
    final id = ++_nextId;
    (focusSessions[userId] ??= []).insert(
      0,
      FocusSession(
        id: id,
        label: session.label,
        durationMinutes: session.durationMinutes,
        completedAt: session.completedAt,
        treeStage: session.treeStage,
      ),
    );
    return id;
  }

  @override
  Future<List<WorkoutRoutine>> getWorkoutRoutines(int userId) async =>
      routines[userId] ?? const [];

  @override
  Future<int> insertWorkoutRoutine(int userId, WorkoutRoutine routine) async {
    final id = ++_nextId;
    (routines[userId] ??= []).insert(0, routine.copyWith(id: id));
    return id;
  }

  @override
  Future<void> updateWorkoutRoutine(int userId, WorkoutRoutine routine) async {
    final list = routines[userId];
    if (list == null || routine.id == null) return;
    final idx = list.indexWhere((r) => r.id == routine.id);
    if (idx >= 0) list[idx] = routine;
  }

  @override
  Future<void> deleteWorkoutRoutine(int userId, int routineId) async {
    routines[userId]?.removeWhere((r) => r.id == routineId);
  }

  @override
  Future<String?> getAppSetting(String key) async => settings[key];

  @override
  Future<void> setAppSetting(String key, String value) async {
    settings[key] = value;
  }
}
