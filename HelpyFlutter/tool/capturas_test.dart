// Capturas de las pantallas con datos de ejemplo, sin teléfono ni emulador.
//
//   NO_PROXY=localhost,127.0.0.1 flutter test --no-pub tool/capturas_test.dart
//
// Variables opcionales: CAPTURAS_DIR (carpeta de salida, build/capturas por
// defecto), CAPTURAS (nombres separados por coma, por ejemplo "inicio,perfil") y
// CAPTURAS_TAM (ancho x alto @ escala de letra, por ejemplo "320x640@1.45").
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:helpy_flutter/models/focus_session.dart';
import 'package:helpy_flutter/models/food_log.dart';
import 'package:helpy_flutter/models/habit.dart';
import 'package:helpy_flutter/models/training_set.dart';
import 'package:helpy_flutter/models/user_profile.dart';
import 'package:helpy_flutter/models/workout_routine.dart';
import 'package:helpy_flutter/providers/app_provider.dart';
import 'package:helpy_flutter/providers/auth_provider.dart';
import 'package:helpy_flutter/screens/backup_screen.dart';
import 'package:helpy_flutter/screens/create_routine_screen.dart';
import 'package:helpy_flutter/screens/email_code_screen.dart';
import 'package:helpy_flutter/screens/exercise_library.dart';
import 'package:helpy_flutter/screens/habit_detail_screen.dart';
import 'package:helpy_flutter/screens/food_editor.dart';
import 'package:helpy_flutter/screens/login_screen.dart';
import 'package:helpy_flutter/screens/main_shell.dart';
import 'package:helpy_flutter/screens/onboarding_screen.dart';
import 'package:helpy_flutter/screens/progress_screen.dart';
import 'package:helpy_flutter/screens/register_screen.dart';
import 'package:helpy_flutter/screens/search_screen.dart';
import 'package:helpy_flutter/screens/welcome_screen.dart';
import 'package:helpy_flutter/screens/workout_screen.dart';
import 'package:helpy_flutter/services/cloud_backup.dart';
import 'package:helpy_flutter/services/food_rag_engine.dart';
import 'package:helpy_flutter/services/food_search_service.dart';
import 'package:helpy_flutter/services/health_service.dart';
import 'package:helpy_flutter/theme/app_theme.dart';
import 'package:helpy_flutter/widgets/muscle_map.dart';
import 'package:provider/provider.dart';

typedef _Shot = ({
  String name,
  Widget home,
  bool empty,
  Future<void> Function(WidgetTester tester)? act,
});

final _frame = GlobalKey();
final _now = DateTime.now();

Future<void> _tapText(WidgetTester t, String text) async {
  await t.ensureVisible(find.text(text).first);
  await t.pump();
  await t.tap(find.text(text).first);
}

Future<void> _tab(WidgetTester t, String label) => t.tap(find.text(label).last);

Future<void> _scroll(WidgetTester t, double dy) =>
    t.drag(find.byType(Scrollable).hitTestable().first, Offset(0, -dy));

/// Avanza el alta hasta [step]; 11 es el plan terminado.
Future<void> _onboardingTo(WidgetTester t, int step) async {
  for (var i = 0; i < step; i++) {
    if (i == 0) await _tapText(t, 'Masculino');
    if (i == 4) await _tapText(t, 'Bajar grasa corporal');
    await t.pump(const Duration(milliseconds: 300));
    final next = switch (i) {
      9 => 'Ahora no',
      10 => 'Crear mi plan',
      _ => 'Continuar',
    };
    await t.tap(find.text(next));
    await t.pump(const Duration(milliseconds: 1000));
  }
  if (step == 11) {
    for (var i = 0; i < 12; i++) {
      await t.pump(const Duration(milliseconds: 330));
    }
  } else if (step == 0) {
    await _tapText(t, 'Femenino');
  }
}

