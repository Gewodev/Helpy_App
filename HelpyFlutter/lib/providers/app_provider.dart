import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'package:flutter/foundation.dart';
import '../database/database_helper.dart';
import '../models/focus_session.dart';
import '../models/food_log.dart';
import '../models/food_result.dart';
import '../models/habit.dart';
import '../models/training_set.dart';
import '../models/user_profile.dart';
import '../models/workout_routine.dart';
import '../services/health_service.dart';

class AppProvider extends ChangeNotifier {
  AppProvider({
    DatabaseHelper? db,
    Future<StepsReading> Function({bool requestPermission})? readSteps,
  }) : _db = db ?? DatabaseHelper.instance,
       _readSteps = readSteps ?? HealthService.instance.getStepsToday;

  final DatabaseHelper _db;
  final Future<StepsReading> Function({bool requestPermission}) _readSteps;

  static const historyDays = 35;
  static const habitHistoryDays = 84;
  static const waterStepMl = 200;
  static const waterGoalMl = 2000;
  static const waterGoal = 10;
  static const _maxCachedPhotos = 48;
  DateTime? _lastStepsSyncAt;

  int? _userId;
  int _session = 0;
  int _revision = 0;
  int _dayRequest = 0;
  int? _requestedDay;
  bool _ready = false;
  bool _loadFailed = false;
  bool _disposed = false;
  UserProfile? _profile;
  List<FoodLog> _foodLogs = const [];
  List<TrainingSet> _training = const [];
  List<Habit> _habits = const [];
  Map<int, Set<int>> _habitDays = const {};
  List<FocusSession> _focusSessions = const [];
  Set<int> _olderActivityDays = const {};
  List<WorkoutRoutine> _customRoutines = const [];
  Map<int, int> _waterByDay = const {};
  List<({DateTime date, double weight})> _weights = const [];
  List<({DateTime date, double height})> _heights = const [];
  Uint8List? _profilePhoto;
  StepsReading _steps = const StepsReading(StepsStatus.unknown);
  int? _stepsDay;
  bool _stepsLoading = false;
  bool _pendingStepsPermission = false;
  String _focusTitle = '';
  String _focusNote = '';
  String _sportDiscipline = 'Fuerza y fitness';
  List<String> _sports = const ['Fuerza y fitness'];
  Set<String> _equipment = const {};
  static const _equipmentKeys = {
    'bodyweight',
    'chair',
    'backpack',
    'bands',
    'dumbbells',
    'barbell',
    'kettlebell',
    'jump_rope',
    'mat',
    'pullupBar',
    'gym',
  };
  int _weeklyTrainingDays = 3;
  DietType _dietType = DietType.variada;
  int? _customCalories;
  int? _customProtein;
  int? _customCarbs;
  int? _customFat;
  List<
    ({
      int fromDay,
      DietType diet,
      int calories,
      int protein,
      int carbs,
      int fat,
    })
  >
  _planHistory = const [];
  Map<String, ({List<int> weekdays, String? time})> _builtInSchedules =
      const {};
  Future<void> _waterWrites = Future.value();
  final _photoCache = <int, Uint8List?>{};
  final _photoInFlight = <int, Future<Uint8List?>>{};

  bool get ready => _ready;
  bool get loadFailed => _loadFailed;
  bool get hasOnboarded => _profile != null;
  UserProfile get profile => _profile ?? UserProfile.defaults;
  Iterable<FoodLog> get recentFoods => _foodLogs;
  List<TrainingSet> get training => _training;
  List<Habit> get habits => _habits;
  List<FocusSession> get focusSessions => _focusSessions;
  List<WorkoutRoutine> get customRoutines => _customRoutines;
  List<WorkoutRoutine> get allRoutines => [
    ..._customRoutines,
    for (final r in builtInRoutines) _applyBuiltInSchedule(r),
  ];
  List<({DateTime date, double weight})> get weightHistory => _weights;
  List<({DateTime date, double height})> get heightHistory => _heights;
  Uint8List? get profilePhoto => _profilePhoto;
  StepsReading get steps => _stepsDay == dayKey(DateTime.now())
      ? _steps
      : const StepsReading(StepsStatus.unknown);
  bool get stepsLoading => _stepsLoading;
  String get focusTitle => _focusTitle;
  String get focusNote => _focusNote;
  String get sportDiscipline => _sportDiscipline;
  List<String> get sports => _sports;
  Set<String> get trainingEquipment => _equipment;
  int get weeklyTrainingDays => _weeklyTrainingDays;
  DietType get dietType => _dietType;
  bool get hasCustomNutritionPlan =>
      _customCalories != null ||
      _customProtein != null ||
      _customCarbs != null ||
      _customFat != null;
  Map<String, ({List<int> weekdays, String? time})>
  get builtInRoutineSchedules => _builtInSchedules;

  int get targetCalories => _customCalories ?? profile.targetCalories;
  int get proteinGoal =>
      _customProtein ??
      profile
          .macrosForDiet(_dietType, caloriesOverride: targetCalories)
          .protein;
  int get carbsGoal =>
      _customCarbs ??
      profile.macrosForDiet(_dietType, caloriesOverride: targetCalories).carbs;
  int get fatGoal =>
      _customFat ??
      profile.macrosForDiet(_dietType, caloriesOverride: targetCalories).fat;

  WorkoutRoutine _applyBuiltInSchedule(WorkoutRoutine r) {
    final override = _builtInSchedules[r.scheduleKey];
    if (override == null) return r;
    return r.copyWith(
      scheduledWeekdays: override.weekdays,
      scheduledTime: override.time,
      clearScheduleTime: override.time == null,
    );
  }

  /// Estimates active calories burned from Helpy workouts logged on [day].
  int workoutCaloriesForDay(DateTime day) {
    final targetKey = dayKey(day);
    final weightKg = profile.weight;
    var total = 0.0;
    for (final set in _training) {
      if (dayKey(set.date) != targetKey) continue;
      final ex = set.exercise;
      if (ex == null) continue;
      total += estimatedExerciseKcal(
        exercise: ex,
        weightKg: weightKg,
        sets: 1,
        reps: set.reps,
        restSeconds: 45,
      );
    }
    return total.round().clamp(0, 4000);
  }

