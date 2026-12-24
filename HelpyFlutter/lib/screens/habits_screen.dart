import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../models/habit.dart';
import '../providers/app_provider.dart';
import '../theme/app_colors.dart';
import '../widgets/common_widgets.dart';
import 'focus_screen.dart';

class HabitsScreen extends StatefulWidget {
  const HabitsScreen({
    super.key,
    this.sectionNotifier,
    this.openCreateNotifier,
    this.embedded = false,
  });

  final ValueNotifier<int>? sectionNotifier;
  final ValueNotifier<int>? openCreateNotifier;
  final bool embedded;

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
    widget.openCreateNotifier?.addListener(_onExternalCreate);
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
    if (oldWidget.openCreateNotifier != widget.openCreateNotifier) {
      oldWidget.openCreateNotifier?.removeListener(_onExternalCreate);
      widget.openCreateNotifier?.addListener(_onExternalCreate);
    }
  }

  void _onExternalSection() {
    final next = widget.sectionNotifier?.value ?? 0;
    if (mounted && _section != next) {
      setState(() => _section = next);
    }
  }

  void _onExternalCreate() {
    if (!mounted) return;
    if (_section != 0) _setSection(0);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _openCreateHabit();
    });
  }

  @override
  void dispose() {
    widget.sectionNotifier?.removeListener(_onExternalSection);
    widget.openCreateNotifier?.removeListener(_onExternalCreate);
    super.dispose();
  }

  void _setSection(int value) {
    setState(() => _section = value);
    if (widget.sectionNotifier != null &&
        widget.sectionNotifier!.value != value) {
      widget.sectionNotifier!.value = value;
    }
  }

  Future<void> _openCreateHabit() async {
    final result =
        await showModalBottomSheet<
          ({
            String title,
            String iconKey,
            int colorValue,
            int targetDays,
            int? intervalDays,
            String? reminderTime,
          })
        >(
          context: context,
          isScrollControlled: true,
          builder: (_) => const _CreateHabitSheet(),
        );
    if (result == null || result.title.isEmpty || !mounted) return;
    try {
      await context.read<AppProvider>().addHabit(
        result.title,
        iconKey: result.iconKey,
        colorValue: result.colorValue,
        targetDaysPerWeek: result.targetDays,
        intervalDays: result.intervalDays,
        reminderTime: result.reminderTime,
      );
    } catch (_) {
      if (mounted) {
        showToast(context, 'No se pudo guardar el hábito.', error: true);
      }
    }
  }

  Future<void> _editReminder(Habit habit) async {
    final id = habit.id;
    if (id == null) return;
    var selected = habit.reminderTime;
    final confirmed = await showModalBottomSheet<bool>(
      context: context,
      builder: (sheet) => StatefulBuilder(
        builder: (sheetContext, setModal) {
          final sc = HelpyTokens.of(sheetContext);
          return SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(22, 8, 22, 22),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Recordatorio · ${habit.title}',
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Cerrar',
                        onPressed: () => Navigator.pop(sheet, false),
                        icon: const Icon(Icons.close_rounded),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  AppCard(
                    color: sc.tint,
                    padding: EdgeInsets.zero,
                    child: Column(
                      children: [
                        SwitchListTile.adaptive(
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 2,
                          ),
                          title: const Text(
                            'Recordatorio diario',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          subtitle: Text(
                            selected == null
                                ? 'Desactivado'
                                : 'Aviso diario programado',
                            style: TextStyle(fontSize: 12.5, color: sc.inkSoft),
                          ),
                          value: selected != null,
                          onChanged: (enabled) => setModal(
                            () => selected = enabled
                                ? (selected ?? '08:00')
                                : null,
                          ),
                        ),
                        if (selected != null) ...[
                          const Divider(height: 1),
                          ListTile(
                            leading: Icon(
                              Icons.schedule_rounded,
                              color: sc.accent,
                            ),
                            title: const Text(
                              'Hora del aviso',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            trailing: PillBadge(
                              label: selected!,
                              background: sc.surface,
                              foreground: sc.ink,
                              borderColor: sc.border,
                            ),
                            onTap: () async {
                              final parts = selected!.split(':');
                              final initial = TimeOfDay(
                                hour: int.tryParse(parts[0]) ?? 8,
                                minute: parts.length > 1
                                    ? (int.tryParse(parts[1]) ?? 0)
                                    : 0,
                              );
                              final picked = await showTimePicker(
                                context: sheetContext,
                                initialTime: initial,
                              );
                              if (picked == null) return;
                              final hh = picked.hour.toString().padLeft(2, '0');
                              final mm = picked.minute.toString().padLeft(
                                2,
                                '0',
                              );
                              setModal(() => selected = '$hh:$mm');
                            },
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  ActionPillButton(
                    label: 'Aplicar recordatorio',
                    icon: Icons.check_rounded,
                    onPressed: () => Navigator.pop(sheet, true),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
    if (confirmed != true || !mounted) return;
    try {
      await context.read<AppProvider>().updateHabitReminder(id, selected);
    } catch (_) {
      if (mounted) {
        showToast(context, 'No se pudo actualizar el aviso.', error: true);
      }
    }
  }

  static bool _isReminderDue(String? reminder, DateTime now) {
    if (reminder == null || !reminder.contains(':')) return false;
    final parts = reminder.split(':');
    final h = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1]);
    if (h == null || m == null) return false;
    return (now.hour * 60 + now.minute) >= (h * 60 + m);
  }

  Future<void> _addStarter(
    ({String title, String iconKey, int colorValue, int targetDays}) starter,
  ) async {
    try {
      await context.read<AppProvider>().addHabit(
        starter.title,
        iconKey: starter.iconKey,
        colorValue: starter.colorValue,
        targetDaysPerWeek: starter.targetDays,
      );
    } catch (_) {
      if (mounted) {
        showToast(context, 'No se pudo crear el hábito.', error: true);
      }
    }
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
    final progress = total == 0 ? 0.0 : doneToday / total;
    final text = Theme.of(context).textTheme;

    return SafeArea(
      top: !widget.embedded,
      child: ResponsiveBody(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
          children: [
            PageTitle(
              _section == 0 ? 'Hábitos' : 'Concentración',
              subtitle: _section == 0
                  ? 'Constancia diaria y mapas de progreso'
                  : 'Temporizador limpio y bloc de notas',
            ),
            const SizedBox(height: 18),
            SegmentedButton<int>(
              showSelectedIcon: false,
              segments: const [
                ButtonSegment(
                  value: 0,
                  icon: Icon(Icons.grid_on_rounded, size: 18),
                  label: Text('Hábitos'),
                ),
                ButtonSegment(
                  value: 1,
                  icon: Icon(Icons.timer_outlined, size: 18),
                  label: Text('Enfoque'),
                ),
              ],
              selected: {_section},
              onSelectionChanged: (values) => _setSection(values.single),
            ),
            const SizedBox(height: 18),
            if (_section == 1)
              const FocusView()
            else ...[
              Builder(
                builder: (context) {
                  final dueHabits = [
                    for (final h in habits)
                      if (h.id != null &&
                          !app.isHabitDoneOn(h.id!, now) &&
                          _isReminderDue(h.reminderTime, now))
                        h,
                  ];
                  if (dueHabits.isEmpty) return const SizedBox.shrink();
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: AppCard(
                      color: c.warningFill,
                      borderColor: c.warning.withValues(alpha: 0.35),
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(
                                Icons.notifications_active_outlined,
                                size: 18,
                                color: c.warning,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                'Recordatorios pendientes',
                                style: TextStyle(
                                  fontWeight: FontWeight.w800,
                                  color: c.warning,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          for (final due in dueHabits)
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    '${due.title} · ${due.reminderTime}',
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                      color: c.ink,
                                    ),
                                  ),
                                ),
                                TextButton(
                                  onPressed: () => _toggleHabit(due),
                                  child: const Text('Marcar'),
                                ),
                              ],
                            ),
                        ],
                      ),
                    ),
                  );
                },
              ),
              BezelCard(
                outerColor: c.bezelOuter,
                outerBorderColor: c.border,
                color: c.surface,
                innerBorderColor: c.border,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    LayoutBuilder(
                      builder: (context, limits) {
                        final textScale =
                            MediaQuery.textScalerOf(context).scale(14) / 14;
                        final ring = CircularProgressRing(
                          progress: progress,
                          size: 58,
                          strokeWidth: 6.0,
                          color: c.lime,
                          trackColor: c.tint,
                          child: Text(
                            total == 0 ? '0%' : '${(progress * 100).round()}%',
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w800,
                              color: c.ink,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        );
                        final grid = SizedBox(
                          width: 96,
                          height: 56,
                          child: CustomPaint(
                            painter: _HabitsOverviewPainter(
                              today: now,
                              habits: habits,
                              habitDaysFor: app.habitDaysFor,
                              activeColor: c.lime,
                              emptyColor: c.tint,
                            ),
                          ),
                        );
                        final summaryText = Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              total == 0
                                  ? 'Empieza con 1 hábito'
                                  : '$doneToday de $total completados hoy',
                              style: text.titleMedium?.copyWith(color: c.ink),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              total == 0
                                  ? 'Mantén acciones cortas y medibles.'
                                  : 'Constancia acumulada (28 días)',
                              style: text.bodyMedium?.copyWith(
                                color: c.inkSoft,
                                fontSize: 12.5,
                              ),
                            ),
                          ],
                        );
                        if (limits.maxWidth >= 290 && textScale <= 1.25) {
                          return Row(
                            children: [
                              ring,
                              const SizedBox(width: 12),
                              Expanded(child: summaryText),
                              const SizedBox(width: 8),
                              grid,
                            ],
                          );
                        }
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [ring, grid],
                            ),
                            const SizedBox(height: 10),
                            summaryText,
                          ],
                        );
                      },
                    ),
                    const SizedBox(height: 14),
                    ActionPillButton(
                      label: 'Nuevo hábito',
                      icon: Icons.add_rounded,
                      onPressed: _openCreateHabit,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              if (habits.isEmpty) ...[
                SectionHeader(
                  'Plantillas rápidas',
                  trailing: '${starterHabitTemplates.length}',
                ),
                const SizedBox(height: 6),
                Text(
                  'Añade hábitos recomendados con un toque o crea uno personalizado.',
                  style: text.bodyMedium?.copyWith(color: c.inkSoft),
                ),
                const SizedBox(height: 10),
                GroupedSurface(
                  children: [
                    for (final starter in starterHabitTemplates)
                      InkWell(
                        onTap: () => _addStarter(starter),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
                          child: Row(
                            children: [
                              DecoratedBox(
                                decoration: BoxDecoration(
                                  color: Color(
                                    starter.colorValue,
                                  ).withValues(alpha: 0.14),
                                  borderRadius: BorderRadius.circular(11),
                                ),
                                child: Padding(
                                  padding: const EdgeInsets.all(8),
                                  child: Icon(
                                    habitIconForKey(starter.iconKey),
                                    size: 18,
                                    color: Color(starter.colorValue),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      starter.title,
                                      style: text.titleMedium,
                                    ),
                                    Text(
                                      '${starter.targetDays} días / sem · toque para añadir',
                                      style: text.bodyMedium?.copyWith(
                                        color: c.inkFaint,
                                        fontSize: 12.5,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              DecoratedBox(
                                decoration: BoxDecoration(
                                  color: c.tint,
                                  shape: BoxShape.circle,
                                ),
                                child: Padding(
                                  padding: const EdgeInsets.all(7),
                                  child: Icon(
                                    Icons.add_rounded,
                                    size: 18,
                                    color: c.accent,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ] else ...[
                for (final habit in habits) ...[
                  _HabitTileCard(
                    habit: habit,
                    today: now,
                    completedDays: habit.id == null
                        ? const {}
                        : app.habitDaysFor(habit.id!),
                    intervalDays: habit.id == null
                        ? null
                        : app.habitIntervalDays(habit.id!),
                    doneToday:
                        habit.id != null && app.isHabitDoneOn(habit.id!, now),
                    onToggle: () => _toggleHabit(habit),
                    onEditReminder: () => _editReminder(habit),
                    onDelete: () => _deleteHabit(habit),
                  ),
                  const SizedBox(height: 12),
                ],
                OutlinedButton.icon(
                  onPressed: _openCreateHabit,
                  icon: const Icon(Icons.add_rounded),
                  label: const Text('Crear otro hábito'),
                ),
              ],
            ],
          ],
        ),
      ),
    );
  }
}

class _HabitTileCard extends StatelessWidget {
  const _HabitTileCard({
    required this.habit,
    required this.today,
    required this.completedDays,
    this.intervalDays,
    required this.doneToday,
    required this.onToggle,
    required this.onEditReminder,
    required this.onDelete,
  });

  final Habit habit;
  final DateTime today;
  final Set<int> completedDays;
  final int? intervalDays;
  final bool doneToday;
  final VoidCallback onToggle;
  final VoidCallback onEditReminder;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final c = HelpyTokens.of(context);
    final streak = habitCurrentStreak(completedDays, today);
    final rate30 = (habitCompletionRate(completedDays, today, 30) * 100)
        .round();
    final color = habit.color;
    final text = Theme.of(context).textTheme;
    final cadenceLabel = intervalDays != null
        ? 'Cada $intervalDays d'
        : '$rate30% (30 d)';

    return AppCard(
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          DecoratedBox(
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.13),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Padding(
              padding: const EdgeInsets.all(9),
              child: Icon(habit.icon, color: color, size: 20),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  habit.title,
                  style: text.titleMedium,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Row(
                  children: [
                    if (streak > 0) ...[
                      Icon(
                        Icons.local_fire_department_rounded,
                        size: 13,
                        color: c.warning,
                      ),
                      const SizedBox(width: 3),
                    ],
                    Expanded(
                      child: Text(
                        habit.reminderTime == null
                            ? '$streak d de racha · $cadenceLabel'
                            : '$streak d · $cadenceLabel · ${habit.reminderTime}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 12, color: c.inkSoft),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Configurar recordatorio',
            onPressed: onEditReminder,
            icon: Icon(
              habit.reminderTime == null
                  ? Icons.notifications_none_rounded
                  : Icons.notifications_active_outlined,
              size: 19,
              color: habit.reminderTime == null ? c.inkFaint : c.lime,
            ),
          ),
          PopupMenuButton<String>(
            tooltip: 'Opciones de ${habit.title}',
            onSelected: (_) => onDelete(),
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'delete', child: Text('Quitar hábito')),
            ],
          ),
          Semantics(
            button: true,
            toggled: doneToday,
            label: 'Marcar ${habit.title} hoy',
            excludeSemantics: true,
            child: Tooltip(
              message: 'Marcar ${habit.title} hoy',
              child: InkWell(
                onTap: onToggle,
                customBorder: const CircleBorder(),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 160),
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: doneToday ? color : c.tint,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: doneToday ? color : c.border,
                      width: 1.5,
                    ),
                  ),
                  child: Icon(
                    doneToday ? Icons.check_rounded : Icons.add_rounded,
                    size: 20,
                    color: doneToday ? Colors.white : c.inkSoft,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _HabitsOverviewPainter extends CustomPainter {
  const _HabitsOverviewPainter({
    required this.today,
    required this.habits,
    required this.habitDaysFor,
    required this.activeColor,
    required this.emptyColor,
  });

  final DateTime today;
  final List<Habit> habits;
  final Set<int> Function(int habitId) habitDaysFor;
  final Color activeColor;
  final Color emptyColor;

  static const int _rows = 4;
  static const int _cols = 7;

  @override
  void paint(Canvas canvas, Size size) {
    final cleanToday = DateTime(today.year, today.month, today.day);
    final start = cleanToday.subtract(const Duration(days: _rows * _cols - 1));
    const gap = 3.0;
    final cellW = (size.width - gap * (_cols - 1)) / _cols;
    final cellH = (size.height - gap * (_rows - 1)) / _rows;
    final cell = math.max(5.0, math.min(cellW, cellH));
    final startX = (size.width - (_cols * cell + (_cols - 1) * gap)) / 2;
    final startY = (size.height - (_rows * cell + (_rows - 1) * gap)) / 2;
    final radius = Radius.circular(math.min(3.5, cell * 0.3));
    final emptyPaint = Paint()..color = emptyColor;

    final totalHabits = habits.where((h) => h.id != null).length;
    for (var row = 0; row < _rows; row++) {
      for (var col = 0; col < _cols; col++) {
        final date = start.add(Duration(days: row * _cols + col));
        final key = habitDayKey(date);
        var done = 0;
        if (totalHabits > 0) {
          for (final h in habits) {
            if (h.id != null && habitDaysFor(h.id!).contains(key)) done++;
          }
        }
        final ratio = totalHabits == 0 ? 0.0 : (done / totalHabits);
        final paint = ratio <= 0
            ? emptyPaint
            : (Paint()
                ..color = activeColor.withValues(
                  alpha: (0.28 + ratio * 0.72).clamp(0.28, 1.0),
                ));
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(
              startX + col * (cell + gap),
              startY + row * (cell + gap),
              cell,
              cell,
            ),
            radius,
          ),
          paint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _HabitsOverviewPainter oldDelegate) =>
      oldDelegate.today != today ||
      oldDelegate.habits != habits ||
      oldDelegate.activeColor != activeColor;
}

class _CreateHabitSheet extends StatefulWidget {
  const _CreateHabitSheet();

  @override
  State<_CreateHabitSheet> createState() => _CreateHabitSheetState();
}

class _CreateHabitSheetState extends State<_CreateHabitSheet> {
  final _titleCtrl = TextEditingController();
  String _iconKey = habitIconChoices.first.key;
  int _colorValue = habitColorChoices.first;
  int _targetDays = 7;
  bool _useInterval = false;
  int _intervalDays = 2;
  String? _reminderTime;

  @override
  void dispose() {
    _titleCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = HelpyTokens.of(context);
    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          22,
          6,
          22,
          MediaQuery.viewInsetsOf(context).bottom + 22,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Nuevo hábito',
                    style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800),
                  ),
                ),
                IconButton(
                  tooltip: 'Cerrar',
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _titleCtrl,
              maxLength: 50,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Nombre del hábito',
                hintText: 'Ej. Leer 20 minutos',
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Icono',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            SizedBox(
              height: 48,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: habitIconChoices.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (_, index) {
                  final choice = habitIconChoices[index];
                  final selected = _iconKey == choice.key;
                  return Tooltip(
                    message: choice.label,
                    child: InkWell(
                      customBorder: const CircleBorder(),
                      onTap: () => setState(() => _iconKey = choice.key),
                      child: Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: selected ? Color(_colorValue) : c.tint,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: selected ? Color(_colorValue) : c.border,
                            width: selected ? 2 : 1,
                          ),
                        ),
                        child: Icon(
                          choice.icon,
                          size: 20,
                          color: selected ? Colors.white : c.inkSoft,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Color',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 10,
              runSpacing: 8,
              children: [
                for (final hex in habitColorChoices)
                  InkWell(
                    customBorder: const CircleBorder(),
                    onTap: () => setState(() => _colorValue = hex),
                    child: Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(
                        color: Color(hex),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: _colorValue == hex
                              ? c.ink
                              : Colors.transparent,
                          width: 2.5,
                        ),
                      ),
                      child: _colorValue == hex
                          ? const Icon(
                              Icons.check_rounded,
                              color: Colors.white,
                              size: 18,
                            )
                          : null,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            AppCard(
              color: c.tint,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SegmentedButton<bool>(
                    showSelectedIcon: false,
                    segments: const [
                      ButtonSegment(value: false, label: Text('Por semana')),
                      ButtonSegment(value: true, label: Text('Cada X días')),
                    ],
                    selected: {_useInterval},
                    onSelectionChanged: (v) =>
                        setState(() => _useInterval = v.single),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _useInterval ? 'Intervalo fijo' : 'Meta semanal',
                              style: const TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              _useInterval
                                  ? 'Repetir cada $_intervalDays días'
                                  : '$_targetDays ${_targetDays == 1 ? 'día' : 'días'} por semana',
                              style: TextStyle(fontSize: 12.5, color: c.inkSoft),
                            ),
                          ],
                        ),
                      ),
                      IconButton.outlined(
                        tooltip: _useInterval
                            ? 'Reducir intervalo'
                            : 'Reducir días por semana',
                        onPressed: (_useInterval ? _intervalDays <= 2 : _targetDays <= 1)
                            ? null
                            : () => setState(() {
                                if (_useInterval) {
                                  _intervalDays--;
                                } else {
                                  _targetDays--;
                                }
                              }),
                        style: IconButton.styleFrom(
                          minimumSize: const Size.square(36),
                          padding: EdgeInsets.zero,
                        ),
                        icon: const Icon(Icons.remove_rounded, size: 18),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        child: Text(
                          '${_useInterval ? _intervalDays : _targetDays}',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: c.ink,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ),
                      IconButton.outlined(
                        tooltip: _useInterval
                            ? 'Aumentar intervalo'
                            : 'Aumentar días por semana',
                        onPressed:
                            (_useInterval ? _intervalDays >= 14 : _targetDays >= 7)
                            ? null
                            : () => setState(() {
                                if (_useInterval) {
                                  _intervalDays++;
                                } else {
                                  _targetDays++;
                                }
                              }),
                        style: IconButton.styleFrom(
                          minimumSize: const Size.square(36),
                          padding: EdgeInsets.zero,
                        ),
                        icon: const Icon(Icons.add_rounded, size: 18),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            AppCard(
              color: c.tint,
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  SwitchListTile.adaptive(
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 2,
                    ),
                    title: const Text(
                      'Activar recordatorio',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    subtitle: Text(
                      _reminderTime == null
                          ? 'Sin aviso programado'
                          : 'Aviso diario a las $_reminderTime',
                      style: TextStyle(fontSize: 12.5, color: c.inkSoft),
                    ),
                    value: _reminderTime != null,
                    onChanged: (enabled) => setState(
                      () => _reminderTime = enabled
                          ? (_reminderTime ?? '08:00')
                          : null,
                    ),
                  ),
                  if (_reminderTime != null) ...[
                    const Divider(height: 1),
                    ListTile(
                      leading: Icon(Icons.schedule_rounded, color: c.accent),
                      title: const Text(
                        'Hora del aviso',
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      trailing: PillBadge(
                        label: _reminderTime!,
                        background: c.surface,
                        foreground: c.ink,
                        borderColor: c.border,
                      ),
                      onTap: () async {
                        final parts = _reminderTime!.split(':');
                        final initial = TimeOfDay(
                          hour: int.tryParse(parts[0]) ?? 8,
                          minute: parts.length > 1
                              ? (int.tryParse(parts[1]) ?? 0)
                              : 0,
                        );
                        final picked = await showTimePicker(
                          context: context,
                          initialTime: initial,
                        );
                        if (picked == null || !mounted) return;
                        final hh = picked.hour.toString().padLeft(2, '0');
                        final mm = picked.minute.toString().padLeft(2, '0');
                        setState(() => _reminderTime = '$hh:$mm');
                      },
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 18),
            ActionPillButton(
              label: 'Guardar hábito',
              icon: Icons.check_rounded,
              onPressed: () {
                final title = _titleCtrl.text.trim();
                if (title.isEmpty) return;
                Navigator.pop(context, (
                  title: title,
                  iconKey: _iconKey,
                  colorValue: _colorValue,
                  targetDays: _targetDays,
                  intervalDays: _useInterval ? _intervalDays : null,
                  reminderTime: _reminderTime,
                ));
              },
            ),
          ],
        ),
      ),
    );
  }
}
