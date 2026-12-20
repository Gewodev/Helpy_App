enum DietType {
  variada(
    'variada',
    'Variada / Balanceada',
    'Equilibrio sostenible de proteínas, carbohidratos y grasas saludables.',
    proteinShare: 0.26,
    fatShare: 0.28,
  ),
  flexible(
    'flexible',
    'Flexible (IIFYM)',
    'Cumple tus calorías y proteínas con libertad para elegir tus comidas.',
    proteinShare: 0.28,
    fatShare: 0.27,
  ),
  altaProteina(
    'alta_proteina',
    'Alta en proteína',
    'Prioriza saciedad, recuperación y retención de masa muscular.',
    proteinShare: 0.34,
    fatShare: 0.26,
  ),
  mediterranea(
    'mediterranea',
    'Mediterránea',
    'Rica en aceite de oliva, pescado, legumbres y carbohidratos integrales.',
    proteinShare: 0.24,
    fatShare: 0.33,
  ),
  vegetariana(
    'vegetariana',
    'Vegetariana',
    'Proteína de huevos, lácteos, legumbres y granos andinos.',
    proteinShare: 0.25,
    fatShare: 0.28,
  ),
  vegana(
    'vegana',
    'Vegana',
    '100% vegetal con énfasis en legumbres, tofu, quinua y semillas.',
    proteinShare: 0.24,
    fatShare: 0.27,
  ),
  keto(
    'keto',
    'Keto / Baja en carbos',
    'Carbohidratos muy bajos (5–10%), grasas saludables altas y proteína moderada.',
    proteinShare: 0.25,
    fatShare: 0.67,
  );

  const DietType(
    this.code,
    this.label,
    this.description, {
    required this.proteinShare,
    required this.fatShare,
  });

  final String code;
  final String label;
  final String description;
  final double proteinShare;
  final double fatShare;

  static DietType fromCode(String? code) {
    for (final item in DietType.values) {
      if (item.code == code) return item;
    }
    return DietType.variada;
  }
}

enum GoalIntensityLevel { gentle, optimal, demanding, aggressive }

class GoalIntensityAssessment {
  const GoalIntensityAssessment({
    required this.level,
    required this.label,
    required this.detail,
    required this.weeklyRateKg,
    required this.dailyDeltaKcal,
  });

  final GoalIntensityLevel level;
  final String label;
  final String detail;
  final double weeklyRateKg;
  final int dailyDeltaKcal;
}

enum MacroEditStatus { optimal, caution, risk }

class MacroEditAssessment {
  const MacroEditAssessment({
    required this.status,
    required this.title,
    required this.message,
    required this.suggestedProtein,
    required this.suggestedCarbs,
    required this.suggestedFat,
  });

