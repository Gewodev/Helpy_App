import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:home_widget/home_widget.dart';

import '../database/database_helper.dart';
import '../models/habit.dart';
import '../providers/app_provider.dart';
import '../providers/auth_provider.dart';
import '../screens/search_screen.dart';
import '../widgets/common_widgets.dart';
import '../widgets/weight_sheet.dart';
import 'app_links.dart';
import 'health_service.dart';
import 'home_widgets.dart';
import 'notification_service.dart';
import 'quick_actions.dart';
import 'reminder_plan.dart';

/// Mantiene al día los avisos y los widgets a partir del diario, y abre la
/// pantalla que corresponde cuando se toca uno.
class ReminderCenter extends ChangeNotifier {
  ReminderCenter();

  /// Solo en teléfonos: en la web no se pueden programar avisos.
  static ReminderCenter? forDevice() =>
      !kIsWeb &&
          (defaultTargetPlatform == TargetPlatform.android ||
              defaultTargetPlatform == TargetPlatform.iOS)
      ? ReminderCenter()
      : null;

  final _db = DatabaseHelper.instance;
  final _notifications = NotificationService();
  AuthProvider? _auth;
  AppProvider? _app;
  Timer? _debounce;
  Future<void> _running = Future.value();
  AppLifecycleListener? _lifecycle;
  StreamSubscription<Uri?>? _widgetClicks;
  ReminderSettings _settings = const ReminderSettings();
  bool _saved = false;
  bool _allowed = false;
  bool _denied = false;
  bool _offered = false;
  bool _ready = false;
  int? _userId;
  String? _pendingRoute;
  String? _planSignature;
  String? _widgetSignature;
  String? _externalStamp;

  ReminderSettings get settings => _settings;

  /// Si el teléfono deja mostrar notificaciones.
  bool get allowed => _allowed;

  /// Si hay que mandar a la persona a los ajustes del teléfono: ya se pidió el
  /// permiso, o los avisos estaban activos, y no se pueden mostrar.
  bool get blocked => !_allowed && (_denied || _settings.enabled);

  bool get _widgets =>
      defaultTargetPlatform == TargetPlatform.android ||
      defaultTargetPlatform == TargetPlatform.iOS;

  String _key(int userId, String name) => 'user_${userId}_$name';

  Future<void> attach(AuthProvider auth, AppProvider app) async {
    if (_app != null) return;
    _auth = auth;
    _app = app;
    try {
      await _notifications.init(open);
      _allowed = await _notifications.allowed();
      if (_widgets) {
        // En iPhone los widgets solo abren la app: no tienen botones.
        if (defaultTargetPlatform == TargetPlatform.android) {
          await HomeWidget.registerInteractivityCallback(onHomeWidgetAction);
        }
        _widgetClicks = HomeWidget.widgetClicked.listen(_openWidget);
        _openWidget(await HomeWidget.initiallyLaunchedFromHomeWidget());
      }
      _externalStamp = await _db.getAppSetting(externalChangeKey);
    } catch (error) {
      debugPrint('Helpy: avisos no disponibles: $error');
    }
    _ready = true;
    auth.addListener(_schedule);
    app.addListener(_schedule);
    _lifecycle = AppLifecycleListener(onResume: _resume, onPause: _flush);
    _schedule();
  }