  /// Combines smartwatch / Health Connect / Apple Health active energy with
  /// Helpy workout and step expenditure without double-counting.
  int burnedCaloriesForDay(DateTime day) {
    final workoutKcal = workoutCaloriesForDay(day);
    final today = DateTime.now();
    if (dayKey(day) != dayKey(today)) {
      return workoutKcal;
    }
    final reading = steps;
    final stepFallback = reading.status == StepsStatus.ok
        ? (reading.steps * 0.04).round()
        : 0;
    final watchKcal = reading.status == StepsStatus.ok
        ? reading.activeCalories
        : 0;
    return watchKcal > 0 ? watchKcal : math.max(workoutKcal, stepFallback);
  }

  /// Returns the nutrition targets active on [day], preserving historical
  /// targets for past days whenever goals are customized from today forward.
  ({DietType diet, int calories, int protein, int carbs, int fat})
  nutritionGoalsForDay(DateTime day) {
    final k = dayKey(day);
    ({
      int fromDay,
      DietType diet,
      int calories,
      int protein,
      int carbs,
      int fat,
    })?
    matched;
    for (final entry in _planHistory) {
      if (entry.fromDay <= k) {
        matched = entry;
      } else {
        break;
      }
    }
    if (matched != null) {
      return (
        diet: matched.diet,
        calories: matched.calories,
        protein: matched.protein,
        carbs: matched.carbs,
        fat: matched.fat,
      );
    }
    if (_planHistory.isEmpty && _customCalories != null) {
      final macros = profile.macrosForDiet(
        _dietType,
        caloriesOverride: _customCalories,
      );
      return (
        diet: _dietType,
        calories: _customCalories!,
        protein: _customProtein ?? macros.protein,
        carbs: _customCarbs ?? macros.carbs,
        fat: _customFat ?? macros.fat,
      );
    }
    final baseKcal = profile.targetCalories;
    final macros = profile.macrosForDiet(_dietType, caloriesOverride: baseKcal);
    return (
      diet: _dietType,
      calories: baseKcal,
      protein: macros.protein,
      carbs: macros.carbs,
      fat: macros.fat,
    );
  }

  int effectiveCalorieGoalForDay(DateTime day) {
    var goal = nutritionGoalsForDay(day).calories;
    if (profile.includeBurnedCalories) {
      goal += burnedCaloriesForDay(day);
    }
    if (profile.calorieRollover) {
      final yesterday = DateTime(day.year, day.month, day.day - 1);
      if (logsForDay(yesterday).isNotEmpty) {
        final yTarget =
            nutritionGoalsForDay(yesterday).calories +
            (profile.includeBurnedCalories
                ? burnedCaloriesForDay(yesterday)
                : 0);
        final diff = yTarget - caloriesForDay(yesterday);
        final rollover = diff.clamp(-250, 250);
        goal = (goal + rollover).clamp(profile.safeMinCalories, 6500);
      }
    }
    return goal;
  }

  /// Weekly adaptive TDEE recalibration (BWS+ / Fitia pattern):
  /// TDEEreal = Avg(Intake 14–90d) - [ΔWeightTrend(kg/week) * 7700 / 7].
  AdaptiveCheckIn? computeAdaptiveCheckIn({DateTime? now}) {
    final ref = now ?? DateTime.now();
    final todayStart = DateTime(ref.year, ref.month, ref.day);
    final windowStart = DateTime(
      todayStart.year,
      todayStart.month,
      todayStart.day - 21,
    );
    final dailyIntakes = <int>[];
    for (var i = 0; i < 21; i++) {
      final d = DateTime(
        windowStart.year,
        windowStart.month,
        windowStart.day + i,
      );
      if (logsForDay(d).isNotEmpty) {
        dailyIntakes.add(caloriesForDay(d));
      }
    }
    final recentWeights =
        _weights
            .where(
              (w) =>
                  !w.date.isBefore(
                    DateTime(
                      todayStart.year,
                      todayStart.month,
                      todayStart.day - 90,
                    ),
                  ) &&
                  !w.date.isAfter(ref),
            )
            .toList()
          ..sort((a, b) => a.date.compareTo(b.date));
    if (dailyIntakes.length < 7 || recentWeights.length < 2) return null;
    final spanDays =
        recentWeights.last.date.difference(recentWeights.first.date).inHours /
        24.0;
    if (spanDays < 5) return null;

    final avgIntake =
        dailyIntakes.reduce((a, b) => a + b) / dailyIntakes.length;
    final deltaKg = recentWeights.last.weight - recentWeights.first.weight;
    final kgPerWeek = (deltaKg / spanDays) * 7.0;
    final estimatedTdee = (avgIntake - (kgPerWeek * 7700.0 / 7.0))
        .clamp(1100.0, 5500.0)
        .round();
    final desiredGoal = (estimatedTdee + profile.caloricAdjustment)
        .clamp(profile.safeMinCalories.toDouble(), 6000.0)
        .round();
    final rawDiff = desiredGoal - targetCalories;
    final cappedStep = rawDiff.clamp(-150, 150);
    final suggestedGoal = targetCalories + cappedStep;
    final trendLabel = kgPerWeek.abs() < 0.05
        ? 'estable'
        : (kgPerWeek < 0
              ? '${kgPerWeek.toStringAsFixed(2)} kg/sem'
              : '+${kgPerWeek.toStringAsFixed(2)} kg/sem');
    final explanation = cappedStep.abs() < 40
        ? 'Tu tendencia ($trendLabel) coincide con tu meta actual. Mantén tus $targetCalories kcal.'
        : 'Con ingesta media de ${avgIntake.round()} kcal y peso $trendLabel, tu gasto real ronda $estimatedTdee kcal.';
    return AdaptiveCheckIn(
      observedDays: dailyIntakes.length,
      weightSamples: recentWeights.length,
      averageIntakeKcal: avgIntake.round(),
      weightDeltaKgPerWeek: kgPerWeek,
      estimatedTdeeKcal: estimatedTdee,
      currentGoalKcal: targetCalories,
      suggestedGoalKcal: suggestedGoal,
      adjustmentKcal: cappedStep,
      explanation: explanation,
    );
  }

  int remainingCaloriesForDay(DateTime day) =>
      effectiveCalorieGoalForDay(day) - caloriesForDay(day);

  WorkoutRoutine? routineScheduledFor(DateTime day) {
    for (final routine in allRoutines) {
      if (routine.isScheduledFor(day)) return routine;
    }
    return null;
  }

