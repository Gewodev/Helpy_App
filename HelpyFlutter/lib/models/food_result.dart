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

  Map<String, Object?> toJson() => {
    'name': name,
    'grams': grams,
    'kcal100': caloriesPer100g,
    'p100': proteinPer100g,
    'c100': carbsPer100g,
    'f100': fatPer100g,
    'role': role,
    'confirm': needsConfirmation,
  };

  static FoodIngredient? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final name = raw['name'];
    final grams = raw['grams'];
    final kcal = raw['kcal100'];
    final p = raw['p100'];
    final c = raw['c100'];
    final f = raw['f100'];
    if (name is! String ||
        name.trim().isEmpty ||
        grams is! num ||
        kcal is! num ||
        p is! num ||
        c is! num ||
        f is! num) {
      return null;
    }
    return FoodIngredient(
      name: name.trim(),
      grams: grams.toDouble().clamp(0.1, 10000),
      caloriesPer100g: kcal.toDouble().clamp(0, 1000),
      proteinPer100g: p.toDouble().clamp(0, 100),
      carbsPer100g: c.toDouble().clamp(0, 100),
      fatPer100g: f.toDouble().clamp(0, 100),
      role: raw['role'] is String ? raw['role'] as String : 'Ingrediente',
      needsConfirmation: raw['confirm'] == true,
    );
  }
}

/// Coherent serving unit for a specific food (e.g. unidad for eggs/fruit, vaso for juices, porción/g for rice).
class FoodServingUnit {
  const FoodServingUnit({
    required this.id,
    required this.label,
    required this.grams,
    this.step = 1.0,
    this.isWeight = false,
  });

  final String id;
  final String label;
  final double grams;
  final double step;
  final bool isWeight;
}

/// Returns the deterministic Open Food Facts front thumbnail URL for EAN-8/12/13 codes.
String? openFoodFactsImageUrl(String? rawBarcode) {
  final digits = (rawBarcode ?? '').replaceAll(RegExp(r'\D+'), '');
  if (!RegExp(r'^\d{8,14}$').hasMatch(digits)) return null;
  final padded = digits.length == 13 ? digits : digits.padLeft(13, '0');
  if (padded.length != 13) return null;
  return 'https://images.openfoodfacts.org/images/products/'
      '${padded.substring(0, 3)}/${padded.substring(3, 6)}/'
      '${padded.substring(6, 9)}/${padded.substring(9)}/front_es.400.jpg';
}