  void _schedule() {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 700), _flush);
  }

  void _flush() {
    if (!_ready) return;
    _debounce?.cancel();
    _running = _running.then((_) => _sync()).catchError((Object error) {
      debugPrint('Helpy: no se pudieron actualizar los avisos: $error');
    });
  }

  Future<void> _resume() async {
    try {
      _allowed = await _notifications.allowed();
      final stamp = await _db.getAppSetting(externalChangeKey);
      if (stamp != _externalStamp) {
        _externalStamp = stamp;
        await _app?.refreshAll();
      }
    } catch (error) {
      debugPrint('Helpy: no se pudo recargar el diario: $error');
    }
    notifyListeners();
    _schedule();
  }

  Future<void> _sync() async {
    final auth = _auth, app = _app;
    if (auth == null || app == null) return;
    final userId = auth.userId;
    if (userId == null) {
      if (_userId == null) return;
      _userId = null;
      _planSignature = _widgetSignature = null;
      await _notifications.cancelAll();
      if (_widgets) await saveHomeWidgets({'ready': false, 'user': 0});
      return;
    }
    if (!app.ready || !app.hasOnboarded) return;
    _userId = userId;
    final raw = await _db.getAppSetting(_key(userId, 'reminders'));
    final next = ReminderSettings.parse(raw);
    final changed =
        _saved != (raw != null) || next.encode() != _settings.encode();
    _saved = raw != null;
    _settings = next;
    if (changed) notifyListeners();

    final now = DateTime.now();
    if (_widgets) await _updateWidgets(app, userId, now);

    final plan = planReminders(_settings, _data(app, now), now);
    final signature = [
      userId,
      _allowed,
      for (final r in plan) '${r.id}|${r.at}|${r.title}|${r.body}',
    ].join('\n');
    if (signature != _planSignature) {
      await _notifications.replace(_allowed ? plan : const [], userId);
      _planSignature = signature;
    }
    _openPending();
    unawaited(_offer(userId));
  }

  ReminderData _data(AppProvider app, DateTime now) {
    final today = DateTime(now.year, now.month, now.day);
    return ReminderData(
      foods: app.recentFoods,
      waterToday: app.waterForDay(today),
      waterGoal: AppProvider.waterGoal,
      habits: app.habits,
      habitDays: app.habitDaysFor,
      routineFor: (day) {
        final routine = app.routineScheduledFor(day);
        return routine == null
            ? null
            : (name: routine.name, time: routine.scheduledTime);
      },
      trainedToday: app.training.any((set) => isSameDay(set.date, today)),
      recordedToday: app.activeWeek(today).last,
      streak: app.activityStreakDays(today),
      lastWeighIn: app.weightHistory.lastOrNull?.date,
    );
  }

  Future<void> _updateWidgets(AppProvider app, int userId, DateTime now) async {
    final today = DateTime(now.year, now.month, now.day);
    final foods = app.logsForDay(today);
    final week = app.activeWeek(today);
    final streak = app.activityStreakDays(today);
    final habits = HabitDay.of(
      [
        for (final habit in app.habits)
          if (habit.id != null) habit,
      ],
      app.habitDaysFor,
      today,
    );
    final last = week.last
        ? today
        : DateTime(today.year, today.month, today.day - 1);
    final values = <String, Object>{
      'ready': true,
      'user': userId,
      'day': dayNumber(today),
      'streak': streak,
      'streak_last': streak > 0 ? dayNumber(last) : 0,
      'week': week.map((done) => done ? '1' : '0').join(),
      'kcal': app.caloriesForDay(today),
      'kcal_goal': app.effectiveCalorieGoalForDay(today),
      'protein': foods.fold<int>(0, (sum, food) => sum + food.protein),
      'protein_goal': app.proteinGoal,
      'carbs': foods.fold<int>(0, (sum, food) => sum + food.carbs),
      'carbs_goal': app.carbsGoal,
      'fat': foods.fold<int>(0, (sum, food) => sum + food.fat),
      'fat_goal': app.fatGoal,
      'water': app.waterForDay(today),
      'water_goal': AppProvider.waterGoal,
      'steps': app.steps.status == StepsStatus.ok ? app.steps.steps : -1,
      'habits_done': habits.done.length,
      'habits_due': habits.due.length,
      'training': app.routineScheduledFor(today)?.name ?? '',
    };
    final signature = values.toString();
    if (signature == _widgetSignature) return;
    await saveHomeWidgets(values);
    _widgetSignature = signature;
  }

  /// Guarda los ajustes y reprograma.
  Future<void> save(ReminderSettings next) async {
    final userId = _auth?.userId;
    if (userId == null) return;
    await _db.setAppSetting(_key(userId, 'reminders'), next.encode());
    _settings = next;
    _saved = true;
    notifyListeners();
    _flush();
  }

  /// Pide el permiso y activa los avisos. Devuelve si el teléfono los permite.
  Future<bool> enable([ReminderSettings? base]) async {
    try {
      _allowed = await _notifications.requestPermission();
    } catch (error) {
      debugPrint('Helpy: no se pudo pedir el permiso: $error');
      _allowed = false;
    }
    _denied = !_allowed;
    if (_allowed) await save((base ?? _settings).copyWith(enabled: true));
    notifyListeners();
    return _allowed;
  }

  /// Al poner un recordatorio en un hábito. Si nunca se configuraron los
  /// avisos, solo se activan los de hábitos y entrenos. Devuelve qué decir si
  /// el recordatorio no va a sonar.
  Future<String?> enableForHabits() async {
    // Si la persona apagó los avisos, no se vuelven a encender solos.
    if (_saved && !_settings.enabled) {
      return 'Los avisos están apagados. Actívalos en Perfil para recibirlo.';
    }
    if (_settings.enabled && _settings.habits && _allowed) return null;
    final base = _saved
        ? _settings
        : const ReminderSettings(meals: false, water: false, streak: false);
    return await enable(base.copyWith(habits: true))
        ? null
        : 'Activa las notificaciones del teléfono para recibir el aviso.';
  }

  Future<void> openSystemSettings() => _notifications.openSystemSettings();

  /// Propone los avisos una sola vez, cuando ya hay comidas registradas.
  Future<void> _offer(int userId) async {
    final app = _app;
    if (_offered || _saved || app == null || app.recentFoods.isEmpty) return;
    _offered = true;
    final key = _key(userId, 'reminders_offered');
    if (await _db.getAppSetting(key) != null) return;
    await Future<void>.delayed(const Duration(seconds: 2));
    final navigator = helpyNavigatorKey.currentState;
    // Nunca encima de otra pantalla: se vuelve a intentar al reabrir.
    if (navigator == null || navigator.canPop()) return;
    await _db.setAppSetting(key, '1');
    if (!navigator.mounted) return;
    final accept = await showHelpyConfirmDialog(
      navigator.context,
      title: '¿Te avisamos para registrar?',
      message:
          'Recordatorios de comidas, agua, hábitos y racha a tus horas. '
          'Puedes cambiarlos cuando quieras en Perfil.',
      confirmLabel: 'Activar avisos',
      cancelLabel: 'Ahora no',
    );
    if (accept == true) await enable();
  }

  void _openWidget(Uri? uri) {
    if (uri == null || uri.host != 'widget') return;
    final route = uri.pathSegments.firstOrNull;
    if (route != null) open(route);
  }

  /// Abre [route] en cuanto el diario esté cargado.
  void open(String route) {
    _pendingRoute = route;
    _openPending();
  }

  void _openPending() {
    final route = _pendingRoute, app = _app;
    final navigator = helpyNavigatorKey.currentState;
    if (route == null || app == null || navigator == null) return;
    if (!app.ready || !app.hasOnboarded) return;
    _pendingRoute = null;
    // Si hay algo abierto a medias (un formulario), no se cierra: solo se
    // cambia la pestaña de debajo o se abre la búsqueda encima.
    final parts = route.split(':');
    switch (parts.first) {
      case 'meal':
        helpyTabRequest.value = 0;
        navigator.push(
          MaterialPageRoute<bool>(
            builder: (_) => SearchScreen(
              day: DateTime.now(),
              initialMealType: parts.length > 1 ? parts[1] : null,
            ),
          ),
        );
      case 'habits':
        helpyTabRequest.value = 1;
      case 'training':
        helpyTabRequest.value = 2;
      case 'weight':
        helpyTabRequest.value = 0;
        showWeightSheet(navigator.context, app);
      default:
        helpyTabRequest.value = 0;
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _lifecycle?.dispose();
    _widgetClicks?.cancel();
    _auth?.removeListener(_schedule);
    _app?.removeListener(_schedule);
    super.dispose();
  }
}
