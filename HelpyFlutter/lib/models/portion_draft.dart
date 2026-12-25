import 'food_log.dart';
import 'food_result.dart';

typedef Nutrition = ({
  double calories,
  double protein,
  double carbs,
  double fat,
});

/// Cantidad que la persona va a registrar.
///
/// Los gramos son el dato y las calorías salen siempre de ellos: un alimento
/// suelto usa sus valores por 100 g y un plato suma sus ingredientes. Solo lo
/// publicado por porción, sin peso conocido, se multiplica tal cual.
class PortionDraft {
  factory PortionDraft(FoodResult food, {FoodResult? catalogFood}) {
    // "2 huevos" llega como un plato de un solo ingrediente: es un alimento.
    if (food.ingredients case [
      final only,
    ] when food.id == null || food.id == only.foodId) {
      return PortionDraft.weighed(
        only,
        name: food.name,
        catalogFood: catalogFood,
        brand: food.brand,
      );
    }
    final draft = PortionDraft._(food, resolveCoherentUnits(food));
    if (food.ingredients.isNotEmpty) {
      draft._openRecipe(count: food.detectedCount ?? 1);
    }
    return draft;
  }

  /// Alimento suelto del que ya se conocen los gramos.
  factory PortionDraft.weighed(
    FoodIngredient item, {
    String? name,
    String? brand,
    FoodResult? catalogFood,
  }) {
    final food = FoodResult(
      id: item.foodId,
      name: name ?? item.name,
      brand: brand,
      group: catalogFood?.group,
      portions: catalogFood?.portions ?? const {},
      serving: catalogFood?.serving == '100 ml' ? '100 ml' : '100 g',
      calories: item.caloriesPer100g,
      protein: item.proteinPer100g,
      carbs: item.carbsPer100g,
      fat: item.fatPer100g,
    );
    return PortionDraft._(food, resolveCoherentUnits(food))
      ..needsConfirmation = item.needsConfirmation
      ..setGrams(item.grams);
  }

  /// Registro del diario, listo para cambiar su cantidad.
  ///
  /// [resolve] busca en el catálogo por identificador o por nombre exacto.
  factory PortionDraft.fromLog(
    FoodLog log, {
    FoodResult? Function(String? id, String name)? resolve,
  }) {
    if (log.ingredients case [final only]) {
      return PortionDraft.weighed(
        only,
        name: log.name,
        catalogFood: resolve?.call(only.foodId, only.name),
      );
    }
    if (log.ingredients.isEmpty) {
      // Registros antiguos sin gramos: se deducen de sus calorías.
      final known = resolve?.call(null, log.name);
      if (known != null && known.isPerWeight && known.calories > 0) {
        final grams = log.calories / known.calories * 100;
        if (grams >= 1 && grams <= 3000) {
          return PortionDraft.weighed(
            known.asIngredient(grams),
            name: log.name,
            catalogFood: known,
          );
        }
      }
    }
    return PortionDraft(
      FoodResult(
        name: log.name,
        calories: log.calories.toDouble(),
        protein: log.protein.toDouble(),
        carbs: log.carbs.toDouble(),
        fat: log.fat.toDouble(),
        ingredients: log.ingredients,
      ),
    );
  }

  /// Receta vacía a la que se le añaden ingredientes.
  factory PortionDraft.recipe() => PortionDraft._(
    const FoodResult(name: '', calories: 0, protein: 0, carbs: 0, fat: 0),
    const [_portionUnit],
  ).._openRecipe();

  PortionDraft._(this.food, this.units) : unit = units.first {
    if (!food.isPerWeight && food.ingredients.isEmpty) {
      units = const [_portionUnit];
      unit = _portionUnit;
    }
  }

  static const _portionUnit = FoodServingUnit(
    id: 'porcion',
    label: 'Porción',
    grams: 0,
    step: .5,
  );
  static const _gramUnit = FoodServingUnit(
    id: 'g',
    label: 'Gramos',
    grams: 1,
    step: 25,
    isWeight: true,
  );

