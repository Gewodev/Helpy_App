import 'package:flutter/foundation.dart';
import '../database/database_helper.dart';
import '../models/food_log.dart';
import '../models/water_log.dart';
import '../services/health_service.dart';

class AppProvider extends ChangeNotifier {
  final DatabaseHelper _db = DatabaseHelper.instance;
  List<FoodLog> _foodLogs = [];
  int _waterGlassesToday = 0;
  int _steps = 0;
  bool _hasOnboarded = false;
  bool _isLoading = false;

  String _name = '';
  double _age = 25;
  double _weight = 70;
  double _height = 170;
  String _mainGoal = 'Bajar Grasa';
  String _activityLevel = 'Ligeramente Activo';

  List<FoodLog> get foodLogs => _foodLogs;
  int get waterGlassesToday => _waterGlassesToday;
  int get steps => _steps;
  bool get hasOnboarded => _hasOnboarded;
  bool get isLoading => _isLoading;
  String get name => _name;
  double get age => _age;
  double get weight => _weight;
  double get height => _height;
  String get mainGoal => _mainGoal;
  String get activityLevel => _activityLevel;

  double get bmi => _weight / ((_height / 100) * (_height / 100));

  String get bmiCategory {
    final v = bmi;
    if (v < 18.5) return 'Bajo Peso';
    if (v < 25) return 'Normal';
    if (v < 30) return 'Sobrepeso';
    return 'Obesidad';
  }

  double get bmr {
    return (10 * _weight) + (6.25 * _height) - (5 * _age) + 5;
  }

  double get tdee {
    final factor = switch (_activityLevel) {
      'Sedentario' => 1.2,
      'Ligeramente Activo' => 1.375,
      'Moderadamente Activo' => 1.55,
      _ => 1.725,
    };
    return bmr * factor;
  }

  double get caloricAdjustment {
    return switch (_mainGoal) {
      'Bajar Grasa' => -500,
      'Aumentar Masa Muscular' => 300,
      _ => 0,
    };
  }

  int get targetCalories {
    return (tdee + caloricAdjustment).clamp(1200, double.infinity).toInt();
  }

  int get proteinGoal => (_weight * 2).toInt();
  int get fatGoal => (_weight * 1).toInt();
  int get carbsGoal {
    return ((targetCalories - (proteinGoal * 4) - (fatGoal * 9)) / 4)
        .clamp(50, 9999)
        .toInt();
  }

  int get totalCalories => _foodLogs.fold(0, (sum, log) => sum + log.calories);
  int get totalProtein => _foodLogs.fold(0, (sum, log) => sum + log.protein);
  int get totalCarbs => _foodLogs.fold(0, (sum, log) => sum + log.carbs);
  int get totalFat => _foodLogs.fold(0, (sum, log) => sum + log.fat);

  void setProfile({
    required String name,
    required double age,
    required double weight,
    required double height,
    required String mainGoal,
    required String activityLevel,
  }) {
    _name = name;
    _age = age;
    _weight = weight;
    _height = height;
    _mainGoal = mainGoal;
    _activityLevel = activityLevel;
    notifyListeners();
  }

  void setOnboarded() {
    _hasOnboarded = true;
    notifyListeners();
  }

  Future<void> loadFoodLogs() async {
    _foodLogs = await _db.getAllFoodLogs();
    notifyListeners();
  }

  Future<void> loadWaterToday() async {
    final now = DateTime.now();
    final startOfDay =
        DateTime(now.year, now.month, now.day).millisecondsSinceEpoch;
    _waterGlassesToday = (await _db.getWaterGlassesForDay(startOfDay)) ?? 0;
    notifyListeners();
  }

  Future<void> syncSteps() async {
    _steps = await HealthService.instance.getStepsToday();
    notifyListeners();
  }

  Future<void> addFood(
      String name, int calories, int protein, int carbs, int fat) async {
    await _db.insertFoodLog(
        FoodLog(name: name, calories: calories, protein: protein, carbs: carbs, fat: fat));
    await loadFoodLogs();
  }

  Future<void> addWater(int glasses) async {
    await _db.addWater(WaterLog(glasses: glasses));
    await loadWaterToday();
  }

  Future<void> removeLastWater() async {
    await _db.removeLastWater();
    await loadWaterToday();
  }

  Future<void> deleteFood(int id) async {
    await _db.deleteFoodLogById(id);
    await loadFoodLogs();
  }

  Future<void> refreshAll() async {
    _isLoading = true;
    notifyListeners();
    await Future.wait([loadFoodLogs(), loadWaterToday(), syncSteps()]);
    _isLoading = false;
    notifyListeners();
  }
}
