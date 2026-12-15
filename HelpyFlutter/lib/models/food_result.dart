class FoodIngredient {
  const FoodIngredient({
    required this.name,
    required this.grams,
    required this.caloriesPer100g,
    required this.proteinPer100g,
    required this.carbsPer100g,
    required this.fatPer100g,
    this.role = 'Ingrediente',
    this.needsConfirmation = false,
  });

  final String name;
  final double grams;
  final double caloriesPer100g;
  final double proteinPer100g;
  final double carbsPer100g;
  final double fatPer100g;
  final String role;
  final bool needsConfirmation;

  double caloriesFor(double g) => caloriesPer100g * (g / 100.0);
  double proteinFor(double g) => proteinPer100g * (g / 100.0);
  double carbsFor(double g) => carbsPer100g * (g / 100.0);
  double fatFor(double g) => fatPer100g * (g / 100.0);
}

class FoodResult {
  final String name;
  final String? brand;
  final String? serving;
  final String? source;
  final String? details;
  final String? description;
  final List<FoodIngredient> ingredients;
  final double calories;
  final double protein;
  final double carbs;
  final double fat;

  const FoodResult({
    required this.name,
    this.brand,
    this.serving,
    this.source,
    this.details,
    this.description,
    this.ingredients = const [],
    required this.calories,
    required this.protein,
    required this.carbs,
    required this.fat,
  });

  static FoodResult? fromEstimate(Map<String, dynamic> json, String source) {
    final name = json['name'];
    final serving = json['serving'];
    if (name is! String ||
        name.trim().isEmpty ||
        name.length > 100 ||
        serving is! String ||
        serving.trim().isEmpty ||
        serving.length > 100) {
      return null;
    }
    final values = [
      json['calories'],
      json['protein'],
      json['carbs'],
      json['fat'],
    ];
    if (values.any((v) => v is! num || !v.isFinite || v < 0 || v > 5000)) {
      return null;
    }
    return FoodResult(
      name: name.trim(),
      serving: serving.trim(),
      source: source,
      calories: (values[0] as num).toDouble(),
      protein: (values[1] as num).toDouble(),
      carbs: (values[2] as num).toDouble(),
      fat: (values[3] as num).toDouble(),
    );
  }

  ({int calories, int protein, int carbs, int fat}) forPortion(double amount) {
    final byWeight = serving == '100 g' || serving == '100 ml';
    final factor = byWeight ? amount / 100 : amount;
    return (
      calories: (calories * factor).round(),
      protein: (protein * factor).round(),
      carbs: (carbs * factor).round(),
      fat: (fat * factor).round(),
    );
  }
}