  /// Peso supuesto de una porción publicada sin gramos.
  static const unknownPortionGrams = 250.0;
  static const maxGrams = 5000.0;

  final FoodResult food;
  List<FoodServingUnit> units;
  FoodServingUnit unit;
  double amount = 1;
  bool needsConfirmation = false;

  final List<FoodIngredient> _items = [];
  bool _isRecipe = false;

  /// Ingredientes con sus gramos actuales; vacío en un alimento suelto.
  List<FoodIngredient> get items => List.unmodifiable(_items);
  bool get isRecipe => _isRecipe;

  /// Sin peso conocido solo se puede contar en porciones.
  bool get hasGrams => _isRecipe || food.isPerWeight;

  bool get isLiquid => food.serving == '100 ml' || units.last.id == 'ml';
  String get weightLabel => isLiquid ? 'ml' : 'g';

  double get grams => _isRecipe
      ? _items.fold(0, (sum, item) => sum + item.grams)
      : food.isPerWeight
      ? amount * unit.grams
      : 0;

  /// Gramos de una unidad de la medida elegida.
  double get gramsPerUnit =>
      unit.isWeight ? 1 : (_isRecipe ? grams / amount : unit.grams);

  double get minAmount => unit.isWeight ? 1 : .1;
  double get maxAmount {
    if (unit.isWeight) return maxGrams;
    final each = gramsPerUnit;
    return each > 0 ? (maxGrams / each).clamp(1, 100).floorToDouble() : 20;
  }

  Nutrition get nutrition {
    if (_isRecipe) {
      double sum(double Function(FoodIngredient i) value) =>
          _items.fold(0, (total, item) => total + value(item));
      return (
        calories: sum((i) => i.caloriesFor(i.grams)),
        protein: sum((i) => i.proteinFor(i.grams)),
        carbs: sum((i) => i.carbsFor(i.grams)),
        fat: sum((i) => i.fatFor(i.grams)),
      );
    }
    final factor = food.isPerWeight ? grams / 100 : amount;
    return (
      calories: food.calories * factor,
      protein: food.protein * factor,
      carbs: food.carbs * factor,
      fat: food.fat * factor,
    );
  }

  /// Lo que se guarda junto al registro para poder editarlo con gramos reales.
  List<FoodIngredient> get savedIngredients => _isRecipe
      ? items
      : food.isPerWeight
      ? [_asIngredient(food.name)]
      : const [];

  bool isValidAmount(double? value) =>
      value != null &&
      value.isFinite &&
      value >= minAmount &&
      value <= maxAmount;

  void setAmount(double value) {
    if (!isValidAmount(value)) return;
    if (_isRecipe && amount > 0) _scale(value / amount);
    amount = value;
  }

  /// Sube o baja al siguiente múltiplo del paso de la medida.
  void step(int direction) {
    final by = unit.step;
    final next = direction > 0
        ? ((amount / by + 1e-6).floor() + 1) * by
        : ((amount / by - 1e-6).ceil() - 1) * by;
    setAmount(next > 0 ? next.clamp(minAmount, maxAmount) : amount / 2);
  }

  bool get canStepDown => amount > (unit.isWeight ? 1 : .25);
  bool get canStepUp => amount < maxAmount;

  void selectUnit(FoodServingUnit next) {
    if (next.id == unit.id) return;
    final before = grams;
    unit = next;
    if (next.isWeight) {
      amount = _tidy(before.clamp(1, maxGrams).toDouble());
    } else if (_isRecipe) {
      amount = _servings;
    } else {
      amount = 1;
    }
  }

  /// Fija los gramos y elige la medida casera que los exprese sin decimales
  /// raros; si ninguna encaja, los deja en gramos.
  void setGrams(double value) {
    for (final option in units) {
      if (option.isWeight || option.grams <= 0) continue;
      final count = value / option.grams;
      final quarters = (count * 4).roundToDouble();
      if (quarters >= 1 && count <= 12 && (count * 4 - quarters).abs() < .03) {
        unit = option;
        amount = quarters / 4;
        return;
      }
    }
    unit = units.last;
    amount = _tidy(value);
  }

