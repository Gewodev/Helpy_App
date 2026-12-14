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
  const HabitsScreen({super.key, this.sectionNotifier, this.embedded = false});

  final ValueNotifier<int>? sectionNotifier;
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

  Future<void> _openCreateHabit() async {
    final titleCtrl = TextEditingController();
    var iconKey = habitIconChoices.first.key;
    var colorValue = habitColorChoices.first;
    var targetDays = 7;

    final created = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (sheet) => StatefulBuilder(
        builder: (sheetContext, setModal) => SafeArea(
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(
              22,
              6,
              22,
              MediaQuery.viewInsetsOf(sheetContext).bottom + 22,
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
                        style: TextStyle(
                          fontSize: 19,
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
                const SizedBox(height: 10),
                TextField(
                  controller: titleCtrl,
                  maxLength: 50,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(
                    labelText: 'Nombre del hábito',
                    hintText: 'Ej. Leer 20 minutos',
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Icono',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final choice in habitIconChoices)
                      ChoiceChip(
                        avatar: Icon(choice.icon, size: 17, color: accent),
                        label: Text(choice.label),
                        selected: iconKey == choice.key,
                        onSelected: (_) => setModal(() => iconKey = choice.key),
                      ),
                  ],
                ),
                const SizedBox(height: 14),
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
                        onTap: () => setModal(() => colorValue = hex),
                        child: Container(
                          width: 34,
                          height: 34,
                          decoration: BoxDecoration(
                            color: Color(hex),
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: colorValue == hex
                                  ? ink
                                  : Colors.transparent,
                              width: 2.5,
                            ),
                          ),
                          child: colorValue == hex
                              ? const Icon(
                                  Icons.check_rounded,
                                  color: surface,
                                  size: 18,
                                )
                              : null,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Meta semanal',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    Text(
                      '$targetDays días/sem',
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        color: accent,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  children: [
                    for (final days in [3, 4, 5, 6, 7])
                      ChoiceChip(
                        label: Text('$days d'),
                        selected: targetDays == days,
                        onSelected: (_) => setModal(() => targetDays = days),
                      ),
                  ],
                ),
                const SizedBox(height: 18),
                FilledButton(
                  onPressed: () {
                    if (titleCtrl.text.trim().isEmpty) return;
                    Navigator.pop(sheet, true);
                  },
                  child: const Text('Guardar hábito'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    final rawTitle = titleCtrl.text.trim();
    titleCtrl.dispose();
    if (created != true || rawTitle.isEmpty || !mounted) return;
    try {
      await context.read<AppProvider>().addHabit(
        rawTitle,
        iconKey: iconKey,
        colorValue: colorValue,
        targetDaysPerWeek: targetDays,
      );
    } catch (_) {
      if (mounted) {
        showToast(context, 'No se pudo guardar el hábito.', error: true);
      }
    }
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
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 32),
          children: [
            PageTitle(
              _section == 0 ? 'Hábitos' : 'Concentración',
              subtitle: _section == 0
                  ? 'Constancia diaria y mapas de progreso'
                  : 'Temporizador de precisión sin distracciones',
            ),
            const SizedBox(height: 14),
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
            const SizedBox(height: 16),
            if (_section == 1)
              const FocusView()
            else ...[
              AppCard(
                color: accent,
                borderColor: accent,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        CircularProgressRing(
                          progress: progress,
                          size: 60,
                          strokeWidth: 6.5,
                          color: lime,
                          trackColor: surface.withValues(alpha: 0.2),
                          child: Text(
                            total == 0 ? '0%' : '${(progress * 100).round()}%',
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                              color: surface,
                              fontFeatures: [FontFeature.tabularFigures()],
                            ),
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                total == 0
                                    ? 'Empieza con 1 hábito'
                                    : '$doneToday de $total completados hoy',
                                style: text.titleMedium?.copyWith(
                                  color: surface,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                total == 0
                                    ? 'Mantén acciones cortas y medibles cada día.'
                                    : 'Toca el círculo de cada tarjeta para registrar hoy.',
                                style: text.bodyMedium?.copyWith(
                                  color: surface.withValues(alpha: 0.82),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    FilledButton.icon(
                      onPressed: _openCreateHabit,
                      style: FilledButton.styleFrom(
                        backgroundColor: lime,
                        foregroundColor: ink,
                        minimumSize: const Size.fromHeight(44),
                      ),
                      icon: const Icon(Icons.add_rounded, size: 19),
                      label: const Text('Nuevo hábito'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              if (habits.isEmpty) ...[
                AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Plantillas rápidas', style: text.titleMedium),
                      const SizedBox(height: 4),
                      Text(
                        'Añade cualquiera con un toque o crea uno personalizado.',
                        style: text.bodyMedium,
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final starter in starterHabitTemplates)
                            ActionChip(
                              avatar: Icon(
                                habitIconForKey(starter.iconKey),
                                size: 16,
                                color: Color(starter.colorValue),
                              ),
                              label: Text('+ ${starter.title}'),
                              onPressed: () => _addStarter(starter),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ] else ...[
                for (final habit in habits) ...[
                  _HabitTileCard(
                    habit: habit,
                    today: now,
                    completedDays: habit.id == null
                        ? const {}
                        : app.habitDaysFor(habit.id!),
                    doneToday:
                        habit.id != null && app.isHabitDoneOn(habit.id!, now),
                    onToggle: () => _toggleHabit(habit),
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
    required this.doneToday,
    required this.onToggle,
    required this.onDelete,
  });

  final Habit habit;
  final DateTime today;
  final Set<int> completedDays;
  final bool doneToday;
  final VoidCallback onToggle;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final streak = habitCurrentStreak(completedDays, today);
    final rate30 = (habitCompletionRate(completedDays, today, 30) * 100)
        .round();
    final color = habit.color;
    final text = Theme.of(context).textTheme;

    return AppCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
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
                    Text(
                      '$streak d de racha · $rate30% últimos 30 d',
                      style: const TextStyle(fontSize: 12, color: inkSoft),
                    ),
                  ],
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
                        color: doneToday ? color : fill,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: doneToday ? color : line,
                          width: 1.5,
                        ),
                      ),
                      child: Icon(
                        doneToday ? Icons.check_rounded : Icons.add_rounded,
                        size: 20,
                        color: doneToday ? surface : inkSoft,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 70,
            width: double.infinity,
            child: CustomPaint(
              painter: _HabitHeatmapPainter(
                today: today,
                completedDays: completedDays,
                activeColor: color,
                emptyColor: fill,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _HabitHeatmapPainter extends CustomPainter {
  const _HabitHeatmapPainter({
    required this.today,
    required this.completedDays,
    required this.activeColor,
    required this.emptyColor,
  });

  final DateTime today;
  final Set<int> completedDays;
  final Color activeColor;
  final Color emptyColor;

  static const int _weeks = 10;
  static const int _daysPerWeek = 7;

  @override
  void paint(Canvas canvas, Size size) {
    final cleanToday = DateTime(today.year, today.month, today.day);
    final thisMonday = cleanToday.subtract(
      Duration(days: cleanToday.weekday - 1),
    );
    final firstDay = thisMonday.subtract(
      const Duration(days: (_weeks - 1) * 7),
    );

    const gap = 3.0;
    final cellW = (size.width - gap * (_weeks - 1)) / _weeks;
    final cellH = (size.height - gap * (_daysPerWeek - 1)) / _daysPerWeek;
    final cellSize = math.max(4.0, math.min(cellW, cellH));
    final totalW = _weeks * cellSize + (_weeks - 1) * gap;
    final startX = (size.width - totalW) / 2;

    final activePaint = Paint()..color = activeColor;
    final emptyPaint = Paint()..color = emptyColor;
    final futurePaint = Paint()..color = emptyColor.withValues(alpha: 0.45);
    final radius = Radius.circular(math.min(3.5, cellSize * 0.3));

    for (var week = 0; week < _weeks; week++) {
      for (var row = 0; row < _daysPerWeek; row++) {
        final date = firstDay.add(Duration(days: week * 7 + row));
        final rect = RRect.fromRectAndRadius(
          Rect.fromLTWH(
            startX + week * (cellSize + gap),
            row * (cellSize + gap),
            cellSize,
            cellSize,
          ),
          radius,
        );
        if (date.isAfter(cleanToday)) {
          canvas.drawRRect(rect, futurePaint);
        } else if (completedDays.contains(habitDayKey(date))) {
          canvas.drawRRect(rect, activePaint);
        } else {
          canvas.drawRRect(rect, emptyPaint);
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant _HabitHeatmapPainter oldDelegate) =>
      oldDelegate.today != today ||
      oldDelegate.completedDays != completedDays ||
      oldDelegate.activeColor != activeColor;
}
