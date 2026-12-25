import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../models/habit.dart';
import '../providers/app_provider.dart';
import '../services/reminder_center.dart';
import '../theme/app_colors.dart';
import '../widgets/common_widgets.dart';
import '../widgets/habit_widgets.dart';
import 'habit_detail_screen.dart';
import 'habit_editor.dart';
import 'reminders_sheet.dart';

class HabitsScreen extends StatefulWidget {
  const HabitsScreen({super.key});

  @override
  State<HabitsScreen> createState() => _HabitsScreenState();
}

class _HabitsScreenState extends State<HabitsScreen> {
  /// Día elegido en la semana. Nulo es hoy, también después de medianoche.
  DateTime? _selected;

  void _select(DateTime day, DateTime today) {
    HapticFeedback.selectionClick();
    setState(() => _selected = isSameDay(day, today) ? null : day);
  }

  Future<void> _toggle(Habit habit, HabitDay day) async {
    final closes = day.pending.length == 1 && day.pending.first.id == habit.id;
    closes ? HapticFeedback.mediumImpact() : HapticFeedback.lightImpact();
    try {
      await context.read<AppProvider>().toggleHabit(habit.id!, day.day);
    } catch (_) {
      if (mounted) {
        showToast(context, 'No se pudo actualizar el hábito.', error: true);
      }
    }
  }

  void _open(Habit habit) => Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => HabitDetailScreen(habitId: habit.id!),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppProvider>();
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final oldest = DateTime(now.year, now.month, now.day - 6);
    final selected = switch (_selected) {
      final day? when !day.isBefore(oldest) && day.isBefore(today) => day,
      _ => today,
    };
    final isToday = isSameDay(selected, today);
    final habits = [
      for (final habit in app.habits)
        if (habit.id != null) habit,
    ];
    final day = HabitDay.of(habits, app.habitDaysFor, selected);
    final streak = app.activityStreakDays(today);

    return HelpyScrollPage(
      title: 'Hábitos',
      subtitle: formatLongDay(selected),
      leading: const LogoMark(size: 32),
      center: HelpyStreakHeaderPill(
        days: streak,
        activeDays: app.activeWeek(today),
        tooltip: streak == 1 ? 'Racha: 1 día' : 'Racha: $streak días',
      ),
      trailing: CircleIconButton(
        icon: CupertinoIcons.add,
        tooltip: 'Agregar hábito',
        prominent: true,
        onPressed: () => showHabitEditor(context),
      ),
      onRefresh: app.refreshAll,
      children: habits.isEmpty
          ? [const _FirstHabit()]
          : [
              _WeekStrip(
                habits: habits,
                daysOf: app.habitDaysFor,
                today: today,
                selected: selected,
                onSelect: (d) => _select(d, today),
              ),
              const SizedBox(height: 16),
              Reveal(
                order: 1,
                child: _DaySummary(day: day, isToday: isToday),
              ),
              if (day.due.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.section),
                SectionHeader(
                  isToday ? 'Para hoy' : 'Ese día',
                  trailing: '${day.done.length} de ${day.due.length}',
                ),
                const SizedBox(height: 10),
                Reveal(order: 3, child: _list(day.due, day, app, today)),
              ],
              if (day.rest.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.section),
                SectionHeader(isToday ? 'Hoy no tocan' : 'No tocaban'),
                const SizedBox(height: 10),
                Reveal(order: 4, child: _list(day.rest, day, app, today)),
              ],
              const SizedBox(height: AppSpacing.section),
              const SectionHeader('Tu constancia'),
              const SizedBox(height: 10),
              Reveal(
                order: 5,
                child: _Consistency(
                  habits: habits,
                  daysOf: app.habitDaysFor,
                  today: today,
                ),
              ),
              if (context.read<ReminderCenter?>() != null) ...[
                const SizedBox(height: AppSpacing.section),
                GroupedSurface(
                  dividerIndent: 60,
                  children: [
                    HelpyRow(
                      leading: const SettingsIcon(
                        CupertinoIcons.bell_fill,
                        color: Color(0xFFFF3B30),
                      ),
                      title: 'Avisos',
                      subtitle: 'Recibe tus recordatorios a su hora',
                      onTap: () => showRemindersSheet(context),
                    ),
                  ],
                ),
              ],
            ],
    );
  }

  Widget _list(
    List<Habit> habits,
    HabitDay day,
    AppProvider app,
    DateTime today,
  ) => GroupedSurface(
    dividerIndent: 70,
    children: [
      for (final habit in habits)
        _HabitRow(
          key: ValueKey(habit.id),
          habit: habit,
          done: day.done.contains(habit.id),
          streak: HabitStreak.of(habit, app.habitDaysFor(habit.id!), today),
          isToday: isSameDay(day.day, today),
          onToggle: () => _toggle(habit, day),
          onOpen: () => _open(habit),
        ),
    ],
  );
}

