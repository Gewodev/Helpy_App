import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:home_widget/home_widget.dart';

import '../database/database_helper.dart';
import '../providers/app_provider.dart';
import 'health_service.dart';
import 'home_widgets.dart';
import 'reminder_plan.dart';

/// Marca de que algo cambió fuera de la app, para recargar al volver.
const externalChangeKey = 'external_change';

const addWaterAction = 'water';
const habitDoneAction = 'habit_done';

/// Botones de una notificación. Corren sin abrir la app.
@pragma('vm:entry-point')
Future<void> onNotificationAction(NotificationResponse response) async {
  WidgetsFlutterBinding.ensureInitialized();
  final raw = response.payload;
  if (raw == null) return;
  try {
    final data = jsonDecode(raw) as Map;
    final userId = data['u'] as int;
    if (response.actionId == addWaterAction) {
      await _addWater(userId);
    } else if (response.actionId == habitDoneAction) {
      await _completeHabit(userId, data['h'] as int);
    }
  } catch (error) {
    debugPrint('Helpy: no se pudo aplicar la acción del aviso: $error');
  }
}

/// El botón "+" del widget de agua.
@pragma('vm:entry-point')
Future<void> onHomeWidgetAction(Uri? uri) async {
  WidgetsFlutterBinding.ensureInitialized();
  if (uri?.host != addWaterAction) return;
  try {
    final userId = await HomeWidget.getWidgetData<int>('user');
    if (userId != null && userId > 0) await _addWater(userId);
  } catch (error) {
    debugPrint('Helpy: no se pudo sumar el agua desde el widget: $error');
  }
}

Future<void> _markChanged() => DatabaseHelper.instance.setAppSetting(
  externalChangeKey,
  '${DateTime.now().microsecondsSinceEpoch}',
);

Future<void> _addWater(int userId) async {
  final db = DatabaseHelper.instance;
  final now = DateTime.now();
  await db.addWater(userId, 1, now);
  await _markChanged();
  try {
    final profile = await db.getProfile(userId);
    if (profile?.syncWaterWithHealth ?? false) {
      await HealthService.instance.writeWaterMl(
        AppProvider.waterStepMl,
        at: now,
      );
    }
  } catch (_) {
    // Salud no disponible en segundo plano: el vaso ya quedó en el diario.
  }
  if (!await _hasWidgets()) return;
  final today = dayNumber(now);
  final sameDay = await HomeWidget.getWidgetData<int>('day') == today;
  final water =
      (sameDay ? await HomeWidget.getWidgetData<int>('water') ?? 0 : 0) + 1;
  await saveHomeWidgets({
    'water': water,
    if (!sameDay) ...{
      'day': today,
      'kcal': 0,
      'protein': 0,
      'carbs': 0,
      'fat': 0,
      'habits_done': 0,
      'steps': -1,
    },
  });
  if (water >= AppProvider.waterGoal) {
    final plugin = FlutterLocalNotificationsPlugin();
    for (var i = 0; i < waterSlots.count; i++) {
      await plugin.cancel(id: reminderId(now, waterSlots.first + i));
    }
  }
}

Future<void> _completeHabit(int userId, int habitId) async {
  final db = DatabaseHelper.instance;
  final today = AppProvider.dayKey(DateTime.now());
  final logs = await db.getHabitLogs(userId, fromDayKey: today);
  if (logs.any((log) => log.habitId == habitId && log.dayKey == today)) return;
  await db.toggleHabitLog(userId, habitId, today);
  await _markChanged();
  if (!await _hasWidgets()) return;
  if (await HomeWidget.getWidgetData<int>('day') != dayNumber(DateTime.now())) {
    return;
  }
  final done = await HomeWidget.getWidgetData<int>('habits_done') ?? 0;
  final due = await HomeWidget.getWidgetData<int>('habits_due') ?? 0;
  if (done < due) await saveHomeWidgets({'habits_done': done + 1});
}

/// Prepara la lectura de los widgets; fuera del teléfono no los hay.
Future<bool> _hasWidgets() async {
  if (defaultTargetPlatform == TargetPlatform.iOS) {
    await HomeWidget.setAppGroupId(widgetAppGroup);
    return true;
  }
  return defaultTargetPlatform == TargetPlatform.android;
}
