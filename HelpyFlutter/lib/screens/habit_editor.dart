import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../models/habit.dart';
import '../providers/app_provider.dart';
import '../services/reminder_center.dart';
import '../theme/app_colors.dart';
import '../widgets/common_widgets.dart';
import '../widgets/habit_widgets.dart';

/// Crea un hábito, o edita [habit]. Guarda antes de cerrar.
Future<void> showHabitEditor(BuildContext context, {Habit? habit}) =>
    showHelpySheet<void>(
      context,
      title: habit == null ? 'Nuevo hábito' : 'Editar hábito',
      builder: (_) => _HabitEditor(habit: habit),
    );

/// Pide confirmación y elimina el hábito. Devuelve si se eliminó.
Future<bool> confirmDeleteHabit(BuildContext context, Habit habit) async {
  final confirm = await showHelpyConfirmDialog(
    context,
    title: 'Eliminar «${habit.title}»',
    message: 'También se borra su historial. No se puede deshacer.',
    confirmLabel: 'Eliminar',
    destructive: true,
  );
  if (confirm != true || !context.mounted) return false;
  try {
    await context.read<AppProvider>().deleteHabit(habit.id!);
    return true;
  } catch (_) {
    if (context.mounted) {
      showToast(context, 'No se pudo eliminar el hábito.', error: true);
    }
    return false;
  }
}

enum _Plan { daily, weekdays, times, monthly }

class _HabitEditor extends StatefulWidget {
  const _HabitEditor({this.habit});

  final Habit? habit;

  @override
  State<_HabitEditor> createState() => _HabitEditorState();
}