  static int dayKey(DateTime d) =>
      DateTime(d.year, d.month, d.day).millisecondsSinceEpoch;
  int get _recentStart {
    final now = DateTime.now();
    return dayKey(DateTime(now.year, now.month, now.day - historyDays + 1));
  }

  int get _habitStart {
    final now = DateTime.now();
    return dayKey(
      DateTime(now.year, now.month, now.day - habitHistoryDays + 1),
    );
  }

  bool _active(int session) => !_disposed && session == _session;

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  void _cachePhoto(int id, Uint8List? bytes) {
    _photoCache.remove(id);
    _photoCache[id] = bytes;
    while (_photoCache.length > _maxCachedPhotos) {
      _photoCache.remove(_photoCache.keys.first);
    }
  }

  List<FoodLog> logsForDay(DateTime day) {
    final start = dayKey(day);
    final end = DateTime(
      day.year,
      day.month,
      day.day + 1,
    ).millisecondsSinceEpoch;
    return _foodLogs
        .where((log) => log.timestamp >= start && log.timestamp < end)
        .toList();
  }

  int caloriesForDay(DateTime day) =>
      logsForDay(day).fold(0, (sum, log) => sum + log.calories);
  bool get isHealthWaterAutoSynced =>
      profile.syncWaterWithHealth &&
      (steps.status == StepsStatus.ok || steps.status == StepsStatus.noData) &&
      steps.waterConnected;

  int waterMlForDay(DateTime day) {
    final key = dayKey(day);
    if (key == dayKey(DateTime.now()) && isHealthWaterAutoSynced) {
      return steps.waterMl;
    }
    return (_waterByDay[key] ?? 0) * waterStepMl;
  }

  int waterForDay(DateTime day) {
    final ml = waterMlForDay(day);
    if (ml <= 0) return 0;
    return (ml / waterStepMl).round();
  }

  Set<int> habitDaysFor(int habitId) => _habitDays[habitId] ?? const {};
  bool isHabitDoneOn(int habitId, DateTime day) =>
      (_habitDays[habitId] ?? const {}).contains(dayKey(day));
  int habitsDoneCountOn(DateTime day) {
    final key = dayKey(day);
    var count = 0;
    for (final habit in _habits) {
      if ((_habitDays[habit.id] ?? const {}).contains(key)) count++;
    }
    return count;
  }

  int focusMinutesForDay(DateTime day) {
    final start = dayKey(day);
    final end = DateTime(
      day.year,
      day.month,
      day.day + 1,
    ).millisecondsSinceEpoch;
    return _focusSessions
        .where((s) => s.completedAt >= start && s.completedAt < end)
        .fold(0, (sum, s) => sum + s.durationMinutes);
  }

  List<FocusSession> focusSessionsForDay(DateTime day) {
    final start = dayKey(day);
    final end = DateTime(
      day.year,
      day.month,
      day.day + 1,
    ).millisecondsSinceEpoch;
    return _focusSessions
        .where((s) => s.completedAt >= start && s.completedAt < end)
        .toList();
  }

  /// Días con algún registro: comida, agua, hábitos, enfoque o entreno.
  Set<int> get _recordedDays => {
    ..._olderActivityDays,
    for (final log in _foodLogs)
      dayKey(DateTime.fromMillisecondsSinceEpoch(log.timestamp)),
    for (final entry in _waterByDay.entries)
      if (entry.value > 0) entry.key,
    for (final days in _habitDays.values) ...days,
    for (final session in _focusSessions)
      if (session.durationMinutes > 0)
        dayKey(DateTime.fromMillisecondsSinceEpoch(session.completedAt)),
    for (final set in _training) dayKey(set.date),
  };

  /// Últimos siete días, del más antiguo a hoy, con la misma regla que la
  /// racha para que los puntos y el número siempre coincidan.
  List<bool> activeWeek(DateTime today) {
    final recorded = _recordedDays;
    return [
      for (var i = 6; i >= 0; i--)
        recorded.contains(
          dayKey(DateTime(today.year, today.month, today.day - i)),
        ),
    ];
  }

  int activityStreakDays(DateTime today) {
    final clean = DateTime(today.year, today.month, today.day);
    final recorded = _recordedDays;
    var offset = recorded.contains(dayKey(clean)) ? 0 : 1;
    var streak = 0;
    while (recorded.contains(
      dayKey(DateTime(clean.year, clean.month, clean.day - offset)),
    )) {
      streak++;
      offset++;
    }
    return streak;
  }

  // Called by the proxy provider when the authenticated local account changes.
  void bindUser(int? userId) {
    if (userId == _userId) return;
    _userId = userId;
    _session++;
    _requestedDay = null;
    _ready = false;
    _loadFailed = false;
    _profile = null;
    _foodLogs = const [];
    _training = const [];
    _habits = const [];
    _habitDays = const {};
    _focusSessions = const [];
    _olderActivityDays = const {};
    _customRoutines = const [];
    _waterByDay = const {};
    _weights = const [];
    _heights = const [];
    _profilePhoto = null;
    _steps = const StepsReading(StepsStatus.unknown);
    _stepsDay = null;
    _stepsLoading = false;
    _pendingStepsPermission = false;
    _focusTitle = '';
    _focusNote = '';
    _sportDiscipline = 'Fuerza y fitness';
    _sports = const ['Fuerza y fitness'];
    _equipment = const {};
    _weeklyTrainingDays = 3;
    _dietType = DietType.variada;
    _customCalories = null;
    _customProtein = null;
    _customCarbs = null;
    _customFat = null;
    _planHistory = const [];
    _builtInSchedules = const {};
    _photoCache.clear();
    _photoInFlight.clear();
    if (userId != null) _loadAll(userId, _session);
  }

  Future<void> retryLoad() async {
    final userId = _userId;
    if (userId == null) return;
    _loadFailed = false;
    _notify();
    await _loadAll(userId, _session);
  }

  Future<void> _loadAll(int userId, int session) async {
    try {
      final profile = await _db.getProfile(userId);
      if (!_active(session)) return;
      await _loadData(userId, session);
      if (!_active(session)) return;
      _profile = profile;
      _ready = true;
    } catch (_) {
      if (!_active(session)) return;
      _loadFailed = true;
    }
    _notify();
    if (_ready) await syncSteps();
  }

