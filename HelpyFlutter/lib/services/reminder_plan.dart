import 'dart:convert';

import '../models/food_log.dart';
import '../models/habit.dart';

/// Qué avisos quiere la persona. Se guarda en `user_<id>_reminders`, que viaja
/// en la copia de seguridad.
class ReminderSettings {
  const ReminderSettings({
    this.enabled = false,
    this.meals = true,
    this.water = true,
    this.habits = true,
    this.training = true,
    this.streak = true,
    this.weight = false,
    this.adaptMeals = true,
    this.breakfast = 8 * 60 + 30,
    this.lunch = 13 * 60 + 30,
    this.dinner = 20 * 60,
    this.waterEveryHours = 3,
  });

  /// Los horarios se guardan en minutos desde la medianoche.
  final bool enabled, meals, water, habits, training, streak, weight;
  final bool adaptMeals;
  final int breakfast, lunch, dinner, waterEveryHours;

  int mealMinutes(String meal) => switch (meal) {
    'desayuno' => breakfast,
    'almuerzo' => lunch,
    _ => dinner,
  };

  ReminderSettings copyWith({
    bool? enabled,
    bool? meals,
    bool? water,
    bool? habits,
    bool? training,
    bool? streak,
    bool? weight,
    bool? adaptMeals,
    int? breakfast,
    int? lunch,
    int? dinner,
    int? waterEveryHours,
  }) => ReminderSettings(
    enabled: enabled ?? this.enabled,
    meals: meals ?? this.meals,
    water: water ?? this.water,
    habits: habits ?? this.habits,
    training: training ?? this.training,
    streak: streak ?? this.streak,
    weight: weight ?? this.weight,
    adaptMeals: adaptMeals ?? this.adaptMeals,
    breakfast: breakfast ?? this.breakfast,
    lunch: lunch ?? this.lunch,
    dinner: dinner ?? this.dinner,
    waterEveryHours: waterEveryHours ?? this.waterEveryHours,
  );

  String encode() => jsonEncode({
    'enabled': enabled,
    'meals': meals,
    'water': water,
    'habits': habits,
    'training': training,
    'streak': streak,
    'weight': weight,
    'adaptMeals': adaptMeals,
    'breakfast': breakfast,
    'lunch': lunch,
    'dinner': dinner,
    'waterEveryHours': waterEveryHours,
  });

  factory ReminderSettings.parse(String? raw) {
    const base = ReminderSettings();
    if (raw == null) return base;
    Object? data;
    try {
      data = jsonDecode(raw);
    } on FormatException {
      return base;
    }
    if (data is! Map) return base;
    bool flag(String key, bool fallback) =>
        data is Map && data[key] is bool ? data[key] as bool : fallback;
    int number(String key, int fallback, int min, int max) {
      final value = data is Map ? data[key] : null;
      return value is int ? value.clamp(min, max) : fallback;
    }

    return ReminderSettings(
      enabled: flag('enabled', base.enabled),
      meals: flag('meals', base.meals),
      water: flag('water', base.water),
      habits: flag('habits', base.habits),
      training: flag('training', base.training),
      streak: flag('streak', base.streak),
      weight: flag('weight', base.weight),
      adaptMeals: flag('adaptMeals', base.adaptMeals),
      breakfast: number('breakfast', base.breakfast, 0, 1439),
      lunch: number('lunch', base.lunch, 0, 1439),
      dinner: number('dinner', base.dinner, 0, 1439),
      waterEveryHours: number('waterEveryHours', base.waterEveryHours, 1, 6),
    );
  }
}

enum ReminderKind { meal, water, habit, training, streak, weight }

class Reminder {
  const Reminder({
    required this.id,
    required this.at,
    required this.kind,
    required this.title,
    required this.body,
    required this.route,
    this.habitId,
  });

  final int id;
  final DateTime at;
  final ReminderKind kind;
  final String title, body;

  /// Pantalla que abre al tocarlo: `meal:cena`, `diary`, `habits`, `training`
  /// o `weight`.
  final String route;

  /// Si el aviso es de un solo hábito, permite marcarlo desde la notificación.
  final int? habitId;
}

/// Lo que ya se sabe del diario, para no avisar de algo ya hecho.
class ReminderData {
  const ReminderData({
    required this.foods,
    required this.waterToday,
    required this.waterGoal,
    required this.habits,
    required this.habitDays,
    required this.routineFor,
    required this.trainedToday,
    required this.recordedToday,
    required this.streak,
    this.lastWeighIn,
  });

  final Iterable<FoodLog> foods;
  final int waterToday, waterGoal;
  final List<Habit> habits;
  final Set<int> Function(int habitId) habitDays;
  final ({String name, String? time})? Function(DateTime day) routineFor;
  final bool trainedToday, recordedToday;
  final int streak;
  final DateTime? lastWeighIn;
}

