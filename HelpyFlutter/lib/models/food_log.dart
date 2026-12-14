class FoodLog {
  final int? id;
  final String name;
  final int calories;
  final int protein;
  final int carbs;
  final int fat;
  final int timestamp;
  final bool hasPhoto;

  FoodLog({
    this.id,
    required this.name,
    required this.calories,
    required this.protein,
    required this.carbs,
    required this.fat,
    this.hasPhoto = false,
    int? timestamp,
  }) : timestamp = timestamp ?? DateTime.now().millisecondsSinceEpoch;

  FoodLog copyWith({int? id}) => FoodLog(
    id: id ?? this.id,
    name: name,
    calories: calories,
    protein: protein,
    carbs: carbs,
    fat: fat,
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
    'timestamp': timestamp,
  };

  factory FoodLog.fromMap(Map<String, Object?> map) => FoodLog(
    id: map['id'] as int?,
    name: map['name'] as String,
    calories: map['calories'] as int,
    protein: map['protein'] as int,
    carbs: map['carbs'] as int,
    fat: map['fat'] as int,
    timestamp: map['timestamp'] as int,
    hasPhoto: map['has_photo'] == 1,
  );
}
