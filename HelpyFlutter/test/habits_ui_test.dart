import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:helpy_flutter/models/habit.dart';
import 'package:helpy_flutter/providers/app_provider.dart';
import 'package:helpy_flutter/screens/habits_screen.dart';
import 'package:helpy_flutter/theme/app_theme.dart';
import 'package:provider/provider.dart';

void main() {
  Future<_Diary> pump(
    WidgetTester tester, [
    List<Habit> habits = const [],
  ]) async {
    final diary = _Diary(habits);
    addTearDown(diary.dispose);
    await tester.pumpWidget(
      ChangeNotifierProvider<AppProvider>.value(
        value: diary,
        child: MaterialApp(
          theme: AppTheme.light,
          home: const Scaffold(body: HabitsScreen()),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return diary;
  }

  Future<void> reach(WidgetTester tester, Finder finder) async {
    await Scrollable.ensureVisible(tester.element(finder), alignment: 0.5);
    await tester.pumpAndSettle();
  }

  testWidgets('una idea se añade con un toque', (tester) async {
    final diary = await pump(tester);
    await reach(tester, find.text('Caminar 30 minutos'));
    await tester.tap(find.text('Caminar 30 minutos'));
    await tester.pumpAndSettle();
    expect(diary.habits.single.frequencySummary, '5 veces por semana');
    expect(find.text('Para hoy'), findsOneWidget);
  });

  testWidgets('se puede marcar un día pasado de la semana', (tester) async {
    final now = DateTime.now();
    final yesterday = DateTime(now.year, now.month, now.day - 1);
    final diary = await pump(tester, [_habit(id: 1, title: 'Leer')]);
    await tester.tap(find.text('${yesterday.day}'));
    await tester.pumpAndSettle();
    expect(find.text('Ese día'), findsOneWidget);
    await tester.tap(find.byTooltip('Marcar Leer ese día'));
    await tester.pumpAndSettle();
    expect(diary.isHabitDoneOn(1, yesterday), isTrue);
    expect(diary.isHabitDoneOn(1, now), isFalse);
    expect(find.text('Día completo'), findsOneWidget);
  });

  testWidgets('lo que hoy no toca queda aparte y no cuenta', (tester) async {
    final other = DateTime.now().weekday % 7 + 1;
    await pump(tester, [
      _habit(id: 1, title: 'Leer'),
      _habit(
        id: 2,
        title: 'Correr',
        frequency: HabitFrequency.weekly,
        weekdays: {other},
      ),
    ]);
    expect(find.text('0 de 1'), findsOneWidget);
    expect(find.text('Hoy no tocan'), findsOneWidget);
    expect(find.text('Te falta uno'), findsOneWidget);
  });

  testWidgets('editar días y hora conserva el resto del hábito', (
    tester,
  ) async {
    final diary = await pump(tester, [_habit(id: 1, title: 'Leer')]);
    await tester.tap(find.text('Leer').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Editar hábito'));
    await tester.pumpAndSettle();
    await reach(tester, find.text('Días'));
    await tester.tap(find.text('Días'));
    await tester.pumpAndSettle();
    await reach(tester, find.bySemanticsLabel('Martes'));
    await tester.tap(find.bySemanticsLabel('Martes'));
    await tester.pumpAndSettle();
    await reach(tester, find.text('Recordatorio'));
    await tester.tap(find.text('Recordatorio'));
    await tester.pumpAndSettle();
    await reach(tester, find.text('Guardar cambios'));
    await tester.tap(find.text('Guardar cambios'));
    await tester.pumpAndSettle();
    final saved = diary.habits.single;
    expect(saved.schedule.weekdays, {1, 3, 4, 5});
    expect(saved.targetDaysPerWeek, 4);
    expect(saved.reminderClock, '08:00');
    expect(saved.iconKey, 'book');
    expect(find.text('Lun, mié, jue y vie · 8:00 AM'), findsOneWidget);
  });

  testWidgets('eliminar pide confirmación y vuelve a la lista', (tester) async {
    final diary = await pump(tester, [_habit(id: 1, title: 'Leer')]);
    await tester.tap(find.text('Leer').last);
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Eliminar hábito'),
      300,
      scrollable: find.byType(Scrollable).hitTestable().first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Eliminar hábito'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();
    expect(diary.habits, hasLength(1));
    await tester.tap(find.text('Eliminar hábito'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Eliminar'));
    await tester.pumpAndSettle();
    expect(diary.habits, isEmpty);
    expect(find.text('Empieza con uno pequeño'), findsOneWidget);
  });
}

Habit _habit({
  required int id,
  required String title,
  HabitFrequency frequency = HabitFrequency.daily,
  Set<int> weekdays = const {},
}) => Habit(
  id: id,
  title: title,
  iconKey: 'book',
  colorValue: 0xFF0A84FF,
  reminderTime: encodeHabitSchedule(frequency: frequency, weekdays: weekdays),
  createdAt: DateTime(2026).millisecondsSinceEpoch,
);

class _Diary extends AppProvider {
  _Diary(List<Habit> initial) : _items = [...initial];

  final List<Habit> _items;
  final _days = <int, Set<int>>{};

  @override
  List<Habit> get habits => _items;
  @override
  Set<int> habitDaysFor(int habitId) => _days[habitId] ?? const {};
  @override
  bool isHabitDoneOn(int habitId, DateTime day) =>
      habitDaysFor(habitId).contains(AppProvider.dayKey(day));

  @override
  Future<void> addHabit(
    String title, {
    required String iconKey,
    required int colorValue,
    int targetDaysPerWeek = 7,
    String? reminderTime,
  }) async {
    _items.add(
      Habit(
        id: _items.length + 1,
        title: title,
        iconKey: iconKey,
        colorValue: colorValue,
        targetDaysPerWeek: targetDaysPerWeek,
        reminderTime: reminderTime,
        createdAt: DateTime.now().millisecondsSinceEpoch,
      ),
    );
    notifyListeners();
  }

  @override
  Future<void> updateHabit(Habit habit) async {
    _items[_items.indexWhere((h) => h.id == habit.id)] = habit;
    notifyListeners();
  }

  @override
  Future<void> deleteHabit(int habitId) async {
    _items.removeWhere((h) => h.id == habitId);
    notifyListeners();
  }

  @override
  Future<bool> toggleHabit(int habitId, DateTime day) async {
    final days = _days.putIfAbsent(habitId, () => {});
    final key = AppProvider.dayKey(day);
    if (!days.remove(key)) days.add(key);
    notifyListeners();
    return days.contains(key);
  }
}