  Future<void> _loadData(int userId, int session) async {
    final revision = _revision;
    final from = _recentStart;
    final habitFrom = _habitStart;
    final routinesFuture = _db.getWorkoutRoutines(userId);
    final (
      logs,
      water,
      weights,
      heights,
      avatar,
      training,
      habits,
      habitLogs,
      (focus, olderActivity),
    ) = await (
      _db.getFoodLogs(userId, fromMs: from),
      _db.getWaterByDay(userId, fromMs: from),
      _db.getWeightHistory(userId),
      _db.getHeightHistory(userId),
      _db.getProfilePhoto(userId),
      _db.getTrainingSets(userId),
      _db.getHabits(userId),
      _db.getHabitLogs(userId, fromDayKey: habitFrom),
      (
        _db.getFocusSessions(userId, fromMs: from),
        _db.getArchivedActivityDays(userId, from),
      ).wait,
    ).wait;
    final routines = await routinesFuture;
    if (!_active(session) || revision != _revision) return;
    _foodLogs = [...logs, ..._foodLogs.where((log) => log.timestamp < from)];
    _waterByDay = {
      for (final entry in _waterByDay.entries)
        if (entry.key < from) entry.key: entry.value,
      ...water,
    };
    _weights = weights;
    _heights = heights;
    _profilePhoto = avatar;
    _training = List.unmodifiable(training);
    _habits = List.unmodifiable(habits);
    final grouped = <int, Set<int>>{};
    for (final entry in habitLogs) {
      grouped.putIfAbsent(entry.habitId, () => <int>{}).add(entry.dayKey);
    }
    _habitDays = {
      for (final entry in grouped.entries)
        entry.key: Set.unmodifiable(entry.value),
    };
    _focusSessions = List.unmodifiable(focus);
    _olderActivityDays = olderActivity;
    _customRoutines = List.unmodifiable(routines);
    await _loadUserPreferences(userId, session);
  }

  String _userPrefKey(int userId, String suffix) => 'user_${userId}_$suffix';

  Future<void> _loadUserPreferences(int userId, int session) async {
    try {
      final (
        title,
        note,
        sport,
        daysRaw,
        schedulesRaw,
        trainingSetupRaw,
        nutritionPlanRaw,
      ) = await (
        _db.getAppSetting(_userPrefKey(userId, 'focus_title')),
        _db.getAppSetting(_userPrefKey(userId, 'focus_note')),
        _db.getAppSetting(_userPrefKey(userId, 'sport_discipline')),
        _db.getAppSetting(_userPrefKey(userId, 'weekly_days')),
        _db.getAppSetting(_userPrefKey(userId, 'builtin_schedules')),
        _db.getAppSetting(_userPrefKey(userId, 'training_setup')),
        _db.getAppSetting(_userPrefKey(userId, 'nutrition_plan')),
      ).wait;
      if (!_active(session)) return;
      _dietType = DietType.variada;
      _customCalories = null;
      _customProtein = null;
      _customCarbs = null;
      _customFat = null;
      _planHistory = const [];
      if (nutritionPlanRaw != null && nutritionPlanRaw.isNotEmpty) {
        final plan = jsonDecode(nutritionPlanRaw);
        if (plan is Map) {
          _dietType = DietType.fromCode(plan['diet'] as String?);
          _customCalories = (plan['calories'] as num?)?.round();
          _customProtein = (plan['protein'] as num?)?.round();
          _customCarbs = (plan['carbs'] as num?)?.round();
          _customFat = (plan['fat'] as num?)?.round();
          final rawHistory = plan['history'];
          if (rawHistory is List) {
            final parsed =
                <
                  ({
                    int fromDay,
                    DietType diet,
                    int calories,
                    int protein,
                    int carbs,
                    int fat,
                  })
                >[];
            for (final item in rawHistory) {
              if (item is! Map) continue;
              final fromDay = (item['fromDay'] as num?)?.toInt();
              final kcal = (item['calories'] as num?)?.round();
              final p = (item['protein'] as num?)?.round();
              final c = (item['carbs'] as num?)?.round();
              final f = (item['fat'] as num?)?.round();
              if (fromDay == null ||
                  kcal == null ||
                  p == null ||
                  c == null ||
                  f == null) {
                continue;
              }
              parsed.add((
                fromDay: fromDay,
                diet: DietType.fromCode(item['diet'] as String?),
                calories: kcal,
                protein: p,
                carbs: c,
                fat: f,
              ));
            }
            parsed.sort((a, b) => a.fromDay.compareTo(b.fromDay));
            _planHistory = parsed;
          }
        }
      }
      _focusTitle = title ?? '';
      _focusNote = note ?? '';
      _sportDiscipline = (sport != null && sport.isNotEmpty)
          ? sport
          : 'Fuerza y fitness';
      _weeklyTrainingDays = int.tryParse(daysRaw ?? '')?.clamp(1, 7) ?? 3;
      _sports = List.unmodifiable([_sportDiscipline]);
      if (trainingSetupRaw != null) {
        final setup = jsonDecode(trainingSetupRaw);
        if (setup case {
          'sports': final List sports,
          'days': final int days,
          'equipment': final List items,
        }) {
          _applyTrainingSetup(
            sports.whereType<String>(),
            days,
            items.whereType<String>(),
          );
        }
      }
      final parsedSchedules = <String, ({List<int> weekdays, String? time})>{};
      if (schedulesRaw != null && schedulesRaw.isNotEmpty) {
        final decoded = jsonDecode(schedulesRaw);
        if (decoded is Map) {
          for (final entry in decoded.entries) {
            if (entry.value is! Map) continue;
            final val = entry.value as Map;
            final days = val['days'] is List
                ? (val['days'] as List)
                      .whereType<num>()
                      .map((e) => e.toInt())
                      .toList()
                : <int>[];
            parsedSchedules[entry.key.toString()] = (
              weekdays: List.unmodifiable(days),
              time: val['time'] as String?,
            );
          }
        }
      }
      _builtInSchedules = Map.unmodifiable(parsedSchedules);
    } catch (_) {
      // Optional user workspace preferences never block core DB startup.
    }
  }

  Future<void> saveFocusWorkspace({String? title, String? note}) async {
    final userId = _userId;
    final session = _session;
    if (title != null) _focusTitle = title;
    if (note != null) _focusNote = note;
    _notify();
    if (userId == null) return;
    try {
      if (title != null) {
        await _db.setAppSetting(_userPrefKey(userId, 'focus_title'), title);
      }
      if (!_active(session)) return;
      if (note != null) {
        await _db.setAppSetting(_userPrefKey(userId, 'focus_note'), note);
      }
    } catch (_) {}
  }

