import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:helpy_flutter/database/database_helper.dart';
import 'package:helpy_flutter/models/training_set.dart';
import 'package:helpy_flutter/models/user_profile.dart';
import 'package:helpy_flutter/models/workout_routine.dart';
import 'package:helpy_flutter/providers/app_provider.dart';
import 'package:helpy_flutter/providers/auth_provider.dart';
import 'package:helpy_flutter/screens/create_routine_screen.dart';
import 'package:helpy_flutter/screens/exercise_library.dart';
import 'package:helpy_flutter/screens/home_screen.dart';
import 'package:helpy_flutter/screens/profile_screen.dart';
import 'package:helpy_flutter/screens/search_screen.dart';
import 'package:helpy_flutter/screens/workout_screen.dart';
import 'package:helpy_flutter/services/health_service.dart';
import 'package:helpy_flutter/theme/app_theme.dart';
import 'package:helpy_flutter/widgets/common_widgets.dart';
import 'package:helpy_flutter/widgets/food_image.dart';
import 'package:helpy_flutter/widgets/muscle_map.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Build 4020 — Auth resilience', () {
    test(
      'preserves local SQLite session on bad_jwt / invalid_jwt 401',
      () async {
        final db = _FakeAuthDb(
          activeSession: {
            'user_id': 11,
            'name': 'Helpy Resilient',
            'email': 'resilient@example.invalid',
            'supabase_id': '00000000-0000-4000-8000-000000000011',
            'created_at': 1700000000000,
          },
        );
        final fakeJwt = _buildJwt(
          exp:
              DateTime.now()
                  .add(const Duration(hours: 1))
                  .millisecondsSinceEpoch ~/
              1000,
        );
        final client = SupabaseClient(
          'https://example.invalid',
          'test-publishable-key',
          authOptions: AuthClientOptions(pkceAsyncStorage: _MemPkceStorage()),
          httpClient: MockClient((request) async {
            if (request.url.path == '/auth/v1/user') {
              return http.Response(
                jsonEncode({'code': 'bad_jwt', 'msg': 'invalid JWT'}),
                401,
                headers: {'Content-Type': 'application/json'},
              );
            }
            return http.Response('{}', 200);
          }),
        );
        await client.auth.setInitialSession(
          jsonEncode({
            'access_token': fakeJwt,
            'token_type': 'bearer',
            'expires_in': 3600,
            'refresh_token': 'refresh-123',
            'user': {
              'id': '00000000-0000-4000-8000-000000000011',
              'aud': 'authenticated',
              'email': 'resilient@example.invalid',
              'created_at': '2026-12-01T00:00:00.000Z',
            },
          }),
        );
        final auth = AuthProvider(db: db, cloud: client);
        addTearDown(() async {
          auth.dispose();
          await client.dispose();
        });

        await auth.checkSession();
        expect(auth.isLoggedIn, isTrue);
        expect(db.clearSessionCalls, 0);
      },
    );

    test(
      'revokes session only on explicit user_not_found / user_banned',
      () async {
        final db = _FakeAuthDb(
          activeSession: {
            'user_id': 12,
            'name': 'Helpy Revoked',
            'email': 'revoked@example.invalid',
            'supabase_id': '00000000-0000-4000-8000-000000000012',
            'created_at': 1700000000000,
          },
        );
        final fakeJwt = _buildJwt(
          exp:
              DateTime.now()
                  .add(const Duration(hours: 1))
                  .millisecondsSinceEpoch ~/
              1000,
        );
        final client = SupabaseClient(
          'https://example.invalid',
          'test-publishable-key',
          authOptions: AuthClientOptions(pkceAsyncStorage: _MemPkceStorage()),
          httpClient: MockClient((request) async {
            if (request.url.path == '/auth/v1/user') {
              return http.Response(
                jsonEncode({
                  'error_code': 'user_banned',
                  'code': 403,
                  'msg': 'User is banned',
                }),
                403,
                headers: {'Content-Type': 'application/json'},
              );
            }
            return http.Response('{}', 200);
          }),
        );
        await client.auth.setInitialSession(
          jsonEncode({
            'access_token': fakeJwt,
            'token_type': 'bearer',
            'expires_in': 3600,
            'expires_at':
                DateTime.now()
                    .add(const Duration(hours: 1))
                    .millisecondsSinceEpoch ~/
                1000,
            'refresh_token': 'refresh-456',
            'user': {
              'id': '00000000-0000-4000-8000-000000000012',
              'aud': 'authenticated',
              'email': 'revoked@example.invalid',
              'created_at': '2026-12-01T00:00:00.000Z',
            },
          }),
        );
        final auth = AuthProvider(db: db, cloud: client);
        addTearDown(() async {
          auth.dispose();
          await client.dispose();
        });

        await auth.checkSession();
        expect(auth.isLoggedIn, isFalse);
        expect(db.clearSessionCalls, 1);
      },
    );
  });

  group('Build 4020 — Water 200 ml & StepsReading.distanceKm', () {
    test('constants and distance conversion are accurate', () {
      expect(AppProvider.waterStepMl, 200);
      expect(AppProvider.waterGoalMl, 2000);
      expect(AppProvider.waterGoal, 10);

      const reading = StepsReading(StepsStatus.ok, 6500, 240, 1200, 4850);
      expect(reading.distanceMeters, 4850);
      expect(reading.distanceKm, closeTo(4.85, 0.0001));
    });
  });

  group('Build 4020 — Catalog uniqueness', () {
    test('exercises has >= 620 unique IDs without duplicates', () {
      expect(exercises.length, greaterThanOrEqualTo(620));
      final ids = exercises.map((e) => e.id).toList();
      expect(ids.toSet().length, ids.length);
    });
  });

  group('Build 4020 — ExerciseLibrary redesign', () {
    testWidgets(
      'shows clean title without count, removes legacy chips & splits primary/secondary',
      (tester) async {
        final app = _FakeAppProvider();
        await tester.pumpWidget(
          ChangeNotifierProvider<AppProvider>.value(
            value: app,
            child: MaterialApp(
              theme: AppTheme.light,
              home: const ExerciseLibrary(muscles: {Muscle.triceps}),
            ),
          ),
        );
        await tester.pump();

        expect(find.text('Incl. secundarios'), findsNothing);
        expect(find.text('Ver todos'), findsNothing);
        expect(find.textContaining('Principales ·'), findsOneWidget);
        await tester.scrollUntilVisible(
          find.textContaining('Trabajo secundario ·'),
          300,
          scrollable: find.byType(Scrollable).last,
        );
        expect(find.textContaining('Trabajo secundario ·'), findsOneWidget);

        await tester.pumpWidget(
          ChangeNotifierProvider<AppProvider>.value(
            value: app,
            child: MaterialApp(
              theme: AppTheme.light,
              home: const ExerciseLibrary(key: ValueKey('all-exercises')),
            ),
          ),
        );
        await tester.pump();
        expect(find.text('Biblioteca de ejercicios'), findsOneWidget);
        expect(find.textContaining('Biblioteca ('), findsNothing);
      },
    );
  });

  group('Build 4020 — WorkoutScreen quick-log & GuidedWorkoutScreen', () {
    testWidgets('saves multi-page routine using defaults without null crash', (
      tester,
    ) async {
      final app = _FakeAppProvider();
      final ex1 = exercises.firstWhere((e) => !e.isTimed && !e.usesBodyweight);
      final ex2 = exercises.firstWhere(
        (e) => e.id != ex1.id && !e.isTimed && !e.usesBodyweight,
      );

      await tester.pumpWidget(
        ChangeNotifierProvider<AppProvider>.value(
          value: app,
          child: MaterialApp(
            theme: AppTheme.light,
            home: WorkoutScreen(
              routineName: 'Prueba Fuerza',
              initialExercises: [ex1, ex2],
              defaultSets: 2,
              defaultReps: 10,
              defaultLoadKg: 25,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Serie 1'), findsOneWidget);
      expect(find.text('Serie 2'), findsOneWidget);

      await tester.tap(find.text('Guardar sesión'));
      await tester.pumpAndSettle();

      expect(app.savedSets.length, 4);
      expect(app.savedSets.every((s) => s.reps == 10 && s.load == 25), isTrue);
    });

    testWidgets(
      'GuidedWorkoutScreen triggers 10s Prepárate between warmups and Editar sesión recalculates summary',
      (tester) async {
        final app = _FakeAppProvider();
        final w1 = exercises[0];
        final w2 = exercises[1];
        final mainEx = exercises.firstWhere(
          (e) => !e.isTimed && !e.usesBodyweight,
        );
        final c1 = exercises[2];

        await tester.pumpWidget(
          ChangeNotifierProvider<AppProvider>.value(
            value: app,
            child: MaterialApp(
              theme: AppTheme.light,
              home: GuidedWorkoutScreen(
                routineName: 'Rutina Guiada',
                warmupExercises: [w1, w2],
                exercises: [mainEx],
                cooldownExercises: [c1],
                targetSets: 1,
                targetReps: 8,
                defaultLoadKg: 20,
                restSeconds: 60,
                showCountdown: false,
              ),
            ),
          ),
        );
        await tester.pump();

        // Advance from warmup 1 -> expects 10s Prepárate before warmup 2
        await tester.tap(find.text('Siguiente paso'));
        await tester.pump();
        expect(find.text('Prepárate'), findsOneWidget);
        expect(find.text('10'), findsOneWidget);
        expect(find.textContaining('Calentamiento · 2/2'), findsOneWidget);

        // Start warmup 2 -> skip warmup -> expects 10s Prepárate before main exercise
        await tester.tap(find.text('Empezar ahora'));
        await tester.pump();
        await tester.tap(find.byTooltip('Saltar calentamiento'));
        await tester.pump();
        expect(find.text('Prepárate'), findsOneWidget);
        expect(find.textContaining('Serie 1/1'), findsOneWidget);

        // Enter main exercise and complete set -> expects transition rest to cooldown
        await tester.tap(find.text('Empezar ahora'));
        await tester.pump();
        expect(find.text('8 reps'), findsOneWidget);
        await tester.tap(find.text('Completar serie'));
        await tester.pump();
        expect(find.text('Transición a estiramiento'), findsOneWidget);
        expect(find.text('Empezar estiramiento'), findsOneWidget);

        // Skip to cooldown -> finish to summary
        await tester.tap(find.text('Empezar estiramiento'));
        await tester.pump();
        await tester.tap(find.byTooltip('Saltar estiramiento'));
        await tester.pump();
        expect(find.text('Resumen de la rutina'), findsOneWidget);
        await tester.scrollUntilVisible(
          find.text('Editar sesión'),
          160,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.text('Editar sesión'), findsOneWidget);

        // Open Editar sesión sheet and save changes
        await tester.tap(find.text('Editar sesión'));
        await tester.pumpAndSettle();
        expect(find.text('Descartar ediciones'), findsOneWidget);
        expect(find.text('Guardar cambios'), findsOneWidget);
        await tester.tap(find.text('Guardar cambios'));
        await tester.pumpAndSettle();
        expect(find.text('Editar sesión'), findsOneWidget);
        expect(find.text('Guardar y salir'), findsOneWidget);
      },
    );
  });

  group('Build 4020 — ProfileScreen teen rings & Datos personales', () {
    testWidgets(
      'shows Plan joven saludable rings and Datos personales section',
      (tester) async {
        final app = _FakeAppProvider(
          initialProfile: const UserProfile(
            age: 16,
            weight: 60,
            height: 168,
            sex: 'M',
            mainGoal: 'Mantener Peso',
            activityLevel: 'Moderadamente Activo',
          ),
        );
        final auth = AuthProvider(db: _FakeAuthDb());
        addTearDown(auth.dispose);

        await tester.pumpWidget(
          MultiProvider(
            providers: [
              ChangeNotifierProvider<AppProvider>.value(value: app),
              ChangeNotifierProvider<AuthProvider>.value(value: auth),
            ],
            child: MaterialApp(
              theme: AppTheme.light,
              home: const Scaffold(body: ProfileScreen()),
            ),
          ),
        );
        await tester.pump();

        expect(find.text('Plan joven saludable'), findsOneWidget);
        expect(find.text('Editar'), findsOneWidget);
        await tester.scrollUntilVisible(
          find.text('Datos personales'),
          220,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.text('Datos personales'), findsOneWidget);
        expect(find.text('Datos biológicos'), findsNothing);
      },
    );
  });

  group('Build 4021 — Fluidity, icons, Health Connect, atlas, series & profile', () {
    test('las comidas conocidas tienen foto y las desconocidas no', () async {
      TestWidgetsFlutterBinding.ensureInitialized();
      await FoodPhotos.load();
      for (final name in ['Huevo duro', 'Pan francés', 'Palta (aguacate)']) {
        expect(FoodPhotos.find(name: name), isNotNull, reason: name);
      }
      expect(FoodPhotos.find(name: 'Producto genérico XYZ'), isNull);
    });

    testWidgets('SearchScreen does not wrap food rows in GroupedSurface', (
      tester,
    ) async {
      final app = _FakeAppProvider();
      addTearDown(app.dispose);
      await tester.pumpWidget(
        ChangeNotifierProvider<AppProvider>.value(
          value: app,
          child: MaterialApp(
            theme: AppTheme.light,
            home: Scaffold(body: SearchScreen(day: DateTime(2026, 12, 21))),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 250));
      expect(find.byType(GroupedSurface), findsNothing);
    });

    test('waterMlForDay prevents cross-day leaks and obeys sync toggle', () {
      final today = DateTime.now();
      final yesterday = today.subtract(const Duration(days: 1));
      final app = _FakeAppProvider(
        initialProfile: UserProfile.defaults.copyWith(
          syncWaterWithHealth: true,
        ),
        stepsOverride: const StepsReading(
          StepsStatus.ok,
          3000,
          120,
          800,
          2100,
          true,
        ),
      );
      addTearDown(app.dispose);
      expect(app.isHealthWaterAutoSynced, isTrue);
      expect(app.waterMlForDay(today), 800);
      expect(app.waterMlForDay(yesterday), 0);

      final manual = _FakeAppProvider(
        initialProfile: UserProfile.defaults.copyWith(
          syncWaterWithHealth: false,
        ),
        stepsOverride: const StepsReading(
          StepsStatus.ok,
          3000,
          120,
          800,
          2100,
          true,
        ),
      );
      addTearDown(manual.dispose);
      expect(manual.isHealthWaterAutoSynced, isFalse);
      expect(manual.waterMlForDay(today), 0);
    });

    testWidgets(
      'HomeScreen hides water +/- buttons when auto-synced and shows them when off',
      (tester) async {
        final today = DateTime.now();
        final syncedApp = _FakeAppProvider(
          initialProfile: UserProfile.defaults.copyWith(
            syncWaterWithHealth: true,
          ),
          stepsOverride: const StepsReading(
            StepsStatus.ok,
            4200,
            150,
            800,
            3000,
            true,
          ),
        );
        addTearDown(syncedApp.dispose);
        await tester.pumpWidget(
          ChangeNotifierProvider<AppProvider>.value(
            value: syncedApp,
            child: MaterialApp(
              theme: AppTheme.light,
              home: Scaffold(
                body: HomeScreen(
                  day: today,
                  today: today,
                  onDateChanged: (_) {},
                ),
              ),
            ),
          ),
        );
        await tester.pump();
        await tester.scrollUntilVisible(
          find.text('Agua'),
          250,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.byTooltip('Agregar vaso'), findsNothing);
        expect(find.byTooltip('Quitar vaso'), findsNothing);
        expect(find.text('800 ml'), findsOneWidget);

        final manualApp = _FakeAppProvider(
          initialProfile: UserProfile.defaults.copyWith(
            syncWaterWithHealth: false,
          ),
          stepsOverride: const StepsReading(
            StepsStatus.ok,
            4200,
            150,
            800,
            3000,
            true,
          ),
        );
        addTearDown(manualApp.dispose);
        await tester.pumpWidget(
          ChangeNotifierProvider<AppProvider>.value(
            value: manualApp,
            child: MaterialApp(
              key: UniqueKey(),
              theme: AppTheme.light,
              home: Scaffold(
                body: HomeScreen(
                  day: today,
                  today: today,
                  onDateChanged: (_) {},
                ),
              ),
            ),
          ),
        );
        await tester.pump();
        await tester.scrollUntilVisible(
          find.text('Agua'),
          250,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.byTooltip('Agregar vaso'), findsOneWidget);
        expect(find.byTooltip('Quitar vaso'), findsOneWidget);
      },
    );

    test(
      'female anatomy atlas loads and has distinct feminine head/hair paths',
      () async {
        final femaleAtlas = await AnatomyAtlas.load(sex: 'F');
        expect(femaleAtlas.front.muscles, contains(Muscle.chest));
        expect(femaleAtlas.back.muscles, contains(Muscle.glutes));

        final maleJson =
            jsonDecode(await rootBundle.loadString('assets/anatomy/atlas.json'))
                as Map<String, dynamic>;
        final femaleJson =
            jsonDecode(
                  await rootBundle.loadString(
                    'assets/anatomy/atlas_female.json',
                  ),
                )
                as Map<String, dynamic>;
        for (final side in const ['front', 'back']) {
          final mZones = (maleJson[side]['zones'] as Map<String, dynamic>);
          final fZones = (femaleJson[side]['zones'] as Map<String, dynamic>);
          expect((fZones['head'] as List).isNotEmpty, isTrue);
          expect((fZones['hair'] as List).isNotEmpty, isTrue);
          expect(fZones['head'], isNot(equals(mZones['head'])));
          expect(fZones['hair'], isNot(equals(mZones['hair'])));
        }
      },
    );

    test(
      'WorkoutRoutine persists seriesGroups, warmupSeconds and cooldownSeconds',
      () {
        const routine = WorkoutRoutine(
          id: 7,
          name: 'Fuerza Series',
          location: 'Gimnasio',
          exerciseIds: ['Pushups'],
          warmupIds: ['Arm_Circles'],
          cooldownIds: ['Childs_Pose'],
          warmupSeconds: {'Arm_Circles': 55},
          cooldownSeconds: {'Childs_Pose': 45},
          seriesGroups: [
            RoutineSeriesGroup(
              repeatCount: 2,
              exercises: [
                RoutineExerciseSpec(exerciseId: 'Pushups', sets: 2, reps: 12),
              ],
            ),
          ],
          createdAt: 1700000000000,
        );
        final row = routine.toRow(1);
        final restored = WorkoutRoutine.fromRow({...row, 'id': 7});
        expect(restored.warmupSeconds['Arm_Circles'], 55);
        expect(restored.cooldownSeconds['Childs_Pose'], 45);
        expect(restored.seriesGroups.length, 1);
        expect(restored.seriesGroups.first.repeatCount, 2);
        expect(
          restored.seriesGroups.first.exercises.first.exerciseId,
          'Pushups',
        );
      },
    );

    testWidgets(
      'CreateRoutineScreen shows Serie 1 builder without Quitar fase text',
      (tester) async {
        final app = _FakeAppProvider();
        addTearDown(app.dispose);
        await tester.pumpWidget(
          ChangeNotifierProvider<AppProvider>.value(
            value: app,
            child: MaterialApp(
              theme: AppTheme.light,
              home: const CreateRoutineScreen(),
            ),
          ),
        );
        await tester.pump();
        await tester.scrollUntilVisible(
          find.text('Serie 1'),
          250,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.text('Serie 1'), findsOneWidget);
        expect(find.text('×3'), findsOneWidget);
        expect(find.text('Añadir serie'), findsOneWidget);
        expect(find.text('Quitar fase'), findsNothing);
      },
    );

    testWidgets(
      'GuidedWorkoutScreen confirms back on summary and omits Añadir serie in Editar sesión',
      (tester) async {
        final app = _FakeAppProvider();
        addTearDown(app.dispose);
        final ex = exerciseById['Pushups'] ?? exercises.first;
        await tester.pumpWidget(
          ChangeNotifierProvider<AppProvider>.value(
            value: app,
            child: MaterialApp(
              theme: AppTheme.light,
              home: GuidedWorkoutScreen(
                routineName: 'Test Rutina',
                exercises: [ex],
                targetSets: 1,
                targetReps: 10,
                showCountdown: false,
                resumeSnapshot: MinimizedGuidedWorkout(
                  routineName: 'Test Rutina',
                  exercises: [ex],
                  warmupExercises: const [],
                  cooldownExercises: const [],
                  exerciseSpecs: const [],
                  targetSets: 1,
                  targetReps: 10,
                  defaultLoadKg: 0,
                  restSeconds: 60,
                  stage: GuidedStage.summary,
                  countdownValue: 0,
                  phaseIndex: 0,
                  exerciseIndex: 0,
                  setIndex: 1,
                  secondsLeft: 0,
                  totalStageSeconds: 0,
                  exerciseSeconds: 0,
                  targetExerciseSeconds: 0,
                  paused: false,
                  loadKg: 0,
                  reps: 10,
                  started: DateTime.now().subtract(const Duration(minutes: 5)),
                  loggedSets: [
                    LoggedSetDraft(
                      exercise: ex,
                      loadKg: 0,
                      reps: 10,
                      date: DateTime.now(),
                      sessionId: 1,
                      roundIndex: 1,
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
        await tester.pump();
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        expect(find.text('¿Descartar la sesión?'), findsOneWidget);
        await tester.tap(find.text('Cancelar'));
        await tester.pumpAndSettle();

        await tester.scrollUntilVisible(
          find.text('Editar sesión'),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.tap(find.text('Editar sesión'));
        await tester.pumpAndSettle();
        expect(find.text('Añadir serie'), findsNothing);
        expect(find.text('Serie 1'), findsOneWidget);
      },
    );

    testWidgets(
      'ProfileScreen separates Datos personales and removes jargon in nutrition modal',
      (tester) async {
        final app = _FakeAppProvider();
        final auth = AuthProvider(db: _FakeAuthDb());
        addTearDown(() {
          app.dispose();
          auth.dispose();
        });
        await tester.pumpWidget(
          MultiProvider(
            providers: [
              ChangeNotifierProvider<AppProvider>.value(value: app),
              ChangeNotifierProvider<AuthProvider>.value(value: auth),
            ],
            child: MaterialApp(
              theme: AppTheme.light,
              home: const Scaffold(body: ProfileScreen()),
            ),
          ),
        );
        await tester.pump();
        await tester.scrollUntilVisible(
          find.text('Objetivo principal'),
          250,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.text('Edad'), findsOneWidget);
        expect(find.text('Estatura'), findsOneWidget);
        expect(find.text('Actividad diaria'), findsOneWidget);
        expect(find.text('Objetivo principal'), findsOneWidget);

        await tester.scrollUntilVisible(
          find.text('Editar'),
          -250,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.tap(find.text('Editar'));
        await tester.pumpAndSettle();
        expect(find.textContaining('Mifflin'), findsNothing);
        expect(find.textContaining('BMR'), findsNothing);
        expect(find.textContaining('TDEE'), findsNothing);
        expect(find.textContaining('ISSN'), findsNothing);
      },
    );
  });
}

String _buildJwt({required int exp}) {
  String encode(String raw) =>
      base64Url.encode(utf8.encode(raw)).replaceAll('=', '');
  final header = encode('{"alg":"HS256","typ":"JWT"}');
  final payload = encode('{"sub":"u","exp":$exp}');
  return '$header.$payload.sig';
}

class _MemPkceStorage extends GotrueAsyncStorage {
  final _map = <String, String>{};
  @override
  Future<String?> getItem({required String key}) async => _map[key];
  @override
  Future<void> removeItem({required String key}) async => _map.remove(key);
  @override
  Future<void> setItem({required String key, required String value}) async =>
      _map[key] = value;
}

class _FakeAuthDb extends DatabaseHelper {
  _FakeAuthDb({this.activeSession}) : super.forTest();
  Map<String, Object?>? activeSession;
  int clearSessionCalls = 0;

  @override
  Future<Map<String, Object?>?> getActiveSession() async => activeSession;

  @override
  Future<void> clearSession() async {
    clearSessionCalls++;
    activeSession = null;
  }
}

class _FakeAppProvider extends AppProvider {
  _FakeAppProvider({UserProfile? initialProfile, this._stepsOverride})
    : _profile =
          initialProfile ??
          const UserProfile(
            age: 26,
            weight: 74,
            height: 176,
            sex: 'M',
            mainGoal: 'Mantener Peso',
            activityLevel: 'Moderadamente Activo',
          ),
      super(db: DatabaseHelper.forTest());

  UserProfile _profile;
  final StepsReading? _stepsOverride;
  final savedSets = <TrainingSet>[];

  @override
  UserProfile get profile => _profile;

  @override
  StepsReading get steps => _stepsOverride ?? super.steps;

  @override
  Future<void> saveProfile(UserProfile profile, {DateTime? weightDate}) async {
    _profile = profile;
    notifyListeners();
  }

  @override
  Future<void> addTrainingSession(List<TrainingSet> sets) async {
    savedSets.addAll(sets);
    notifyListeners();
  }
}
