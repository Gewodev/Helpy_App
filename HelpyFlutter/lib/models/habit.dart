import 'package:flutter/material.dart';

enum HabitFrequency { daily, weekly, monthly }

extension HabitFrequencyLabel on HabitFrequency {
  String get label => switch (this) {
    HabitFrequency.daily => 'Diario',
    HabitFrequency.weekly => 'Semanal',
    HabitFrequency.monthly => 'Mensual',
  };

  String get code => switch (this) {
    HabitFrequency.daily => 'daily',
    HabitFrequency.weekly => 'weekly',
    HabitFrequency.monthly => 'monthly',
  };
}

class HabitSchedule {
  const HabitSchedule({
    required this.frequency,
    this.time,
    this.reminderDate,
    this.weekdays = const {},
  });

  final HabitFrequency frequency;
  final String? time;
  final DateTime? reminderDate;
  final Set<int> weekdays; // 1 = Lun .. 7 = Dom
}

HabitSchedule parseHabitSchedule(String? raw, int targetDaysPerWeek) {
  final defaultFreq = targetDaysPerWeek >= 7
      ? HabitFrequency.daily
      : HabitFrequency.weekly;
  if (raw == null || raw.trim().isEmpty) {
    return HabitSchedule(frequency: defaultFreq);
  }
  final trimmed = raw.trim();
  if (!trimmed.startsWith('v2|')) {
    return HabitSchedule(
      frequency: defaultFreq,
      time: trimmed.contains(':') ? trimmed : null,
    );
  }
  var frequency = defaultFreq;
  String? time;
  DateTime? reminderDate;
  final weekdays = <int>{};
  for (final part in trimmed.substring(3).split('|')) {
    final sep = part.indexOf('=');
    if (sep <= 0) continue;
    final key = part.substring(0, sep);
    final value = part.substring(sep + 1);
    switch (key) {
      case 'freq':
        if (value == 'daily') {
          frequency = HabitFrequency.daily;
        } else if (value == 'weekly') {
          frequency = HabitFrequency.weekly;
        } else if (value == 'monthly') {
          frequency = HabitFrequency.monthly;
        }
      case 'time':
        if (value.contains(':')) time = value;
      case 'date':
        reminderDate = DateTime.tryParse(value);
      case 'days':
        for (final token in value.split(',')) {
          final parsed = int.tryParse(token);
          if (parsed != null && parsed >= 1 && parsed <= 7) {
            weekdays.add(parsed);
          }
        }
    }
  }
  return HabitSchedule(
    frequency: frequency,
    time: time,
    reminderDate: reminderDate,
    weekdays: weekdays,
  );
}

String? encodeHabitSchedule({
  required HabitFrequency frequency,
  String? time,
  DateTime? reminderDate,
  Set<int> weekdays = const {},
}) {
  final cleanTime = time?.trim();
  final hasTime = cleanTime != null && cleanTime.contains(':');
  final sortedDays = weekdays.where((d) => d >= 1 && d <= 7).toList()..sort();
  final parts = <String>['v2', 'freq=${frequency.code}'];
  if (hasTime) parts.add('time=$cleanTime');
  if (reminderDate != null) {
    final y = reminderDate.year.toString().padLeft(4, '0');
    final m = reminderDate.month.toString().padLeft(2, '0');
    final d = reminderDate.day.toString().padLeft(2, '0');
    parts.add('date=$y-$m-$d');
  }
  if (frequency == HabitFrequency.weekly && sortedDays.isNotEmpty) {
    parts.add('days=${sortedDays.join(',')}');
  }
  return parts.join('|');
}

class Habit {
  const Habit({
    this.id,
    required this.title,
    required this.iconKey,
    required this.colorValue,
    this.targetDaysPerWeek = 7,
    this.reminderTime,
    required this.createdAt,
  });

  final int? id;
  final String title;
  final String iconKey;
  final int colorValue;
  final int targetDaysPerWeek;
  final String? reminderTime;
  final int createdAt;

