import 'package:flutter/material.dart';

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
  0xFF0071E3, // Azul Apple
  0xFF5E5CE6, // Índigo
  0xFFE15B64, // Coral
  0xFFE09132, // Ámbar
  0xFFAF52DE, // Amatista
  0xFF34C759, // Esmeralda suave
];

const habitIconChoices = <({String key, String label, IconData icon})>[
  (key: 'water', label: 'Agua', icon: Icons.water_drop_outlined),
  (key: 'book', label: 'Lectura', icon: Icons.menu_book_rounded),
  (key: 'walk', label: 'Movimiento', icon: Icons.directions_walk_rounded),
  (key: 'focus', label: 'Estudio', icon: Icons.psychology_outlined),
  (key: 'sleep', label: 'Descanso', icon: Icons.bedtime_outlined),
  (key: 'leaf', label: 'Alimentación', icon: Icons.eco_outlined),
  (key: 'bolt', label: 'Energía', icon: Icons.bolt_rounded),
  (key: 'self_care', label: 'Calma', icon: Icons.self_improvement_rounded),
];

IconData habitIconForKey(String key) {
  for (final item in habitIconChoices) {
    if (item.key == key) return item.icon;
  }
  return Icons.check_circle_outline_rounded;
}

const starterHabitTemplates = [
  (
    title: 'Beber 2 L de agua',
    iconKey: 'water',
    colorValue: 0xFF0071E3,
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