  Future<void> saveTrainingPreferences({
    required String discipline,
    required int weeklyDays,
  }) => saveTrainingSetup(
    sports: [discipline],
    weeklyDays: weeklyDays,
    equipment: _equipment,
  );

  Future<void> saveTrainingSetup({
    required List<String> sports,
    required int weeklyDays,
    required Set<String> equipment,
  }) async {
    final userId = _userId;
    final session = _session;
    if (userId != null) {
      await _db.setAppSetting(
        _userPrefKey(userId, 'training_setup'),
        jsonEncode({
          'sports': sports,
          'days': weeklyDays,
          'equipment': equipment.toList(),
        }),
      );
    }
    if (!_active(session)) return;
    _applyTrainingSetup(sports, weeklyDays, equipment);
    _notify();
  }

  Future<void> saveNutritionPlan({
    required DietType dietType,
    int? customCalories,
    int? customProtein,
    int? customCarbs,
    int? customFat,
    DateTime? effectiveFrom,
  }) async {
    final userId = _userId;
    final session = _session;
    final effectiveKey = dayKey(effectiveFrom ?? DateTime.now());
    final resolvedKcal = customCalories ?? profile.targetCalories;
    final baseMacros = profile.macrosForDiet(
      dietType,
      caloriesOverride: resolvedKcal,
    );
    final resolvedP = customProtein ?? baseMacros.protein;
    final resolvedC = customCarbs ?? baseMacros.carbs;
    final resolvedF = customFat ?? baseMacros.fat;

    var nextHistory = [..._planHistory];
    if (nextHistory.isEmpty) {
      final prevDiet = _dietType;
      final prevKcal = targetCalories;
      final prevP = proteinGoal;
      final prevC = carbsGoal;
      final prevF = fatGoal;
      var anchorKey = dayKey(
        DateTime.fromMillisecondsSinceEpoch(
          effectiveKey,
        ).subtract(const Duration(days: 1)),
      );
      for (final log in _foodLogs) {
        final lk = dayKey(DateTime.fromMillisecondsSinceEpoch(log.timestamp));
        if (lk < anchorKey) anchorKey = lk;
      }
      if (anchorKey < effectiveKey &&
          (prevKcal != resolvedKcal ||
              prevP != resolvedP ||
              prevC != resolvedC ||
              prevF != resolvedF ||
              prevDiet != dietType)) {
        nextHistory.add((
          fromDay: anchorKey,
          diet: prevDiet,
          calories: prevKcal,
          protein: prevP,
          carbs: prevC,
          fat: prevF,
        ));
      }
    }
    nextHistory.removeWhere((e) => e.fromDay == effectiveKey);
    nextHistory.add((
      fromDay: effectiveKey,
      diet: dietType,
      calories: resolvedKcal,
      protein: resolvedP,
      carbs: resolvedC,
      fat: resolvedF,
    ));
    nextHistory.sort((a, b) => a.fromDay.compareTo(b.fromDay));
    if (nextHistory.length > 180) {
      nextHistory = [
        nextHistory.first,
        ...nextHistory.sublist(nextHistory.length - 179),
      ];
    }

    if (userId != null) {
      await _db.setAppSetting(
        _userPrefKey(userId, 'nutrition_plan'),
        jsonEncode({
          'diet': dietType.code,
          'calories': ?customCalories,
          'protein': ?customProtein,
          'carbs': ?customCarbs,
          'fat': ?customFat,
          'history': [
            for (final entry in nextHistory)
              {
                'fromDay': entry.fromDay,
                'diet': entry.diet.code,
                'calories': entry.calories,
                'protein': entry.protein,
                'carbs': entry.carbs,
                'fat': entry.fat,
              },
          ],
        }),
      );
    }
    if (!_active(session)) return;
    _dietType = dietType;
    _customCalories = customCalories;
    _customProtein = customProtein;
    _customCarbs = customCarbs;
    _customFat = customFat;
    _planHistory = nextHistory;
    _notify();
  }

  void _applyTrainingSetup(
    Iterable<String> sports,
    int days,
    Iterable<String> equipment,
  ) {
    final selected = sports
        .map((sport) => sport.trim())
        .where((sport) => sport.isNotEmpty)
        .toSet();
    _sports = List.unmodifiable(
      selected.isEmpty ? ['Fuerza y fitness'] : selected,
    );
    _sportDiscipline = _sports.join(' · ');
    _weeklyTrainingDays = days.clamp(1, 7);
    _equipment = Set.unmodifiable(equipment.where(_equipmentKeys.contains));
  }

  Future<void> scheduleRoutine(
    WorkoutRoutine routine, {
    required List<int> weekdays,
    required String? time,
  }) async {
    final userId = _userId;
    final session = _session;
    if (userId == null) throw StateError('Sesión cerrada');
    final cleanDays = List<int>.unmodifiable(weekdays..sort());
    if (!routine.isBuiltIn && routine.id != null) {
      final updated = routine.copyWith(
        scheduledWeekdays: cleanDays,
        scheduledTime: time,
        clearScheduleTime: time == null,
      );
      await _db.updateWorkoutRoutine(userId, updated);
      if (!_active(session)) return;
      _revision++;
      _customRoutines = List.unmodifiable([
        for (final r in _customRoutines)
          if (r.id == updated.id) updated else r,
      ]);
      _notify();
      return;
    }
    final nextMap = Map<String, ({List<int> weekdays, String? time})>.from(
      _builtInSchedules,
    );
    if (cleanDays.isEmpty && time == null) {
      nextMap.remove(routine.scheduleKey);
    } else {
      nextMap[routine.scheduleKey] = (weekdays: cleanDays, time: time);
    }
    final encoded = jsonEncode({
      for (final entry in nextMap.entries)
        entry.key: {
          'days': entry.value.weekdays,
          if (entry.value.time != null) 'time': entry.value.time,
        },
    });
    await _db.setAppSetting(_userPrefKey(userId, 'builtin_schedules'), encoded);
    if (!_active(session)) return;
    _builtInSchedules = Map.unmodifiable(nextMap);
    _notify();
  }

  String? get _workoutDraftKey =>
      _userId == null ? null : 'user_${_userId}_workout_draft';

