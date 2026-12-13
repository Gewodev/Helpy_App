class FoodResult {
  final String name;
  final String? brand;
  final String? serving;
  final String? source;
  final String? details;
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