  Color get color => Color(colorValue);

  /// Cifras legibles sobre [color]: oscuras en los tonos claros como el ámbar.
  Color get onColor => habitOnColor(color);
  IconData get icon => habitIconForKey(iconKey);

  HabitSchedule get schedule =>
      parseHabitSchedule(reminderTime, targetDaysPerWeek);
  HabitFrequency get frequency => schedule.frequency;
  String? get reminderClock => schedule.time;
  DateTime? get reminderDate => schedule.reminderDate;

  /// "Cada día", "Lun, mié y vie", "3 veces por semana" o "El 15 de cada mes".
  String get frequencySummary {
    final s = schedule;
    return switch (s.frequency) {
      HabitFrequency.daily => 'Cada día',
      HabitFrequency.monthly =>
        s.reminderDate != null
            ? 'El ${s.reminderDate!.day} de cada mes'
            : 'Una vez al mes',
      HabitFrequency.weekly =>
        s.weekdays.isNotEmpty
            ? weekdaysLabel(s.weekdays)
            : targetDaysPerWeek == 1
            ? 'Una vez por semana'
            : '$targetDaysPerWeek veces por semana',
    };
  }

  /// Se cumple cualquier día hasta completar las veces de la semana.
  bool get isFlexible =>
      frequency == HabitFrequency.weekly && schedule.weekdays.isEmpty;

  /// Si el plan pide hacerlo justo ese día. Un hábito flexible nunca lo pide.
  bool isScheduledOn(DateTime day) {
    final s = schedule;
    return switch (s.frequency) {
      HabitFrequency.daily => true,
      HabitFrequency.weekly => s.weekdays.contains(day.weekday),
      HabitFrequency.monthly => day.day == monthlyDay(day),
    };
  }

  /// Día del mes que toca en el mes de [day]. El 31 pasa al último día cuando
  /// el mes es más corto.
  int monthlyDay(DateTime day) {
    final wanted = schedule.reminderDate?.day ?? 1;
    final last = DateTime(day.year, day.month + 1, 0).day;
    return wanted < last ? wanted : last;
  }

  /// Si aparece entre los pendientes de [day]. [done] son sus días cumplidos.
  bool isDueOn(DateTime day, Set<int> done) {
    if (!isFlexible) return isScheduledOn(day);
    final weekday = day.weekday;
    var times = 0;
    for (var i = 1; i < weekday; i++) {
      if (done.contains(
        habitDayKey(DateTime(day.year, day.month, day.day - weekday + i)),
      )) {
        times++;
      }
    }
    return times < targetDaysPerWeek;
  }

  /// Primer día que cuenta: cuando se creó, o antes si se marcó hacia atrás.
  int startKey(Set<int> done) => done.fold(
    habitDayKey(DateTime.fromMillisecondsSinceEpoch(createdAt)),
    (first, key) => key < first ? key : first,
  );

  Habit copyWith({
    int? id,
    String? title,
    String? iconKey,
    int? colorValue,
    int? targetDaysPerWeek,
    Object? reminderTime = _keepReminder,
  }) => Habit(
    id: id ?? this.id,
    title: title ?? this.title,
    iconKey: iconKey ?? this.iconKey,
    colorValue: colorValue ?? this.colorValue,
    targetDaysPerWeek: targetDaysPerWeek ?? this.targetDaysPerWeek,
    reminderTime: identical(reminderTime, _keepReminder)
        ? this.reminderTime
        : reminderTime as String?,
    createdAt: createdAt,
  );

  static const _keepReminder = Object();

  Map<String, Object?> toRow(int userId) => {
    'user_id': userId,
    'title': title,
    'icon_key': iconKey,
    'color_value': colorValue,
    'target_days': targetDaysPerWeek,
    'reminder_time': reminderTime,
    'created_at': createdAt,
  };