/// Número de día estable, sin saltos por el cambio de hora.
int _serial(DateTime day) =>
    DateTime.utc(day.year, day.month, day.day).millisecondsSinceEpoch ~/
    Duration.millisecondsPerDay;

/// Identificador fijo por día y hueco, para poder cancelar solo lo de un día.
int reminderId(DateTime day, int slot) => (_serial(day) % 100000) * 100 + slot;

const waterSlots = (first: 10, count: 24);

int? _clockMinutes(String? clock) {
  if (clock == null) return null;
  final parts = clock.split(':');
  if (parts.length < 2) return null;
  final h = int.tryParse(parts[0]), m = int.tryParse(parts[1]);
  if (h == null || m == null || h < 0 || h > 23 || m < 0 || m > 59) return null;
  return h * 60 + m;
}

/// La hora habitual de cada comida (mediana de tres semanas) más media hora.
/// Con menos de cinco días se usa la elegida.
int _mealMinutes(
  ReminderSettings settings,
  Iterable<FoodLog> foods,
  String meal,
  DateTime now,
) {
  final chosen = settings.mealMinutes(meal);
  if (!settings.adaptMeals) return chosen;
  final since = DateTime(now.year, now.month, now.day - 21);
  final byDay = <int, int>{};
  for (final food in foods) {
    if (food.mealType != meal) continue;
    final at = DateTime.fromMillisecondsSinceEpoch(food.timestamp);
    // Lo anotado para un día pasado se guarda a las 12:00 en punto.
    if (at.isBefore(since) || (at.hour == 12 && at.minute == 0)) continue;
    final minutes = at.hour * 60 + at.minute;
    byDay.update(
      _serial(at),
      (first) => minutes < first ? minutes : first,
      ifAbsent: () => minutes,
    );
  }
  if (byDay.length < 5) return chosen;
  final sorted = byDay.values.toList()..sort();
  final usual = ((sorted[sorted.length ~/ 2] + 30) / 5).round() * 5;
  return switch (meal) {
    'desayuno' => usual.clamp(6 * 60, 11 * 60 + 30),
    'almuerzo' => usual.clamp(11 * 60 + 30, 16 * 60),
    _ => usual.clamp(18 * 60, 23 * 60),
  };
}

const _mealCopy = {
  'desayuno': [
    ('Registra tu desayuno', 'Anótalo ahora, mientras lo tienes presente.'),
    ('Buenos días', 'Empieza el diario de hoy con tu desayuno.'),
    ('Tu desayuno', 'Toma una foto o búscalo y queda anotado.'),
  ],
  'almuerzo': [
    ('Registra tu almuerzo', 'Una foto del plato y listo.'),
    ('Hora del almuerzo', 'Anótalo para ver cuánto te queda hoy.'),
    ('Tu almuerzo', 'Si ya comiste, regístralo en menos de un minuto.'),
  ],
  'cena': [
    ('Registra tu cena', 'Cierra el día con tu diario completo.'),
    ('Antes de terminar el día', 'Anota tu cena y revisa tus calorías.'),
    ('Tu cena', 'Falta tu última comida del día.'),
  ],
};

