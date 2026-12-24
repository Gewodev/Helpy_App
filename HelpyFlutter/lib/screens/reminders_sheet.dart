import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../services/reminder_center.dart';
import '../services/reminder_plan.dart';
import '../widgets/common_widgets.dart';

/// Ajustes de los avisos del teléfono.
Future<void> showRemindersSheet(BuildContext context) => showHelpySheet<void>(
  context,
  title: 'Avisos',
  subtitle: 'Solo te avisamos de lo que aún falta',
  builder: (_) => const _Reminders(),
);

class _Reminders extends StatelessWidget {
  const _Reminders();

  @override
  Widget build(BuildContext context) {
    final center = context.watch<ReminderCenter?>();
    if (center == null) return const SizedBox.shrink();
    final c = HelpyTokens.of(context);
    final s = center.settings;
    final on = s.enabled && center.allowed;
    const gap = SizedBox(height: 16);

    Future<void> save(ReminderSettings next) async {
      try {
        await center.save(next);
      } catch (_) {
        if (context.mounted) {
          showToast(context, 'No se pudo guardar el ajuste.', error: true);
        }
      }
    }

    Widget meal(String title, int minutes, ReminderSettings Function(int) set) =>
        HelpyRow(
          title: title,
          value: formatClock12(DateTime(2024, 1, 1, 0, minutes)),
          onTap: () async {
            final time = await showHelpyTimePicker(
              context,
              title: 'Hora del ${title.toLowerCase()}',
              initialTime: TimeOfDay(hour: minutes ~/ 60, minute: minutes % 60),
            );
            if (time != null) await save(set(time.hour * 60 + time.minute));
          },
        );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        GroupedSurface(
          color: c.tint,
          children: [
            HelpySwitchRow(
              title: 'Avisos',
              subtitle: on ? 'Activados' : 'Desactivados',
              value: on,
              onChanged: (value) async {
                if (!value) {
                  await save(s.copyWith(enabled: false));
                  return;
                }
                if (!await center.enable() && context.mounted) {
                  showToast(
                    context,
                    'El teléfono tiene las notificaciones bloqueadas.',
                    error: true,
                  );
                }
              },
            ),
            if (!center.allowed)
              HelpyRow(
                title: 'Abrir los ajustes del teléfono',
                subtitle: 'Para permitir las notificaciones de Helpy',
                onTap: center.openSystemSettings,
              ),
          ],
        ),
        if (on) ...[
          gap,
          GroupedSurface(
            color: c.tint,
            children: [
              HelpySwitchRow(
                title: 'Registrar comidas',
                value: s.meals,
                onChanged: (v) => save(s.copyWith(meals: v)),
              ),
              if (s.meals) ...[
                meal(
                  'Desayuno',
                  s.breakfast,
                  (m) => s.copyWith(breakfast: m),
                ),
                meal('Almuerzo', s.lunch, (m) => s.copyWith(lunch: m)),
                HelpyRow(
                  title: 'Cena',
                  value: formatClock12(DateTime(2024, 1, 1, 0, s.dinner)),
                  onTap: () async {
                    final time = await showHelpyTimePicker(
                      context,
                      title: 'Hora de la cena',
                      initialTime: TimeOfDay(
                        hour: s.dinner ~/ 60,
                        minute: s.dinner % 60,
                      ),
                    );
                    if (time != null) {
                      await save(
                        s.copyWith(dinner: time.hour * 60 + time.minute),
                      );
                    }
                  },
                ),
                HelpySwitchRow(
                  title: 'Seguir mis horas',
                  subtitle: 'Se ajustan a cuando sueles comer',
                  value: s.adaptMeals,
                  onChanged: (v) => save(s.copyWith(adaptMeals: v)),
                ),
              ],
            ],
          ),
          gap,
          GroupedSurface(
            color: c.tint,
            children: [
              HelpySwitchRow(
                title: 'Agua',
                subtitle: 'De 10 a 20 h, hasta llegar a tu meta',
                value: s.water,
                onChanged: (v) => save(s.copyWith(water: v)),
              ),
              if (s.water)
                HelpyRow(
                  title: 'Cada cuánto',
                  value: '${s.waterEveryHours} h',
                  onTap: () async {
                    final hours = await showHelpyOptions<int>(
                      context,
                      title: 'Cada cuánto',
                      options: const {
                        2: 'Cada 2 horas',
                        3: 'Cada 3 horas',
                        4: 'Cada 4 horas',
                      },
                      selected: s.waterEveryHours,
                    );
                    if (hours != null) {
                      await save(s.copyWith(waterEveryHours: hours));
                    }
                  },
                ),
            ],
          ),
          gap,
          GroupedSurface(
            color: c.tint,
            children: [
              HelpySwitchRow(
                title: 'Hábitos',
                subtitle: 'A la hora que pongas en cada uno',
                value: s.habits,
                onChanged: (v) => save(s.copyWith(habits: v)),
              ),
              HelpySwitchRow(
                title: 'Entrenamientos',
                subtitle: 'Los días y horas de tus rutinas',
                value: s.training,
                onChanged: (v) => save(s.copyWith(training: v)),
              ),
              HelpySwitchRow(
                title: 'Cuidar la racha',
                subtitle: 'A las 9:30 PM si no registraste nada',
                value: s.streak,
                onChanged: (v) => save(s.copyWith(streak: v)),
              ),
              HelpySwitchRow(
                title: 'Peso semanal',
                subtitle: 'Los lunes por la mañana',
                value: s.weight,
                onChanged: (v) => save(s.copyWith(weight: v)),
              ),
            ],
          ),
        ],
      ],
    );
  }
}