final List<_Shot> _shots = [
  (name: 'inicio', home: const MainShell(), empty: false, act: null),
  (name: 'inicio-vacio', home: const MainShell(), empty: true, act: null),
  (
    name: 'inicio-abajo',
    home: const MainShell(),
    empty: false,
    act: (t) => _scroll(t, 620),
  ),
  (
    name: 'comida',
    home: const MainShell(),
    empty: false,
    act: (t) => _tapText(t, 'Lomo saltado'),
  ),
  (
    name: 'habitos',
    home: const MainShell(),
    empty: false,
    act: (t) => _tab(t, 'Hábitos'),
  ),
  (
    name: 'entreno',
    home: const MainShell(),
    empty: false,
    act: (t) => _tab(t, 'Entreno'),
  ),
  (
    name: 'perfil',
    home: const MainShell(),
    empty: false,
    act: (t) => _tab(t, 'Perfil'),
  ),
  for (final (i, dy) in const [700.0, 1400.0, 2200.0].indexed)
    (
      name: 'perfil-${i + 2}',
      home: const MainShell(),
      empty: false,
      act: (t) async {
        await _tab(t, 'Perfil');
        await t.pump(const Duration(milliseconds: 600));
        await _scroll(t, dy);
      },
    ),
  for (final (name, row) in const [
    ('perfil-meta', 'Editar'),
    ('perfil-peso', 'Registrar peso'),
    ('perfil-edad', 'Edad'),
    ('perfil-objetivo', 'Objetivo principal'),
    ('perfil-salud', 'Health Connect'),
    ('perfil-pasos', 'Meta de pasos'),
    ('perfil-acerca', 'Acerca de Helpy'),
  ])
    (
      name: name,
      home: const MainShell(),
      empty: false,
      act: (t) async {
        await _tab(t, 'Perfil');
        await t.pump(const Duration(milliseconds: 600));
        await t.scrollUntilVisible(
          find.text(row),
          180,
          scrollable: find.byType(Scrollable).hitTestable().first,
        );
        await _tapText(t, row);
      },
    ),
  for (final (name, tab, tooltip) in const [
    ('calendario', 'Diario', 'Elegir fecha'),
    ('habito-nuevo', 'Hábitos', 'Agregar hábito'),
    ('entreno-opciones', 'Entreno', 'Opciones y rutinas'),
  ])
    (
      name: name,
      home: const MainShell(),
      empty: false,
      act: (t) async {
        await _tab(t, tab);
        await t.pump(const Duration(milliseconds: 600));
        await t.tap(find.byTooltip(tooltip).hitTestable().first);
      },
    ),
  (
    name: 'habitos-vacio',
    home: const MainShell(),
    empty: true,
    act: (t) => _tab(t, 'Hábitos'),
  ),
  (
    name: 'habitos-abajo',
    home: const MainShell(),
    empty: false,
    act: (t) async {
      await _tab(t, 'Hábitos');
      await t.pump(const Duration(milliseconds: 600));
      await _scroll(t, 700);
    },
  ),
  (
    name: 'habito-detalle',
    home: const HabitDetailScreen(habitId: 1),
    empty: false,
    act: null,
  ),
  (
    name: 'habito-editar',
    home: const HabitDetailScreen(habitId: 4),
    empty: false,
    act: (t) async {
      await t.tap(find.byTooltip('Editar hábito'));
      await t.pump(const Duration(milliseconds: 600));
      await t.pump(const Duration(milliseconds: 600));
      await t.tap(find.byTooltip('Cambiar icono y color').hitTestable());
    },
  ),
  for (final (i, dy) in const [700.0, 1500.0].indexed)
    (
      name: 'entreno-${i + 2}',
      home: const MainShell(),
      empty: false,
      act: (t) async {
        await _tab(t, 'Entreno');
        await t.pump(const Duration(milliseconds: 600));
        await _scroll(t, dy);
      },
    ),
  (
    name: 'entreno-empezar',
    home: const MainShell(),
    empty: false,
    act: (t) async {
      await _tab(t, 'Entreno');
      await t.pump(const Duration(milliseconds: 600));
      await t.tap(find.text('Empezar sesión').hitTestable());
    },
  ),
  for (final (name, open) in <(String, Future<void> Function(WidgetTester))>[
    ('entreno-plantillas', (t) => _tapText(t, 'Plantillas')),
    (
      'entreno-previa',
      (t) => t.tap(find.byTooltip('Vista previa').hitTestable().first),
    ),
  ])
    (
      name: name,
      home: const MainShell(),
      empty: false,
      act: (t) async {
        await _tab(t, 'Entreno');
        await t.pump(const Duration(milliseconds: 600));
        await t.tap(find.text('Empezar sesión').hitTestable());
        for (var i = 0; i < 4; i++) {
          await t.pump(const Duration(milliseconds: 300));
        }
        await open(t);
      },
    ),
  (
    name: 'entreno-programar',
    home: const MainShell(),
    empty: false,
    act: (t) async {
      await _tab(t, 'Entreno');
      await t.pump(const Duration(milliseconds: 600));
      for (var i = 0; i < 8 && find.text('Iniciar').evaluate().isEmpty; i++) {
        await _scroll(t, 400);
        await t.pump(const Duration(milliseconds: 300));
      }
      await _tapText(t, 'Iniciar');
      for (var i = 0; i < 4; i++) {
        await t.pump(const Duration(milliseconds: 300));
      }
      await _tapText(t, 'Programar horario');
    },
  ),
  (
    name: 'sesion',
    home: GuidedWorkoutScreen(
      routineName: 'Pecho y espalda',
      exercises: exerciseById.values.take(3).toList(),
      showCountdown: false,
    ),
    empty: false,
    act: null,
  ),
  for (final (name, steps) in const [('sesion-serie', 3), ('sesion-pausa', 4)])
    (
      name: name,
      home: GuidedWorkoutScreen(
        routineName: 'Pecho y espalda',
        exercises: exerciseById.values.take(3).toList(),
        showCountdown: false,
      ),
      empty: false,
      act: (t) async {
        for (var i = 0; i < steps; i++) {
          final next = i < 3 ? 'Siguiente paso' : 'Serie lista';
          if (find.text(next).evaluate().isEmpty) break;
          await t.tap(find.text(next));
          for (var j = 0; j < 4; j++) {
            await t.pump(const Duration(milliseconds: 300));
          }
        }
      },
    ),
  (
    name: 'mapa',
    home: const MainShell(),
    empty: false,
    act: (t) async {
      await _tab(t, 'Entreno');
      await t.pump(const Duration(milliseconds: 600));
      await _tapText(t, 'Mapa muscular y recuperación');
    },
  ),
  (
    name: 'ejercicio',
    home: const ExerciseLibrary(),
    empty: false,
    act: (t) => _tapText(t, 'Press de banca'),
  ),
  (
    name: 'sesion-libre',
    home: WorkoutScreen(initialExercises: exerciseById.values.take(2).toList()),
    empty: false,
    act: null,
  ),
  (name: 'rutina', home: const CreateRoutineScreen(), empty: false, act: null),
  (name: 'progreso', home: const ProgressScreen(), empty: false, act: null),
  (
    name: 'progreso-meses',
    home: const ProgressScreen(),
    empty: false,
    act: (t) => _tapText(t, '3 meses'),
  ),
  (
    name: 'progreso-abajo',
    home: const ProgressScreen(),
    empty: false,
    act: (t) => _scroll(t, 900),
  ),
  (
    name: 'buscar',
    home: SearchScreen(day: DateTime.now()),
    empty: false,
    act: null,
  ),
  for (final (name, query) in const [
    ('buscar-arroz', 'arroz'),
    ('buscar-comida', '2 huevos con palta y café con leche'),
    ('buscar-marca', 'gloria'),
  ])
    (
      name: name,
      home: SearchScreen(day: DateTime.now()),
      empty: false,
      act: (t) async {
        await t.enterText(find.byType(TextField).first, query);
        await t.pump(const Duration(milliseconds: 300));
        await t.runAsync(FoodSearchService.loadVerifiedBarcodes);
      },
    ),
  for (final (name, query) in const [
    ('alimento', 'palta'),
    ('plato', 'lomo saltado'),
  ])
    (name: name, home: _EditorFor(query), empty: false, act: null),
  (
    name: 'plato-abajo',
    home: const _EditorFor('lomo saltado'),
    empty: false,
    act: (t) => _scroll(t, 700),
  ),
  (
    name: 'ingrediente',
    home: const _EditorFor('lomo saltado'),
    empty: false,
    act: (t) async {
      await _scroll(t, 500);
      await t.pump(const Duration(milliseconds: 300));
      await t.tap(find.byTooltip(RegExp('^Opciones para')).first);
      await t.pump(const Duration(milliseconds: 600));
      await _tapText(t, 'Editar cantidad');
    },
  ),
  (
    name: 'crear-alimento',
    home: FoodEditor(day: DateTime.now()),
    empty: false,
    act: null,
  ),
  (name: 'bienvenida', home: const WelcomeScreen(), empty: true, act: null),
  (name: 'entrar', home: const LoginScreen(), empty: true, act: null),
  (name: 'registro', home: const RegisterScreen(), empty: true, act: null),
  (
    name: 'codigo',
    home: const EmailCodeScreen(
      email: 'gus@ejemplo.com',
      flow: AuthCodeFlow.recovery,
    ),
    empty: true,
    act: (t) => t.enterText(find.byType(TextField).first, '4821'),
  ),
  for (var step = 0; step <= 11; step++)
    (
      name: 'alta-$step',
      home: const OnboardingScreen(),
      empty: true,
      act: (t) => _onboardingTo(t, step),
    ),
  (
    name: 'copia-encontrada',
    home: const BackupGate(child: SizedBox()),
    empty: true,
    act: null,
  ),
  (
    name: 'copia-hoja',
    home: Builder(
      builder: (context) => TextButton(
        onPressed: () => showBackupSheet(context),
        child: const Text('Abrir'),
      ),
    ),
    empty: false,
    act: (t) => _tapText(t, 'Abrir'),
  ),
  (name: 'ejercicios', home: const ExerciseLibrary(), empty: false, act: null),
];

