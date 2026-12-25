import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../models/habit.dart';
import '../providers/app_provider.dart';
import '../theme/app_colors.dart';
import '../widgets/common_widgets.dart';
import '../widgets/habit_widgets.dart';
import 'habit_editor.dart';

/// Historial de un hábito: rachas, mes con días editables y últimas semanas.
class HabitDetailScreen extends StatefulWidget {
  const HabitDetailScreen({super.key, required this.habitId});

  final int habitId;

  @override
  State<HabitDetailScreen> createState() => _HabitDetailScreenState();
}

class _HabitDetailScreenState extends State<HabitDetailScreen> {
  late DateTime _month;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _month = DateTime(now.year, now.month);
  }

  Future<void> _toggle(DateTime day) async {
    HapticFeedback.lightImpact();
    try {
      await context.read<AppProvider>().toggleHabit(widget.habitId, day);
    } catch (_) {
      if (mounted) {
        showToast(context, 'No se pudo cambiar ese día.', error: true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = HelpyTokens.of(context);
    final text = Theme.of(context).textTheme;
    final app = context.watch<AppProvider>();
    final habit = app.habits.where((h) => h.id == widget.habitId).firstOrNull;
    // Al eliminarlo la página se cierra; mientras tanto no dibuja nada.
    if (habit == null) return const Scaffold();
    final now = DateTime.now();
    final done = app.habitDaysFor(widget.habitId);
    final streak = HabitStreak.of(habit, done, now);
    final month = habitCompletion(
      habit,
      done,
      DateTime(now.year, now.month, now.day - 29),
      now,
    );
    final clock = habit.reminderClock;

    return Scaffold(
      body: HelpyScrollPage(
        title: habit.title,
        subtitle: clock == null
            ? habit.frequencySummary
            : '${habit.frequencySummary} · ${formatClockLabel(clock)}',
        leading: CircleIconButton(
          icon: CupertinoIcons.chevron_back,
          tooltip: 'Volver',
          onPressed: () => Navigator.maybePop(context),
        ),
        trailing: CircleIconButton(
          icon: CupertinoIcons.pencil,
          tooltip: 'Editar hábito',
          onPressed: () => showHabitEditor(context, habit: habit),
        ),
        children: [
          Reveal(
            order: 1,
            child: AppCard(
              padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
              child: HabitStats([
                (value: streak.currentLabel, label: 'Racha actual'),
                (value: streak.bestLabel, label: 'Mejor racha'),
                (
                  value: month.due == 0
                      ? '–'
                      : '${(month.done / month.due * 100).round()} %',
                  label: '30 días',
                ),
              ]),
            ),
          ),
          const SizedBox(height: 14),
          Reveal(
            order: 2,
            child: _MonthCard(
              habit: habit,
              done: done,
              month: _month,
              today: now,
              onMonth: (m) => setState(() => _month = m),
              onToggle: _toggle,
            ),
          ),
          const SizedBox(height: AppSpacing.section),
          const SectionHeader('Semana a semana'),
          const SizedBox(height: 10),
          Reveal(
            order: 3,
            child: AppCard(
              padding: const EdgeInsets.fromLTRB(16, 18, 16, 14),
              child: _WeekBars(habit: habit, done: done, today: now),
            ),
          ),
          const SizedBox(height: 18),
          AppCard(
            padding: EdgeInsets.zero,
            onTap: () async {
              final navigator = Navigator.of(context);
              if (await confirmDeleteHabit(context, habit)) navigator.pop();
            },
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                minHeight: 52,
                minWidth: double.infinity,
              ),
              child: Center(
                heightFactor: 1,
                child: Text(
                  'Eliminar hábito',
                  style: text.bodyLarge?.copyWith(color: c.danger),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MonthCard extends StatelessWidget {
  const _MonthCard({
    required this.habit,
    required this.done,
    required this.month,
    required this.today,
    required this.onMonth,
    required this.onToggle,
  });

  final Habit habit;
  final Set<int> done;
  final DateTime month;
  final DateTime today;
  final ValueChanged<DateTime> onMonth;
  final ValueChanged<DateTime> onToggle;

  @override
  Widget build(BuildContext context) {
    final c = HelpyTokens.of(context);
    final text = Theme.of(context).textTheme;
    final isCurrent = month.year == today.year && month.month == today.month;
    final days = DateTime(month.year, month.month + 1, 0).day;
    final lead = month.weekday - 1;
    final name = kSpanishMonths[month.month - 1];
    return AppCard(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 14),
      child: Column(
        children: [
          Row(
            children: [
              const SizedBox(width: 6),
              Expanded(
                child: LetterReveal(
                  '${name[0].toUpperCase()}${name.substring(1)}'
                  '${month.year == today.year ? '' : ' ${month.year}'}',
                  style: text.titleLarge,
                ),
              ),
              CircleIconButton(
                icon: CupertinoIcons.chevron_back,
                tooltip: 'Mes anterior',
                size: 34,
                iconSize: 16,
                color: c.tint,
                onPressed: () => onMonth(DateTime(month.year, month.month - 1)),
              ),
              CircleIconButton(
                icon: CupertinoIcons.chevron_forward,
                tooltip: 'Mes siguiente',
                size: 34,
                iconSize: 16,
                color: c.tint,
                onPressed: isCurrent
                    ? null
                    : () => onMonth(DateTime(month.year, month.month + 1)),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              for (final initial in kWeekdayInitials)
                Expanded(
                  child: Text(
                    initial,
                    textAlign: TextAlign.center,
                    textScaler: TextScaler.noScaling,
                    style: text.labelSmall,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 4),
          for (var row = 0; row * 7 < lead + days; row++)
            Row(
              children: [
                for (var col = 0; col < 7; col++)
                  Expanded(
                    child: switch (row * 7 + col - lead + 1) {
                      final d when d >= 1 && d <= days => _dayCell(
                        context,
                        DateTime(month.year, month.month, d),
                      ),
                      _ => const SizedBox(height: 44),
                    },
                  ),
              ],
            ),
        ],
      ),
    );
  }

  Widget _dayCell(BuildContext context, DateTime day) {
    final c = HelpyTokens.of(context);
    final text = Theme.of(context).textTheme;
    final isDone = done.contains(habitDayKey(day));
    final isToday = isSameDay(day, today);
    final future = day.isAfter(today);
    return Semantics(
      button: !future,
      checked: isDone,
      label: '${day.day} de ${kSpanishMonths[day.month - 1]}',
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: future ? null : () => onToggle(day),
        child: SizedBox(
          height: 44,
          child: Center(
            child: AnimatedContainer(
              duration: HelpyMotion.of(context, HelpyMotion.quick),
              curve: HelpyMotion.easeOut,
              width: 36,
              height: 36,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isDone
                    ? habit.color
                    : isToday
                    ? c.tint
                    : c.tint.withValues(alpha: 0),
              ),
              child: Text(
                '${day.day}',
                textScaler: TextScaler.noScaling,
                style: text.bodyLarge?.copyWith(
                  fontWeight: isDone || isToday
                      ? FontWeight.w600
                      : FontWeight.w400,
                  color: isDone
                      ? habit.onColor
                      : future
                      ? c.inkFaint.withValues(alpha: 0.45)
                      : c.ink,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Parte cumplida en cada una de las últimas ocho semanas.
class _WeekBars extends StatelessWidget {
  const _WeekBars({
    required this.habit,
    required this.done,
    required this.today,
  });

  static const _weeks = 8;
  static const _height = 96.0;

  final Habit habit;
  final Set<int> done;
  final DateTime today;

  @override
  Widget build(BuildContext context) {
    final c = HelpyTokens.of(context);
    final text = Theme.of(context).textTheme;
    final monday = DateTime(
      today.year,
      today.month,
      today.day - today.weekday + 1,
    );
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        for (var i = _weeks - 1; i >= 0; i--)
          Expanded(
            child: () {
              final from = DateTime(
                monday.year,
                monday.month,
                monday.day - 7 * i,
              );
              final to = DateTime(from.year, from.month, from.day + 6);
              final week = habitCompletion(
                habit,
                done,
                from,
                to.isAfter(today) ? today : to,
              );
              final ratio = week.due == 0 ? 0.0 : week.done / week.due;
              return Semantics(
                label:
                    'Semana del ${from.day} de ${kSpanishMonths[from.month - 1]}: ${week.done} de ${week.due}',
                excludeSemantics: true,
                child: Column(
                  children: [
                    SizedBox(
                      height: _height,
                      child: Stack(
                        alignment: Alignment.bottomCenter,
                        children: [
                          _bar(c.tint, _height),
                          TweenAnimationBuilder<double>(
                            tween: Tween(begin: 0, end: ratio),
                            duration: HelpyMotion.of(context, HelpyMotion.data),
                            curve: HelpyMotion.easeOut,
                            builder: (_, value, _) => value == 0
                                ? const SizedBox.shrink()
                                : _bar(
                                    habit.color,
                                    18 + (_height - 18) * value,
                                  ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '${from.day}/${from.month}',
                      textScaler: TextScaler.noScaling,
                      style: text.labelSmall?.copyWith(
                        fontSize: 11,
                        color: i == 0 ? c.ink : c.inkFaint,
                      ),
                    ),
                  ],
                ),
              );
            }(),
          ),
      ],
    );
  }

  Widget _bar(Color color, double height) => SizedBox(
    width: 18,
    height: height,
    child: DecoratedBox(
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(9),
      ),
    ),
  );
}