  void addIngredient(FoodIngredient item) {
    if (!_isRecipe) {
      final base = food.isPerWeight
          ? _asIngredient(food.name)
          : FoodIngredient(
              name: food.name,
              grams: unknownPortionGrams * amount,
              caloriesPer100g: food.calories * 100 / unknownPortionGrams,
              proteinPer100g: food.protein * 100 / unknownPortionGrams,
              carbsPer100g: food.carbs * 100 / unknownPortionGrams,
              fatPer100g: food.fat * 100 / unknownPortionGrams,
              needsConfirmation: true,
            );
      _items.add(base);
      amount = 1;
      _openRecipe();
    }
    final same = item.foodId == null
        ? -1
        : _items.indexWhere((other) => other.foodId == item.foodId);
    if (same < 0) {
      _items.add(item);
    } else {
      _items[same] = _items[same].withGrams(_items[same].grams + item.grams);
    }
    _afterItemsChange();
  }

  void setIngredientGrams(int index, double value) {
    _items[index] = _items[index].confirmed(value);
    _afterItemsChange();
  }

  void replaceIngredient(int index, FoodIngredient item) {
    _items[index] = item;
    _afterItemsChange();
  }

  FoodIngredient removeIngredient(int index) {
    final removed = _items.removeAt(index);
    _afterItemsChange();
    return removed;
  }

  void insertIngredient(int index, FoodIngredient item) {
    _items.insert(index.clamp(0, _items.length), item);
    _afterItemsChange();
  }

  double _servings = 1;

  void _openRecipe({int count = 1}) {
    _isRecipe = true;
    if (_items.isEmpty) _items.addAll(food.ingredients);
    final liquid = units.last.id == 'ml';
    final label = switch (food.detectedUnit) {
      'unidad' || 'pieza' => 'Unidad',
      'rebanada' => 'Rebanada',
      'plato' => 'Plato',
      'vaso' => 'Vaso',
      'taza' => 'Taza',
      _ when liquid =>
        unit.isWeight || unit.id == 'porcion' ? 'Vaso' : unit.label,
      _ => 'Porción',
    };
    units = [
      FoodServingUnit(
        id: food.detectedUnit ?? (liquid ? 'vaso' : 'porcion'),
        label: label,
        grams: 0,
        step: label == 'Unidad' || label == 'Rebanada' ? 1 : .5,
      ),
      liquid ? units.last : _gramUnit,
    ];
    unit = units.first;
    amount = _servings = count.toDouble();
  }

  void _scale(double factor) {
    for (var i = 0; i < _items.length; i++) {
      _items[i] = _items[i].withGrams(_items[i].grams * factor);
    }
    _servings *= factor;
  }

  /// Al cambiar un ingrediente la porción sigue siendo la misma y pesa distinto.
  void _afterItemsChange() {
    if (unit.isWeight) amount = _tidy(grams.clamp(1, maxGrams).toDouble());
  }

  FoodIngredient _asIngredient(String name) => FoodIngredient(
    foodId: food.id,
    name: name,
    grams: grams,
    caloriesPer100g: food.calories,
    proteinPer100g: food.protein,
    carbsPer100g: food.carbs,
    fatPer100g: food.fat,
    needsConfirmation: needsConfirmation,
  );

  static double _tidy(double value) => (value * 10).roundToDouble() / 10;
}

/// "Unidad" con 2 → "Unidades".
String pluralUnit(String label) {
  final l = label.trim();
  if (l == 'ml' || l.endsWith('s')) return l;
  if (l.endsWith('ón')) return '${l.substring(0, l.length - 2)}ones';
  return RegExp('[aeiouáéíóú]\$').hasMatch(l) ? '${l}s' : '${l}es';
}

/// Cantidad sin ceros sobrantes: 1.5, 200, 0.25.
String formatAmount(double value) =>
    value.toStringAsFixed(2).replaceFirst(RegExp(r'\.?0+$'), '');
