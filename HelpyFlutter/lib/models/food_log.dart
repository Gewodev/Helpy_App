import 'package:flutter/material.dart';

typedef MealSlotMeta = ({String id, String label, IconData icon});

const List<MealSlotMeta> kMealSlots = [
  (id: 'desayuno', label: 'Desayuno', icon: Icons.wb_sunny_outlined),
  (id: 'almuerzo', label: 'Almuerzo', icon: Icons.restaurant_outlined),
  (id: 'merienda', label: 'Merienda', icon: Icons.coffee_outlined),
  (id: 'cena', label: 'Cena', icon: Icons.nights_stay_outlined),
];

String defaultMealTypeForTime(DateTime time) {
  final h = time.hour;
  if (h < 11) return 'desayuno';
  if (h < 15) return 'almuerzo';
  if (h < 19) return 'merienda';
  return 'cena';
}

MealSlotMeta mealSlotFor(String mealType) =>
    kMealSlots.firstWhere((s) => s.id == mealType, orElse: () => kMealSlots[1]);

class FoodLog {
  final int? id;
  final String name;
  final int calories;
  final int protein;
  final int carbs;
  final int fat;
  final String mealType;
  final int timestamp;
  final bool hasPhoto;

  FoodLog({
    this.id,
    required this.name,
    required this.calories,
    required this.protein,
    required this.carbs,
    required this.fat,
    this.mealType = 'almuerzo',
    this.hasPhoto = false,
    int? timestamp,
  }) : timestamp = timestamp ?? DateTime.now().millisecondsSinceEpoch;

  FoodLog copyWith({
    int? id,
    String? name,
    int? calories,
    int? protein,
    int? carbs,
    int? fat,
    String? mealType,
  }) => FoodLog(
    id: id ?? this.id,
    name: name ?? this.name,
    calories: calories ?? this.calories,
    protein: protein ?? this.protein,
    carbs: carbs ?? this.carbs,
    fat: fat ?? this.fat,
    mealType: mealType ?? this.mealType,
    timestamp: timestamp,
    hasPhoto: hasPhoto,
  );

  Map<String, Object?> toMap() => {
    'id': id,
    'name': name,
    'calories': calories,
    'protein': protein,
    'carbs': carbs,
    'fat': fat,
    'meal_type': mealType,
    'timestamp': timestamp,
  };

  factory FoodLog.fromMap(Map<String, Object?> map) => FoodLog(
    id: map['id'] as int?,
    name: map['name'] as String,
    calories: map['calories'] as int,
    protein: map['protein'] as int,
    carbs: map['carbs'] as int,
    fat: map['fat'] as int,
    mealType: mealSlotFor((map['meal_type'] as String?) ?? 'almuerzo').id,
    timestamp: map['timestamp'] as int,
    hasPhoto: map['has_photo'] == 1,
  );
}