class _HabitEditorState extends State<_HabitEditor> {
  late final TextEditingController _title;
  late String _iconKey;
  late int _color;
  late _Plan _plan;
  late Set<int> _weekdays;
  late int _times;
  late int _monthDay;
  String? _clock;
  bool _showLook = false;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final habit = widget.habit;
    final schedule = habit?.schedule;
    _title = TextEditingController(text: habit?.title ?? '')
      ..addListener(() => setState(() {}));
    _iconKey = habit?.iconKey ?? habitIconChoices.first.key;
    _color = habit?.colorValue ?? habitColorChoices.first;
    _plan = switch (schedule?.frequency) {
      HabitFrequency.weekly =>
        schedule!.weekdays.isEmpty ? _Plan.times : _Plan.weekdays,
      HabitFrequency.monthly => _Plan.monthly,
      _ => _Plan.daily,
    };
    _weekdays = switch (schedule?.weekdays) {
      final days? when days.isNotEmpty => {...days},
      _ => {1, 2, 3, 4, 5},
    };
    _times = _plan == _Plan.times ? habit!.targetDaysPerWeek.clamp(1, 6) : 3;
    _monthDay = schedule?.reminderDate?.day ?? 1;
    _clock = schedule?.time;
  }

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  Future<void> _pickTime() async {
    final parts = (_clock ?? '08:00').split(':');
    final picked = await showHelpyTimePicker(
      context,
      title: 'Hora del aviso',
      initialTime: TimeOfDay(
        hour: int.tryParse(parts.first) ?? 8,
        minute: int.tryParse(parts.last) ?? 0,
      ),
    );
    if (picked == null || !mounted) return;
    setState(
      () => _clock = formatHourMinute(
        DateTime(2024, 1, 1, picked.hour, picked.minute),
      ),
    );
  }

  Future<void> _pickMonthDay() async {
    final picked = await showHelpyNumberPicker(
      context,
      title: 'Día del mes',
      subtitle: 'En los meses más cortos pasa al último día.',
      value: _monthDay.toDouble(),
      min: 1,
      max: 31,
      unit: '',
      confirmLabel: 'Listo',
    );
    if (picked != null && mounted) {
      setState(() => _monthDay = picked.round());
    }
  }

  void _useIdea(
    ({String title, String iconKey, int colorValue, int times}) idea,
  ) {
    HapticFeedback.selectionClick();
    setState(() {
      _title.text = idea.title;
      _iconKey = idea.iconKey;
      _color = idea.colorValue;
      _plan = idea.times == 7 ? _Plan.daily : _Plan.times;
      if (idea.times < 7) _times = idea.times;
    });
  }

  Future<void> _save() async {
    final title = _title.text.trim();
    if (title.isEmpty || _saving) return;
    setState(() => _saving = true);
    final app = context.read<AppProvider>();
    final reminders = context.read<ReminderCenter?>();
    final everyDay = _plan == _Plan.weekdays && _weekdays.length == 7;
    final reminder = encodeHabitSchedule(
      frequency: switch (_plan) {
        _Plan.daily => HabitFrequency.daily,
        _Plan.monthly => HabitFrequency.monthly,
        _ => everyDay ? HabitFrequency.daily : HabitFrequency.weekly,
      },
      time: _clock,
      // Enero tiene 31 días: guarda el número tal como se eligió.
      reminderDate: _plan == _Plan.monthly
          ? DateTime(2024, 1, _monthDay)
          : null,
      weekdays: _plan == _Plan.weekdays ? _weekdays : const {},
    );
    final target = switch (_plan) {
      _Plan.daily => 7,
      _Plan.weekdays => _weekdays.length,
      _Plan.times => _times,
      _Plan.monthly => 1,
    };
    try {
      if (widget.habit case final habit?) {
        await app.updateHabit(
          habit.copyWith(
            title: title,
            iconKey: _iconKey,
            colorValue: _color,
            targetDaysPerWeek: target,
            reminderTime: reminder,
          ),
        );
      } else {
        await app.addHabit(
          title,
          iconKey: _iconKey,
          colorValue: _color,
          targetDaysPerWeek: target,
          reminderTime: reminder,
        );
      }
      // El permiso se pide aquí, cuando se entiende para qué es.
      if (_clock != null &&
          reminders != null &&
          !await reminders.enableForHabits() &&
          mounted) {
        showToast(
          context,
          'Activa las notificaciones del teléfono para recibir el aviso.',
          error: true,
        );
      }
      if (mounted) Navigator.pop(context);
    } catch (_) {
      if (!mounted) return;
      setState(() => _saving = false);
      showToast(context, 'No se pudo guardar el hábito.', error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = HelpyTokens.of(context);
    final text = Theme.of(context).textTheme;
    final color = Color(_color);
    final isNew = widget.habit == null;
    final duration = HelpyMotion.of(context, HelpyMotion.standard);
    const section = SizedBox(height: 22);
    const gap = SizedBox(height: 10);
    Widget label(String value) => Padding(
      padding: const EdgeInsets.only(left: 4),
      child: Text(value, style: text.titleMedium),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Tooltip(
              message: 'Cambiar icono y color',
              child: Semantics(
                button: true,
                child: TactileTap(
                  child: GestureDetector(
                    onTap: () => setState(() => _showLook = !_showLook),
                    child: HabitTile(iconKey: _iconKey, color: color, size: 54),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: TextField(
                controller: _title,
                maxLength: 56,
                textCapitalization: TextCapitalization.sentences,
                textInputAction: TextInputAction.done,
                decoration: const InputDecoration(
                  hintText: 'Nombre del hábito',
                  counterText: '',
                ),
              ),
            ),
          ],
        ),
        AnimatedSize(
          duration: duration,
          curve: HelpyMotion.sheet,
          alignment: Alignment.topCenter,
          child: _showLook
              ? Padding(
                  padding: const EdgeInsets.only(top: 16),
                  child: _LookPicker(
                    iconKey: _iconKey,
                    color: _color,
                    onIcon: (key) => setState(() => _iconKey = key),
                    onColor: (value) => setState(() => _color = value),
                  ),
                )
              : const SizedBox(width: double.infinity),
        ),
        AnimatedSize(
          duration: duration,
          curve: HelpyMotion.sheet,
          alignment: Alignment.topCenter,
          child: isNew && _title.text.isEmpty
              ? _Ideas(onPick: _useIdea)
              : const SizedBox(width: double.infinity),
        ),
        section,
        label('Frecuencia'),
        gap,
        HelpySegmented<_Plan>(
          options: const {
            _Plan.daily: 'Cada día',
            _Plan.weekdays: 'Días',
            _Plan.times: 'Veces',
            _Plan.monthly: 'Mes',
          },
          value: _plan,
          onChanged: (value) => setState(() => _plan = value),
        ),
        AnimatedSize(
          duration: duration,
          curve: HelpyMotion.sheet,
          alignment: Alignment.topCenter,
          child: switch (_plan) {
            _Plan.daily => const SizedBox(width: double.infinity),
            _Plan.weekdays => Padding(
              padding: const EdgeInsets.only(top: 14),
              child: _WeekdayPicker(
                selected: _weekdays,
                color: color,
                onChanged: (days) => setState(() => _weekdays = days),
              ),
            ),
            _Plan.times => Padding(
              padding: const EdgeInsets.only(top: 12),
              child: GroupedSurface(
                color: c.tint,
                children: [
                  HelpyRow(
                    title: _times == 1
                        ? 'Una vez por semana'
                        : '$_times veces por semana',
                    subtitle: 'Los días que prefieras',
                    trailing: HelpyStepper(
                      onMinus: _times > 1
                          ? () => setState(() => _times--)
                          : null,
                      onPlus: _times < 6
                          ? () => setState(() => _times++)
                          : null,
                      minusTooltip: 'Menos veces',
                      plusTooltip: 'Más veces',
                    ),
                  ),
                ],
              ),
            ),
            _Plan.monthly => Padding(
              padding: const EdgeInsets.only(top: 12),
              child: GroupedSurface(
                color: c.tint,
                children: [
                  HelpyRow(
                    title: 'Día del mes',
                    value: '$_monthDay',
                    onTap: _pickMonthDay,
                  ),
                ],
              ),
            ),
          },
        ),
        section,
        GroupedSurface(
          color: c.tint,
          children: [
            HelpySwitchRow(
              title: 'Recordatorio',
              subtitle: 'Solo si aún no lo marcaste',
              value: _clock != null,
              onChanged: (on) => setState(() => _clock = on ? '08:00' : null),
            ),
            if (_clock case final clock?)
              HelpyRow(
                title: 'Hora',
                value: formatClockLabel(clock),
                onTap: _pickTime,
              ),
          ],
        ),
        section,
        ActionPillButton(
          label: isNew ? 'Crear hábito' : 'Guardar cambios',
          busy: _saving,
          onPressed: _title.text.trim().isEmpty ? null : _save,
        ),
      ],
    );
  }
}

class _Ideas extends StatelessWidget {
  const _Ideas({required this.onPick});

  final ValueChanged<
    ({String title, String iconKey, int colorValue, int times})
  >
  onPick;

  @override
  Widget build(BuildContext context) {
    final c = HelpyTokens.of(context);
    final text = Theme.of(context).textTheme;
    final used = {
      for (final habit in context.read<AppProvider>().habits)
        habit.title.toLowerCase(),
    };
    final ideas = starterHabitTemplates.where(
      (idea) => !used.contains(idea.title.toLowerCase()),
    );
    if (ideas.isEmpty) return const SizedBox(width: double.infinity);
    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        clipBehavior: Clip.none,
        child: Row(
          spacing: 8,
          children: [
            for (final idea in ideas)
              Semantics(
                button: true,
                child: TactileTap(
                  child: Material(
                    color: c.tint,
                    shape: const StadiumBorder(),
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      onTap: () => onPick(idea),
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(11, 9, 14, 9),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              habitIconForKey(idea.iconKey),
                              size: 18,
                              color: Color(idea.colorValue),
                            ),
                            const SizedBox(width: 7),
                            Text(idea.title, style: text.titleSmall),
                          ],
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

class _LookPicker extends StatelessWidget {
  const _LookPicker({
    required this.iconKey,
    required this.color,
    required this.onIcon,
    required this.onColor,
  });

  final String iconKey;
  final int color;
  final ValueChanged<String> onIcon;
  final ValueChanged<int> onColor;

  @override
  Widget build(BuildContext context) {
    final c = HelpyTokens.of(context);
    return AppCard(
      color: c.tint,
      padding: const EdgeInsets.fromLTRB(10, 12, 10, 12),
      child: Column(
        children: [
          Row(
            children: [
              for (final value in habitColorChoices)
                Expanded(
                  child: _ColorDot(
                    color: Color(value),
                    selected: value == color,
                    onTap: () => onColor(value),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          Divider(color: c.border),
          const SizedBox(height: 8),
          GridView.count(
            crossAxisCount: 7,
            shrinkWrap: true,
            padding: EdgeInsets.zero,
            physics: const NeverScrollableScrollPhysics(),
            children: [
              for (final (:key, :label, :icon) in habitIconChoices)
                Semantics(
                  selected: key == iconKey,
                  button: true,
                  child: Tooltip(
                    message: label,
                    child: InkWell(
                      customBorder: const CircleBorder(),
                      onTap: () {
                        HapticFeedback.selectionClick();
                        onIcon(key);
                      },
                      child: Padding(
                        padding: const EdgeInsets.all(3),
                        child: AnimatedContainer(
                          duration: HelpyMotion.of(context, HelpyMotion.quick),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: key == iconKey
                                ? Color(color)
                                : Color(color).withValues(alpha: 0),
                          ),
                          child: Icon(
                            icon,
                            size: 22,
                            color: key == iconKey ? Colors.white : c.inkSoft,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ColorDot extends StatelessWidget {
  const _ColorDot({
    required this.color,
    required this.selected,
    required this.onTap,
  });

  final Color color;
  final bool selected;
  final VoidCallback onTap;

  static const _names = {
    0xFF0A84FF: 'Azul',
    0xFF5E5CE6: 'Índigo',
    0xFFE15B64: 'Coral',
    0xFFF59E0B: 'Ámbar',
    0xFFAF52DE: 'Morado',
    0xFF10B981: 'Verde',
    0xFF00A3A3: 'Turquesa',
  };

  @override
  Widget build(BuildContext context) => Semantics(
    selected: selected,
    button: true,
    label: _names[color.toARGB32()],
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: SizedBox(
        height: 44,
        child: Center(
          child: AnimatedContainer(
            duration: HelpyMotion.of(context, HelpyMotion.quick),
            width: 34,
            height: 34,
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: selected ? color : color.withValues(alpha: 0),
                width: 2.2,
              ),
            ),
            child: DecoratedBox(
              decoration: BoxDecoration(shape: BoxShape.circle, color: color),
            ),
          ),
        ),
      ),
    ),
  );
}

class _WeekdayPicker extends StatelessWidget {
  const _WeekdayPicker({
    required this.selected,
    required this.color,
    required this.onChanged,
  });

  static const _names = [
    'Lunes',
    'Martes',
    'Miércoles',
    'Jueves',
    'Viernes',
    'Sábado',
    'Domingo',
  ];

  final Set<int> selected;
  final Color color;
  final ValueChanged<Set<int>> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = HelpyTokens.of(context);
    final text = Theme.of(context).textTheme;
    return Row(
      children: [
        for (var day = 1; day <= 7; day++)
          Expanded(
            child: Semantics(
              button: true,
              selected: selected.contains(day),
              label: _names[day - 1],
              excludeSemantics: true,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () {
                  final next = {...selected};
                  // Siempre queda al menos un día.
                  if (!next.remove(day)) next.add(day);
                  if (next.isEmpty) return;
                  HapticFeedback.selectionClick();
                  onChanged(next);
                },
                child: SizedBox(
                  height: 48,
                  child: Center(
                    child: AnimatedContainer(
                      duration: HelpyMotion.of(context, HelpyMotion.quick),
                      curve: HelpyMotion.easeOut,
                      width: 40,
                      height: 40,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: selected.contains(day) ? color : c.tint,
                      ),
                      child: Text(
                        kWeekdayInitials[day - 1],
                        textScaler: TextScaler.noScaling,
                        style: text.titleMedium?.copyWith(
                          color: selected.contains(day)
                              ? habitOnColor(color)
                              : c.inkSoft,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
