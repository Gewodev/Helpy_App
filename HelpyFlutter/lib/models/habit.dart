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
  IconData get icon => habitIconForKey(iconKey);

  HabitSchedule get schedule =>
      parseHabitSchedule(reminderTime, targetDaysPerWeek);
  HabitFrequency get frequency => schedule.frequency;
  String? get reminderClock => schedule.time;
  DateTime? get reminderDate => schedule.reminderDate;

  String get frequencySummary {
    final s = schedule;
    return switch (s.frequency) {
      HabitFrequency.daily => 'Diario',
      HabitFrequency.monthly =>
        s.reminderDate != null
            ? 'Mensual · día ${s.reminderDate!.day}'
            : 'Mensual',
      HabitFrequency.weekly =>
        s.weekdays.isNotEmpty
            ? 'Semanal · ${s.weekdays.length} d/sem'
            : 'Semanal · $targetDaysPerWeek d/sem',
    };
  }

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
  (key: 'checklist', label: 'Checklist', icon: Icons.checklist_rounded),
  (key: 'water', label: 'Agua', icon: Icons.water_drop_rounded),
  (key: 'book', label: 'Lectura', icon: Icons.menu_book_rounded),
  (key: 'walk', label: 'Movimiento', icon: Icons.directions_walk_rounded),
  (key: 'focus', label: 'Estudio', icon: Icons.psychology_rounded),
  (key: 'sleep', label: 'Descanso', icon: Icons.bedtime_rounded),
  (key: 'leaf', label: 'Alimentación', icon: Icons.eco_rounded),
  (key: 'bolt', label: 'Energía', icon: Icons.bolt_rounded),
  (key: 'self_care', label: 'Calma', icon: Icons.self_improvement_rounded),
  (key: 'fitness', label: 'Entreno', icon: Icons.fitness_center_rounded),
  (key: 'run', label: 'Correr', icon: Icons.directions_run_rounded),
  (key: 'write', label: 'Escritura', icon: Icons.edit_note_rounded),
  (key: 'code', label: 'Código', icon: Icons.code_rounded),
  (key: 'finance', label: 'Finanzas', icon: Icons.savings_rounded),
  (key: 'language', label: 'Idiomas', icon: Icons.translate_rounded),
  (key: 'music', label: 'Música', icon: Icons.music_note_rounded),
  (key: 'heart', label: 'Salud', icon: Icons.favorite_rounded),
];

IconData habitIconForKey(String key) {
  for (final item in habitIconChoices) {
    if (item.key == key) return item.icon;
  }
  return Icons.check_circle_outline_rounded;
}

String habitIconLabelForKey(String key) {
  for (final item in habitIconChoices) {
    if (item.key == key) return item.label;
  }
  return 'Hábito';
}

const starterHabitTemplates = [
  (
    title: 'Beber 2 L de agua',
    iconKey: 'water',
    colorValue: 0xFF0A84FF,
    targetDays: 7,
  ),
  (
    title: 'Leer 20 minutos',
    iconKey: 'book',
    colorValue: 0xFF5E5CE6,
    targetDays: 6,
  ),
  (
    title: 'Caminar 30 minutos',
    iconKey: 'walk',
    colorValue: 0xFFE09132,
    targetDays: 5,
  ),
  (
    title: 'Bloque sin distracciones',
    iconKey: 'focus',
    colorValue: 0xFFE15B64,
    targetDays: 5,
  ),
  (
    title: 'Dormir al menos 7 h',
    iconKey: 'sleep',
    colorValue: 0xFFAF52DE,
    targetDays: 7,
  ),
];

int habitDayKey(DateTime day) =>
    DateTime(day.year, day.month, day.day).millisecondsSinceEpoch;

/// Current active consecutive-day streak ending today or yesterday.
int habitCurrentStreak(Set<int> completedDayKeys, DateTime today) {
  final todayMidnight = DateTime(today.year, today.month, today.day);
  final todayKey = habitDayKey(todayMidnight);
  final startOffset = completedDayKeys.contains(todayKey) ? 0 : 1;
  var streak = 0;
  for (var offset = startOffset; offset < 365; offset++) {
    final day = DateTime(
      todayMidnight.year,
      todayMidnight.month,
      todayMidnight.day - offset,
    );
    if (!completedDayKeys.contains(habitDayKey(day))) break;
    streak++;
  }
  return streak;
}

double habitCompletionRate(
  Set<int> completedDayKeys,
  DateTime today,
  int days,
) {
  if (days <= 0) return 0;
  var count = 0;
  for (var i = 0; i < days; i++) {
    final day = DateTime(today.year, today.month, today.day - i);
    if (completedDayKeys.contains(habitDayKey(day))) count++;
  }
  return count / days;
}
