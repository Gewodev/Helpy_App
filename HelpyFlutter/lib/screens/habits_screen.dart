import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../models/habit.dart';
import '../providers/app_provider.dart';
import '../theme/app_colors.dart';
import '../widgets/common_widgets.dart';

class HabitsScreen extends StatefulWidget {
  const HabitsScreen({
    super.key,
    this.sectionNotifier,
    this.embedded = false,
    this.addRequest = 0,
    this.active = true,
  });

  final ValueNotifier<int>? sectionNotifier;
  final bool embedded;
  final int addRequest;
  final bool active;

  @override
  State<HabitsScreen> createState() => _HabitsScreenState();
}

class _HabitsScreenState extends State<HabitsScreen> {
  int _section = 0;

  @override
  void initState() {
    super.initState();
    final external = widget.sectionNotifier;
    if (external != null) {
      _section = external.value;
      external.addListener(_onExternalSection);
    }
    if (widget.addRequest > 0) _openRequestedEditor();
  }

  @override
  void didUpdateWidget(covariant HabitsScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.sectionNotifier != widget.sectionNotifier) {
      oldWidget.sectionNotifier?.removeListener(_onExternalSection);
      final next = widget.sectionNotifier;
      if (next != null) {
        _section = next.value;
        next.addListener(_onExternalSection);
      }
    }
    if (widget.addRequest != oldWidget.addRequest) _openRequestedEditor();
  }

  void _openRequestedEditor() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (_section != 0) _setSection(0);
      _openCreateHabit();
    });
  }

  void _onExternalSection() {
    final next = widget.sectionNotifier?.value ?? 0;
    if (mounted && _section != next) {
      setState(() => _section = next);
    }
  }

  @override
  void dispose() {
    widget.sectionNotifier?.removeListener(_onExternalSection);
    super.dispose();
  }

  void _setSection(int value) {
    setState(() => _section = value);
    if (widget.sectionNotifier != null &&
        widget.sectionNotifier!.value != value) {
      widget.sectionNotifier!.value = value;
    }
  }

  Future<void> _openCreateHabit({Habit? habit}) async {
    final result =
        await showModalBottomSheet<
          ({
            String title,
            String iconKey,
            int colorValue,
            int targetDays,
            String? reminderTime,
          })
        >(
          context: context,
          isScrollControlled: true,
          builder: (_) => _CreateHabitSheet(habit: habit),
        );
    if (result == null || result.title.isEmpty || !mounted) return;
    try {
      final app = context.read<AppProvider>();
      if (habit == null) {
        await app.addHabit(
          result.title,
          iconKey: result.iconKey,
          colorValue: result.colorValue,
          targetDaysPerWeek: result.targetDays,
          reminderTime: result.reminderTime,
        );
      } else {
        await app.updateHabit(
          habit.copyWith(
            title: result.title,
            iconKey: result.iconKey,
            colorValue: result.colorValue,
            targetDaysPerWeek: result.targetDays,
            reminderTime: result.reminderTime,
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        showToast(context, 'No se pudo guardar el hábito.', error: true);
      }
    }
  }

  static bool _isReminderDue(Habit habit, DateTime now) {
    final clock = habit.reminderClock;
    if (clock == null || !clock.contains(':')) return false;
    final parts = clock.split(':');
    final h = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1]);
    if (h == null || m == null) return false;
    return (now.hour * 60 + now.minute) >= (h * 60 + m);
  }

  Future<void> _toggleHabit(Habit habit) async {
    final id = habit.id;
    if (id == null) return;
    HapticFeedback.lightImpact();
    try {
      await context.read<AppProvider>().toggleHabit(id, DateTime.now());
    } catch (_) {
      if (mounted) {
        showToast(context, 'No se pudo actualizar el hábito.', error: true);
      }
    }
  }

  Future<void> _deleteHabit(Habit habit) async {
    final id = habit.id;
    if (id == null) return;
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: const Text('Quitar hábito'),
        content: Text('¿Deseas eliminar «${habit.title}» y su historial?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog, false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialog, true),
            child: const Text('Quitar'),
          ),
        ],
      ),
    );
    if (confirm != true || !mounted) return;
    try {
      await context.read<AppProvider>().deleteHabit(id);
    } catch (_) {
      if (mounted) {
        showToast(context, 'No se pudo quitar el hábito.', error: true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = HelpyTokens.of(context);
    final app = context.watch<AppProvider>();
    final now = DateTime.now();
    final habits = app.habits;
    final doneToday = app.habitsDoneCountOn(now);
    final total = habits.length;
    final todayPct = total == 0 ? 0 : ((doneToday / total) * 100).round();

    final pendingReminders = <int>{};
    final completedByDay = <int, int>{};
    var weeklyCompleted = 0;
    var bestStreak = 0;

    if (_section == 0) {
      for (final habit in habits) {
        final id = habit.id;
        if (id == null) continue;
        final days = app.habitDaysFor(id);
        final streak = habitCurrentStreak(days, now);
        if (streak > bestStreak) bestStreak = streak;
        if (!app.isHabitDoneOn(id, now) && _isReminderDue(habit, now)) {
          pendingReminders.add(id);
        }
        for (final dayKey in days) {
          completedByDay.update(
            dayKey,
            (count) => count + 1,
            ifAbsent: () => 1,
          );
        }
        for (var i = 0; i < 7; i++) {
          final d = DateTime(now.year, now.month, now.day - i);
          if (days.contains(habitDayKey(d))) weeklyCompleted++;
        }
      }
    }

    final globalStreak = habitCurrentStreak(completedByDay.keys.toSet(), now);
    final weeklyPossible = total * 7;
    final weeklyPct = weeklyPossible == 0
        ? 0
        : ((weeklyCompleted / weeklyPossible) * 100).round();

    return SafeArea(
      top: !widget.embedded,
      child: ResponsiveBody(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 32),
          children: [
            ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 44),
              child: Row(
                children: [
                  const LogoMark(size: 30),
                  Expanded(
                    child: Center(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: c.surface,
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(color: c.border),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.local_fire_department_rounded,
                                size: 16,
                                color: globalStreak > 0
                                    ? const Color(0xFFF59E0B)
                                    : c.inkFaint,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                '$globalStreak',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w800,
                                  color: globalStreak > 0
                                      ? const Color(0xFFD97706)
                                      : c.ink,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              for (var i = 0; i < 7; i++) ...[
                                Builder(
                                  builder: (_) {
                                    final day = DateTime(
                                      now.year,
                                      now.month,
                                      now.day - 6 + i,
                                    );
                                    final done =
                                        (completedByDay[habitDayKey(day)] ??
                                            0) >
                                        0;
                                    return AnimatedContainer(
                                      duration: const Duration(
                                        milliseconds: 280,
                                      ),
                                      curve: Curves.easeOutCubic,
                                      width: 8,
                                      height: 8,
                                      margin: EdgeInsets.only(
                                        right: i < 6 ? 3 : 0,
                                      ),
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: done
                                            ? const Color(0xFFF59E0B)
                                            : c.border,
                                      ),
                                    );
                                  },
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  Material(
                    color: c.accent,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: IconButton(
                      tooltip: 'Agregar hábito',
                      constraints: const BoxConstraints.tightFor(
                        width: 38,
                        height: 38,
                      ),
                      padding: EdgeInsets.zero,
                      icon: Icon(
                        Icons.add_rounded,
                        size: 21,
                        color: c.onAccent,
                      ),
                      onPressed: () => _openCreateHabit(),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            AppCard(
              borderRadius: 20,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.local_fire_department_rounded,
                        size: 19,
                        color: c.carbs,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          globalStreak == 1
                              ? 'Racha: 1 día'
                              : 'Racha: $globalStreak días',
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w800,
                            color: c.ink,
                          ),
                        ),
                      ),
                      Text(
                        '$doneToday/$total hoy',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: c.inkSoft,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      for (var i = 6; i >= 0; i--)
                        Expanded(
                          child: Builder(
                            builder: (_) {
                              const labels = [
                                'L',
                                'M',
                                'X',
                                'J',
                                'V',
                                'S',
                                'D',
                              ];
                              final d = DateTime(
                                now.year,
                                now.month,
                                now.day - i,
                              );
                              final doneCount =
                                  completedByDay[habitDayKey(d)] ?? 0;
                              final isToday = i == 0;
                              final hit = doneCount > 0;
                              return Column(
                                children: [
                                  AnimatedContainer(
                                    duration: const Duration(milliseconds: 220),
                                    curve: Curves.easeOutCubic,
                                    width: 32,
                                    height: 32,
                                    alignment: Alignment.center,
                                    decoration: BoxDecoration(
                                      color: hit ? c.accent : c.tint,
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: isToday
                                            ? c.ink
                                            : (hit ? c.accent : c.border),
                                        width: isToday ? 1.8 : 1.0,
                                      ),
                                    ),
                                    child: Text(
                                      labels[d.weekday - 1],
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w800,
                                        color: hit ? c.onAccent : c.inkSoft,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    '${d.day}',
                                    style: TextStyle(
                                      fontSize: 10.5,
                                      fontWeight: isToday
                                          ? FontWeight.w800
                                          : FontWeight.w600,
                                      color: isToday ? c.ink : c.inkFaint,
                                      fontFeatures: const [
                                        FontFeature.tabularFigures(),
                                      ],
                                    ),
                                  ),
                                ],
                              );
                            },
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            ...[
              LayoutBuilder(
                builder: (context, constraints) {
                  final heatmapInnerWidth =
                      ((constraints.maxWidth - 10) * (13 / 21) - 28).clamp(
                        80.0,
                        400.0,
                      );

                  final heatmapCard = AppCard(
                    borderRadius: 20,
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                'Progreso',
                                style: TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w800,
                                  color: c.ink,
                                ),
                              ),
                            ),
                            Text(
                              '10 sem',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: c.inkSoft,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Semantics(
                          label: 'Calendario de actividad de todos los hábitos',
                          child: _GlobalHabitHeatmap(
                            today: now,
                            completedByDay: completedByDay,
                            maxHabits: total == 0 ? 1 : total,
                            weeks: 10,
                            availableWidth: heatmapInnerWidth,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Align(
                          alignment: Alignment.centerRight,
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  'Menos',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: c.inkFaint,
                                  ),
                                ),
                                const SizedBox(width: 6),
                                for (final alpha in [0.0, 0.28, 0.60, 1.0]) ...[
                                  Container(
                                    width: 10,
                                    height: 10,
                                    margin: const EdgeInsets.only(right: 3),
                                    decoration: BoxDecoration(
                                      color: alpha == 0.0
                                          ? c.tint
                                          : c.lime.withValues(alpha: alpha),
                                      borderRadius: BorderRadius.circular(3),
                                    ),
                                  ),
                                ],
                                const SizedBox(width: 3),
                                Text(
                                  'Más',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: c.inkFaint,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  );

                  final statsCard = _DailyIntensityBarsCard(
                    today: now,
                    completedByDay: completedByDay,
                    maxHabits: total == 0 ? 1 : total,
                    streak: globalStreak,
                    todayPct: todayPct,
                    weeklyPct: weeklyPct,
                  );

                  return IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(flex: 13, child: heatmapCard),
                        const SizedBox(width: 10),
                        Expanded(flex: 8, child: statsCard),
                      ],
                    ),
                  );
                },
              ),
              const SizedBox(height: 20),
              SectionHeader(
                'Tus hábitos',
                trailing: total == 0 ? null : '$doneToday de $total hoy',
              ),
              const SizedBox(height: 10),
              if (habits.isEmpty) ...[
                AppCard(
                  padding: const EdgeInsets.all(18),
                  child: Text(
                    'Aún no has creado hábitos. Pulsa el botón + arriba para añadir el primero.',
                    style: Theme.of(
                      context,
                    ).textTheme.bodyMedium?.copyWith(color: c.inkSoft),
                  ),
                ),
              ] else ...[
                for (var i = 0; i < habits.length; i++) ...[
                  if (i > 0) const SizedBox(height: 10),
                  _HabitTileCard(
                    habit: habits[i],
                    today: now,
                    doneToday:
                        habits[i].id != null &&
                        app.isHabitDoneOn(habits[i].id!, now),
                    reminderDue:
                        habits[i].id != null &&
                        pendingReminders.contains(habits[i].id!),
                    completedDays: habits[i].id == null
                        ? const {}
                        : app.habitDaysFor(habits[i].id!),
                    onToggle: () => _toggleHabit(habits[i]),
                    onEdit: () => _openCreateHabit(habit: habits[i]),
                    onDelete: () => _deleteHabit(habits[i]),
                  ),
                ],
              ],
            ],
          ],
        ),
      ),
    );
  }
}

class _DailyIntensityBarsCard extends StatelessWidget {
  const _DailyIntensityBarsCard({
    required this.today,
    required this.completedByDay,
    required this.maxHabits,
    required this.streak,
    required this.todayPct,
    required this.weeklyPct,
  });

  final DateTime today;
  final Map<int, int> completedByDay;
  final int maxHabits;
  final int streak;
  final int todayPct;
  final int weeklyPct;

  static const _dayInitials = ['L', 'M', 'X', 'J', 'V', 'S', 'D'];

  @override
  Widget build(BuildContext context) {
    final c = HelpyTokens.of(context);
    final todayMid = DateTime(today.year, today.month, today.day);
    final days = List.generate(
      7,
      (i) => DateTime(todayMid.year, todayMid.month, todayMid.day - 6 + i),
    );
    return AppCard(
      borderRadius: 20,
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Intensidad',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: c.ink,
                  ),
                ),
              ),
              Text(
                '$weeklyPct%',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: c.success,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Expanded(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (var i = 0; i < days.length; i++) ...[
                  if (i > 0) const SizedBox(width: 4),
                  Expanded(
                    child: Builder(
                      builder: (_) {
                        final d = days[i];
                        final count = completedByDay[habitDayKey(d)] ?? 0;
                        final ratio = (count / maxHabits).clamp(0.0, 1.0);
                        final barColor = count == 0
                            ? c.tint
                            : ratio < 0.4
                            ? c.carbs
                            : ratio < 0.8
                            ? c.fat
                            : c.success;
                        final isToday = isSameDay(d, todayMid);
                        return Column(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            Expanded(
                              child: Align(
                                alignment: Alignment.bottomCenter,
                                child: FractionallySizedBox(
                                  widthFactor: 1,
                                  heightFactor: count == 0
                                      ? 0.14
                                      : ratio.clamp(0.22, 1.0),
                                  child: DecoratedBox(
                                    decoration: BoxDecoration(
                                      color: barColor,
                                      borderRadius: BorderRadius.circular(5),
                                      border: isToday
                                          ? Border.all(color: c.ink, width: 1.2)
                                          : null,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 5),
                            Text(
                              _dayInitials[d.weekday - 1],
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: isToday
                                    ? FontWeight.w800
                                    : FontWeight.w600,
                                color: isToday ? c.ink : c.inkFaint,
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 10),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.local_fire_department_rounded,
                  size: 14,
                  color: c.warning,
                ),
                const SizedBox(width: 3),
                Text(
                  '${streak}d',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: c.ink,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  'Hoy $todayPct%',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: c.inkSoft,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _GlobalHabitHeatmap extends StatelessWidget {
  const _GlobalHabitHeatmap({
    required this.today,
    required this.completedByDay,
    required this.maxHabits,
    required this.availableWidth,
    this.weeks = 10,
  });

  final DateTime today;
  final Map<int, int> completedByDay;
  final int maxHabits;
  final double availableWidth;
  final int weeks;

  @override
  Widget build(BuildContext context) {
    final c = HelpyTokens.of(context);
    final todayMid = DateTime(today.year, today.month, today.day);
    final totalDays = weeks * 7;
    final start = DateTime(
      todayMid.year,
      todayMid.month,
      todayMid.day - totalDays + 1,
    );
    const gap = 3.0;
    final cellSize = ((availableWidth - gap * (weeks - 1)) / weeks).clamp(
      8.0,
      20.0,
    );
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        for (var col = 0; col < weeks; col++)
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (var row = 0; row < 7; row++) ...[
                if (row > 0) const SizedBox(height: gap),
                Builder(
                  builder: (_) {
                    final day = DateTime(
                      start.year,
                      start.month,
                      start.day + col * 7 + row,
                    );
                    final count = completedByDay[habitDayKey(day)] ?? 0;
                    final ratio = (count / maxHabits).clamp(0.0, 1.0);
                    final color = count == 0
                        ? c.tint
                        : ratio < 0.4
                        ? c.lime.withValues(alpha: 0.30)
                        : ratio < 0.8
                        ? c.lime.withValues(alpha: 0.62)
                        : c.lime;
                    final isToday = isSameDay(day, todayMid);
                    return Container(
                      width: cellSize,
                      height: cellSize,
                      decoration: BoxDecoration(
                        color: color,
                        borderRadius: BorderRadius.circular(4),
                        border: isToday
                            ? Border.all(color: c.ink, width: 1.4)
                            : null,
                      ),
                    );
                  },
                ),
              ],
            ],
          ),
      ],
    );
  }
}

class _HabitTileCard extends StatelessWidget {
  const _HabitTileCard({
    required this.habit,
    required this.today,
    required this.doneToday,
    required this.reminderDue,
    required this.completedDays,
    required this.onToggle,
    required this.onEdit,
    required this.onDelete,
  });

  final Habit habit;
  final DateTime today;
  final bool doneToday;
  final bool reminderDue;
  final Set<int> completedDays;
  final VoidCallback onToggle;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final c = HelpyTokens.of(context);
    final streak = habitCurrentStreak(completedDays, today);
    final clock = habit.reminderClock;
    final rDate = habit.reminderDate;
    final dateLabel = rDate == null
        ? null
        : '${rDate.day} ${kSpanishMonths[rDate.month - 1].substring(0, 3)}';
    final onHabitColor = contrastOnColor(habit.color);
    final metaParts = <String>[
      habit.frequencySummary,
      if (clock != null)
        (dateLabel != null ? '$clock · $dateLabel' : clock)
      else
        ?dateLabel,
      if (streak > 0) '🔥 ${streak}d',
    ];

    return AppCard(
      borderRadius: 20,
      padding: const EdgeInsets.fromLTRB(14, 14, 6, 14),
      borderColor: doneToday ? habit.color.withValues(alpha: 0.48) : c.border,
      onTap: onToggle,
      child: Row(
        children: [
          DecoratedBox(
            decoration: BoxDecoration(
              color: habit.color.withValues(alpha: doneToday ? 0.22 : 0.12),
              borderRadius: BorderRadius.circular(14),
            ),
            child: SizedBox.square(
              dimension: 46,
              child: Icon(habit.icon, size: 22, color: habit.color),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  habit.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: 'Manrope',
                    fontSize: 15.5,
                    fontWeight: FontWeight.w800,
                    color: c.ink,
                    decoration: doneToday ? TextDecoration.lineThrough : null,
                    decorationColor: c.inkSoft,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  metaParts.join(' · '),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: reminderDue ? c.warning : c.inkSoft,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    for (var i = 6; i >= 0; i--) ...[
                      if (i < 6) const SizedBox(width: 4),
                      Builder(
                        builder: (_) {
                          final d = DateTime(
                            today.year,
                            today.month,
                            today.day - i,
                          );
                          final hit = completedDays.contains(habitDayKey(d));
                          return Container(
                            width: 14,
                            height: 4.5,
                            decoration: BoxDecoration(
                              color: hit ? habit.color : c.tint,
                              borderRadius: BorderRadius.circular(999),
                            ),
                          );
                        },
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Semantics(
            button: true,
            checked: doneToday,
            label: doneToday
                ? 'Marcar ${habit.title} como pendiente'
                : 'Marcar ${habit.title} hoy',
            child: Tooltip(
              message: doneToday
                  ? 'Marcar ${habit.title} como pendiente'
                  : 'Marcar ${habit.title} hoy',
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: onToggle,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 160),
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: doneToday ? habit.color : Colors.transparent,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: doneToday ? habit.color : c.border,
                      width: 1.8,
                    ),
                  ),
                  child: Icon(
                    Icons.check_rounded,
                    size: 18,
                    color: doneToday ? onHabitColor : c.inkFaint,
                  ),
                ),
              ),
            ),
          ),
          PopupMenuButton<String>(
            tooltip: 'Opciones de ${habit.title}',
            onSelected: (value) {
              if (value == 'edit') {
                onEdit();
              } else if (value == 'delete') {
                onDelete();
              }
            },
            itemBuilder: (_) => [
              const PopupMenuItem(
                value: 'edit',
                child: Row(
                  children: [
                    Icon(Icons.edit_outlined, size: 18),
                    SizedBox(width: 10),
                    Text('Editar hábito'),
                  ],
                ),
              ),
              PopupMenuItem(
                value: 'delete',
                child: Row(
                  children: [
                    Icon(
                      Icons.delete_outline_rounded,
                      size: 18,
                      color: c.danger,
                    ),
                    const SizedBox(width: 10),
                    Text('Eliminar', style: TextStyle(color: c.danger)),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CreateHabitSheet extends StatefulWidget {
  const _CreateHabitSheet({this.habit});

  final Habit? habit;

  @override
  State<_CreateHabitSheet> createState() => _CreateHabitSheetState();
}

class _CreateHabitSheetState extends State<_CreateHabitSheet> {
  static const _weekdayLabels = ['L', 'M', 'X', 'J', 'V', 'S', 'D'];

  late final TextEditingController _titleCtrl;
  late String _iconKey;
  late int _colorValue;
  late HabitFrequency _frequency;
  late Set<int> _weekdays;
  late bool _reminderEnabled;
  String? _reminderClock;
  DateTime? _reminderDate;

  @override
  void initState() {
    super.initState();
    final h = widget.habit;
    _titleCtrl = TextEditingController(text: h?.title ?? '');
    _iconKey = h?.iconKey ?? habitIconChoices.first.key;
    _colorValue = h?.colorValue ?? habitColorChoices.first;
    final schedule =
        h?.schedule ?? const HabitSchedule(frequency: HabitFrequency.daily);
    _frequency = schedule.frequency;
    _weekdays = schedule.weekdays.isNotEmpty
        ? Set<int>.from(schedule.weekdays)
        : {1, 2, 3, 4, 5};
    _reminderClock = schedule.time;
    _reminderDate = schedule.reminderDate;
    _reminderEnabled = _reminderClock != null || _reminderDate != null;
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    super.dispose();
  }

  int get _computedTargetDays => switch (_frequency) {
    HabitFrequency.daily => 7,
    HabitFrequency.weekly =>
      _weekdays.isEmpty ? 3 : _weekdays.length.clamp(1, 7),
    HabitFrequency.monthly => 1,
  };

  Future<void> _pickTime() async {
    final clock = _reminderClock ?? '08:00';
    final parts = clock.split(':');
    final initial = TimeOfDay(
      hour: int.tryParse(parts[0]) ?? 8,
      minute: parts.length > 1 ? (int.tryParse(parts[1]) ?? 0) : 0,
    );
    final picked = await showTimePicker(context: context, initialTime: initial);
    if (picked == null || !mounted) return;
    final hh = picked.hour.toString().padLeft(2, '0');
    final mm = picked.minute.toString().padLeft(2, '0');
    setState(() {
      _reminderEnabled = true;
      _reminderClock = '$hh:$mm';
    });
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final initial = _reminderDate ?? today;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial.isBefore(today) ? today : initial,
      firstDate: today,
      lastDate: DateTime(today.year + 3),
    );
    if (picked == null || !mounted) return;
    setState(() {
      _reminderEnabled = true;
      _reminderDate = picked;
    });
  }

  String _formatDate(DateTime date) =>
      '${date.day} ${kSpanishMonths[date.month - 1].substring(0, 3)} ${date.year}';

  bool _showIconPopover = false;
  static const _inlineIconKeys = <String>[
    'water',
    'leaf',
    'sleep',
    'heart',
    'fitness',
    'run',
    'walk',
    'bolt',
    'book',
    'focus',
    'self_care',
    'write',
    'checklist',
    'code',
    'finance',
    'language',
    'music',
  ];

  void _toggleIconPopover() {
    setState(() => _showIconPopover = !_showIconPopover);
  }

  @override
  Widget build(BuildContext context) {
    final c = HelpyTokens.of(context);
    final selectedColor = Color(_colorValue);
    final onSelectedColor = selectedColor.computeLuminance() > 0.55
        ? Colors.black
        : Colors.white;
    final inset = MediaQuery.viewInsetsOf(context).bottom;

    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(20, 8, 20, 22 + inset),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Tooltip(
                  message: 'Cambiar ícono',
                  child: InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: _toggleIconPopover,
                    child: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        DecoratedBox(
                          decoration: BoxDecoration(
                            color: selectedColor.withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: selectedColor.withValues(alpha: 0.35),
                            ),
                          ),
                          child: SizedBox.square(
                            dimension: 48,
                            child: Icon(
                              habitIconForKey(_iconKey),
                              size: 24,
                              color: selectedColor,
                            ),
                          ),
                        ),
                        Positioned(
                          right: -3,
                          bottom: -3,
                          child: Container(
                            width: 18,
                            height: 18,
                            decoration: BoxDecoration(
                              color: c.surface,
                              shape: BoxShape.circle,
                              border: Border.all(color: c.border),
                            ),
                            child: Icon(
                              Icons.edit_rounded,
                              size: 11,
                              color: c.ink,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.habit == null ? 'Nuevo hábito' : 'Editar hábito',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      Text(
                        'Toca el ícono para cambiarlo · ${_frequency.label}',
                        style: Theme.of(
                          context,
                        ).textTheme.bodySmall?.copyWith(color: c.inkSoft),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            AnimatedCrossFade(
              duration: const Duration(milliseconds: 180),
              crossFadeState: _showIconPopover
                  ? CrossFadeState.showSecond
                  : CrossFadeState.showFirst,
              firstChild: const SizedBox.shrink(),
              secondChild: Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: c.tint,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: c.border),
                  ),
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final key in _inlineIconKeys)
                        InkWell(
                          borderRadius: BorderRadius.circular(10),
                          onTap: () => setState(() {
                            _iconKey = key;
                            _showIconPopover = false;
                          }),
                          child: Container(
                            width: 40,
                            height: 40,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: key == _iconKey
                                  ? selectedColor.withValues(alpha: 0.2)
                                  : c.surface,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: key == _iconKey
                                    ? selectedColor
                                    : c.border,
                                width: key == _iconKey ? 1.6 : 1,
                              ),
                            ),
                            child: Icon(
                              habitIconForKey(key),
                              size: 20,
                              color: key == _iconKey
                                  ? selectedColor
                                  : c.inkSoft,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _titleCtrl,
              maxLength: 56,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Nombre del hábito',
                hintText: 'Ej. Leer 20 min, Beber 2 L de agua',
                counterText: '',
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Frecuencia',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: c.ink,
              ),
            ),
            const SizedBox(height: 8),
            SegmentedButton<HabitFrequency>(
              showSelectedIcon: false,
              segments: const [
                ButtonSegment(
                  value: HabitFrequency.daily,
                  label: Text('Diario'),
                ),
                ButtonSegment(
                  value: HabitFrequency.weekly,
                  label: Text('Semanal'),
                ),
                ButtonSegment(
                  value: HabitFrequency.monthly,
                  label: Text('Mensual'),
                ),
              ],
              selected: {_frequency},
              onSelectionChanged: (values) =>
                  setState(() => _frequency = values.single),
            ),
            if (_frequency == HabitFrequency.weekly) ...[
              const SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  for (var day = 1; day <= 7; day++)
                    Expanded(
                      child: Padding(
                        padding: EdgeInsets.only(right: day < 7 ? 5 : 0),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(10),
                          onTap: () {
                            setState(() {
                              if (_weekdays.contains(day)) {
                                if (_weekdays.length > 1) _weekdays.remove(day);
                              } else {
                                _weekdays.add(day);
                              }
                            });
                          },
                          child: Container(
                            height: 36,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: _weekdays.contains(day)
                                  ? selectedColor
                                  : c.tint,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: _weekdays.contains(day)
                                    ? selectedColor
                                    : c.border,
                              ),
                            ),
                            child: Text(
                              _weekdayLabels[day - 1],
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                color: _weekdays.contains(day)
                                    ? onSelectedColor
                                    : c.ink,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ],
            const SizedBox(height: 16),
            Text(
              'Color',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: c.ink,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                for (final hex in habitColorChoices)
                  Builder(
                    builder: (_) {
                      final color = Color(hex);
                      final selected = hex == _colorValue;
                      final checkColor = color.computeLuminance() > 0.55
                          ? Colors.black
                          : Colors.white;
                      return InkWell(
                        customBorder: const CircleBorder(),
                        onTap: () => setState(() => _colorValue = hex),
                        child: Container(
                          width: 34,
                          height: 34,
                          decoration: BoxDecoration(
                            color: color,
                            shape: BoxShape.circle,
                            border: selected
                                ? Border.all(color: c.ink, width: 2.2)
                                : null,
                          ),
                          child: selected
                              ? Icon(
                                  Icons.check_rounded,
                                  size: 18,
                                  color: checkColor,
                                )
                              : null,
                        ),
                      );
                    },
                  ),
              ],
            ),
            const SizedBox(height: 16),
            AppCard(
              borderRadius: 14,
              padding: EdgeInsets.zero,
              color: c.surface,
              child: Column(
                children: [
                  SwitchListTile.adaptive(
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 2,
                    ),
                    title: Text(
                      'Recordatorio',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: c.ink,
                      ),
                    ),
                    subtitle: Text(
                      'Define hora y fecha de aviso',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                    value: _reminderEnabled,
                    onChanged: (enabled) => setState(() {
                      _reminderEnabled = enabled;
                      if (enabled) {
                        _reminderClock ??= '08:00';
                      } else {
                        _reminderClock = null;
                        _reminderDate = null;
                      }
                    }),
                  ),
                  if (_reminderEnabled) ...[
                    Divider(height: 1, color: c.border),
                    ListTile(
                      dense: true,
                      leading: Icon(
                        Icons.schedule_rounded,
                        color: selectedColor,
                      ),
                      title: Text(
                        'Hora para recordar',
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                          color: c.ink,
                        ),
                      ),
                      trailing: PillBadge(
                        label: _reminderClock ?? '08:00',
                        background: c.tint,
                        foreground: c.ink,
                        borderColor: c.border,
                      ),
                      onTap: _pickTime,
                    ),
                    Divider(height: 1, color: c.border),
                    ListTile(
                      dense: true,
                      leading: Icon(Icons.event_rounded, color: selectedColor),
                      title: Text(
                        'Fecha para recordar',
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                          color: c.ink,
                        ),
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          PillBadge(
                            label: _reminderDate == null
                                ? 'Elegir fecha'
                                : _formatDate(_reminderDate!),
                            background: c.tint,
                            foreground: c.ink,
                            borderColor: c.border,
                          ),
                          if (_reminderDate != null)
                            IconButton(
                              tooltip: 'Quitar fecha',
                              visualDensity: VisualDensity.compact,
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints.tightFor(
                                width: 28,
                                height: 28,
                              ),
                              onPressed: () =>
                                  setState(() => _reminderDate = null),
                              icon: Icon(
                                Icons.close_rounded,
                                size: 16,
                                color: c.inkSoft,
                              ),
                            ),
                        ],
                      ),
                      onTap: _pickDate,
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 18),
            ActionPillButton(
              label: widget.habit == null ? 'Crear hábito' : 'Guardar cambios',
              icon: Icons.check_rounded,
              onPressed: () {
                final title = _titleCtrl.text.trim();
                if (title.isEmpty) return;
                final encodedSchedule = encodeHabitSchedule(
                  frequency: _frequency,
                  time: _reminderEnabled ? (_reminderClock ?? '08:00') : null,
                  reminderDate: _reminderEnabled ? _reminderDate : null,
                  weekdays: _frequency == HabitFrequency.weekly
                      ? _weekdays
                      : const {},
                );
                Navigator.pop(context, (
                  title: title,
                  iconKey: _iconKey,
                  colorValue: _colorValue,
                  targetDays: _computedTargetDays,
                  reminderTime: encodedSchedule,
                ));
              },
            ),
          ],
        ),
      ),
    );
  }
}
