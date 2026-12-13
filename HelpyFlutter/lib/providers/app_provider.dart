import 'package:flutter/foundation.dart';
import '../database/database_helper.dart';
import '../models/food_log.dart';
import '../models/user_profile.dart';
import '../services/health_service.dart';

/// Per-user app state. Bound to the logged-in user via [bindUser].
class AppProvider extends ChangeNotifier {
  final DatabaseHelper _db = DatabaseHelper.instance;

  static const historyDays = 35;
  static const waterGoal = 8;

  int? _userId;
  bool _ready = false;
  UserProfile? _profile;
  List<FoodLog> _foodLogs = const [];
  Map<int, int> _waterByDay = const {};
  List<({DateTime date, double weight})> _weights = const [];
  StepsReading _steps = const StepsReading(StepsStatus.unknown);
  bool _stepsLoading = false;

  // ---------- Getters ----------
  bool get ready => _ready;
  bool get hasOnboarded => _profile != null;
  UserProfile get profile => _profile ?? UserProfile.defaults;
  List<FoodLog> get foodLogs => _foodLogs;
  List<({DateTime date, double weight})> get weightHistory => _weights;
  StepsReading get steps => _steps;
  bool get stepsLoading => _stepsLoading;

  int get targetCalories => profile.targetCalories;
  int get proteinGoal => profile.proteinGoal;
  int get carbsGoal => profile.carbsGoal;
  int get fatGoal => profile.fatGoal;

  static int dayKey(DateTime d) => DateTime(d.year, d.month, d.day).millisecondsSinceEpoch;

  List<FoodLog> logsForDay(DateTime day) {
    final start = dayKey(day);
    final end = DateTime.fromMillisecondsSinceEpoch(start).add(const Duration(days: 1));
    return _foodLogs
        .where((l) => l.timestamp >= start && l.timestamp < end.millisecondsSinceEpoch)
        .toList();
  }

  int caloriesForDay(DateTime day) => logsForDay(day).fold(0, (s, l) => s + l.calories);
  int waterForDay(DateTime day) => _waterByDay[dayKey(day)] ?? 0;

  // ---------- Lifecycle ----------

  /// Called by the ProxyProvider whenever the auth user changes.
  void bindUser(int? userId) {
    if (userId == _userId) return;
    _userId = userId;
    _ready = false;
    _profile = null;
    _foodLogs = const [];
    _waterByDay = const {};
    _weights = const [];
    _steps = const StepsReading(StepsStatus.unknown);
    if (userId != null) _loadAll(userId);
  }

  Future<void> _loadAll(int uid) async {
    try {
      final profile = await _db.getProfile(uid);
      if (uid != _userId) return; // user changed meanwhile
      _profile = profile;
      await _loadData(uid);
    } catch (e) {
      debugPrint('AppProvider load: $e');
    }
    if (uid != _userId) return;
    _ready = true;
    notifyListeners();
    syncSteps();
  }

  Future<void> _loadData(int uid) async {
    final from = dayKey(DateTime.now().subtract(const Duration(days: historyDays)));
    final results = await Future.wait([
      _db.getFoodLogs(uid, fromMs: from),
      _db.getWaterByDay(uid, fromMs: from),
      _db.getWeightHistory(uid),
    ]);
    if (uid != _userId) return;
    _foodLogs = results[0] as List<FoodLog>;
    _waterByDay = results[1] as Map<int, int>;
    _weights = results[2] as List<({DateTime date, double weight})>;
  }

  Future<void> refreshAll() async {
    final uid = _userId;
    if (uid == null) return;
    await _loadData(uid);
    notifyListeners();
    await syncSteps();
  }

  // ---------- Profile ----------

  Future<void> saveProfile(UserProfile p) async {
    final uid = _userId;
    if (uid == null) return;
    final weightChanged = _profile?.weight != p.weight;
    _profile = p;
    notifyListeners();
    await _db.saveProfile(uid, p, logWeight: weightChanged);
    if (weightChanged) {
      _weights = await _db.getWeightHistory(uid);
      notifyListeners();
    }
  }

  // ---------- Steps ----------

  Future<void> syncSteps({bool requestPermission = false}) async {
    if (_stepsLoading) return;
    _stepsLoading = true;
    notifyListeners();
    _steps = await HealthService.instance.getStepsToday(requestPermission: requestPermission);
    _stepsLoading = false;
    notifyListeners();
  }

  // ---------- Food ----------

  Future<void> addFood(String name, int calories, int protein, int carbs, int fat,
      {DateTime? at}) async {
    final uid = _userId;
    if (uid == null) return;
    final log = FoodLog(
      name: name,
      calories: calories,
      protein: protein,
      carbs: carbs,
      fat: fat,
      timestamp: (at ?? DateTime.now()).millisecondsSinceEpoch,
    );
    final id = await _db.insertFoodLog(uid, log);
    _foodLogs = [log.copyWith(id: id), ..._foodLogs]
      ..sort((a, b) => b.timestamp.compareTo(a.timestamp));
    notifyListeners();
  }

  /// Optimistic delete: the list updates synchronously (required by Dismissible).
  Future<void> deleteFood(int id) async {
    final uid = _userId;
    if (uid == null) return;
    _foodLogs = _foodLogs.where((l) => l.id != id).toList();
    notifyListeners();
    await _db.deleteFoodLog(uid, id);
  }

  // ---------- Water ----------

  Future<void> addWater(DateTime day) async {
    final uid = _userId;
    if (uid == null) return;
    final key = dayKey(day);
    _waterByDay = {..._waterByDay, key: (_waterByDay[key] ?? 0) + 1};
    notifyListeners();
    final now = DateTime.now();
    final at = dayKey(now) == key ? now : DateTime(day.year, day.month, day.day, 12);
    await _db.addWater(uid, 1, at);
  }

  Future<void> removeLastWater(DateTime day) async {
    final uid = _userId;
    final key = dayKey(day);
    if (uid == null || (_waterByDay[key] ?? 0) == 0) return;
    _waterByDay = {..._waterByDay, key: _waterByDay[key]! - 1};
    notifyListeners();
    await _db.removeLastWater(uid, day);
  }
}
