class UserProfile {
  final double age;
  final double weight;
  final double height;
  final String sex; // 'M' | 'F'
  final String mainGoal;
  final String activityLevel;

  const UserProfile({
    required this.age,
    required this.weight,
    required this.height,
    required this.sex,
    required this.mainGoal,
    required this.activityLevel,
  });

  static const defaults = UserProfile(
    age: 25,
    weight: 70,
    height: 170,
    sex: 'M',
    mainGoal: 'Bajar Grasa',
    activityLevel: 'Ligeramente Activo',
  );

  UserProfile copyWith({
    double? age,
    double? weight,
    double? height,
    String? sex,
    String? mainGoal,
    String? activityLevel,
  }) => UserProfile(
    age: age ?? this.age,
    weight: weight ?? this.weight,
    height: height ?? this.height,
    sex: sex ?? this.sex,
    mainGoal: mainGoal ?? this.mainGoal,
    activityLevel: activityLevel ?? this.activityLevel,
  );

  Map<String, Object?> toMap(int userId) => {
    'user_id': userId,
    'age': age,
    'weight': weight,
    'height': height,
    'sex': sex,
    'main_goal': mainGoal,
    'activity_level': activityLevel,
    'updated_at': DateTime.now().millisecondsSinceEpoch,
  };

  factory UserProfile.fromMap(Map<String, Object?> m) => UserProfile(
    age: (m['age'] as num).toDouble(),
    weight: (m['weight'] as num).toDouble(),
    height: (m['height'] as num).toDouble(),
    sex: (m['sex'] as String?) ?? 'M',
    mainGoal: m['main_goal'] as String,
    activityLevel: m['activity_level'] as String,
  );

  // ---- Derived metrics (Mifflin-St Jeor) ----
  double get bmi => weight / ((height / 100) * (height / 100));

  String get bmiCategory {
    final v = bmi;
    if (v < 18.5) return 'Bajo peso';
    if (v < 25) return 'Normal';
    if (v < 30) return 'Sobrepeso';
    return 'Obesidad';
  }

  double get bmr =>
      (10 * weight) + (6.25 * height) - (5 * age) + (sex == 'F' ? -161 : 5);

  double get tdee {
    final factor = switch (activityLevel) {
      'Sedentario' => 1.2,
      'Ligeramente Activo' => 1.375,
      'Moderadamente Activo' => 1.55,
      'Muy Activo' => 1.725,
      'Extremadamente Activo' => 1.9,
      _ => 1.375,
    };
    return bmr * factor;
  }

  double get caloricAdjustment => switch (mainGoal) {
    'Bajar Grasa' => -500,
    'Aumentar Masa Muscular' => 300,
    _ => 0,
  };

  int get targetCalories =>
      (tdee + caloricAdjustment).clamp(1200, 6000).round();
  int get proteinGoal =>
      (weight * 1.6).round().clamp(0, (targetCalories * .35 / 4).floor());
  int get fatGoal => (targetCalories * .28 / 9).round();
  int get carbsGoal =>
      ((targetCalories - proteinGoal * 4 - fatGoal * 9) / 4).round();
}
