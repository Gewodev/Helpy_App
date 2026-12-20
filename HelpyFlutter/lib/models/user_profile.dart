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

class AdaptiveCheckIn {
  const AdaptiveCheckIn({
    required this.observedDays,
    required this.weightSamples,
    required this.averageIntakeKcal,
    required this.weightDeltaKgPerWeek,
    required this.estimatedTdeeKcal,
    required this.currentGoalKcal,
    required this.suggestedGoalKcal,
    required this.adjustmentKcal,
    required this.explanation,
  });

  final int observedDays;
  final int weightSamples;
  final int averageIntakeKcal;
  final double weightDeltaKgPerWeek;
  final int estimatedTdeeKcal;
  final int currentGoalKcal;
  final int suggestedGoalKcal;
  final int adjustmentKcal;
  final String explanation;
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
  final DateTime? birthDate;
  final double? bodyFatPct; // optional 4..60 -> enables Katch-McArdle BMR
  final int stepGoal;
  final int mealsPerDay;
  final int sleepHours;
  final List<String> allergies;
  final bool includeBurnedCalories;
  final bool calorieRollover;

  const UserProfile({
    required this.age,
    required this.weight,
    required this.height,
    required this.sex,
    required this.mainGoal,
    required this.activityLevel,
    this.targetWeight,
    this.weeklyRate = 0.5,
    this.birthDate,
    this.bodyFatPct,
    this.stepGoal = 8000,
    this.mealsPerDay = 3,
    this.sleepHours = 7,
    this.allergies = const [],
    this.includeBurnedCalories = true,
    this.calorieRollover = false,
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
  static const _keepBirthDate = Object();
  static const _keepBodyFat = Object();

  UserProfile copyWith({
    double? age,
    double? weight,
    double? height,
    String? sex,
    String? mainGoal,
    String? activityLevel,
    Object? targetWeight = _keepTarget,
    double? weeklyRate,
    Object? birthDate = _keepBirthDate,
    Object? bodyFatPct = _keepBodyFat,
    int? stepGoal,
    int? mealsPerDay,
    int? sleepHours,
    List<String>? allergies,
    bool? includeBurnedCalories,
    bool? calorieRollover,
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
    birthDate: identical(birthDate, _keepBirthDate)
        ? this.birthDate
        : birthDate as DateTime?,
    bodyFatPct: identical(bodyFatPct, _keepBodyFat)
        ? this.bodyFatPct
        : (bodyFatPct as num?)?.toDouble(),
    stepGoal: stepGoal ?? this.stepGoal,
    mealsPerDay: mealsPerDay ?? this.mealsPerDay,
    sleepHours: sleepHours ?? this.sleepHours,
    allergies: allergies ?? this.allergies,
    includeBurnedCalories: includeBurnedCalories ?? this.includeBurnedCalories,
    calorieRollover: calorieRollover ?? this.calorieRollover,
  );

  Map<String, Object?> toMap(int userId) => {
    'user_id': userId,
    'age': effectiveAge,
    'weight': weight,
    'height': height,
    'sex': sex,
    'main_goal': mainGoal,
    'activity_level': activityLevel,
    'target_weight': targetWeight,
    'weekly_rate': weeklyRate,
    'birth_date': birthDate?.millisecondsSinceEpoch,
    'body_fat_pct': bodyFatPct,
    'step_goal': stepGoal.clamp(2000, 30000),
    'meals_per_day': mealsPerDay.clamp(2, 6),
    'sleep_hours': sleepHours.clamp(4, 12),
    'allergies': allergies.isEmpty ? null : allergies.join(','),
    'include_burned_calories': includeBurnedCalories ? 1 : 0,
    'calorie_rollover': calorieRollover ? 1 : 0,
    'updated_at': DateTime.now().millisecondsSinceEpoch,
  };

  factory UserProfile.fromMap(Map<String, Object?> m) {
    final birthMs = m['birth_date'] as int?;
    final rawAllergies = m['allergies'] as String?;
    return UserProfile(
      age: (m['age'] as num).toDouble(),
      weight: (m['weight'] as num).toDouble(),
      height: (m['height'] as num).toDouble(),
      sex: (m['sex'] as String?) ?? 'M',
      mainGoal: m['main_goal'] as String,
      activityLevel: m['activity_level'] as String,
      targetWeight: (m['target_weight'] as num?)?.toDouble(),
      weeklyRate: ((m['weekly_rate'] as num?)?.toDouble() ?? 0.5).clamp(
        0.0,
        1.2,
      ),
      birthDate: birthMs == null
          ? null
          : DateTime.fromMillisecondsSinceEpoch(birthMs),
      bodyFatPct: (m['body_fat_pct'] as num?)?.toDouble(),
      stepGoal: ((m['step_goal'] as num?)?.toInt() ?? 8000).clamp(2000, 30000),
      mealsPerDay: ((m['meals_per_day'] as num?)?.toInt() ?? 3).clamp(2, 6),
      sleepHours: ((m['sleep_hours'] as num?)?.toInt() ?? 7).clamp(4, 12),
      allergies: rawAllergies == null || rawAllergies.trim().isEmpty
          ? const []
          : rawAllergies
                .split(',')
                .map((s) => s.trim())
                .where((s) => s.isNotEmpty)
                .toList(growable: false),
      includeBurnedCalories: (m['include_burned_calories'] as int? ?? 1) != 0,
      calorieRollover: (m['calorie_rollover'] as int? ?? 0) != 0,
    );
  }

  /// Dynamically derives age from [birthDate] so plans automatically evolve each birthday.
  double get effectiveAge {
    final dob = birthDate;
    if (dob == null) return age;
    final now = DateTime.now();
    var years = now.year - dob.year;
    final birthdayThisYear = DateTime(now.year, dob.month, dob.day);
    if (now.isBefore(birthdayThisYear)) years--;
    return years.clamp(13, 95).toDouble();
  }

  // ---- Derived metrics (Mifflin-St Jeor or Katch-McArdle + life-stage guardrails) ----
  static const teenGoal = 'Rutina adolescente';
  bool get isTeenPlan =>
      effectiveAge < 18 || (effectiveAge <= 18 && mainGoal == teenGoal);
  bool get isSeniorPlan => effectiveAge >= 55;

  String get lifeStageLabel {
    final a = effectiveAge;
    if (a < 18) return 'Crecimiento y desarrollo (13–17)';
    if (a <= 35) return 'Etapa de máximo rendimiento (18–35)';
    if (a <= 54) return 'Metabolismo adulto activo (36–54)';
    return 'Preservación muscular y salud ósea (55+)';
  }

  bool get usesKatchMcArdle =>
      bodyFatPct != null && bodyFatPct! >= 4.0 && bodyFatPct! <= 60.0;

  double? get leanMassKg => usesKatchMcArdle
      ? weight.clamp(30.0, 220.0) * (1 - bodyFatPct! / 100.0)
      : null;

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
    final lbm = leanMassKg;
    if (lbm != null) {
      return 370.0 + (21.6 * lbm);
    }
    final safeW = weight.clamp(30.0, 220.0);
    final safeH = height.clamp(120.0, 230.0);
    final safeA = effectiveAge.clamp(13.0, 95.0);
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
        weeklyRate <= 0 ? 200.0 : (weeklyRate * 650).clamp(150, 500).toDouble(),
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

  /// Periodized calorie target for training vs rest days keeping weekly average constant.
  ({int trainingKcal, int restKcal, int carbDeltaG}) periodizedDayTargets(
    int weeklyTrainingDays, {
    int? baseCalories,
  }) {
    final base = baseCalories ?? targetCalories;
    final tDays = weeklyTrainingDays.clamp(0, 7);
    if (tDays == 0 || tDays == 7) {
      return (trainingKcal: base, restKcal: base, carbDeltaG: 0);
    }
    final rDays = 7 - tDays;
    final rawBoost = (base * 0.07).round().clamp(80, 220);
    final restDrop = (rawBoost * tDays / rDays).round();
    final carbDeltaG = (rawBoost / 4).round();
    return (
      trainingKcal: base + rawBoost,
      restKcal: (base - restDrop).clamp(safeMinCalories, base),
      carbDeltaG: carbDeltaG,
    );
  }

  static ({String title, String detail}) recommendedSplit(int weeklyDays) {
    final d = weeklyDays.clamp(1, 7);
    if (d <= 3) {
      return (
        title: 'Full Body ($d días)',
        detail:
            'Trabaja todo el cuerpo en cada sesión con óptima recuperación.',
      );
    }
    if (d == 4) {
      return (
        title: 'Torso / Pierna (4 días)',
        detail: 'Equilibra fuerza y volumen con frecuencia 2 por músculo.',
      );
    }
    return (
      title: 'Push / Pull / Legs ($d días)',
      detail: 'Maximiza el volumen semanal repartiendo empuje, tirón y pierna.',
    );
  }

  static List<String> dietMicronutrientAlerts(
    DietType diet,
    List<String> allergies,
  ) {
    final alerts = <String>[];
    if (diet == DietType.vegana) {
      alerts.add(
        'Vigila vitamina B12, hierro no hemo (con vitamina C), zinc y omega-3 EPA/DHA.',
      );
    } else if (diet == DietType.vegetariana) {
      alerts.add(
        'Combina legumbres + cereales y controla hierro, vitamina B12 y zinc.',
      );
    } else if (diet == DietType.keto) {
      alerts.add(
        'Asegura electrolitos (sodio, potasio, magnesio) y fibra vegetal diaria.',
      );
    }
    if (allergies.any((a) => a.toLowerCase().contains('lactosa'))) {
      alerts.add(
        'Sin lácteos: prioriza calcio y vitamina D (brócoli, ajonjolí, bebidas fortificadas).',
      );
    }
    if (allergies.any((a) => a.toLowerCase().contains('gluten'))) {
      alerts.add(
        'Sin gluten: apoya tus carbohidratos en quinua, papa, camote, arroz y yuca.',
      );
    }
    return alerts;
  }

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
    final pctPerWeek = weight > 0 ? (rate / weight) * 100.0 : 0.0;
    if (mainGoal == 'Bajar Grasa') {
      if (rate <= 0.35 || pctPerWeek <= 0.45) {
        return GoalIntensityAssessment(
          level: GoalIntensityLevel.gentle,
          label: 'Ritmo suave',
          detail:
              '${pctPerWeek.toStringAsFixed(1)}% de tu peso/sem · máxima adherencia y protección muscular.',
          weeklyRateKg: rate,
          dailyDeltaKcal: delta,
        );
      }
      if (rate <= 0.65 && pctPerWeek <= 0.9) {
        return GoalIntensityAssessment(
          level: GoalIntensityLevel.optimal,
          label: 'Óptimo recomendado',
          detail:
              '${pctPerWeek.toStringAsFixed(1)}% de tu peso/sem · pérdida constante con buena energía.',
          weeklyRateKg: rate,
          dailyDeltaKcal: delta,
        );
      }
      if (rate <= 0.85 && pctPerWeek <= 1.15) {
        return GoalIntensityAssessment(
          level: GoalIntensityLevel.demanding,
          label: 'Exigente',
          detail:
              '${pctPerWeek.toStringAsFixed(1)}% de tu peso/sem · cuida proteína, sueño y pasos.',
          weeklyRateKg: rate,
          dailyDeltaKcal: delta,
        );
      }
      return GoalIntensityAssessment(
        level: GoalIntensityLevel.aggressive,
        label: 'Muy agresivo · límite seguro',
        detail:
            'Topeado para proteger tu metabolismo, rendimiento y masa magra.',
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