  factory Habit.fromRow(Map<String, Object?> row) => Habit(
    id: row['id'] as int?,
    title: row['title']! as String,
    iconKey: row['icon_key']! as String,
    colorValue: row['color_value']! as int,
    targetDaysPerWeek: (row['target_days'] as int?) ?? 7,
    reminderTime: row['reminder_time'] as String?,
    createdAt: row['created_at']! as int,
  );
}

Color habitOnColor(Color color) =>
    color.computeLuminance() > 0.4 ? const Color(0xFF111114) : Colors.white;

class HabitLog {
  const HabitLog({
    required this.habitId,
    required this.dayKey,
    required this.completedAt,
  });

  final int habitId;
  final int dayKey;
  final int completedAt;

  factory HabitLog.fromRow(Map<String, Object?> row) => HabitLog(
    habitId: row['habit_id']! as int,
    dayKey: row['day_key']! as int,
    completedAt: row['completed_at']! as int,
  );
}

const habitColorChoices = [
  0xFF0A84FF, // Azul vivo
  0xFF5E5CE6, // Índigo
  0xFFE15B64, // Coral
  0xFFF59E0B, // Ámbar dorado
  0xFFAF52DE, // Amatista
  0xFF10B981, // Esmeralda
  0xFF00A3A3, // Turquesa
];

const habitIconChoices = <({String key, String label, IconData icon})>[
  (key: 'checklist', label: 'Tareas', icon: Icons.checklist_rounded),
  (key: 'water', label: 'Agua', icon: Icons.water_drop_rounded),
  (key: 'leaf', label: 'Alimentación', icon: Icons.eco_rounded),
  (key: 'cook', label: 'Cocinar', icon: Icons.soup_kitchen_rounded),
  (key: 'walk', label: 'Caminar', icon: Icons.directions_walk_rounded),
  (key: 'run', label: 'Correr', icon: Icons.directions_run_rounded),
  (key: 'fitness', label: 'Entreno', icon: Icons.fitness_center_rounded),
  (key: 'bike', label: 'Bicicleta', icon: Icons.directions_bike_rounded),
  (key: 'self_care', label: 'Meditar', icon: Icons.self_improvement_rounded),
  (key: 'sleep', label: 'Dormir', icon: Icons.bedtime_rounded),
  (key: 'sun', label: 'Madrugar', icon: Icons.wb_sunny_rounded),
  (key: 'shower', label: 'Higiene', icon: Icons.shower_rounded),
  (key: 'pill', label: 'Medicinas', icon: Icons.medication_rounded),
  (key: 'heart', label: 'Salud', icon: Icons.favorite_rounded),
  (key: 'smoke_free', label: 'No fumar', icon: Icons.smoke_free_rounded),
  (key: 'no_drinks', label: 'Sin alcohol', icon: Icons.no_drinks_rounded),
  (key: 'book', label: 'Leer', icon: Icons.menu_book_rounded),
  (key: 'focus', label: 'Estudiar', icon: Icons.psychology_rounded),
  (key: 'write', label: 'Escribir', icon: Icons.edit_note_rounded),
  (key: 'language', label: 'Idiomas', icon: Icons.translate_rounded),
  (key: 'code', label: 'Programar', icon: Icons.code_rounded),
  (key: 'music', label: 'Música', icon: Icons.music_note_rounded),
  (key: 'art', label: 'Dibujar', icon: Icons.brush_rounded),
  (key: 'finance', label: 'Ahorrar', icon: Icons.savings_rounded),
  (key: 'clean', label: 'Ordenar', icon: Icons.cleaning_services_rounded),
  (key: 'pet', label: 'Mascota', icon: Icons.pets_rounded),
  (key: 'call', label: 'Familia', icon: Icons.call_rounded),
  (key: 'bolt', label: 'Energía', icon: Icons.bolt_rounded),
];

IconData habitIconForKey(String key) {
  for (final item in habitIconChoices) {
    if (item.key == key) return item.icon;
  }
  return Icons.check_circle_outline_rounded;
}

