import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:helpy_flutter/database/database_helper.dart';
import 'package:helpy_flutter/models/training_set.dart';
import 'package:helpy_flutter/models/user_profile.dart';
import 'package:helpy_flutter/providers/app_provider.dart';
import 'package:helpy_flutter/providers/auth_provider.dart';
import 'package:helpy_flutter/screens/exercise_library.dart';
import 'package:helpy_flutter/screens/profile_screen.dart';
import 'package:helpy_flutter/screens/workout_screen.dart';
import 'package:helpy_flutter/services/health_service.dart';
import 'package:helpy_flutter/theme/app_theme.dart';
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
  _FakeAppProvider({UserProfile? initialProfile})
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
  final savedSets = <TrainingSet>[];

  @override
  UserProfile get profile => _profile;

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