  /// Entrenamiento a medias guardado en el dispositivo, si hay alguno.
  Future<String?> loadWorkoutDraft() async {
    final key = _workoutDraftKey;
    return key == null ? null : _db.getAppSetting(key);
  }

  /// Escritor fijado a la cuenta actual; la cadena vacía borra el borrador.
  Future<void> Function(String) workoutDraftWriter() {
    final key = _workoutDraftKey;
    return (value) async {
      if (key != null) await _db.setAppSetting(key, value);
    };
  }

  Future<void> addTrainingSession(List<TrainingSet> sets) async {
    if (sets.isEmpty) return;
    final userId = _userId;
    final session = _session;
    if (userId == null) throw StateError('Sesión cerrada');
    await _db.insertTrainingSets(userId, sets);
    if (!_active(session)) return;
    _revision++;
    final ids = <int>{};
    _training = List.unmodifiable(
      [...sets.reversed, ..._training].where((set) {
        final id = set.sessionId;
        return id == null ||
            ids.contains(id) ||
            (ids.length < keptTrainingSessions && ids.add(id));
      }),
    );
    _olderActivityDays = {
      ..._olderActivityDays,
      for (final set in sets) dayKey(set.date),
    };
    _notify();
  }

  Future<void> refreshAll({DateTime? day}) async {
    final userId = _userId;
    final session = _session;
    final request = _dayRequest;
    final selected = day == null ? _requestedDay : dayKey(day);
    if (userId == null) return;
    final profile = await _db.getProfile(userId);
    if (!_active(session)) return;
    _profile = profile;
    await _loadData(userId, session);
    if (!_active(session)) return;
    if (selected != null &&
        selected == _requestedDay &&
        request == _dayRequest &&
        selected < _recentStart) {
      await _loadOlderDay(selected, userId, session, request);
      if (!_active(session)) return;
    }
    _notify();
    await syncSteps();
  }

  Future<bool> loadDay(DateTime day) async {
    final userId = _userId;
    if (userId == null) return false;
    final request = ++_dayRequest;
    final from = dayKey(day);
    _requestedDay = from;
    if (from >= _recentStart) return true;
    return _loadOlderDay(from, userId, _session, request);
  }

  /// Totales diarios anteriores a los [historyDays] que viven en memoria, para
  /// las gráficas de varios meses. Agua en vasos.
  Future<({Map<int, int> calories, Map<int, int> water})> loadOlderTotals(
    DateTime from,
  ) async {
    final userId = _userId;
    final session = _session;
    final start = dayKey(from);
    final until = _recentStart;
    const none = (calories: <int, int>{}, water: <int, int>{});
    if (userId == null || start >= until) return none;
    final (calories, water) = await (
      _db.getCaloriesByDay(userId, fromMs: start, untilMs: until),
      _db.getWaterByDay(userId, fromMs: start, untilMs: until),
    ).wait;
    return _active(session) ? (calories: calories, water: water) : none;
  }

  Future<bool> _loadOlderDay(
    int from,
    int userId,
    int session,
    int request,
  ) async {
    final recent = _recentStart;
    final day = DateTime.fromMillisecondsSinceEpoch(from);
    final until = dayKey(DateTime(day.year, day.month, day.day + 1));
    for (var attempt = 0; attempt < 2; attempt++) {
      final revision = _revision;
      final (food, water) = await (
        _db.getFoodLogs(userId, fromMs: from, untilMs: until),
        _db.getWaterByDay(userId, fromMs: from, untilMs: until),
      ).wait;
      if (!_active(session) || request != _dayRequest) return false;
      if (revision != _revision) {
        if (attempt == 0) continue;
        return false;
      }
      _foodLogs = [
        ..._foodLogs.where((log) => log.timestamp >= recent),
        ...food,
      ];
      _waterByDay = {
        for (final entry in _waterByDay.entries)
          if (entry.key >= recent) entry.key: entry.value,
        ...water,
      };
      _notify();
      return true;
    }
    return false;
  }

  Future<void> saveProfile(UserProfile profile, {DateTime? weightDate}) async {
    final userId = _userId;
    final session = _session;
    if (userId == null) throw StateError('Sesión cerrada');
    final latestWeight = _weights.lastOrNull;
    final logWeight =
        weightDate != null ||
        _profile?.weight != profile.weight ||
        latestWeight == null ||
        dayKey(latestWeight.date) != dayKey(DateTime.now());
    final latestHeight = _heights.lastOrNull;
    final logHeight =
        _profile?.height != profile.height || latestHeight == null;
    await _db.saveProfile(
      userId,
      profile,
      logWeight: logWeight,
      logHeight: logHeight,
      weightDate: weightDate,
    );
    if (!_active(session)) return;
    _revision++;
    _profile = profile;
    if (logWeight || logHeight) {
      final (weights, heights) = await (
        _db.getWeightHistory(userId),
        _db.getHeightHistory(userId),
      ).wait;
      if (!_active(session)) return;
      _weights = weights;
      _heights = heights;
    }
    _notify();
  }

  Future<void> logBodyMetrics({
    required double weight,
    required double height,
    DateTime? date,
  }) {
    final updated = profile.copyWith(weight: weight, height: height);
    return saveProfile(updated, weightDate: date);
  }

  Future<void> saveProfilePhoto(Uint8List? bytes) async {
    final userId = _userId;
    final session = _session;
    if (userId == null) throw StateError('Sesión cerrada');
    await _db.saveProfilePhoto(userId, bytes);
    if (!_active(session)) return;
    _revision++;
    _profilePhoto = bytes;
    _notify();
  }

  Future<void> syncStepsIfStale({
    Duration maxAge = const Duration(seconds: 45),
  }) async {
    final last = _lastStepsSyncAt;
    if (last != null && DateTime.now().difference(last) < maxAge) return;
    await syncSteps();
  }