/// Ideas para empezar. [times] en 7 es cada día.
const starterHabitTemplates = [
  (title: 'Leer 20 minutos', iconKey: 'book', colorValue: 0xFF5E5CE6, times: 7),
  (
    title: 'Caminar 30 minutos',
    iconKey: 'walk',
    colorValue: 0xFF10B981,
    times: 5,
  ),
  (title: 'Dormir 8 horas', iconKey: 'sleep', colorValue: 0xFF0A84FF, times: 7),
  (
    title: 'Meditar 10 minutos',
    iconKey: 'self_care',
    colorValue: 0xFFAF52DE,
    times: 7,
  ),
  (
    title: 'Comer dos frutas',
    iconKey: 'leaf',
    colorValue: 0xFFF59E0B,
    times: 7,
  ),
  (
    title: 'Estudiar sin distracciones',
    iconKey: 'focus',
    colorValue: 0xFFE15B64,
    times: 4,
  ),
];

int habitDayKey(DateTime day) =>
    DateTime(day.year, day.month, day.day).millisecondsSinceEpoch;

const _weekdayShort = ['lun', 'mar', 'mié', 'jue', 'vie', 'sáb', 'dom'];

/// "Lun, mié y vie", "Entre semana", "Fines de semana" o "Cada día".
String weekdaysLabel(Set<int> days) {
  final sorted = days.where((d) => d >= 1 && d <= 7).toList()..sort();
  if (sorted.length == 7) return 'Cada día';
  if (sorted.length == 5 && sorted.last == 5) return 'Entre semana';
  if (sorted.length == 2 && sorted.first == 6) return 'Fines de semana';
  final names = [for (final d in sorted) _weekdayShort[d - 1]];
  if (names.isEmpty) return '';
  final text = names.length == 1
      ? names.single
      : '${names.sublist(0, names.length - 1).join(', ')} y ${names.last}';
  return '${text[0].toUpperCase()}${text.substring(1)}';
}

/// Días seguidos con algún registro, hasta hoy o ayer.
int habitCurrentStreak(Set<int> completedDayKeys, DateTime today) {
  var offset = completedDayKeys.contains(habitDayKey(today)) ? 0 : 1;
  var streak = 0;
  while (completedDayKeys.contains(
    habitDayKey(DateTime(today.year, today.month, today.day - offset)),
  )) {
    streak++;
    offset++;
  }
  return streak;
}

/// Racha de un hábito en su propia unidad: días que tocaban, semanas con las
/// veces cumplidas o meses. Un día que no tocaba no la rompe, y el periodo en
/// curso tampoco hasta que termina.
class HabitStreak {
  const HabitStreak(this.current, this.best, this.unit);

  factory HabitStreak.of(Habit habit, Set<int> done, DateTime today) {
    final flexible = habit.isFlexible;
    final unit = flexible
        ? 'semana'
        : habit.frequency == HabitFrequency.monthly
        ? 'mes'
        : 'día';
    if (done.isEmpty) return HabitStreak(0, 0, unit);
    final first = DateTime.fromMillisecondsSinceEpoch(
      done.reduce((a, b) => a < b ? a : b),
    );
    var run = 0;
    var best = 0;
    void close({required bool met, required bool open}) {
      if (met) {
        run++;
        if (run > best) best = run;
      } else if (!open) {
        run = 0;
      }
    }

    final end = DateTime(today.year, today.month, today.day);
    if (flexible) {
      var monday = DateTime(
        first.year,
        first.month,
        first.day - first.weekday + 1,
      );
      while (!monday.isAfter(end)) {
        var times = 0;
        for (var i = 0; i < 7; i++) {
          if (done.contains(
            habitDayKey(DateTime(monday.year, monday.month, monday.day + i)),
          )) {
            times++;
          }
        }
        final next = DateTime(monday.year, monday.month, monday.day + 7);
        close(met: times >= habit.targetDaysPerWeek, open: next.isAfter(end));
        monday = next;
      }
    } else if (habit.frequency == HabitFrequency.monthly) {
      // Vale cualquier día del mes: pagar el 14 en vez del 15 también cuenta.
      final months = {
        for (final key in done)
          if (DateTime.fromMillisecondsSinceEpoch(key) case final d)
            d.year * 12 + d.month,
      };
      final last = end.year * 12 + end.month;
      for (var m = first.year * 12 + first.month; m <= last; m++) {
        close(met: months.contains(m), open: m == last);
      }
    } else {
      for (
        var day = DateTime(first.year, first.month, first.day);
        !day.isAfter(end);
        day = DateTime(day.year, day.month, day.day + 1)
      ) {
        if (!habit.isScheduledOn(day)) continue;
        close(
          met: done.contains(habitDayKey(day)),
          open: day.isAtSameMomentAs(end),
        );
      }
    }
    return HabitStreak(run, best, unit);
  }