/// Editor abierto con lo primero que encuentra la búsqueda local.
class _EditorFor extends StatelessWidget {
  const _EditorFor(this.query);

  final String query;

  @override
  Widget build(BuildContext context) {
    final catalog = FoodSearchService.catalogNow!;
    return FoodEditor(
      day: _now,
      food: FoodSearchService.localSearch(query, [
        ...FoodRagEngine.catalogDishes(catalog),
        ...catalog.values,
      ]).first,
    );
  }
}

void main() {
  final out = Directory(
    Platform.environment['CAPTURAS_DIR'] ?? 'build/capturas',
  );
  final only = Platform.environment['CAPTURAS']?.split(',').toSet();
  final [
    width,
    height,
    scale,
  ] = (Platform.environment['CAPTURAS_TAM'] ?? '390x844@1')
      .split(RegExp('[x@]'))
      .map(double.parse)
      .toList();

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    out.createSync(recursive: true);
    await FoodSearchService.loadCatalog();
    await _loadFonts();
  });

  for (final shot in _shots) {
    if (only != null && !only.contains(shot.name)) continue;
    for (final mode in const [ThemeMode.light, ThemeMode.dark]) {
      final file = '${shot.name}-${mode.name}';
      testWidgets(file, (tester) async {
        tester.view.devicePixelRatio = 2;
        tester.view.physicalSize = Size(width * 2, height * 2);
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        tester.view.padding = const FakeViewPadding(top: 94, bottom: 48);
        tester.view.viewPadding = const FakeViewPadding(top: 94, bottom: 48);
        addTearDown(tester.view.reset);
        // Las pruebas pintan las sombras como manchas duras; aquí interesan.
        debugDisableShadows = false;
        await tester.runAsync(AnatomyAtlas.load);
        await tester.pumpWidget(
          RepaintBoundary(
            key: _frame,
            child: MultiProvider(
              providers: [
                ChangeNotifierProvider<AppProvider>(
                  create: (_) => DemoDiary(empty: shot.empty),
                ),
                ChangeNotifierProvider<AuthProvider>(
                  create: (_) => _DemoAuth(),
                ),
              ],
              child: MaterialApp(
                debugShowCheckedModeBanner: false,
                locale: const Locale('es'),
                supportedLocales: const [Locale('es')],
                localizationsDelegates: GlobalMaterialLocalizations.delegates,
                theme: AppTheme.light.copyWith(
                  platform: TargetPlatform.android,
                ),
                darkTheme: AppTheme.dark.copyWith(
                  platform: TargetPlatform.android,
                ),
                scrollBehavior: const HelpyScrollBehavior(),
                themeMode: mode,
                home: shot.home,
              ),
            ),
          ),
        );
        await _settle(tester);
        if (shot.act case final act?) {
          await act(tester);
          await _settle(tester);
        }
        await tester.runAsync(() async {
          final boundary =
              _frame.currentContext!.findRenderObject()!
                  as RenderRepaintBoundary;
          final image = await boundary.toImage(pixelRatio: 2);
          final data = await image.toByteData(format: ui.ImageByteFormat.png);
          File(
            '${out.path}/$file.png',
          ).writeAsBytesSync(data!.buffer.asUint8List());
          image.dispose();
        });
        debugDisableShadows = true;
      });
    }
  }
}

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 3; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 60)),
    );
    await tester.pump(const Duration(milliseconds: 500));
  }
}

