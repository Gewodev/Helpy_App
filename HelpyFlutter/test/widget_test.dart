import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:helpy_flutter/main.dart';
import 'package:helpy_flutter/models/focus_session.dart';
import 'package:helpy_flutter/models/food_log.dart';
import 'package:helpy_flutter/models/food_result.dart';
import 'package:helpy_flutter/models/habit.dart';
import 'package:helpy_flutter/models/training_set.dart';
import 'package:helpy_flutter/providers/app_provider.dart';
import 'package:helpy_flutter/providers/auth_provider.dart';
import 'package:helpy_flutter/screens/food_editor.dart';
import 'package:helpy_flutter/screens/main_shell.dart';
import 'package:helpy_flutter/screens/scan_screen.dart';
import 'package:helpy_flutter/screens/search_screen.dart';
import 'package:helpy_flutter/screens/training_screen.dart';
import 'package:helpy_flutter/services/food_search_service.dart';
import 'package:helpy_flutter/theme/app_theme.dart';
import 'package:helpy_flutter/widgets/exercise_animation.dart';
import 'package:helpy_flutter/widgets/muscle_map.dart';
import 'package:provider/provider.dart';

void main() {
  test('Official Helpy brand assets are bundled cleanly', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final logoBytes = await rootBundle.load('assets/helpy-logotipo.png');
    final isotypeSvg = await rootBundle.loadString('assets/helpy-isotipo.svg');
    expect(logoBytes.lengthInBytes, greaterThan(1000));
    expect(isotypeSvg, contains('<svg'));
    expect(isotypeSvg, isNot(contains('<rect')));
  });

  testWidgets(
    'Shows a working local registration entry without cloud settings',
    (tester) async {
      await tester.pumpWidget(HelpyApp(authProvider: AuthProvider()));
      await tester.pumpAndSettle();
      expect(find.text('Crear cuenta'), findsOneWidget);
      expect(find.text('Continuar con Google'), findsNothing);
      await tester.tap(find.text('Crear cuenta'));
      await tester.pumpAndSettle();
      expect(find.byType(TextField), findsWidgets);
    },
  );

  testWidgets(
    'Main tabs, central sheet and atlas fit 320dp phone at 145% text scale',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 620);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      await tester.runAsync(AnatomyAtlas.load);
      await tester.pumpWidget(_host(AppProvider(), textScale: 1.45));

      for (final tab in ['Inicio', 'Hábitos', 'Entreno', 'Perfil']) {
        await tester.tap(find.text(tab).last);
        await tester.pumpAndSettle();

        if (tab == 'Hábitos') {
          await tester.tap(find.text('Enfoque'));
          await tester.pumpAndSettle();
          expect(find.text('Música de enfoque'), findsOneWidget);
          await tester.tap(find.text('Hábitos').first);
          await tester.pumpAndSettle();
        }

        if (tab == 'Entreno') {
          final atlas = find.text('Mapa muscular');
          await tester.scrollUntilVisible(
            atlas.hitTestable(),
            130,
            scrollable: find
                .descendant(
                  of: find.byType(TrainingScreen),
                  matching: find.byType(Scrollable),
                )
                .first,
          );
          await tester.pumpAndSettle();
          await tester.tap(atlas);
          await tester.pumpAndSettle();
          expect(find.byType(MuscleMap), findsOneWidget);
          final posterior = find.byTooltip('Vista posterior');
          await tester.ensureVisible(posterior);
          await tester.pumpAndSettle();
          await tester.tap(posterior);
          await tester.pumpAndSettle();
          expect(find.text('Espalda alta y dorsales'), findsOneWidget);
          await tester.pageBack();
          await tester.pumpAndSettle();
        }
        expect(tester.takeException(), isNull, reason: tab);
      }

      await tester.tap(find.byTooltip('Añadir alimento'));
      await tester.pumpAndSettle();
      expect(find.text('Tomar foto'), findsOneWidget);
      expect(find.text('Buscar alimento'), findsOneWidget);
      expect(find.text('Escanear código'), findsOneWidget);
      expect(find.text('Elegir de la galería'), findsOneWidget);
      expect(find.text('Crear alimento'), findsOneWidget);
      await tester.tap(find.byTooltip('Cerrar'));
      await tester.pumpAndSettle();
      expect(find.text('Registrar comida'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Central add sheet preserves selected historical date when logging food',
    (tester) async {
      final diary = _TestDiary();
      final yesterday = DateTime.now().subtract(const Duration(days: 1));
      await tester.pumpWidget(_host(diary));
      await tester.pumpAndSettle();

      await tester.tap(find.text('${yesterday.day}').first);
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Añadir alimento'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Crear alimento'));
      await tester.pumpAndSettle();

      final fields = find.byType(TextFormField);
      await tester.enterText(fields.at(0), 'Menú de prueba');
      await tester.enterText(fields.at(1), '412');
      await tester.ensureVisible(find.text('Guardar'));
      await tester.tap(find.text('Guardar'));
      await tester.pumpAndSettle();

      expect(diary.logsForDay(yesterday).single.calories, 412);
      expect(diary.logsForDay(DateTime.now()), isEmpty);
      expect(find.textContaining('412'), findsWidgets);
      await tester.scrollUntilVisible(
        find.text('Menú de prueba'),
        180,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Menú de prueba'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('Central add sheet routes barcode scan option to ScanScreen', (
    tester,
  ) async {
    await tester.pumpWidget(_host(_TestDiary()));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Añadir alimento'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Escanear código'));
    await tester.pumpAndSettle();

    expect(find.byType(ScanScreen), findsOneWidget);
    expect(find.text('Abrir escáner'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('A late product result cannot replace a newer search', (
    tester,
  ) async {
    await tester.runAsync(FoodSearchService.loadCatalog);
    final response = Completer<List<FoodResult>>();
    var calls = 0;
    await tester.pumpWidget(
      _host(
        AppProvider(),
        home: SearchScreen(
          day: DateTime.now(),
          findProducts: (_) {
            calls++;
            return response.future;
          },
        ),
      ),
    );
    await tester.enterText(find.byType(TextField), 'producto anterior');
    await tester.pumpAndSettle();
    expect(calls, 0);
    await tester.tap(find.byTooltip('Buscar alimentos'));
    await tester.pump();
    expect(calls, 1);
    await tester.enterText(find.byType(TextField), 'aguacate');
    response.complete([
      const FoodResult(
        name: 'Resultado obsoleto',
        calories: 20,
        protein: 2,
        carbs: 2,
        fat: 0,
      ),
    ]);
    await tester.pumpAndSettle();
    expect(find.text('Resultado obsoleto'), findsNothing);
    expect(find.text('Palta (aguacate)'), findsOneWidget);
  });

  testWidgets(
    'Food search resolves regional synonym without exposing provider names',
    (tester) async {
      await tester.runAsync(FoodSearchService.loadCatalog);
      await tester.pumpWidget(_host(_TestDiary()));
      await tester.tap(find.byTooltip('Añadir alimento'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Buscar alimento'));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField), 'aguacate');
      await tester.pumpAndSettle();
      expect(find.textContaining('USDA'), findsNothing);
      expect(find.textContaining('Open Food Facts'), findsNothing);

      await tester.tap(find.text('Palta (aguacate)'));
      await tester.pumpAndSettle();
      expect(find.text('Valores de la porción'), findsOneWidget);
      expect(find.text('160'), findsWidgets);
      expect(find.textContaining('USDA'), findsNothing);
      expect(find.textContaining('Open Food Facts'), findsNothing);
    },
  );

  testWidgets('FoodEditor keeps clean layout with null source', (tester) async {
    await tester.pumpWidget(
      _host(
        _TestDiary(),
        home: FoodEditor(
          day: DateTime.now(),
          food: const FoodResult(
            name: 'Yogur natural',
            source: 'Open Food Facts',
            serving: '100 g',
            calories: 62,
            protein: 4,
            carbs: 5,
            fat: 3,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('Open Food Facts'), findsNothing);
    expect(find.text('Balance de energía'), findsOneWidget);
  });

  testWidgets('Habits tab creates a starter habit and marks it completed', (
    tester,
  ) async {
    final diary = _TestDiary();
    await tester.pumpWidget(_host(diary));
    await tester.tap(find.text('Hábitos').last);
    await tester.pumpAndSettle();

    await tester.tap(find.text('+ Beber 2 L de agua'));
    await tester.pumpAndSettle();
    expect(diary.habits.length, 1);

    await tester.tap(find.byTooltip('Marcar Beber 2 L de agua hoy'));
    await tester.pumpAndSettle();
    expect(diary.habitsDoneCountOn(DateTime.now()), 1);
  });

  testWidgets(
    'New session adds another set, starts rest and saves atomically',
    (tester) async {
      final diary = _TestDiary();
      await tester.pumpWidget(_host(diary));
      await tester.tap(find.text('Entreno'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Empezar sesión'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Añadir ejercicio'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Press de banca'));
      await tester.pumpAndSettle();
      final fields = find.byType(TextFormField);
      await tester.enterText(fields.at(0), '55');
      await tester.enterText(fields.at(1), '10');
      await tester.tap(find.byTooltip('Completar serie 1'));
      await tester.pump();
      expect(find.textContaining('Descanso'), findsOneWidget);
      await tester.tap(find.text('Saltar'));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Añadir serie'));
      await tester.tap(find.text('Añadir serie'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Guardar sesión'));
      await tester.pumpAndSettle();
      expect(diary.training.map((set) => set.load), [55, 55]);
      expect(diary.training.map((set) => set.reps), [10, 10]);
      expect(diary.training.map((set) => set.sessionId).toSet().length, 1);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('AnimatedExercisePreview cycles between Inicio and Final', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: AnimatedExercisePreview(exercise: exercises.first),
        ),
      ),
    );
    expect(find.text('Inicio'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 1500));
    await tester.pump(const Duration(milliseconds: 250));
    expect(find.text('Final'), findsOneWidget);
  });
}

Widget _host(
  AppProvider diary, {
  double textScale = 1,
  Widget home = const MainShell(),
}) => MultiProvider(
  providers: [
    ChangeNotifierProvider(create: (_) => diary),
    ChangeNotifierProvider(create: (_) => AuthProvider()),
  ],
  child: MaterialApp(
    theme: AppTheme.light,
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(
        context,
      ).copyWith(textScaler: TextScaler.linear(textScale)),
      child: child!,
    ),
    home: home,
  ),
);

class _TestDiary extends AppProvider {
  final _logs = <FoodLog>[];
  final _sets = <TrainingSet>[];
  final _habits = <Habit>[];
  final _habitDays = <int, Set<int>>{};
  final _focus = <FocusSession>[];
  int _nextId = 1;

  @override
  List<TrainingSet> get training => _sets;

  @override
  List<Habit> get habits => _habits;

  @override
  Set<int> habitDaysFor(int habitId) => _habitDays[habitId] ?? const {};

  @override
  bool isHabitDoneOn(int habitId, DateTime day) =>
      (_habitDays[habitId] ?? const {}).contains(AppProvider.dayKey(day));

  @override
  int habitsDoneCountOn(DateTime day) {
    final k = AppProvider.dayKey(day);
    return _habits
        .where((h) => (_habitDays[h.id] ?? const {}).contains(k))
        .length;
  }

  @override
  Future<void> addHabit(
    String title, {
    required String iconKey,
    required int colorValue,
    int targetDaysPerWeek = 7,
  }) async {
    final id = _nextId++;
    _habits.add(
      Habit(
        id: id,
        title: title,
        iconKey: iconKey,
        colorValue: colorValue,
        targetDaysPerWeek: targetDaysPerWeek,
        createdAt: DateTime.now().millisecondsSinceEpoch,
      ),
    );
    notifyListeners();
  }

  @override
  Future<bool> toggleHabit(int habitId, DateTime day) async {
    final k = AppProvider.dayKey(day);
    final set = _habitDays.putIfAbsent(habitId, () => <int>{});
    final added = set.add(k);
    if (!added) set.remove(k);
    notifyListeners();
    return added;
  }

  @override
  List<FocusSession> get focusSessions => _focus;

  @override
  Future<void> addTrainingSession(List<TrainingSet> sets) async {
    _sets.insertAll(0, sets);
    notifyListeners();
  }

  @override
  List<FoodLog> logsForDay(DateTime day) => _logs
      .where(
        (log) =>
            AppProvider.dayKey(
              DateTime.fromMillisecondsSinceEpoch(log.timestamp),
            ) ==
            AppProvider.dayKey(day),
      )
      .toList();

  @override
  Future<void> addFood(
    String name,
    int calories,
    int protein,
    int carbs,
    int fat, {
    DateTime? at,
    Uint8List? photo,
  }) async {
    _logs.add(
      FoodLog(
        id: _nextId++,
        name: name,
        calories: calories,
        protein: protein,
        carbs: carbs,
        fat: fat,
        timestamp: (at ?? DateTime.now()).millisecondsSinceEpoch,
      ),
    );
    notifyListeners();
  }
}