  final int current;
  final int best;
  final String unit;

  static String count(int value, String unit) {
    final plural = unit == 'mes' ? 'meses' : '${unit}s';
    return '$value ${value == 1 ? unit : plural}';
  }

  String get currentLabel => count(current, unit);
  String get bestLabel => count(best, unit);
}

/// Hechos y pedidos entre [from] y [to], ambos incluidos. Solo cuenta desde que
/// el hábito existe y nunca suma más de lo que pedía.
({int done, int due}) habitCompletion(
  Habit habit,
  Set<int> done,
  DateTime from,
  DateTime to,
) {
  var met = 0;
  var due = 0;
  final start = habit.startKey(done);
  final end = DateTime(to.year, to.month, to.day);
  bool counts(DateTime day) =>
      !day.isBefore(from) && !day.isAfter(end) && habitDayKey(day) >= start;
  if (habit.isFlexible) {
    var monday = DateTime(from.year, from.month, from.day - from.weekday + 1);
    while (!monday.isAfter(end)) {
      var times = 0;
      var days = 0;
      for (var i = 0; i < 7; i++) {
        final day = DateTime(monday.year, monday.month, monday.day + i);
        if (!counts(day)) continue;
        days++;
        if (done.contains(habitDayKey(day))) times++;
      }
      // Una semana a medias pide la parte que ya transcurrió.
      final asked = (habit.targetDaysPerWeek * days / 7).round();
      final valid = times.clamp(0, habit.targetDaysPerWeek);
      due += valid > asked ? valid : asked;
      met += valid;
      monday = DateTime(monday.year, monday.month, monday.day + 7);
    }
    return (done: met, due: due);
  }
  final monthly = habit.frequency == HabitFrequency.monthly;
  for (
    var day = DateTime(from.year, from.month, from.day);
    !day.isAfter(end);
    day = DateTime(day.year, day.month, day.day + 1)
  ) {
    if (!counts(day) || !habit.isScheduledOn(day)) continue;
    due++;
    if (monthly
        ? done.any((key) {
            final d = DateTime.fromMillisecondsSinceEpoch(key);
            return d.year == day.year && d.month == day.month;
          })
        : done.contains(habitDayKey(day))) {
      met++;
    }
  }
  return (done: met, due: due);
}

/// Hábitos de un día: los que tocan o ya se hicieron, y el resto.
class HabitDay {
  HabitDay.of(List<Habit> habits, Set<int> Function(int id) daysOf, this.day) {
    final key = habitDayKey(day);
    for (final habit in habits) {
      final days = daysOf(habit.id!);
      final isDone = days.contains(key);
      if (isDone || (habit.startKey(days) <= key && habit.isDueOn(day, days))) {
        due.add(habit);
        if (isDone) done.add(habit.id!);
      } else {
        rest.add(habit);
      }
    }
  }

  final DateTime day;
  final due = <Habit>[];
  final rest = <Habit>[];
  final done = <int>{};

  double get progress => due.isEmpty ? 0 : done.length / due.length;
  bool get complete => due.isNotEmpty && done.length == due.length;
  Iterable<Habit> get pending => due.where((h) => !done.contains(h.id));
}