  final MacroEditStatus status;
  final String title;
  final String message;
  final int suggestedProtein;
  final int suggestedCarbs;
  final int suggestedFat;
}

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
    weeklyRate: ((m['weekly_rate'] as num?)?.toDouble() ?? 0.5).clamp(0.0, 1.2),
  );

  // ---- Derived metrics (Mifflin-St Jeor + age-aware floors) ----
  static const teenGoal = 'Rutina adolescente';
  bool get isTeenPlan => age < 18 || (age <= 18 && mainGoal == teenGoal);
  bool get isSeniorPlan => age >= 65;

  double get bmi {
    final safeH = height.clamp(120.0, 230.0) / 100.0;
    final safeW = weight.clamp(30.0, 220.0);
    return safeW / (safeH * safeH);
  }

  String get bmiCategory {
    final v = bmi;
    if (v < 18.5) return 'Bajo peso';
    if (v < 25) return 'Peso saludable';
    if (v < 30) return 'Sobrepeso';
    return 'Obesidad';
  }

  double get bmr {
    final safeW = weight.clamp(30.0, 220.0);
    final safeH = height.clamp(120.0, 230.0);
    final safeA = age.clamp(13.0, 95.0);
    return (10 * safeW) +
        (6.25 * safeH) -
        (5 * safeA) +
        (sex == 'F' ? -161 : 5);
  }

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

  double get caloricAdjustment {
    if (isTeenPlan) {
      // Growth-safe bounds: never aggressive deficits for under-18 users.
      return switch (mainGoal) {
        'Bajar Grasa' => -150.0,
        'Aumentar Masa Muscular' => 200.0,
        _ => 0.0,
      };
    }
    return switch (mainGoal) {
      'Bajar Grasa' =>
        weeklyRate <= 0
            ? -250.0
            : -(weeklyRate * 1000).clamp(200, 850).toDouble(),
      'Recomposición Corporal' => -150.0,
      'Aumentar Masa Muscular' =>
        weeklyRate <= 0 ? 200.0 : (weeklyRate * 600).clamp(150, 500).toDouble(),
      _ => 0.0,
    };
  }

  int? get estimatedWeeksToGoal {
    final target = targetWeight;
    if (target == null || weeklyRate <= 0) return null;
    if (mainGoal == 'Mantener Peso' || mainGoal == 'Recomposición Corporal') {
      return null;
    }
    final diff = (target - weight).abs();
    if (diff < 0.25) return null;
    return (diff / weeklyRate).ceil();
  }

  int get safeMinCalories =>
      isTeenPlan ? (sex == 'F' ? 1600 : 1850) : (sex == 'F' ? 1200 : 1450);

  int get targetCalories =>
      (tdee + caloricAdjustment).clamp(safeMinCalories, 6000).round();

  int get proteinGoal => macrosForDiet(DietType.variada).protein;
  int get fatGoal => macrosForDiet(DietType.variada).fat;
  int get carbsGoal => macrosForDiet(DietType.variada).carbs;

  ({int calories, int protein, int carbs, int fat}) macrosForDiet(
    DietType diet, {
    int? caloriesOverride,
  }) {
    final kcal = caloriesOverride ?? targetCalories;
    if (kcal <= 0) return (calories: 0, protein: 0, carbs: 0, fat: 0);

    final baseProteinPerKg = switch (mainGoal) {
      'Recomposición Corporal' => 2.1,
      'Aumentar Masa Muscular' => 1.85,
      'Bajar Grasa' => isSeniorPlan ? 1.85 : 1.75,
      _ => isSeniorPlan ? 1.6 : 1.5,
    };
    final dietProteinFloor = (weight * baseProteinPerKg).round();
    final dietProteinByShare = (kcal * diet.proteinShare / 4).round();
    final maxProtein = (kcal * 0.42 / 4).floor();
    final protein =
        (diet == DietType.altaProteina
                ? (dietProteinByShare > dietProteinFloor
                      ? dietProteinByShare
                      : dietProteinFloor)
                : dietProteinFloor)
            .clamp((weight * 1.2).round(), maxProtein);

    var fat = (kcal * diet.fatShare / 9).round().clamp(
      (weight * 0.6).round(),
      (kcal * 0.76 / 9).floor(),
    );
    var remainingKcal = (kcal - protein * 4 - fat * 9).clamp(0, kcal);
    var carbs = (remainingKcal / 4).round();
    if (diet == DietType.keto && carbs >= 50) {
      carbs = 40;
      fat = ((kcal - protein * 4 - carbs * 4) / 9).round().clamp(30, 300);
    }
    return (calories: kcal, protein: protein, carbs: carbs, fat: fat);
  }

  GoalIntensityAssessment evaluateGoalIntensity() {
    if (isTeenPlan) {
      return const GoalIntensityAssessment(
        level: GoalIntensityLevel.gentle,
        label: 'Crecimiento saludable',
        detail: 'Sin déficits restrictivos para proteger tu desarrollo.',
        weeklyRateKg: 0,
        dailyDeltaKcal: 0,
      );
    }
    if (mainGoal == 'Mantener Peso' || mainGoal == 'Recomposición Corporal') {
      return GoalIntensityAssessment(
        level: GoalIntensityLevel.optimal,
        label: 'Equilibrado y sostenible',
        detail: mainGoal == 'Recomposición Corporal'
            ? 'Déficit suave (-150 kcal) con proteína alta.'
            : 'Balance energético para sostener rendimiento.',
        weeklyRateKg: 0,
        dailyDeltaKcal: caloricAdjustment.round(),
      );
    }
    final delta = caloricAdjustment.round();
    final rate = weeklyRate;
    if (mainGoal == 'Bajar Grasa') {
      if (rate <= 0.35) {
        return GoalIntensityAssessment(
          level: GoalIntensityLevel.gentle,
          label: 'Ritmo suave',
          detail: 'Muy fácil de sostener y máxima protección muscular.',
          weeklyRateKg: rate,
          dailyDeltaKcal: delta,
        );
      }
      if (rate <= 0.6) {
        return GoalIntensityAssessment(
          level: GoalIntensityLevel.optimal,
          label: 'Óptimo recomendado',
          detail: 'Pérdida de grasa constante con buena energía diaria.',
          weeklyRateKg: rate,
          dailyDeltaKcal: delta,
        );
      }
      if (rate <= 0.8) {
        return GoalIntensityAssessment(
          level: GoalIntensityLevel.demanding,
          label: 'Exigente',
          detail: 'Requiere disciplina en proteína, sueño y pasos diarios.',
          weeklyRateKg: rate,
          dailyDeltaKcal: delta,
        );
      }
      return GoalIntensityAssessment(
        level: GoalIntensityLevel.aggressive,
        label: 'Muy agresivo · límite seguro',
        detail: 'Topeado para proteger tu metabolismo y evitar fatiga.',
        weeklyRateKg: rate,
        dailyDeltaKcal: delta,
      );
    }
    // Aumentar Masa Muscular
    if (rate <= 0.35) {
      return GoalIntensityAssessment(
        level: GoalIntensityLevel.optimal,
        label: 'Volumen limpio',
        detail: 'Maximiza masa magra minimizando grasa acumulada.',
        weeklyRateKg: rate,
        dailyDeltaKcal: delta,
      );
    }
    if (rate <= 0.65) {
      return GoalIntensityAssessment(
        level: GoalIntensityLevel.demanding,
        label: 'Volumen moderado',
        detail: 'Ideal si entrenas fuerza 4+ días con sobrecarga progresiva.',
        weeklyRateKg: rate,
        dailyDeltaKcal: delta,
      );
    }
    return GoalIntensityAssessment(
      level: GoalIntensityLevel.aggressive,
      label: 'Superávit alto',
      detail: 'Puede añadir grasa extra; evalúa bajar el ritmo semanal.',
      weeklyRateKg: rate,
      dailyDeltaKcal: delta,
    );
  }

  MacroEditAssessment evaluateMacroEdit({
    required DietType diet,
    required int calories,
    required int protein,
    required int carbs,
    required int fat,
  }) {
    final balanced = macrosForDiet(diet, caloriesOverride: calories);
    final minProtein = (weight * (isSeniorPlan ? 1.4 : 1.2)).round();
    final minFat = (weight * 0.55).round();
    final kcalDiff = (calories - targetCalories).abs();
    final macroKcal = protein * 4 + carbs * 4 + fat * 9;
    final macroDrift = (macroKcal - calories).abs();

    if (calories < safeMinCalories || calories > (tdee + 1100)) {
      return MacroEditAssessment(
        status: MacroEditStatus.risk,
        title: 'Ajuste fuera de rango saludable',
        message: calories < safeMinCalories
            ? 'Por debajo de $safeMinCalories kcal compromete energía y recuperación.'
            : 'Superávit excesivo respecto a tu gasto (${tdee.round()} kcal).',
        suggestedProtein: balanced.protein,
        suggestedCarbs: balanced.carbs,
        suggestedFat: balanced.fat,
      );
    }
    if (protein < minProtein) {
      return MacroEditAssessment(
        status: MacroEditStatus.risk,
        title: 'Proteína baja para tu peso',
        message:
            'Mantén al menos $minProtein g de proteína para cuidar tu masa muscular.',
        suggestedProtein: balanced.protein,
        suggestedCarbs: balanced.carbs,
        suggestedFat: balanced.fat,
      );
    }
    if (fat < minFat) {
      return MacroEditAssessment(
        status: MacroEditStatus.caution,
        title: 'Grasas esenciales bajas',
        message:
            'Procura al menos $minFat g de grasa diaria para balance hormonal.',
        suggestedProtein: balanced.protein,
        suggestedCarbs: balanced.carbs,
        suggestedFat: balanced.fat,
      );
    }
    if (kcalDiff > 350 || macroDrift > 90) {
      return MacroEditAssessment(
        status: MacroEditStatus.caution,
        title: 'Ajuste moderado · revisa el balance',
        message: macroDrift > 90
            ? 'Tus macros suman $macroKcal kcal frente a $calories kcal objetivo.'
            : 'Variación notable respecto al cálculo base ($targetCalories kcal).',
        suggestedProtein: balanced.protein,
        suggestedCarbs: balanced.carbs,
        suggestedFat: balanced.fat,
      );
    }
    return MacroEditAssessment(
      status: MacroEditStatus.optimal,
      title: 'Plan equilibrado y viable',
      message:
          'Tus calorías y macros respetan tu metabolismo y dieta ${diet.label}.',
      suggestedProtein: balanced.protein,
      suggestedCarbs: balanced.carbs,
      suggestedFat: balanced.fat,
    );
  }
}