  Future<void> syncSteps({bool requestPermission = false}) async {
    if (_stepsLoading) {
      if (requestPermission) _pendingStepsPermission = true;
      return;
    }
    final session = _session;
    final requestedDay = dayKey(DateTime.now());
    final prev = _steps;
    final shouldShowSpinner =
        requestPermission || _steps.status == StepsStatus.unknown;
    _stepsLoading = true;
    if (shouldShowSpinner) _notify();
    var changed = shouldShowSpinner;
    var retryWithPermission = false;
    try {
      final result = await _readSteps(requestPermission: requestPermission);
      if (!_active(session)) return;
      _steps = result;
      _lastStepsSyncAt = DateTime.now();
      if (result.status != prev.status ||
          result.steps != prev.steps ||
          result.activeCalories != prev.activeCalories ||
          result.waterMl != prev.waterMl ||
          result.distanceMeters != prev.distanceMeters ||
          result.waterConnected != prev.waterConnected) {
        changed = true;
      }
    } catch (_) {
      if (!_active(session)) return;
      _steps = const StepsReading(StepsStatus.unavailable);
      if (prev.status != StepsStatus.unavailable) changed = true;
    } finally {
      if (_active(session)) {
        _stepsDay = requestedDay;
        _stepsLoading = false;
        retryWithPermission = _pendingStepsPermission && !requestPermission;
        _pendingStepsPermission = false;
        if (changed) _notify();
      }
    }
    if (_active(session) &&
        (retryWithPermission || requestedDay != dayKey(DateTime.now()))) {
      await syncSteps(requestPermission: retryWithPermission);
    }
  }

  Future<void> addFood(
    String name,
    int calories,
    int protein,
    int carbs,
    int fat, {
    DateTime? at,
    Uint8List? photo,
    String? mealType,
    List<FoodIngredient> ingredients = const [],
  }) async {
    final userId = _userId;
    final session = _session;
    if (userId == null) throw StateError('Sesión cerrada');
    final when = at ?? DateTime.now();
    final log = FoodLog(
      name: name,
      calories: calories,
      protein: protein,
      carbs: carbs,
      fat: fat,
      mealType: mealType ?? defaultMealTypeForTime(when),
      timestamp: when.millisecondsSinceEpoch,
      hasPhoto: photo != null,
      ingredients: ingredients,
    );
    final id = await _db.insertFoodLog(userId, log, photo: photo);
    if (!_active(session)) return;
    _revision++;
    if (photo != null) _cachePhoto(id, photo);
    _foodLogs = [
      log.copyWith(id: id),
      ..._foodLogs.where((food) => food.id != id),
    ]..sort((a, b) => b.timestamp.compareTo(a.timestamp));
    if (log.timestamp < _recentStart) {
      await _refreshOlderActivity(userId, session);
    }
    _notify();
  }

  Future<void> updateFoodPortion(FoodLog log) async {
    final userId = _userId;
    final session = _session;
    if (userId == null) throw StateError('Sesión cerrada');
    if (log.id == null || await _db.updateFoodPortion(userId, log) == 0) {
      throw StateError('El alimento ya no está en el diario.');
    }
    if (!_active(session)) return;
    _revision++;
    _foodLogs = [for (final food in _foodLogs) food.id == log.id ? log : food];
    _notify();
  }

  Future<Uint8List?> foodPhoto(int id) {
    final userId = _userId;
    final session = _session;
    if (userId == null) return SynchronousFuture(null);
    if (_photoCache.containsKey(id)) {
      final cached = _photoCache.remove(id);
      _photoCache[id] = cached;
      return SynchronousFuture(cached);
    }
    final inFlight = _photoInFlight[id];
    if (inFlight != null) return inFlight;
    late final Future<Uint8List?> request;
    request = _fetchFoodPhoto(userId, session, id).whenComplete(() {
      if (identical(_photoInFlight[id], request)) {
        _photoInFlight.remove(id);
      }
    });
    _photoInFlight[id] = request;
    return request;
  }

  Future<Uint8List?> _fetchFoodPhoto(int userId, int session, int id) async {
    final bytes = await _db.getFoodPhoto(userId, id);
    if (!_active(session)) return null;
    _cachePhoto(id, bytes);
    return bytes;
  }

  Future<void> deleteFood(int id) async {
    final userId = _userId;
    final session = _session;
    if (userId == null) throw StateError('Sesión cerrada');
    final historical = _foodLogs.any(
      (food) => food.id == id && food.timestamp < _recentStart,
    );
    await _db.deleteFoodLog(userId, id);
    if (!_active(session)) return;
    _revision++;
    _photoCache.remove(id);
    _photoInFlight.remove(id);
    _foodLogs = _foodLogs.where((food) => food.id != id).toList();
    if (historical) await _refreshOlderActivity(userId, session);
    _notify();
  }

  Future<void> _refreshOlderActivity(int userId, int session) async {
    try {
      final days = await _db.getArchivedActivityDays(userId, _recentStart);
      if (_active(session)) _olderActivityDays = days;
    } catch (_) {
      // The write already succeeded. The history can be loaded on refresh.
    }
  }

  Future<void> addWater(DateTime day) => _changeWater(day, add: true);
  Future<void> removeLastWater(DateTime day) => _changeWater(day, add: false);

  Future<void> _changeWater(DateTime day, {required bool add}) {
    final userId = _userId;
    final session = _session;
    if (userId == null) return Future.error(StateError('Sesión cerrada'));
    final key = dayKey(day);
    final action = _waterWrites.then((_) async {
      if (!_active(session)) return;
      if (add) {
        final now = DateTime.now();
        final isToday = dayKey(now) == key;
        final at = isToday ? now : DateTime(day.year, day.month, day.day, 12);
        await _db.addWater(userId, 1, at);
        if (isToday && profile.syncWaterWithHealth) {
          unawaited(HealthService.instance.writeWaterMl(waterStepMl, at: at));
        }
      } else {
        await _db.removeLastWater(userId, day);
      }
      final until = dayKey(DateTime(day.year, day.month, day.day + 1));
      final water = await _db.getWaterByDay(
        userId,
        fromMs: key,
        untilMs: until,
      );
      if (!_active(session)) return;
      _revision++;
      _waterByDay = {..._waterByDay, key: water[key] ?? 0};
      if (key < _recentStart) await _refreshOlderActivity(userId, session);
      _notify();
    });
    _waterWrites = action.catchError((Object _) {});
    return action;
  }

  Future<void> addHabit(
    String title, {
    required String iconKey,
    required int colorValue,
    int targetDaysPerWeek = 7,
    String? reminderTime,
  }) async {
    final userId = _userId;
    final session = _session;
    if (userId == null) throw StateError('Sesión cerrada');
    final draft = Habit(
      title: title.trim(),
      iconKey: iconKey,
      colorValue: colorValue,
      targetDaysPerWeek: targetDaysPerWeek,
      reminderTime: reminderTime,
      createdAt: DateTime.now().millisecondsSinceEpoch,
    );
    final id = await _db.insertHabit(userId, draft);
    if (!_active(session)) return;
    _revision++;
    _habits = List.unmodifiable([..._habits, draft.copyWith(id: id)]);
    _notify();
  }

