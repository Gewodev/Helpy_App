class FoodIngredient {
  const FoodIngredient({
    this.foodId,
    required this.name,
    required this.grams,
    required this.caloriesPer100g,
    required this.proteinPer100g,
    required this.carbsPer100g,
    required this.fatPer100g,
    this.role = 'Ingrediente',
    this.needsConfirmation = false,
  });

  /// Identificador del catálogo, cuando el ingrediente viene de él.
  final String? foodId;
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

  FoodIngredient withGrams(double value) => FoodIngredient(
    foodId: foodId,
    name: name,
    grams: value,
    caloriesPer100g: caloriesPer100g,
    proteinPer100g: proteinPer100g,
    carbsPer100g: carbsPer100g,
    fatPer100g: fatPer100g,
    role: role,
    needsConfirmation: needsConfirmation,
  );

  /// Cantidad revisada por la persona: ya no queda por confirmar.
  FoodIngredient confirmed(double value) => FoodIngredient(
    foodId: foodId,
    name: name,
    grams: value,
    caloriesPer100g: caloriesPer100g,
    proteinPer100g: proteinPer100g,
    carbsPer100g: carbsPer100g,
    fatPer100g: fatPer100g,
    role: role,
  );

  /// El mismo ingrediente marcado para que la persona lo revise.
  FoodIngredient toConfirm() => FoodIngredient(
    foodId: foodId,
    name: name,
    grams: grams,
    caloriesPer100g: caloriesPer100g,
    proteinPer100g: proteinPer100g,
    carbsPer100g: carbsPer100g,
    fatPer100g: fatPer100g,
    role: role,
    needsConfirmation: true,
  );

  Map<String, Object?> toJson() => {
    if (foodId != null) 'id': foodId,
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
      foodId: raw['id'] is String ? raw['id'] as String : null,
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

/// Placeholder kept for backward compatibility; OpenFoodFacts thumbnail paths
/// vary by language/revision so speculative `/front_es.400.jpg` URLs return 404.
/// Callers must use real `image_front_small_url` / `/product-image/:code` URLs.
String? openFoodFactsImageUrl(String? rawBarcode) => null;

class FoodResult {
  /// Identificador del catálogo (`rice`) o del plato (`dish:lomo_saltado`).
  final String? id;

  /// Grupo del catálogo: frutas, carnes, bebidas…
  final String? group;

  /// Medidas caseras en gramos (o ml), de la más habitual a la menos.
  final Map<String, double> portions;

  /// Alimento principal cuando esta fila es un repetido que no se muestra.
  final String? sameAs;

  /// Palabras de la descripción que no se pudieron identificar.
  final List<String> unresolved;
  final String name;
  final String? brand;
  final String? serving;
  final String? source;
  final String? details;
  final String? description;
  final String? barcode;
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
    this.id,
    this.group,
    this.portions = const {},
    this.sameAs,
    this.unresolved = const [],
    required this.name,
    this.brand,
    this.serving,
    this.source,
    this.details,
    this.description,
    this.barcode,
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

  /// Los valores nutricionales son por 100 g o 100 ml.
  bool get isPerWeight => serving == '100 g' || serving == '100 ml';

  FoodIngredient asIngredient(double grams, {String role = 'Ingrediente'}) =>
      FoodIngredient(
        foodId: id,
        name: name,
        grams: grams,
        caloriesPer100g: calories,
        proteinPer100g: protein,
        carbsPer100g: carbs,
        fatPer100g: fat,
        role: role,
      );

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

const _unitIds = {'cucharada': 'cda', 'cucharadita': 'cdta'};

FoodServingUnit _unitFromPortion(String key, double grams) => FoodServingUnit(
  id: _unitIds[key] ?? _unitNorm(key).replaceAll(' ', '_'),
  label: '${key[0].toUpperCase()}${key.substring(1)}',
  grams: grams,
  step: const {'taza', 'plato', 'porción', 'vaso', 'unidad'}.contains(key)
      ? 0.5
      : 1,
);

/// Medidas para registrar un alimento, con la casera más habitual primero y
/// los gramos (o ml) al final.
///
/// Los alimentos del catálogo traen sus propias medidas; el resto (productos
/// con código de barras, registros antiguos) usa medidas según su nombre.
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
  if (food.portions.isNotEmpty && food.ingredients.isEmpty) {
    final liquid = food.serving == '100 ml';
    final first = food.portions.values.first;
    return [
      for (final p in food.portions.entries) _unitFromPortion(p.key, p.value),
      FoodServingUnit(
        id: liquid ? 'ml' : 'g',
        label: liquid ? 'ml' : 'Gramos',
        grams: 1,
        step: first < 40 ? 5 : (liquid ? 50 : 25),
        isWeight: true,
      ),
    ];
  }
  final n = _unitNorm('${food.name} ${food.brand ?? ''}');
  // Solo es bebida si el nombre empieza por ella: "Arroz con leche" y "Café con
  // pan" se comen por porción.
  final isLiquid =
      food.serving == '100 ml' ||
      (food.group == 'bebidas' && food.ingredients.isNotEmpty) ||
      RegExp(
            r'^(jugo|batido|licuado|smoothie|leche|agua|gaseosa|nectar|refresco|limonada|chicha|emoliente|te|cafe|infusion|mate|bebida|avena bebe|yogurt bebible|yogur bebible)\b',
          ).hasMatch(n) &&
          !RegExp(
            r'\b(polvo|molido|condensada|instantaneo|pan|torta|galletas?|y)\b|,',
          ).hasMatch(n);
  if (isLiquid && food.ingredients.isEmpty) {
    return const [
      FoodServingUnit(id: 'vaso', label: 'Vaso', grams: 250, step: 0.5),
      FoodServingUnit(id: 'taza', label: 'Taza', grams: 200, step: 0.5),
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
    FoodServingUnit(id: 'porcion', label: 'Porción', grams: 100, step: 0.5),
    const FoodServingUnit(
      id: 'g',
      label: 'Gramos',
      grams: 1,
      step: 25,
      isWeight: true,
    ),
  ];
}