/// Los últimos siete días con lo cumplido en cada uno. Tocar uno lo abre.
class _WeekStrip extends StatelessWidget {
  const _WeekStrip({
    required this.habits,
    required this.daysOf,
    required this.today,
    required this.selected,
    required this.onSelect,
  });

  final List<Habit> habits;
  final Set<int> Function(int id) daysOf;
  final DateTime today;
  final DateTime selected;
  final ValueChanged<DateTime> onSelect;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      for (var i = 6; i >= 0; i--)
        Expanded(
          child: _day(
            context,
            DateTime(today.year, today.month, today.day - i),
          ),
        ),
    ],
  );

  Widget _day(BuildContext context, DateTime date) {
    final c = HelpyTokens.of(context);
    final text = Theme.of(context).textTheme;
    final scaler = MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.25);
    final day = HabitDay.of(habits, daysOf, date);
    final isSelected = isSameDay(date, selected);
    final isToday = isSameDay(date, today);
    return Semantics(
      button: true,
      selected: isSelected,
      label:
          '${formatLongDay(date)}: ${day.done.length} de ${day.due.length} hábitos',
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => onSelect(date),
        child: Column(
          children: [
            Text(
              kWeekdayInitials[date.weekday - 1],
              textScaler: scaler,
              style: text.labelSmall?.copyWith(
                color: isToday ? c.ink : c.inkFaint,
                fontWeight: isToday ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
            const SizedBox(height: 5),
            // En pantallas estrechas los siete anillos encogen sin tocarse.
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: CircularProgressRing(
                  progress: day.progress,
                  size: 44,
                  strokeWidth: 3.5,
                  color: c.steps,
                  trackColor: c.border,
                  child: AnimatedContainer(
                    duration: HelpyMotion.of(context, HelpyMotion.quick),
                    curve: HelpyMotion.easeOut,
                    width: 32,
                    height: 32,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: isSelected
                          ? c.accent
                          : c.accent.withValues(alpha: 0),
                    ),
                    child: Text(
                      '${date.day}',
                      textScaler: scaler,
                      style: text.titleSmall?.copyWith(
                        color: isSelected ? c.onAccent : c.ink,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Anillo con un tramo por hábito y, al lado, lo que falta.
class _DaySummary extends StatelessWidget {
  const _DaySummary({required this.day, required this.isToday});

  final HabitDay day;
  final bool isToday;

  ({String title, String detail}) get _copy {
    if (day.due.isEmpty) {
      return (
        title: isToday ? 'Día libre' : 'Sin hábitos',
        detail: isToday
            ? 'Hoy no te toca ninguno. Si haces alguno, márcalo abajo.'
            : 'Ese día no tocaba ninguno.',
      );
    }
    if (day.complete) {
      return (
        title: 'Día completo',
        detail: day.due.length == 1
            ? 'Cumpliste tu hábito.'
            : 'Cumpliste tus ${day.due.length} hábitos.',
      );
    }
    final names = [for (final habit in day.pending) habit.title];
    final missing = names.length;
    final detail = switch (missing) {
      1 => names.first,
      2 => '${names[0]} y ${names[1]}',
      _ => '${names[0]}, ${names[1]} y ${missing - 2} más',
    };
    return (
      title: isToday
          ? (missing == 1 ? 'Te falta uno' : 'Te faltan $missing')
          : (missing == 1 ? 'Faltó uno' : 'Faltaron $missing'),
      detail: detail,
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = HelpyTokens.of(context);
    final text = Theme.of(context).textTheme;
    final copy = _copy;
    return BezelCard(
      child: MergeSemantics(
        child: Row(
          children: [
            HabitRing(
              segments: [
                for (final habit in day.due)
                  (color: habit.color, done: day.done.contains(habit.id)),
              ],
              child: AnimatedSwitcher(
                duration: HelpyMotion.of(context, HelpyMotion.standard),
                switchInCurve: Curves.easeOutBack,
                transitionBuilder: (child, animation) =>
                    ScaleTransition(scale: animation, child: child),
                child: day.complete
                    ? Icon(
                        CupertinoIcons.checkmark_alt,
                        key: const ValueKey('completo'),
                        size: 40,
                        color: c.ink,
                        semanticLabel: 'Completo',
                      )
                    : Text(
                        day.due.isEmpty
                            ? '0'
                            : '${day.done.length}/${day.due.length}',
                        key: const ValueKey('cuenta'),
                        textScaler: TextScaler.noScaling,
                        style: text.headlineMedium?.copyWith(
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
              ),
            ),
            const SizedBox(width: 20),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  LetterReveal(copy.title, style: text.headlineSmall),
                  const SizedBox(height: 4),
                  Text(
                    copy.detail,
                    maxLines: 4,
                    overflow: TextOverflow.ellipsis,
                    style: text.bodyMedium,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HabitRow extends StatelessWidget {
  const _HabitRow({
    super.key,
    required this.habit,
    required this.done,
    required this.streak,
    required this.isToday,
    required this.onToggle,
    required this.onOpen,
  });

  final Habit habit;
  final bool done;
  final HabitStreak streak;
  final bool isToday;
  final VoidCallback onToggle;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final c = HelpyTokens.of(context);
    final text = Theme.of(context).textTheme;
    final clock = habit.reminderClock;
    final detail = [
      if (clock != null) formatClockLabel(clock) else habit.frequencySummary,
      if (streak.current > 1) 'Racha de ${streak.currentLabel}',
    ].join(' · ');
    final suffix = isToday ? 'hoy' : 'ese día';
    return InkWell(
      onTap: onOpen,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 66),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 9, 6, 9),
          child: Row(
            children: [
              HabitTile(iconKey: habit.iconKey, color: habit.color),
              const SizedBox(width: 14),
              Expanded(
                child: Semantics(
                  button: true,
                  hint: 'Ver historial',
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AnimatedDefaultTextStyle(
                        duration: HelpyMotion.of(context, HelpyMotion.quick),
                        style: text.titleMedium!.copyWith(
                          color: done ? c.inkSoft : c.ink,
                        ),
                        child: Text(
                          habit.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(height: 1),
                      Text(
                        detail,
                        style: text.bodySmall?.copyWith(
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 6),
              HabitCheck(
                done: done,
                color: habit.color,
                tooltip: done
                    ? 'Desmarcar ${habit.title}'
                    : 'Marcar ${habit.title} $suffix',
                onTap: onToggle,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Todos los hábitos juntos: porcentajes y calendario de las últimas semanas.
class _Consistency extends StatelessWidget {
  const _Consistency({
    required this.habits,
    required this.daysOf,
    required this.today,
  });

  final List<Habit> habits;
  final Set<int> Function(int id) daysOf;
  final DateTime today;

  String _percent(DateTime from) {
    var done = 0;
    var due = 0;
    for (final habit in habits) {
      final part = habitCompletion(habit, daysOf(habit.id!), from, today);
      done += part.done;
      due += part.due;
    }
    return due == 0 ? '–' : '${(done / due * 100).round()} %';
  }

  @override
  Widget build(BuildContext context) {
    final monday = DateTime(
      today.year,
      today.month,
      today.day - today.weekday + 1,
    );
    var total = 0;
    for (final habit in habits) {
      total += daysOf(habit.id!).length;
    }
    return AppCard(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          HabitStats([
            (value: _percent(monday), label: 'Esta semana'),
            (
              value: _percent(
                DateTime(today.year, today.month, today.day - 29),
              ),
              label: '30 días',
            ),
            (value: '$total', label: 'En total'),
          ]),
          const SizedBox(height: 18),
          Semantics(
            label: 'Calendario de actividad de todos los hábitos',
            excludeSemantics: true,
            child: HabitHeatmap(
              today: today,
              color: HelpyTokens.of(context).steps,
              ratioOf: (date) {
                final day = HabitDay.of(habits, daysOf, date);
                return day.due.isEmpty ? null : day.progress;
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// Primera visita: qué es y tres ideas que se añaden con un toque.
class _FirstHabit extends StatefulWidget {
  const _FirstHabit();

  @override
  State<_FirstHabit> createState() => _FirstHabitState();
}

class _FirstHabitState extends State<_FirstHabit> {
  bool _adding = false;

  Future<void> _add(
    ({String title, String iconKey, int colorValue, int times}) idea,
  ) async {
    if (_adding) return;
    _adding = true;
    HapticFeedback.lightImpact();
    try {
      await context.read<AppProvider>().addHabit(
        idea.title,
        iconKey: idea.iconKey,
        colorValue: idea.colorValue,
        targetDaysPerWeek: idea.times,
        reminderTime: encodeHabitSchedule(
          frequency: idea.times == 7
              ? HabitFrequency.daily
              : HabitFrequency.weekly,
        ),
      );
    } catch (_) {
      if (mounted) {
        showToast(context, 'No se pudo crear el hábito.', error: true);
      }
    } finally {
      _adding = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = HelpyTokens.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Reveal(
          order: 1,
          child: AppCard(
            child: HelpyEmptyState(
              icon: CupertinoIcons.checkmark_circle,
              title: 'Empieza con uno pequeño',
              message:
                  'Elige qué quieres repetir y cuándo. Helpy lleva la cuenta y te avisa si se te pasa.',
              actionLabel: 'Crear mi hábito',
              onAction: () => showHabitEditor(context),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.section),
        const SectionHeader('Ideas para empezar'),
        const SizedBox(height: 10),
        Reveal(
          order: 3,
          child: GroupedSurface(
            dividerIndent: 70,
            children: [
              for (final idea in starterHabitTemplates)
                HelpyRow(
                  leading: HabitTile(
                    iconKey: idea.iconKey,
                    color: Color(idea.colorValue),
                  ),
                  title: idea.title,
                  subtitle: idea.times == 7
                      ? 'Cada día'
                      : '${idea.times} veces por semana',
                  trailing: Icon(
                    CupertinoIcons.add_circled_solid,
                    size: 26,
                    color: c.ink,
                    semanticLabel: 'Añadir',
                  ),
                  onTap: () => _add(idea),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