/// Los avisos de los próximos [days] días, ordenados por hora.
///
/// Se recalculan en cada cambio del diario. Pasados tres días sin abrir la app
/// quedan muchos menos, para no insistir.
List<Reminder> planReminders(
  ReminderSettings settings,
  ReminderData data,
  DateTime now, {
  int days = 14,
  int limit = 60,
}) {
  if (!settings.enabled) return const [];
  final plan = <Reminder>[];
  final earliest = now.add(const Duration(minutes: 1));
  final today = DateTime(now.year, now.month, now.day);
  final loggedMeals = {
    for (final food in data.foods)
      if (_serial(DateTime.fromMillisecondsSinceEpoch(food.timestamp)) ==
          _serial(today))
        food.mealType,
  };
  final mealTimes = {
    for (final meal in _mealCopy.keys)
      meal: _mealMinutes(settings, data.foods, meal, now),
  };

  void add(
    DateTime day,
    int minutes,
    int slot,
    ReminderKind kind,
    String title,
    String body,
    String route, {
    int? habitId,
  }) {
    final at = DateTime(day.year, day.month, day.day, 0, minutes);
    if (at.isBefore(earliest)) return;
    plan.add(
      Reminder(
        id: reminderId(day, slot),
        at: at,
        kind: kind,
        title: title,
        body: body,
        route: route,
        habitId: habitId,
      ),
    );
  }

  for (var offset = 0; offset < days; offset++) {
    final day = DateTime(today.year, today.month, today.day + offset);
    final isToday = offset == 0;
    final near = offset < 3;
    final mealsToday = <int>[];

    if (settings.meals) {
      var slot = 1;
      for (final MapEntry(key: meal, value: copy) in _mealCopy.entries) {
        final id = slot++;
        if (!near && meal != 'cena') continue;
        if (isToday && loggedMeals.contains(meal)) continue;
        final (title, body) = copy[_serial(day) % copy.length];
        mealsToday.add(mealTimes[meal]!);
        add(
          day,
          mealTimes[meal]!,
          id,
          ReminderKind.meal,
          title,
          body,
          'meal:$meal',
        );
      }
    }

    // Un vaso, en las mismas unidades que muestra el Diario.
    const cupMl = 200;
    if (settings.water &&
        near &&
        !(isToday && data.waterToday >= data.waterGoal)) {
      var index = 0;
      for (
        var minutes = 10 * 60;
        minutes <= 20 * 60 && index < waterSlots.count;
        minutes += settings.waterEveryHours * 60, index++
      ) {
        // Dos avisos casi juntos molestan más de lo que ayudan.
        if (mealsToday.any((meal) => (meal - minutes).abs() < 30)) continue;
        add(
          day,
          minutes,
          waterSlots.first + index,
          ReminderKind.water,
          'Hora de tomar agua',
          isToday
              ? 'Llevas ${data.waterToday * cupMl} de ${data.waterGoal * cupMl} ml.'
              : 'Un vaso ahora te acerca a tu meta de ${data.waterGoal * cupMl} ml.',
          'diary',
        );
      }
    }

    if (settings.habits) {
      final byTime = <int, List<Habit>>{};
      for (final habit in data.habits) {
        final id = habit.id;
        final minutes = _clockMinutes(habit.reminderClock);
        if (id == null || minutes == null) continue;
        final done = data.habitDays(id);
        if (done.contains(habitDayKey(day))) continue;
        final once = habit.frequency == HabitFrequency.monthly
            ? null
            : habit.reminderDate;
        if (once != null
            ? _serial(once) != _serial(day)
            : !habit.isDueOn(day, done)) {
          continue;
        }
        byTime.putIfAbsent(minutes, () => []).add(habit);
      }
      final times = byTime.keys.toList()..sort();
      for (var i = 0; i < times.length && i < 40; i++) {
        final group = byTime[times[i]]!;
        if (group.length == 1) {
          final habit = group.single;
          final streak = HabitStreak.of(
            habit,
            data.habitDays(habit.id!),
            today,
          );
          add(
            day,
            times[i],
            40 + i,
            ReminderKind.habit,
            habit.title,
            isToday && streak.current >= 2
                ? 'Llevas ${streak.currentLabel} seguidos. Márcalo al hacerlo.'
                : 'Es la hora de tu hábito. Márcalo cuando lo hagas.',
            'habits',
            habitId: habit.id,
          );
        } else {
          add(
            day,
            times[i],
            40 + i,
            ReminderKind.habit,
            '${group.length} hábitos pendientes',
            group.map((h) => h.title).join(', '),
            'habits',
          );
        }
      }
    }

    if (settings.training && !(isToday && data.trainedToday)) {
      final routine = data.routineFor(day);
      final minutes = _clockMinutes(routine?.time);
      if (routine != null && minutes != null) {
        add(
          day,
          minutes,
          80,
          ReminderKind.training,
          'Hoy toca entrenar',
          '${routine.name}. Tu rutina te espera.',
          'training',
        );
      }
    }

    // La racha solo se puede asegurar para el primer día sin registros.
    if (settings.streak &&
        data.streak > 0 &&
        offset == (data.recordedToday ? 1 : 0)) {
      final length = data.streak == 1 ? '1 día' : '${data.streak} días';
      add(
        day,
        21 * 60 + 30,
        81,
        ReminderKind.streak,
        'Tu racha de $length termina a medianoche',
        'Registra una comida, un vaso de agua o un hábito para mantenerla.',
        'diary',
      );
    }

    final weighed = data.lastWeighIn;
    if (settings.weight &&
        day.weekday == DateTime.monday &&
        (weighed == null || _serial(day) - _serial(weighed) >= 6)) {
      add(
        day,
        7 * 60 + 30,
        82,
        ReminderKind.weight,
        'Tu peso de la semana',
        'Pésate antes de desayunar y anótalo para ver tu avance.',
        'weight',
      );
    }
  }

  plan.sort((a, b) => a.at.compareTo(b.at));
  return plan.length > limit ? plan.sublist(0, limit) : plan;
}