Future<void> _loadFonts() async {
  Future<ByteData> read(String path) async =>
      ByteData.sublistView(await File(path).readAsBytes());
  final inter = FontLoader('Inter');
  for (final w in const ['Regular', 'Medium', 'SemiBold', 'Bold']) {
    inter.addFont(read('assets/fonts/Inter-$w.ttf'));
  }
  await inter.load();
  final flutterRoot = Platform.environment['FLUTTER_ROOT']!;
  await (FontLoader('MaterialIcons')..addFont(
        read(
          '$flutterRoot/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
        ),
      ))
      .load();
  final icons = CupertinoIcons.add;
  await (FontLoader('packages/${icons.fontPackage}/${icons.fontFamily}')
        ..addFont(
          rootBundle.load('packages/cupertino_icons/assets/CupertinoIcons.ttf'),
        ))
      .load();
}

class _DemoAuth extends AuthProvider {
  @override
  String get userName => 'Gus';
  @override
  String get userEmail => 'gus@ejemplo.com';
  @override
  CloudBackup? get backup => _DemoBackup();
}

class _DemoBackup extends Fake implements CloudBackup {
  @override
  Future<BackupInfo?> info() async => BackupInfo(
    savedAt: _now.subtract(const Duration(days: 4)),
    foods: 418,
    habits: 5,
    workouts: 32,
  );
  @override
  Future<DateTime?> lastSavedAt() async => null;
  @override
  Future<bool> get automatic async => true;
  @override
  Future<void> saveIfDue({DateTime? now}) async {}
}

