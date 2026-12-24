import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;

import 'quick_actions.dart';
import 'reminder_plan.dart';

const _channels = {
  ReminderKind.meal: ('helpy_comidas', 'Comidas'),
  ReminderKind.water: ('helpy_agua', 'Agua'),
  ReminderKind.habit: ('helpy_habitos', 'Hábitos'),
  ReminderKind.training: ('helpy_entrenos', 'Entrenamientos'),
  ReminderKind.streak: ('helpy_racha', 'Racha'),
  ReminderKind.weight: ('helpy_peso', 'Peso'),
};

/// Envoltura mínima del plugin de notificaciones locales.
class NotificationService {
  final _plugin = FlutterLocalNotificationsPlugin();

  AndroidFlutterLocalNotificationsPlugin? get _android => _plugin
      .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin
      >();

  IOSFlutterLocalNotificationsPlugin? get _ios => _plugin
      .resolvePlatformSpecificImplementation<
        IOSFlutterLocalNotificationsPlugin
      >();

  Future<void> init(void Function(String route) onOpen) async {
    void open(NotificationResponse response) {
      final route = _route(response.payload);
      if (route != null) onOpen(route);
    }

    await _plugin.initialize(
      settings: InitializationSettings(
        android: const AndroidInitializationSettings('ic_notification'),
        iOS: DarwinInitializationSettings(
          // El permiso se pide cuando la persona activa los avisos.
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
          notificationCategories: [
            DarwinNotificationCategory(
              addWaterAction,
              actions: [
                DarwinNotificationAction.plain(
                  addWaterAction,
                  'Sumar un vaso',
                ),
              ],
            ),
            DarwinNotificationCategory(
              habitDoneAction,
              actions: [
                DarwinNotificationAction.plain(habitDoneAction, 'Hecho'),
              ],
            ),
          ],
        ),
      ),
      onDidReceiveNotificationResponse: open,
      onDidReceiveBackgroundNotificationResponse: onNotificationAction,
    );
    final launch = await _plugin.getNotificationAppLaunchDetails();
    if (launch != null && launch.didNotificationLaunchApp) {
      final response = launch.notificationResponse;
      if (response != null) open(response);
    }
  }

  String? _route(String? payload) {
    if (payload == null) return null;
    try {
      return (jsonDecode(payload) as Map)['r'] as String?;
    } catch (_) {
      return null;
    }
  }

  Future<bool> requestPermission() async {
    if (_android case final android?) {
      return await android.requestNotificationsPermission() ?? false;
    }
    return await _ios?.requestPermissions(
          alert: true,
          badge: true,
          sound: true,
        ) ??
        false;
  }

  Future<bool> allowed() async {
    if (_android case final android?) {
      return await android.areNotificationsEnabled() ?? false;
    }
    return (await _ios?.checkPermissions())?.isEnabled ?? false;
  }

  Future<void> openSystemSettings() async {
    if (_android case final android?) {
      await android.openAppNotificationSettings();
    } else {
      await _ios?.openAppNotificationSettings();
    }
  }

  /// Cambia todo lo programado por [plan]. Lo que ya está en pantalla se queda.
  Future<void> replace(List<Reminder> plan, int userId) async {
    await _plugin.cancelAllPendingNotifications();
    for (final reminder in plan) {
      // Alguno puede haber pasado mientras se programaban los anteriores.
      if (!reminder.at.isAfter(DateTime.now())) continue;
      await _plugin.zonedSchedule(
        id: reminder.id,
        title: reminder.title,
        body: reminder.body,
        scheduledDate: tz.TZDateTime.from(reminder.at, tz.UTC),
        notificationDetails: _details(reminder),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        payload: jsonEncode({
          'r': reminder.route,
          'u': userId,
          if (reminder.habitId != null) 'h': reminder.habitId,
        }),
      );
    }
  }

  Future<void> cancelAll() => _plugin.cancelAll();

  NotificationDetails _details(Reminder reminder) {
    final (channelId, channelName) = _channels[reminder.kind]!;
    final action = switch (reminder.kind) {
      ReminderKind.water => (addWaterAction, 'Sumar un vaso'),
      ReminderKind.habit when reminder.habitId != null => (
        habitDoneAction,
        'Hecho',
      ),
      _ => null,
    };
    return NotificationDetails(
      android: AndroidNotificationDetails(
        channelId,
        channelName,
        importance: Importance.defaultImportance,
        category: AndroidNotificationCategory.reminder,
        styleInformation: BigTextStyleInformation(reminder.body),
        actions: [
          if (action != null) AndroidNotificationAction(action.$1, action.$2),
        ],
      ),
      iOS: DarwinNotificationDetails(
        categoryIdentifier: action?.$1,
        threadIdentifier: channelId,
      ),
    );
  }
}
