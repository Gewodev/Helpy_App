import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:helpy_flutter/models/habit.dart';
import 'package:helpy_flutter/models/training_set.dart';
import 'package:helpy_flutter/providers/app_provider.dart';
import 'package:helpy_flutter/providers/auth_provider.dart';
import 'package:helpy_flutter/screens/focus_screen.dart';
import 'package:helpy_flutter/screens/habits_screen.dart';
import 'package:helpy_flutter/screens/home_screen.dart';
import 'package:helpy_flutter/screens/main_shell.dart';
import 'package:helpy_flutter/screens/search_screen.dart';
import 'package:helpy_flutter/screens/workout_screen.dart';
import 'package:helpy_flutter/theme/app_theme.dart';
import 'package:helpy_flutter/widgets/exercise_character.dart';
import 'package:provider/provider.dart';

void main() {
  testWidgets('Journal switches to the next local day while open', (
    tester,
  ) async {
    var now = DateTime(2026, 12, 14, 23, 59, 59);
    final diary = _TestDiary();
    await tester.pumpWidget(_host(MainShell(now: () => now), diary: diary));
    expect(tester.widget<HomeScreen>(find.byType(HomeScreen)).day.day, 14);
    now = DateTime(2026, 12, 15, 0, 0, 1);
    await tester.pump(const Duration(seconds: 2));
    expect(tester.widget<HomeScreen>(find.byType(HomeScreen)).day.day, 15);
    expect(diary.refreshedDay?.day, 15);
    await tester.pumpWidget(const SizedBox.shrink());
  });
  testWidgets('Center menu opens food search on the selected day', (
    tester,
  ) async {
    await tester.pumpWidget(_host(const MainShell()));
    final now = DateTime.now();
    final yesterday = DateTime(now.year, now.month, now.day - 1);
    await tester.tap(find.text('${yesterday.day}').first);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Añadir registro'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Registrar comida'));
    await tester.pumpAndSettle();

    final selected = tester.widget<SearchScreen>(find.byType(SearchScreen)).day;
    expect(selected, yesterday);
  });

  testWidgets('Center menu opens the habit editor and the routine picker', (
    tester,
  ) async {
    await tester.pumpWidget(_host(const MainShell()));
    await tester.tap(find.byTooltip('Añadir registro'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Registrar hábito'));
    await tester.pumpAndSettle();
    expect(find.text('Guardar hábito'), findsOneWidget);

    Navigator.of(tester.element(find.text('Guardar hábito'))).pop();
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Añadir registro'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Empezar rutina'));
    await tester.pumpAndSettle();
    expect(find.text('Rutinas guiadas'), findsNothing);
    expect(find.text('Empezar rutina'), findsOneWidget);
    expect(find.text('Sesión libre'), findsNothing);
    final create = find.descendant(
      of: find.byType(BottomSheet),
      matching: find.text('Crear rutina'),
    );
    await tester.tap(create);
    await tester.pumpAndSettle();
    expect(find.byType(TextField), findsOneWidget);
  });

  testWidgets('Editing from the daily habit list preserves completion', (
    tester,
  ) async {
    final diary = _TestDiary();
    diary.habits.add(
      const Habit(
        id: 1,
        title: 'Leer',
        iconKey: 'book',
        colorValue: 0xFF0071E3,
        createdAt: 0,
      ),
    );
    await tester.pumpWidget(
      _host(const Scaffold(body: HabitsScreen()), diary: diary),
    );
    final mark = find.byTooltip('Marcar Leer hoy');
    await tester.ensureVisible(mark);
    await tester.tap(mark);
    await tester.pumpAndSettle();
    final menu = find.byTooltip('Opciones de Leer');
    await tester.scrollUntilVisible(menu, 200);
    await tester.tap(menu);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Editar hábito'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Leer 20 minutos');
    final save = find.text('Guardar hábito');
    await tester.ensureVisible(save);
    await tester.pumpAndSettle();
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(diary.habits.single.title, 'Leer 20 minutos');
    expect(diary.isHabitDoneOn(1, DateTime.now()), isTrue);
    expect(find.byTooltip('Opciones de Leer 20 minutos'), findsOneWidget);
  });

  testWidgets('Landscape focus hides controls during a running session', (
    tester,
  ) async {
    await tester.pumpWidget(_host(const Scaffold(body: FocusView())));
    expect(find.text('Bloc de notas'), findsNothing);
    await tester.tap(find.byTooltip('Modo horizontal pantalla completa'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Iniciar'));
    await tester.pump(const Duration(seconds: 6));
    expect(find.text('Pausar'), findsNothing);

    await tester.tapAt(tester.getCenter(find.byType(Scaffold).last));
    await tester.pump();
    expect(find.text('Pausar'), findsOneWidget);
    await tester.tap(find.text('Pausar'));
    await tester.pump(const Duration(seconds: 6));
    expect(find.byTooltip('Reiniciar temporizador'), findsOneWidget);
    await tester.tap(find.byTooltip('Salir del modo horizontal'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Modo horizontal pantalla completa'), findsOneWidget);
  });

  testWidgets('Guided countdown shows five seconds before entering warmup', (
    tester,
  ) async {
    await tester.pumpWidget(
      _host(
        GuidedWorkoutScreen(
          routineName: 'Fuerza',
          exercises: [exerciseById['Pushups']!],
        ),
      ),
    );
    expect(find.text('5'), findsOneWidget);
    for (final value in [4, 3, 2, 1]) {
      await tester.pump(const Duration(seconds: 1));
      expect(find.text('$value'), findsOneWidget);
    }
    await tester.pump(const Duration(seconds: 1));
    expect(find.byTooltip('Saltar calentamiento'), findsOneWidget);
  });

  testWidgets('Guided training keeps edited load and reps across rest', (
    tester,
  ) async {
    final diary = _TestDiary();
    final benchPress = exerciseById['Barbell_Bench_Press_-_Medium_Grip']!;
    await tester.pumpWidget(
      _host(
        GuidedWorkoutScreen(
          routineName: 'Press',
          exercises: [benchPress],
          targetSets: 2,
          targetReps: 8,
          defaultLoadKg: 20,
          restSeconds: 10,
          showCountdown: false,
        ),
        diary: diary,
      ),
    );
    await tester.tap(find.byTooltip('Saltar calentamiento'));
    await tester.pump();
    await tester.tap(find.byTooltip('Aumentar Reps'));
    await tester.tap(find.byTooltip('Aumentar Carga'));
    await tester.pump();
    expect(find.text('22,5 kg'), findsOneWidget);
    await tester.tap(find.text('Completar serie'));
    await tester.pump();
    expect(find.text('Siguiente: ${benchPress.name}'), findsOneWidget);
    expect(find.text('10s'), findsOneWidget);
    await tester.tap(find.text('-5 s'));
    await tester.pump();
    expect(find.text('5s'), findsOneWidget);
    await tester.tap(find.text('+5 s'));
    await tester.pump();
    expect(find.text('10s'), findsOneWidget);
    await tester.tap(find.text('Saltar descanso'));
    await tester.pump();
    expect(find.text('Serie 2 de 2'), findsOneWidget);
    expect(find.text('22,5 kg'), findsOneWidget);

    await tester.tap(find.text('Completar serie'));
    await tester.pumpAndSettle();
    final preview = tester.widget<HelpyExerciseFigure>(
      find.byType(HelpyExerciseFigure),
    );
    expect(preview.exercise, benchPress);
    final save = find.text('Guardar y salir');
    await tester.scrollUntilVisible(save, 200);
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(diary.training.map((set) => (set.load, set.reps)), [
      (22.5, 9),
      (22.5, 9),
    ]);
  });
}

Widget _host(Widget child, {_TestDiary? diary}) => MultiProvider(
  providers: [
    ChangeNotifierProvider<AppProvider>(create: (_) => diary ?? _TestDiary()),
    ChangeNotifierProvider(create: (_) => AuthProvider()),
  ],
  child: MaterialApp(theme: AppTheme.light, home: child),
);

class _TestDiary extends AppProvider {
  DateTime? refreshedDay;

  @override
  Future<void> refreshAll({DateTime? day}) async => refreshedDay = day;

  @override
  final habits = <Habit>[];

  @override
  final training = <TrainingSet>[];

  final _completion = <int, Set<int>>{};

  @override
  Set<int> habitDaysFor(int habitId) => _completion[habitId] ?? const {};

  @override
  bool isHabitDoneOn(int habitId, DateTime day) =>
      habitDaysFor(habitId).contains(AppProvider.dayKey(day));

  @override
  int habitsDoneCountOn(DateTime day) =>
      habits.where((habit) => isHabitDoneOn(habit.id!, day)).length;

  @override
  Future<bool> toggleHabit(int habitId, DateTime day) async {
    final days = _completion.putIfAbsent(habitId, () => {});
    final key = AppProvider.dayKey(day);
    final added = days.add(key);
    if (!added) days.remove(key);
    notifyListeners();
    return added;
  }

  @override
  Future<void> updateHabit(Habit habit) async {
    habits[habits.indexWhere((entry) => entry.id == habit.id)] = habit;
    notifyListeners();
  }

  @override
  Future<void> addTrainingSession(List<TrainingSet> sets) async {
    training.addAll(sets);
    notifyListeners();
  }

  @override
  Future<bool> loadDay(DateTime day) async => true;

  @override
  Future<void> saveFocusWorkspace({String? title, String? note}) async {}
}