class FoodResult {
  final String name;
  final String? brand;
  final String? serving;
  final String? source;
  final String? details;
  final String? description;
  final String? imageUrl;
  final bool isCustom;
  final int? detectedCount;
  final String? detectedUnit;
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
    this.imageUrl,
    this.isCustom = false,
    this.detectedCount,
    this.detectedUnit,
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

String _unitNorm(String raw) => raw
    .toLowerCase()
    .replaceAll('á', 'a')
    .replaceAll('é', 'e')
    .replaceAll('í', 'i')
    .replaceAll('ó', 'o')
    .replaceAll('ú', 'u')
    .replaceAll('ñ', 'n');

/// Resolves coherent measurement units per food item:
/// - Eggs, bread, whole fruits, crackers, chicken pieces -> `unidad` + `gramos`
/// - Juices, milk, beverages, yogurts (liquid) -> `vaso (250 ml)` + `ml`
/// - Oils, butter, honey, sugar -> `cucharada` + `gramos`
/// - Rice, oats, quinoa, stews, compound dishes -> `porción` + `gramos` (NEVER `unidad`)
List<FoodServingUnit> resolveCoherentUnits(FoodResult? food) {
  if (food == null) {
    return const [
      FoodServingUnit(id: 'porcion', label: 'Porción', grams: 100, step: 0.5),
      FoodServingUnit(
        id: 'g',
        label: 'Gramos',
        grams: 1,
        step: 25,
        isWeight: true,
      ),
    ];
  }
  final n = _unitNorm('${food.name} ${food.brand ?? ''}');
  final isLiquid =
      food.serving == '100 ml' ||
      RegExp(
        r'\b(jugo|batido|licuado|leche|agua|gaseosa|nectar|refresco|chicha|emoliente|te|cafe|infusion|bebida|avena bebe|yogurt bebible)\b',
      ).hasMatch(n);
  if (isLiquid && food.ingredients.isEmpty) {
    return const [
      FoodServingUnit(
        id: 'vaso',
        label: 'Vaso (250 ml)',
        grams: 250,
        step: 0.5,
      ),
      FoodServingUnit(
        id: 'taza',
        label: 'Taza (200 ml)',
        grams: 200,
        step: 0.5,
      ),
      FoodServingUnit(
        id: 'ml',
        label: 'ml',
        grams: 1,
        step: 50,
        isWeight: true,
      ),
    ];
  }
  if (isLiquid && food.ingredients.isNotEmpty) {
    final sum = food.ingredients.fold<double>(0, (s, i) => s + i.grams);
    return [
      FoodServingUnit(
        id: 'vaso',
        label: 'Vaso',
        grams: sum > 0 ? sum : 280,
        step: 0.5,
      ),
      const FoodServingUnit(
        id: 'ml',
        label: 'ml',
        grams: 1,
        step: 50,
        isWeight: true,
      ),
    ];
  }

  // Compound dishes / grains / legumes / stews -> ALWAYS porción + gramos (never unidad!)
  final isGrainOrStew =
      food.ingredients.isNotEmpty ||
      RegExp(
        r'\b(arroz|quinua|quinoa|avena|lenteja|frejol|frijol|garbanzo|pallares|menestra|sopa|caldo|pure|guiso|seco|lomo saltado|pachamanca|ceviche|chaufa|tallarin|fideo|pasta|cereal|granola|ensalada)\b',
      ).hasMatch(n);
  if (isGrainOrStew) {
    final sum = food.ingredients.fold<double>(0, (s, i) => s + i.grams);
    final refG = sum > 0 ? sum : 180.0;
    return [
      FoodServingUnit(id: 'porcion', label: 'Porción', grams: refG, step: 0.5),
      const FoodServingUnit(
        id: 'g',
        label: 'Gramos',
        grams: 1,
        step: 25,
        isWeight: true,
      ),
    ];
  }

  // Spoon-based fats/sweeteners
  if (RegExp(
    r'\b(aceite|mantequilla|margarina|miel|azucar|mermelada|manjar|mayonesa|crema de mani|mantequilla de mani)\b',
  ).hasMatch(n)) {
    return const [
      FoodServingUnit(id: 'cda', label: 'Cucharada', grams: 15, step: 1),
      FoodServingUnit(
        id: 'g',
        label: 'Gramos',
        grams: 1,
        step: 5,
        isWeight: true,
      ),
    ];
  }

  // Discrete countable units (eggs, bread, fruit, crackers, bone-in chicken pieces, cookies)
  if (n.contains('huevo')) {
    return const [
      FoodServingUnit(id: 'unidad', label: 'Unidad', grams: 60, step: 1),
      FoodServingUnit(
        id: 'g',
        label: 'Gramos',
        grams: 1,
        step: 25,
        isWeight: true,
      ),
    ];
  }
  if (RegExp(r'\b(pierna|muslo|encuentro)\b').hasMatch(n) &&
      n.contains('pollo')) {
    return const [
      FoodServingUnit(id: 'unidad', label: 'Pieza', grams: 130, step: 1),
      FoodServingUnit(
        id: 'g',
        label: 'Gramos',
        grams: 1,
        step: 25,
        isWeight: true,
      ),
    ];
  }
  if (n.contains('ala') && n.contains('pollo')) {
    return const [
      FoodServingUnit(id: 'unidad', label: 'Pieza', grams: 60, step: 1),
      FoodServingUnit(
        id: 'g',
        label: 'Gramos',
        grams: 1,
        step: 20,
        isWeight: true,
      ),
    ];
  }
  if (RegExp(
    r'\b(pan|tostada|tamal|humita|empanada|galleta|soda|ritz|club social|wafer|oreo|sublime|alfajor)\b',
  ).hasMatch(n)) {
    return const [
      FoodServingUnit(id: 'unidad', label: 'Unidad', grams: 35, step: 1),
      FoodServingUnit(
        id: 'g',
        label: 'Gramos',
        grams: 1,
        step: 15,
        isWeight: true,
      ),
    ];
  }
  if (RegExp(
    r'\b(manzana|platano|banano|naranja|mandarina|pera|durazno|mango|kiwi|tuna|palta|aguacate|limon|papa|camote|choclo)\b',
  ).hasMatch(n)) {
    return const [
      FoodServingUnit(id: 'unidad', label: 'Unidad', grams: 120, step: 1),
      FoodServingUnit(
        id: 'g',
        label: 'Gramos',
        grams: 1,
        step: 25,
        isWeight: true,
      ),
    ];
  }

  return [
    FoodServingUnit(
      id: 'porcion',
      label: 'Porción',
      grams: food.serving == '100 g' ? 100 : 100,
      step: 0.5,
    ),
    const FoodServingUnit(
      id: 'g',
      label: 'Gramos',
      grams: 1,
      step: 25,
      isWeight: true,
    ),
  ];
}
