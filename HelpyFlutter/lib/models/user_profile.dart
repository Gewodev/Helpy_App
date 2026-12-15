class UserProfile {
  final double age;
  final double weight;
  final double height;
  final String sex; // 'M' | 'F'
  final String mainGoal;
  final String activityLevel;
  final double? targetWeight;
  final double weeklyRate; // kg/week (e.g. 0.25, 0.5, 0.75)

  const UserProfile({
    required this.age,
    required this.weight,
    required this.height,
    required this.sex,
    required this.mainGoal,
    required this.activityLevel,
    this.targetWeight,
    this.weeklyRate = 0.5,
  });

  static const defaults = UserProfile(
    age: 25,
    weight: 70,
    height: 170,
    sex: 'M',
    mainGoal: 'Bajar Grasa',
    activityLevel: 'Ligeramente Activo',
    targetWeight: null,
    weeklyRate: 0.5,
  );

  static const _keepTarget = Object();

  UserProfile copyWith({
    double? age,
    double? weight,
    double? height,
    String? sex,
    String? mainGoal,
    String? activityLevel,
    Object? targetWeight = _keepTarget,
    double? weeklyRate,
  }) => UserProfile(
    age: age ?? this.age,
    weight: weight ?? this.weight,
    height: height ?? this.height,
    sex: sex ?? this.sex,
    mainGoal: mainGoal ?? this.mainGoal,
    activityLevel: activityLevel ?? this.activityLevel,
    targetWeight: identical(targetWeight, _keepTarget)
        ? this.targetWeight
        : (targetWeight as num?)?.toDouble(),
    weeklyRate: weeklyRate ?? this.weeklyRate,
  );

  Map<String, Object?> toMap(int userId) => {
    'user_id': userId,
    'age': age,
    'weight': weight,
    'height': height,
    'sex': sex,
    'main_goal': mainGoal,
    'activity_level': activityLevel,
    'target_weight': targetWeight,
    'weekly_rate': weeklyRate,
    'updated_at': DateTime.now().millisecondsSinceEpoch,
  };

  factory UserProfile.fromMap(Map<String, Object?> m) => UserProfile(
    age: (m['age'] as num).toDouble(),
    weight: (m['weight'] as num).toDouble(),
    height: (m['height'] as num).toDouble(),
    sex: (m['sex'] as String?) ?? 'M',
    mainGoal: m['main_goal'] as String,
    activityLevel: m['activity_level'] as String,
    targetWeight: (m['target_weight'] as num?)?.toDouble(),
    weeklyRate: ((m['weekly_rate'] as num?)?.toDouble() ?? 0.5).clamp(0.1, 1.2),
  );

  // ---- Derived metrics (Mifflin-St Jeor) ----
  static const teenGoal = 'Rutina adolescente';
  bool get isTeenPlan => age < 18 || (age <= 18 && mainGoal == teenGoal);

  double get bmi => weight / ((height / 100) * (height / 100));

  String get bmiCategory {
    if (isTeenPlan) return 'Etapa de crecimiento';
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

  double get caloricAdjustment => isTeenPlan
      ? 0
      : switch (mainGoal) {
          'Bajar Grasa' => -(weeklyRate * 1000).clamp(200, 850).toDouble(),
          'Recomposición Corporal' => -150.0,
          'Aumentar Masa Muscular' =>
            (weeklyRate * 600).clamp(150, 500).toDouble(),
          _ => 0,
        };

  int? get estimatedWeeksToGoal {
    if (isTeenPlan) return null;
    final target = targetWeight;
    if (target == null || weeklyRate <= 0) return null;
    final diff = (target - weight).abs();
    if (diff < 0.25) return null;
    return (diff / weeklyRate).ceil();
  }

  int get targetCalories =>
      isTeenPlan ? 0 : (tdee + caloricAdjustment).clamp(1200, 6000).round();
  int get proteinGoal {
    final multiplier = mainGoal == 'Recomposición Corporal' ? 2.0 : 1.6;
    final capRatio = mainGoal == 'Recomposición Corporal' ? 0.38 : 0.35;
    return (weight * multiplier).round().clamp(
      0,
      (targetCalories * capRatio / 4).floor(),
    );
  }

  int get fatGoal => (targetCalories * .28 / 9).round();
  int get carbsGoal =>
      ((targetCalories - proteinGoal * 4 - fatGoal * 9) / 4).round();
}
