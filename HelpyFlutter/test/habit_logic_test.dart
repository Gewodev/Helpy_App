import 'package:flutter_test/flutter_test.dart';
import 'package:helpy_flutter/models/habit.dart';

void main() {
  // Jueves.
  final today = DateTime(2026, 12, 24, 15);
  DateTime day(int month, int d) => DateTime(2026, month, d);
  Set<int> keys(Iterable<DateTime> days) => days.map(habitDayKey).toSet();

  Habit habit({
    HabitFrequency frequency = HabitFrequency.daily,
    Set<int> weekdays = const {},
    int times = 7,
    DateTime? date,
    DateTime? created,
  }) => Habit(
    id: 1,
    title: 'Prueba',
    iconKey: 'book',
    colorValue: 0xFF0A84FF,
    targetDaysPerWeek: times,
    reminderTime: encodeHabitSchedule(
      frequency: frequency,
      weekdays: weekdays,
      reminderDate: date,
    ),
    createdAt: (created ?? day(11, 1)).millisecondsSinceEpoch,
  );

  test('un día que no tocaba no rompe la racha', () {
    final h = habit(
      frequency: HabitFrequency.weekly,
      weekdays: {1, 3, 5},
      times: 3,
    );
    final done = keys([day(12, 16), day(12, 18), day(12, 21), day(12, 23)]);
    final streak = HabitStreak.of(h, done, today);
    expect(streak.current, 4);
    expect(streak.currentLabel, '4 días');
    // El viernes 25 toca: hasta que termine, la racha sigue viva.
    expect(HabitStreak.of(h, done, day(12, 25)).current, 4);
    expect(HabitStreak.of(h, done, day(12, 26)).current, 0);
    expect(HabitStreak.of(h, done, day(12, 26)).best, 4);
  });

  test('varias veces por semana cuenta semanas cumplidas', () {
    final h = habit(frequency: HabitFrequency.weekly, times: 3);
    final done = keys([
      for (final monday in [day(12, 7), day(12, 14)])
        for (final i in [0, 2, 6]) monday.add(Duration(days: i)),
      day(12, 21),
    ]);
    final streak = HabitStreak.of(h, done, today);
    expect(streak.currentLabel, '2 semanas');
    expect(h.isDueOn(today, done), isTrue);
    done.addAll(keys([day(12, 22), day(12, 23)]));
    expect(h.isDueOn(today, done), isFalse, reason: 'Ya hizo las tres');
    expect(HabitStreak.of(h, done, today).current, 3);
  });

  test('un hábito mensual cuenta meses y respeta los meses cortos', () {
    final h = habit(frequency: HabitFrequency.monthly, date: day(12, 31));
    expect(h.isScheduledOn(DateTime(2027, 2, 28)), isTrue);
    expect(h.isScheduledOn(DateTime(2027, 1, 30)), isFalse);
    final streak = HabitStreak.of(h, keys([day(10, 30), day(11, 30)]), today);
    expect(streak.currentLabel, '2 meses');
  });

  test('la racha pasa de 365 días y la mejor marca se conserva', () {
    final done = {
      for (var i = 0; i < 400; i++) habitDayKey(DateTime(2026, 12, 24 - i)),
    };
    expect(habitCurrentStreak(done, today), 400);
    final h = habit(created: DateTime(2025));
    expect(HabitStreak.of(h, done, today).current, 400);
    done.remove(habitDayKey(DateTime(2026, 12, 20)));
    final broken = HabitStreak.of(h, done, today);
    expect(broken.current, 4);
    expect(broken.best, 395);
  });

  test('el cumplimiento solo exige los días desde que existe el hábito', () {
    final h = habit(created: day(12, 21));
    final done = keys([day(12, 21), day(12, 23)]);
    expect(habitCompletion(h, done, day(12, 1), today), (done: 2, due: 4));
    final weekly = habit(
      frequency: HabitFrequency.weekly,
      weekdays: {1, 3},
      created: day(12, 14),
    );
    expect(habitCompletion(weekly, keys([day(12, 14)]), day(12, 1), today), (
      done: 1,
      due: 4,
    ));
  });

  test('el día separa lo que toca de lo demás', () {
    final daily = habit();
    final saturdays = Habit(
      id: 2,
      title: 'Limpiar',
      iconKey: 'leaf',
      colorValue: 0,
      reminderTime: encodeHabitSchedule(
        frequency: HabitFrequency.weekly,
        weekdays: {6},
      ),
      createdAt: day(12, 1).millisecondsSinceEpoch,
    );
    final future = Habit(
      id: 3,
      title: 'Nuevo',
      iconKey: 'leaf',
      colorValue: 0,
      createdAt: today.millisecondsSinceEpoch,
    );
    final all = [daily, saturdays, future];
    final now = HabitDay.of(all, (id) => id == 1 ? keys([today]) : {}, today);
    expect(now.due.map((h) => h.id), [1, 3]);
    expect(now.progress, 0.5);
    expect(now.rest.map((h) => h.id), [2]);
    final before = HabitDay.of(all, (_) => {}, day(12, 20));
    expect(before.due.map((h) => h.id), [1]);
  });

  test('la frecuencia se lee en palabras', () {
    expect(habit().frequencySummary, 'Cada día');
    String days(Set<int> d) =>
        habit(frequency: HabitFrequency.weekly, weekdays: d).frequencySummary;
    expect(days({1, 3, 5}), 'Lun, mié y vie');
    expect(days({1, 2, 3, 4, 5}), 'Entre semana');
    expect(days({6, 7}), 'Fines de semana');
    expect(
      habit(frequency: HabitFrequency.weekly, times: 3).frequencySummary,
      '3 veces por semana',
    );
    expect(
      habit(
        frequency: HabitFrequency.monthly,
        date: day(12, 15),
      ).frequencySummary,
      'El 15 de cada mes',
    );
  });
}
