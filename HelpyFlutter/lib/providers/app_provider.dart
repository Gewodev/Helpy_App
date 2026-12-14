import 'package:flutter/foundation.dart';
import '../database/database_helper.dart';
import '../models/food_log.dart';
import '../models/training_set.dart';
import '../models/user_profile.dart';
import '../services/health_service.dart';

class AppProvider extends ChangeNotifier {
  final DatabaseHelper _db = DatabaseHelper.instance;

  static const historyDays = 35;
  static const waterGoal = 8;

  int? _userId;
  int _session = 0;
  int _revision = 0;
  int _dayRequest = 0;
  bool _ready = false;
  bool _loadFailed = false;
  bool _disposed = false;
  UserProfile? _profile;
  List<FoodLog> _foodLogs = const [];
  List<TrainingSet> _training = const [];
  Map<int, int> _waterByDay = const {};
  List<({DateTime date, double weight})> _weights = const [];
  StepsReading _steps = const StepsReading(StepsStatus.unknown);
  bool _stepsLoading = false;
  Future<void> _waterWrites = Future.value();

  bool get ready => _ready;
  bool get loadFailed => _loadFailed;
  bool get hasOnboarded => _profile != null;
  UserProfile get profile => _profile ?? UserProfile.defaults;
  Iterable<FoodLog> get recentFoods => _foodLogs;
  List<TrainingSet> get training => _training;
  List<({DateTime date, double weight})> get weightHistory => _weights;
  StepsReading get steps => _steps;
  bool get stepsLoading => _stepsLoading;

  int get targetCalories => profile.targetCalories;
  int get proteinGoal => profile.proteinGoal;
  int get carbsGoal => profile.carbsGoal;
  int get fatGoal => profile.fatGoal;

  static int dayKey(DateTime d) =>
      DateTime(d.year, d.month, d.day).millisecondsSinceEpoch;
  int get _recentStart {
    final now = DateTime.now();
    return dayKey(DateTime(now.year, now.month, now.day - historyDays + 1));
  }

  bool _active(int session) => !_disposed && session == _session;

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
  int waterForDay(DateTime day) => _waterByDay[dayKey(day)] ?? 0;

  // Called by the proxy provider when the authenticated local account changes.
  void bindUser(int? userId) {
    if (userId == _userId) return;
    _userId = userId;
    _session++;
    _ready = false;
    _loadFailed = false;
    _profile = null;
    _foodLogs = const [];
    _training = const [];
    _waterByDay = const {};
    _weights = const [];
    _steps = const StepsReading(StepsStatus.unknown);
    _stepsLoading = false;
    if (userId != null) _loadAll(userId, _session);
  }

  Future<void> retryLoad() async {
    final userId = _userId;
    if (userId == null) return;
    _loadFailed = false;
    notifyListeners();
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
    notifyListeners();
    if (_ready) await syncSteps();
  }

  Future<void> _loadData(int userId, int session) async {
    final revision = _revision;
    final from = _recentStart;
    final (logs, water, weights, training) = await (
      _db.getFoodLogs(userId, fromMs: from),
      _db.getWaterByDay(userId, fromMs: from),
      _db.getWeightHistory(userId),
      _db.getTrainingSets(userId),
    ).wait;
    if (!_active(session) || revision != _revision) return;
    _foodLogs = [...logs, ..._foodLogs.where((log) => log.timestamp < from)];
    _waterByDay = {
      for (final entry in _waterByDay.entries)
        if (entry.key < from) entry.key: entry.value,
      ...water,
    };
    _weights = weights;
    _training = List.unmodifiable(training);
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
    notifyListeners();
  }

  Future<void> refreshAll() async {
    final userId = _userId;
    final session = _session;
    if (userId == null) return;
    await _loadData(userId, session);
    if (!_active(session)) return;
    notifyListeners();
    await syncSteps();
  }

  Future<void> loadDay(DateTime day) async {
    final userId = _userId;
    final session = _session;
    final request = ++_dayRequest;
    final from = dayKey(day);
    final recent = _recentStart;
    if (userId == null || from >= recent) return;
    final until = dayKey(DateTime(day.year, day.month, day.day + 1));
    final (food, water) = await (
      _db.getFoodLogs(userId, fromMs: from, untilMs: until),
      _db.getWaterByDay(userId, fromMs: from, untilMs: until),
    ).wait;
    if (!_active(session) || request != _dayRequest) return;
    _foodLogs = [..._foodLogs.where((log) => log.timestamp >= recent), ...food];
    _waterByDay = {
      for (final entry in _waterByDay.entries)
        if (entry.key >= recent) entry.key: entry.value,
      ...water,
    };
    notifyListeners();
  }

  Future<void> saveProfile(UserProfile profile) async {
    final userId = _userId;
    final session = _session;
    if (userId == null) throw StateError('Sesión cerrada');
    final latestWeight = _weights.lastOrNull;
    final logWeight =
        _profile?.weight != profile.weight ||
        latestWeight == null ||
        dayKey(latestWeight.date) != dayKey(DateTime.now());
    await _db.saveProfile(userId, profile, logWeight: logWeight);
    if (!_active(session)) return;
    _revision++;
    _profile = profile;
    if (logWeight) {
      final weights = await _db.getWeightHistory(userId);
      if (!_active(session)) return;
      _weights = weights;
    }
    notifyListeners();
  }

  Future<void> syncSteps({bool requestPermission = false}) async {
    if (_stepsLoading) return;
    final session = _session;
    _stepsLoading = true;
    notifyListeners();
    final result = await HealthService.instance.getStepsToday(
      requestPermission: requestPermission,
    );
    if (!_active(session)) return;
    _steps = result;
    _stepsLoading = false;
    notifyListeners();
  }

  Future<void> addFood(
    String name,
    int calories,
    int protein,
    int carbs,
    int fat, {
    DateTime? at,
    Uint8List? photo,
  }) async {
    final userId = _userId;
    final session = _session;
    if (userId == null) throw StateError('Sesión cerrada');
    final log = FoodLog(
      name: name,
      calories: calories,
      protein: protein,
      carbs: carbs,
      fat: fat,
      timestamp: (at ?? DateTime.now()).millisecondsSinceEpoch,
      hasPhoto: photo != null,
    );
    final id = await _db.insertFoodLog(userId, log, photo: photo);
    if (!_active(session)) return;
    _revision++;
    _foodLogs = [
      log.copyWith(id: id),
      ..._foodLogs.where((food) => food.id != id),
    ]..sort((a, b) => b.timestamp.compareTo(a.timestamp));
    notifyListeners();
  }

  Future<Uint8List?> foodPhoto(int id) async {
    final userId = _userId;
    final session = _session;
    if (userId == null) return null;
    final bytes = await _db.getFoodPhoto(userId, id);
    return _active(session) ? bytes : null;
  }

  Future<void> deleteFood(int id) async {
    final userId = _userId;
    final session = _session;
    if (userId == null) throw StateError('Sesión cerrada');
    await _db.deleteFoodLog(userId, id);
    if (!_active(session)) return;
    _revision++;
    _foodLogs = _foodLogs.where((food) => food.id != id).toList();
    notifyListeners();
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
        final at = dayKey(now) == key
            ? now
            : DateTime(day.year, day.month, day.day, 12);
        await _db.addWater(userId, 1, at);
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
      notifyListeners();
    });
    _waterWrites = action.catchError((Object _) {});
    return action;
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
