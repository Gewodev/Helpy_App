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

  bool get isAdolescent => age >= 16 && age <= 18;

  /// Healthy-BMI-adjusted reference weight avoids protein overshoots at high BMI.
  double get referenceWeightKg {
    final hM = height / 100.0;
    if (hM <= 0) return weight;
    final curBmi = weight / (hM * hM);
    if (curBmi <= 27.5) return weight;
    final ref245 = 24.5 * hM * hM;
    return ref245 + (weight - ref245) * 0.4;
  }

  double get caloricAdjustment {
    if (isAdolescent) {
      return switch (mainGoal) {
        'Bajar Grasa' => -(weeklyRate * 450).clamp(120, 280).toDouble(),
        'Recomposición Corporal' => 0.0,
        'Aumentar Masa Muscular' => (weeklyRate * 500).clamp(150, 320).toDouble(),
        _ => 0.0,
      };
    }
    return switch (mainGoal) {
      'Bajar Grasa' => -(weeklyRate * 1000).clamp(200, 800).toDouble(),
      'Recomposición Corporal' => -(tdee * 0.08).clamp(100, 250).toDouble(),
      'Aumentar Masa Muscular' => (weeklyRate * 600).clamp(150, 480).toDouble(),
      _ => 0.0,
    };
  }

  int? get estimatedWeeksToGoal {
    final target = targetWeight;
    if (target == null || weeklyRate <= 0) return null;
    final diff = (target - weight).abs();
    if (diff < 0.25) return null;
    return (diff / weeklyRate).ceil();
  }

  int get targetCalories {
    final floor = isAdolescent
        ? (sex == 'F' ? 1700 : 1950)
        : (sex == 'F' ? 1250 : 1450);
    return (tdee + caloricAdjustment).clamp(floor, 6000).round();
  }

  int get proteinGoal {
    final multiplier = isAdolescent
        ? (mainGoal == 'Recomposición Corporal'
              ? 1.8
              : (mainGoal == 'Bajar Grasa' ? 1.7 : 1.6))
        : switch (mainGoal) {
            'Recomposición Corporal' => 2.0,
            'Bajar Grasa' => 1.9,
            'Aumentar Masa Muscular' => 1.8,
            _ => 1.6,
          };
    final capRatio = mainGoal == 'Recomposición Corporal' ? 0.38 : 0.35;
    return (referenceWeightKg * multiplier).round().clamp(
      55,
      (targetCalories * capRatio / 4).floor(),
    );
  }

  int get fatGoal {
    final maxPct35 = (targetCalories * 0.35 / 9).floor();
    final minEndocrine = (referenceWeightKg * 0.75).round().clamp(30, maxPct35);
    return (targetCalories * 0.28 / 9).round().clamp(minEndocrine, maxPct35);
  }

  int get carbsGoal => ((targetCalories - proteinGoal * 4 - fatGoal * 9) / 4)
      .round()
      .clamp(50, 1200);

  String get scienceSummary => isAdolescent
      ? 'Plan adolescente (16–18): crecimiento protegido con piso calórico seguro, proteína óptima y fuerza sin déficits agresivos.'
      : switch (mainGoal) {
          'Recomposición Corporal' =>
            'Recomposición basada en evidencia: déficit leve (~8% Gasto), alta proteína (2,0 g/kg ref.) y sobrecarga progresiva.',
          'Bajar Grasa' =>
            'Déficit controlado con preservación muscular (1,9 g/kg ref.) y mínimo hormonal de grasas.',
          'Aumentar Masa Muscular' =>
            'Superávit limpio con aporte proteico (1,8 g/kg ref.) y energía para progresión en fuerza.',
          _ =>
            'Balance energético de mantenimiento con proteína suficiente y micronutrición equilibrada.',
        };
}