/// Diario de ejemplo en memoria: no toca la base de datos ni la red.
class DemoDiary extends AppProvider {
  DemoDiary({this.empty = false}) {
    if (empty) return;
    final base = DateTime(_now.year, _now.month, _now.day);
    int at(int h, int m) =>
        base.add(Duration(hours: h, minutes: m)).millisecondsSinceEpoch;
    _logs.addAll([
      FoodLog(
        id: 1,
        name: 'Avena con plátano',
        calories: 352,
        protein: 12,
        carbs: 58,
        fat: 8,
        mealType: 'desayuno',
        timestamp: at(7, 40),
      ),
      FoodLog(
        id: 2,
        name: 'Lomo saltado',
        calories: 640,
        protein: 38,
        carbs: 72,
        fat: 21,
        timestamp: at(13, 15),
      ),
      FoodLog(
        id: 3,
        name: 'Yogur griego con fresas',
        calories: 180,
        protein: 17,
        carbs: 16,
        fat: 5,
        mealType: 'merienda',
        timestamp: at(17, 5),
      ),
    ]);
  }

  final bool empty;
  final _logs = <FoodLog>[];
  int _water = 5;
  UserProfile? _saved;

  @override
  List<WorkoutRoutine> get customRoutines => empty
      ? const []
      : [
          for (final (i, (name, icon)) in const [
            ('Pecho y espalda', 'fitness'),
            ('Pierna completa', 'bolt'),
            ('Movilidad de cadera', 'stretch'),
          ].indexed)
            WorkoutRoutine(
              id: i + 1,
              name: name,
              location: 'Gimnasio',
              exerciseIds: exerciseById.keys.skip(i * 4).take(4).toList(),
              createdAt: 0,
              iconKey: icon,
              scheduledWeekdays: i == 0 ? [_now.weekday] : const [],
              scheduledTime: i == 0 ? '18:00' : null,
            ),
        ];
  @override
  List<WorkoutRoutine> get allRoutines => [
    ...customRoutines,
    ...builtInRoutines,
  ];
  @override
  bool get ready => true;
  @override
  UserProfile get profile =>
      _saved ??
      (empty
          ? super.profile
          : super.profile.copyWith(weight: 75.2, targetWeight: 72));
  @override
  Future<void> saveProfile(UserProfile profile, {DateTime? weightDate}) async {
    _saved = profile;
    notifyListeners();
  }

