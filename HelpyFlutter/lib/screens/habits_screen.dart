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
    final pendingReminders = <int>{};
    final completedByDay = <int, int>{};
    if (_section == 0) {
      for (final habit in habits) {
        final id = habit.id;
        if (id == null) continue;
        if (!app.isHabitDoneOn(id, now) &&
            _isReminderDue(habit.reminderTime, now)) {
          pendingReminders.add(id);
        }
        for (final day in app.habitDaysFor(id)) {
          completedByDay.update(day, (count) => count + 1, ifAbsent: () => 1);
        }
      }
    }
    final text = Theme.of(context).textTheme;

    return SafeArea(
      top: !widget.embedded,
      child: ResponsiveBody(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
          children: [
            // Cabecera sin título: boton píldora de icono para añadir
            Row(
              children: [
                const Spacer(),
                IconButton.filledTonal(
                  tooltip: 'Nuevo hábito',
                  onPressed: _openCreateHabit,
                  style: IconButton.styleFrom(
                    backgroundColor: c.accent,
                    foregroundColor: c.onAccent,
                    shape: const StadiumBorder(),
                  ),
                  icon: const Icon(Icons.add_rounded, size: 22),
                ),
              ],
            ),
            const SizedBox(height: 14),
            FocusView(active: widget.active),
            const SizedBox(height: 16),
            ...[
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    flex: 3,
                    child: AppCard(
                      padding: const EdgeInsets.all(10),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text('Últimas 10 semanas', style: text.titleSmall),
                          const SizedBox(height: 6),
                          Semantics(
                            label:
                                'Calendario de actividad de todos los hábitos',
                            child: SizedBox(
                              height: 74,
                              child: CustomPaint(
                                painter: _HabitHeatmapPainter(
                                  today: now,
                                  completedByDay: completedByDay,
                                  totalHabits: total,
                                  activeColor: c.accent,
                                  emptyColor: c.tint,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    flex: 2,
                    child: AppCard(
                      padding: const EdgeInsets.all(10),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text('Hoy', style: text.titleSmall),
                          const SizedBox(height: 4),
                          Center(
                            child: Semantics(
                              label: '${(progress * 100).round()} por ciento',
                              excludeSemantics: true,
                              child: CircularProgressRing(
                                progress: progress,
                                size: 54,
                                strokeWidth: 5,
                                color: c.lime,
                                trackColor: c.tint,
                                child: Text(
                                  '${(progress * 100).round()}%',
                                  style: text.labelSmall?.copyWith(
                                    color: c.ink,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '$doneToday de $total',
                            textAlign: TextAlign.center,
                            style: text.labelMedium?.copyWith(color: c.inkSoft),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              const SectionHeader('Hábitos de hoy'),
              if (pendingReminders.isNotEmpty)
                Text(
                  'Recordatorios pendientes',
                  style: text.labelMedium?.copyWith(color: c.warning),
                ),
              const SizedBox(height: 8),
              if (habits.isEmpty)
                AppCard(
                  padding: EdgeInsets.zero,
                  child: ExpansionTile(
                    title: const Text('Plantillas rápidas'),
                    children: [
                      for (final starter in starterHabitTemplates)
                        ListTile(
                          leading: Icon(
                            habitIconForKey(starter.iconKey),
                            color: Color(starter.colorValue),
                          ),
                          title: Text(starter.title),
                          subtitle: Text('${starter.targetDays} d/sem'),
                          trailing: const Icon(Icons.add_rounded),
                          onTap: () => _addStarter(starter),
                        ),
                    ],
                  ),
                ),
              for (final habit in habits)
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: _HabitTileCard(
                    habit: habit,
                    doneToday:
                        habit.id != null && app.isHabitDoneOn(habit.id!, now),
                    reminderDue: pendingReminders.contains(habit.id),
                    onToggle: () => _toggleHabit(habit),
                    onEdit: () => _openCreateHabit(habit: habit),
                    onDelete: () => _deleteHabit(habit),
                  ),
                ),
              const SizedBox(height: 8),
              ActionPillButton(
                label: 'Nuevo hábito',
                icon: Icons.add_rounded,
                onPressed: _openCreateHabit,
              ),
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
    required this.doneToday,
    required this.reminderDue,
    required this.onToggle,
    required this.onEdit,
    required this.onDelete,
  });

  final Habit habit;
  final bool doneToday;
  final bool reminderDue;
  final VoidCallback onToggle;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final c = HelpyTokens.of(context);
    final text = Theme.of(context).textTheme;
    final reminder = habit.reminderTime;
    final action = doneToday ? 'Desmarcar' : 'Marcar';

    return AppCard(
      padding: const EdgeInsets.fromLTRB(10, 4, 2, 4),
      borderRadius: 14,
      child: Row(
        children: [
          DecoratedBox(
            decoration: BoxDecoration(
              color: habit.color.withValues(alpha: 0.13),
              borderRadius: BorderRadius.circular(9),
            ),
            child: Padding(
              padding: const EdgeInsets.all(7),
              child: Icon(habit.icon, color: habit.color, size: 18),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(habit.title, style: text.titleSmall),
                  Text(
                    '${habit.targetDaysPerWeek} d/sem'
                    '${reminder == null ? '' : ' · $reminder'}',
                    semanticsLabel: reminderDue && !doneToday
                        ? '${habit.targetDaysPerWeek} días por semana, '
                              'recordatorio pendiente a las $reminder'
                        : null,
                    style: text.labelMedium?.copyWith(
                      color: reminderDue && !doneToday ? c.warning : c.inkSoft,
                    ),
                  ),
                ],
              ),
            ),
          ),
          Semantics(
            toggled: doneToday,
            child: IconButton(
              tooltip: '$action ${habit.title} hoy',
              onPressed: onToggle,
              icon: Icon(
                doneToday ? Icons.check_circle_rounded : Icons.circle_outlined,
                color: doneToday ? habit.color : c.inkSoft,
                size: 22,
              ),
            ),
          ),
          PopupMenuButton<bool>(
            tooltip: 'Opciones de ${habit.title}',
            onSelected: (edit) => edit ? onEdit() : onDelete(),
            itemBuilder: (_) => const [
              PopupMenuItem(value: true, child: Text('Editar hábito')),
              PopupMenuItem(value: false, child: Text('Quitar hábito')),
            ],
          ),
        ],
      ),
    );
  }
}

class _HabitHeatmapPainter extends CustomPainter {
  const _HabitHeatmapPainter({
    required this.today,
    required this.completedByDay,
    required this.totalHabits,
    required this.activeColor,
    required this.emptyColor,
  });

  final DateTime today;
  final Map<int, int> completedByDay;
  final int totalHabits;
  final Color activeColor;
  final Color emptyColor;

  static const int _weeks = 10;
  static const int _daysPerWeek = 7;

  @override
  void paint(Canvas canvas, Size size) {
    final firstDay = today.day - (today.weekday - 1) - (_weeks - 1) * 7;

    const gap = 2.0;
    final cellW = (size.width - gap * (_weeks - 1)) / _weeks;
    final cellH = (size.height - gap * (_daysPerWeek - 1)) / _daysPerWeek;
    final cellSize = math.max(0.0, math.min(cellW, cellH));
    final totalW = _weeks * cellSize + (_weeks - 1) * gap;
    final startX = (size.width - totalW) / 2;
    final totalH = _daysPerWeek * cellSize + (_daysPerWeek - 1) * gap;
    final startY = (size.height - totalH) / 2;

    final activePaint = Paint();
    final emptyPaint = Paint()..color = emptyColor;
    final futurePaint = Paint()..color = emptyColor.withValues(alpha: 0.45);
    final radius = Radius.circular(math.min(3.5, cellSize * 0.3));

    for (var week = 0; week < _weeks; week++) {
      for (var row = 0; row < _daysPerWeek; row++) {
        final date = DateTime(
          today.year,
          today.month,
          firstDay + week * 7 + row,
        );
        final rect = RRect.fromRectAndRadius(
          Rect.fromLTWH(
            startX + week * (cellSize + gap),
            startY + row * (cellSize + gap),
            cellSize,
            cellSize,
          ),
          radius,
        );
        if (date.isAfter(today)) {
          canvas.drawRRect(rect, futurePaint);
        } else {
          final completed = completedByDay[habitDayKey(date)] ?? 0;
          if (completed == 0) {
            canvas.drawRRect(rect, emptyPaint);
          } else {
            final intensity = 0.35 + 0.65 * completed / totalHabits;
            activePaint.color = Color.lerp(emptyColor, activeColor, intensity)!;
            canvas.drawRRect(rect, activePaint);
          }
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant _HabitHeatmapPainter oldDelegate) =>
      oldDelegate.today != today ||
      oldDelegate.completedByDay != completedByDay ||
      oldDelegate.totalHabits != totalHabits ||
      oldDelegate.activeColor != activeColor ||
      oldDelegate.emptyColor != emptyColor;
}

class _CreateHabitSheet extends StatefulWidget {
  const _CreateHabitSheet({this.habit});

  final Habit? habit;

  @override
  State<_CreateHabitSheet> createState() => _CreateHabitSheetState();
}

class _CreateHabitSheetState extends State<_CreateHabitSheet> {
  late final _titleCtrl = TextEditingController(text: widget.habit?.title);
  late String _iconKey = widget.habit?.iconKey ?? habitIconChoices.first.key;
  late int _colorValue = widget.habit?.colorValue ?? habitColorChoices.first;
  late int _targetDays = widget.habit?.targetDaysPerWeek ?? 7;
  late String? _reminderTime = widget.habit?.reminderTime;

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
                Expanded(
                  child: Text(
                    widget.habit == null ? 'Nuevo hábito' : 'Editar hábito',
                    style: const TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.w800,
                    ),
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
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Meta semanal',
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          '$_targetDays ${_targetDays == 1 ? 'día' : 'días'} por semana',
                          style: TextStyle(fontSize: 12.5, color: c.inkSoft),
                        ),
                      ],
                    ),
                  ),
                  IconButton.outlined(
                    tooltip: 'Reducir días por semana',
                    onPressed: _targetDays <= 1
                        ? null
                        : () => setState(() => _targetDays--),
                    style: IconButton.styleFrom(
                      minimumSize: const Size.square(36),
                      padding: EdgeInsets.zero,
                    ),
                    icon: const Icon(Icons.remove_rounded, size: 18),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    child: Text(
                      '$_targetDays',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: c.ink,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                  IconButton.outlined(
                    tooltip: 'Aumentar días por semana',
                    onPressed: _targetDays >= 7
                        ? null
                        : () => setState(() => _targetDays++),
                    style: IconButton.styleFrom(
                      minimumSize: const Size.square(36),
                      padding: EdgeInsets.zero,
                    ),
                    icon: const Icon(Icons.add_rounded, size: 18),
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