  Future<void> updateHabit(Habit habit) async {
    final userId = _userId;
    final session = _session;
    if (userId == null) throw StateError('Sesión cerrada');
    final draft = habit.copyWith(title: habit.title.trim());
    if (draft.id == null ||
        draft.title.isEmpty ||
        draft.targetDaysPerWeek < 1 ||
        draft.targetDaysPerWeek > 7) {
      throw ArgumentError('Hábito inválido.');
    }
    await _db.updateHabit(userId, draft);
    if (!_active(session)) return;
    _revision++;
    _habits = List.unmodifiable([
      for (final h in _habits)
        if (h.id == draft.id) draft else h,
    ]);
    _notify();
  }

  Future<void> updateHabitReminder(int habitId, String? reminderTime) async {
    final userId = _userId;
    final session = _session;
    if (userId == null) throw StateError('Sesión cerrada');
    await _db.updateHabitReminder(userId, habitId, reminderTime);
    if (!_active(session)) return;
    _revision++;
    _habits = List.unmodifiable([
      for (final h in _habits)
        if (h.id == habitId) h.copyWith(reminderTime: reminderTime) else h,
    ]);
    _notify();
  }

  Future<void> deleteHabit(int habitId) async {
    final userId = _userId;
    final session = _session;
    if (userId == null) throw StateError('Sesión cerrada');
    await _db.deleteHabit(userId, habitId);
    if (!_active(session)) return;
    _revision++;
    _habits = List.unmodifiable(_habits.where((h) => h.id != habitId));
    _habitDays = {
      for (final entry in _habitDays.entries)
        if (entry.key != habitId) entry.key: entry.value,
    };
    if (_olderActivityDays.isNotEmpty) {
      await _refreshOlderActivity(userId, session);
    }
    _notify();
  }

  Future<bool> toggleHabit(int habitId, DateTime day) async {
    final userId = _userId;
    final session = _session;
    if (userId == null) throw StateError('Sesión cerrada');
    final key = dayKey(day);
    final completed = await _db.toggleHabitLog(userId, habitId, key);
    if (!_active(session)) return completed;
    _revision++;
    final updated = Set<int>.from(_habitDays[habitId] ?? const {});
    if (completed) {
      updated.add(key);
    } else {
      updated.remove(key);
    }
    _habitDays = {..._habitDays, habitId: Set.unmodifiable(updated)};
    if (key < _recentStart) await _refreshOlderActivity(userId, session);
    _notify();
    return completed;
  }

  Future<void> addFocusSession({
    required String label,
    required int durationMinutes,
    int treeStage = 4,
  }) async {
    final userId = _userId;
    final session = _session;
    if (userId == null) throw StateError('Sesión cerrada');
    final draft = FocusSession(
      label: label.trim().isEmpty ? 'Enfoque' : label.trim(),
      durationMinutes: durationMinutes,
      completedAt: DateTime.now().millisecondsSinceEpoch,
      treeStage: treeStage,
    );
    final id = await _db.insertFocusSession(userId, draft);
    if (!_active(session)) return;
    _revision++;
    _focusSessions = List.unmodifiable([
      FocusSession(
        id: id,
        label: draft.label,
        durationMinutes: draft.durationMinutes,
        completedAt: draft.completedAt,
        treeStage: draft.treeStage,
      ),
      ..._focusSessions,
    ]);
    _notify();
  }

  Future<void> addWorkoutRoutine({
    required String name,
    required String location,
    required List<String> exerciseIds,
    List<String> warmupIds = const [],
    List<String> cooldownIds = const [],
    List<RoutineExerciseSpec> exerciseSpecs = const [],
    String iconKey = 'fitness',
    int? accentColorValue,
    List<int> scheduledWeekdays = const [],
    String? scheduledTime,
    int defaultSets = 3,
    int defaultReps = 10,
    int restSeconds = 60,
  }) async {
    final userId = _userId;
    final session = _session;
    if (userId == null) throw StateError('Sesión cerrada');
    final draft = WorkoutRoutine(
      name: name.trim(),
      location: location,
      exerciseIds: List.unmodifiable(exerciseIds),
      warmupIds: List.unmodifiable(warmupIds),
      cooldownIds: List.unmodifiable(cooldownIds),
      exerciseSpecs: List.unmodifiable(exerciseSpecs),
      iconKey: iconKey,
      accentColorValue: accentColorValue,
      scheduledWeekdays: List.unmodifiable(scheduledWeekdays),
      scheduledTime: scheduledTime,
      defaultSets: defaultSets,
      defaultReps: defaultReps,
      restSeconds: restSeconds,
      isBuiltIn: false,
      createdAt: DateTime.now().millisecondsSinceEpoch,
    );
    final id = await _db.insertWorkoutRoutine(userId, draft);
    if (!_active(session)) return;
    _revision++;
    _customRoutines = List.unmodifiable([
      draft.copyWith(id: id),
      ..._customRoutines,
    ]);
    _notify();
  }

  /// Inserts a new custom routine or updates an existing user-owned routine.
  Future<void> saveWorkoutRoutine(WorkoutRoutine routine) async {
    final userId = _userId;
    final session = _session;
    if (userId == null) throw StateError('Sesión cerrada');
    if (routine.id != null && !routine.isBuiltIn) {
      await _db.updateWorkoutRoutine(userId, routine);
      if (!_active(session)) return;
      _revision++;
      _customRoutines = List.unmodifiable([
        for (final r in _customRoutines)
          if (r.id == routine.id) routine else r,
      ]);
      _notify();
      return;
    }
    final id = await _db.insertWorkoutRoutine(userId, routine);
    if (!_active(session)) return;
    _revision++;
    _customRoutines = List.unmodifiable([
      routine.copyWith(id: id, isBuiltIn: false),
      ..._customRoutines,
    ]);
    _notify();
  }

  Future<void> deleteWorkoutRoutine(int routineId) async {
    final userId = _userId;
    final session = _session;
    if (userId == null) throw StateError('Sesión cerrada');
    await _db.deleteWorkoutRoutine(userId, routineId);
    if (!_active(session)) return;
    _revision++;
    _customRoutines = List.unmodifiable(
      _customRoutines.where((r) => r.id != routineId),
    );
    _notify();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