  @override
  Future<void> syncSteps({bool requestPermission = false}) async {}
  @override
  StepsReading get steps => empty
      ? const StepsReading(StepsStatus.notGranted)
      : const StepsReading(StepsStatus.ok, 7420, 286, 0, 5480);
  @override
  int burnedCaloriesForDay(DateTime day) => empty ? 0 : 286;
  @override
  int waterMlForDay(DateTime day) {
    if (empty) return 0;
    final today = AppProvider.dayKey(day) == AppProvider.dayKey(_now);
    return (today ? _water : 5 + day.day % 5) * AppProvider.waterStepMl;
  }

  @override
  Future<({Map<int, int> calories, Map<int, int> water})> loadOlderTotals(
    DateTime from,
  ) async => (
    calories: {
      for (var i = 35; i < 180; i++)
        AppProvider.dayKey(_now.subtract(Duration(days: i))):
            1500 + i * 37 % 700,
    },
    water: {
      for (var i = 35; i < 180; i++)
        AppProvider.dayKey(_now.subtract(Duration(days: i))): 4 + i % 6,
    },
  );
  @override
  int waterForDay(DateTime day) => empty ? 0 : _water;
  @override
  Future<void> addWater(DateTime day) async {
    _water++;
    notifyListeners();
  }

  @override
  int activityStreakDays(DateTime today) => empty ? 0 : 12;
  @override
  List<bool> activeWeek(DateTime today) => List.filled(7, !empty);
  @override
  Future<bool> loadDay(DateTime day) async => true;
  @override
  Future<void> refreshAll({DateTime? day}) async {}
  @override
  List<FoodLog> logsForDay(DateTime day) =>
      _now.difference(day).inDays < 34 &&
          (day.day % 6 != 0 || day.day == _now.day)
      ? _logs.take(3 - day.day % 2).toList()
      : const [];
  @override
  Iterable<FoodLog> get recentFoods => _logs;
  @override
  List<({DateTime date, double weight})> get weightHistory => empty
      ? const []
      : [
          for (var i = 8; i >= 0; i--)
            (
              date: _now.subtract(Duration(days: i * 7)),
              weight: 78.6 - (8 - i) * 0.45 + (i.isEven ? 0.2 : 0),
            ),
        ];
  @override
  List<Habit> get habits => empty
      ? const []
      : [
          for (final (i, h) in const [
            ('Leer 20 minutos', 'book', 0xFF5E5CE6),
            ('Meditar', 'self_care', 0xFFAF52DE),
            ('Dormir 8 horas', 'sleep', 0xFF0A84FF),
            ('Correr con Ana', 'run', 0xFF10B981),
          ].indexed)
            Habit(
              id: i + 1,
              title: h.$1,
              iconKey: h.$2,
              colorValue: h.$3,
              targetDaysPerWeek: 7,
              createdAt: _now
                  .subtract(const Duration(days: 30))
                  .millisecondsSinceEpoch,
              reminderTime: switch (i) {
                0 => '21:00',
                3 => 'v2|freq=weekly|time=07:00|days=2,6',
                _ => null,
              },
            ),
        ];
  @override
  Set<int> habitDaysFor(int habitId) => {
    for (var i = habitId - 1; i < 100; i++)
      if (i < 12 || i * habitId % 7 > 1)
        if (DateTime(_now.year, _now.month, _now.day - i) case final day
            when habitId != 4 || const {2, 6}.contains(day.weekday))
          AppProvider.dayKey(day),
  };
  @override
  bool isHabitDoneOn(int habitId, DateTime day) =>
      habitDaysFor(habitId).contains(AppProvider.dayKey(day));
  @override
  int habitsDoneCountOn(DateTime day) =>
      habits.where((h) => isHabitDoneOn(h.id!, day)).length;
  @override
  List<FocusSession> get focusSessions => const [];
  @override
  List<TrainingSet> get training => empty
      ? const []
      : [
          for (final (i, e) in exercises.take(6).indexed)
            for (var s = 0; s < 3; s++)
              TrainingSet(
                exerciseId: e.id,
                load: 40.0 + i * 5,
                reps: 10,
                date: _now.subtract(Duration(days: i ~/ 2 * 2, hours: 3)),
                sessionId: 100 + i ~/ 2,
              ),
        ];
}
