import 'dart:convert';
import 'package:flutter/material.dart';
import 'food_result.dart';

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

/// Hora de un registro: ahora si es de hoy; otro día, la habitual de su comida.
DateTime logTimeFor(DateTime day, String? mealType) {
  final now = DateTime.now();
  if (day.year == now.year && day.month == now.month && day.day == now.day) {
    return now;
  }
  final hour = switch (mealType) {
    'desayuno' => 8,
    'merienda' => 17,
    'cena' => 20,
    _ => 13,
  };
  return DateTime(day.year, day.month, day.day, hour);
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
  final List<FoodIngredient> ingredients;

  FoodLog({
    this.id,
    required this.name,
    required this.calories,
    required this.protein,
    required this.carbs,
    required this.fat,
    this.mealType = 'almuerzo',
    this.hasPhoto = false,
    this.ingredients = const [],
    int? timestamp,
  }) : timestamp = timestamp ?? DateTime.now().millisecondsSinceEpoch;

  FoodLog copyWith({
    int? id,
    String? mealType,
    List<FoodIngredient>? ingredients,
  }) => FoodLog(
    id: id ?? this.id,
    name: name,
    calories: calories,
    protein: protein,
    carbs: carbs,
    fat: fat,
    mealType: mealType ?? this.mealType,
    timestamp: timestamp,
    hasPhoto: hasPhoto,
    ingredients: ingredients ?? this.ingredients,
  );

  static String? encodeIngredients(List<FoodIngredient> items) {
    if (items.isEmpty) return null;
    try {
      return jsonEncode([for (final i in items) i.toJson()]);
    } catch (_) {
      return null;
    }
  }

  static List<FoodIngredient> decodeIngredients(Object? raw) {
    if (raw is! String || raw.trim().isEmpty) return const [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return const [];
      return [for (final entry in decoded) ?FoodIngredient.fromJson(entry)];
    } catch (_) {
      return const [];
    }
  }

  Map<String, Object?> toMap() => {
    'id': id,
    'name': name,
    'calories': calories,
    'protein': protein,
    'carbs': carbs,
    'fat': fat,
    'meal_type': mealType,
    'timestamp': timestamp,
    'ingredients_json': encodeIngredients(ingredients),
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
    ingredients: decodeIngredients(map['ingredients_json']),
  );
}
