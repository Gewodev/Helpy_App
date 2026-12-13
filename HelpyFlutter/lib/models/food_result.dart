class FoodResult {
  final String name;
  final String? brand;
  final String? serving;
  final int calories;
  final int protein;
  final int carbs;
  final int fat;

  const FoodResult({
    required this.name,
    this.brand,
    this.serving,
    required this.calories,
    required this.protein,
    required this.carbs,
    required this.fat,
  });

  factory FoodResult.fromJson(Map<String, dynamic> json) => FoodResult(
        name: (json['name'] as String?)?.trim().isNotEmpty == true
            ? (json['name'] as String).trim()
            : 'Alimento',
        serving: json['serving'] as String?,
        calories: (json['calories'] as num?)?.round() ?? 0,
        protein: (json['protein'] as num?)?.round() ?? 0,
        carbs: (json['carbs'] as num?)?.round() ?? 0,
        fat: (json['fat'] as num?)?.round() ?? 0,
      );
}
