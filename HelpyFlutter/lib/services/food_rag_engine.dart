import '../models/food_log.dart';
import '../models/food_result.dart';
import '../models/portion_draft.dart';
import 'dish_book.dart';
import 'food_search_service.dart';
import 'food_text_parser.dart';

typedef CatalogEntry = ({FoodResult food, List<String> aliases});

/// Motor de comidas sin conexión: entiende descripciones en español y las
/// calcula solo con alimentos y platos del catálogo verificado de Helpy.
class FoodRagEngine {
  FoodRagEngine._({Future<Map<String, CatalogEntry>> Function()? loadCatalog})
    : _loadCatalog = loadCatalog ?? FoodSearchService.loadCatalog;

  static final FoodRagEngine instance = FoodRagEngine._();

  factory FoodRagEngine.forTest(
    Future<Map<String, CatalogEntry>> Function() loadCatalog,
  ) => FoodRagEngine._(loadCatalog: loadCatalog);

  final Future<Map<String, CatalogEntry>> Function() _loadCatalog;

  static const _dishPrefix = 'dish:';

  /// Su receta es un cuarto de pollo: medio pollo son dos porciones.
  static const _rotisserie = 'pollo_a_la_brasa';

  static ({
    Map<String, CatalogEntry> catalog,
    int dishCount,
    FoodVocabulary vocabulary,
    Map<String, DishTemplate> dishes,
  })?
  _index;

  /// Vocabulario de alimentos y platos; se arma una vez por catálogo.
  static ({FoodVocabulary vocabulary, Map<String, DishTemplate> dishes})
  _indexFor(Map<String, CatalogEntry> catalog) {
    final current = _index;
    if (current != null &&
        identical(current.catalog, catalog) &&
        current.dishCount == DishBook.dishes.length) {
      return (vocabulary: current.vocabulary, dishes: current.dishes);
    }
    final dishes = {
      for (final dish in DishBook.dishes)
        if (dish.ingredients.keys.any(catalog.containsKey))
          '$_dishPrefix${dish.id}': dish,
    };
    final vocabulary = FoodVocabulary([
      for (final item in catalog.entries)
        if (item.value.food.sameAs == null)
          (id: item.key, names: [item.value.food.name, ...item.value.aliases]),
      for (final dish in dishes.entries)
        (id: dish.key, names: [dish.value.name, ...dish.value.aliases]),
    ]);
    _index = (
      catalog: catalog,
      dishCount: DishBook.dishes.length,
      vocabulary: vocabulary,
      dishes: dishes,
    );
    return (vocabulary: vocabulary, dishes: dishes);
  }

  static String _roleFor(String? group) => switch (group) {
    'condimentos' || 'salsas' || 'grasas' => 'Condimento',
    'carnes' ||
    'aves' ||
    'pescados' ||
    'huevos' ||
    'proteínas vegetales' => 'Proteína',
    _ => 'Ingrediente',
  };

  static FoodIngredient _ingredient(
    String id,
    FoodResult food,
    double grams, {
    bool needsConfirmation = false,
  }) {
    // Las recetas publicadas solo dan energía por porción, no su peso.
    final per100 = food.serving == 'porción' ? 100 / _unknownPortion : 1.0;
    return FoodIngredient(
      foodId: id,
      name: food.name,
      grams: grams,
      caloriesPer100g: food.calories * per100,
      proteinPer100g: food.protein * per100,
      carbsPer100g: food.carbs * per100,
      fatPer100g: food.fat * per100,
      role: _roleFor(food.group),
      needsConfirmation: needsConfirmation || food.serving == 'porción',
    );
  }

  /// Peso supuesto de una porción publicada sin gramos.
  static const _unknownPortion = 250.0;

  static List<FoodIngredient> _dishIngredients(
    DishTemplate dish,
    Map<String, CatalogEntry> catalog, {
    double factor = 1,
    List<String> without = const [],
  }) => [
    for (final item in dish.ingredients.entries)
      if (catalog[item.key]?.food case final food?)
        if (!_isExcluded(food, without))
          _ingredient(item.key, food, item.value * factor),
  ];

  static bool _isExcluded(FoodResult food, List<String> without) =>
      without.isNotEmpty &&
      foodTokens(
        food.name,
      ).any((word) => without.any((out) => isTypoOf(out, word)));

  static FoodResult _compose(
    String name,
    List<FoodIngredient> ingredients, {
    String? id,
    String? group,
    List<String> unresolved = const [],
  }) {
    double sum(double Function(FoodIngredient i) value) =>
        ingredients.fold(0, (total, i) => total + value(i));
    return FoodResult(
      id: id,
      group: group,
      name: name,
      serving: 'porción',
      calories: sum((i) => i.caloriesFor(i.grams)).roundToDouble(),
      protein: sum((i) => i.proteinFor(i.grams)).roundToDouble(),
      carbs: sum((i) => i.carbsFor(i.grams)).roundToDouble(),
      fat: sum((i) => i.fatFor(i.grams)).roundToDouble(),
      source: 'Estimación Helpy',
      details: [
        for (final i in ingredients)
          '${i.name} · ${i.grams.round()} g · '
              '${i.caloriesFor(i.grams).round()} kcal',
      ].join('\n'),
      description: _describe([for (final i in ingredients) i.name]),
      ingredients: List.unmodifiable(ingredients),
      unresolved: unresolved,
    );
  }

  static String _describe(List<String> names) {
    if (names.length < 2) return 'Cantidad editable.';
    final listed = names.length <= 5
        ? '${names.sublist(0, names.length - 1).join(', ')} y ${names.last}'
        : '${names.take(4).join(', ')} y ${names.length - 4} más';
    return 'Lleva $listed. Ajusta cada ingrediente a lo que comiste.';
  }

  /// Platos con receta editable y, después, las recetas publicadas por porción.
  static List<CatalogEntry> catalogDishes(Map<String, CatalogEntry> catalog) {
    final seen = <String>{};
    final out = <CatalogEntry>[];
    for (final dish in _indexFor(catalog).dishes.entries) {
      final built = _compose(
        dish.value.name,
        _dishIngredients(dish.value, catalog),
        id: dish.key,
        group: dish.value.group,
      );
      if (built.calories > 0 &&
          seen.add(FoodSearchService.normalizeQuery(built.name))) {
        out.add((food: built, aliases: dish.value.aliases));
      }
    }
    for (final entry in catalog.values) {
      if (entry.food.serving == 'porción' &&
          entry.food.sameAs == null &&
          seen.add(FoodSearchService.normalizeQuery(entry.food.name))) {
        out.add(entry);
      }
    }
    return out;
  }

  /// Añade los ingredientes a un plato guardado sin ellos. Si el registro ya
  /// tenía sus calorías, ajusta las cantidades para que la suma sea la misma.
  static FoodResult hydrateDishIfComposite(
    FoodResult food,
    Map<String, CatalogEntry> catalog,
  ) {
    if (food.ingredients.isNotEmpty || catalog.isEmpty) return food;
    final index = _indexFor(catalog);
    final tokens = foodTokens(food.name.split('(').first);
    if (tokens.isEmpty) return food;
    var dish = index.dishes[food.id] ?? index.dishes[food.sameAs];
    if (dish == null) {
      final match = index.vocabulary.matchAt(tokens, 0);
      if (match == null || !match.exact || match.length != tokens.length) {
        return food;
      }
      dish = index.dishes[match.id];
    }
    if (dish == null) return food;
    var built = _compose(dish.name, _dishIngredients(dish, catalog));
    if (built.calories <= 0) return food;
    final perWeight = food.serving == '100 g' || food.serving == '100 ml';
    if (!perWeight && food.calories > 0) {
      final factor = food.calories / built.calories;
      if (factor < 0.3 || factor > 3) return food;
      built = _compose(
        dish.name,
        _dishIngredients(dish, catalog, factor: factor),
      );
    }
    return FoodResult(
      id: '$_dishPrefix${dish.id}',
      group: dish.group,
      name: food.name,
      brand: food.brand,
      source: food.source,
      imageUrl: food.imageUrl,
      serving: 'porción',
      description: food.description ?? built.description,
      details: food.details ?? built.details,
      calories: built.calories,
      protein: built.protein,
      carbs: built.carbs,
      fat: built.fat,
      ingredients: built.ingredients,
    );
  }

  static FoodResult? _catalogFood(String? id, String name) {
    final catalog = FoodSearchService.catalogNow;
    return catalog?[idFor(id, name, catalog)]?.food;
  }

  /// Cantidad inicial para registrar un alimento, con su medida casera y, si es
  /// un plato conocido, con su receta.
  static PortionDraft draftFor(FoodResult food) {
    final catalog = FoodSearchService.catalogNow;
    if (catalog == null) return PortionDraft(food);
    final ready = hydrateDishIfComposite(food, catalog);
    if (ready.ingredients case [final only]) {
      return PortionDraft(
        ready,
        catalogFood: _catalogFood(only.foodId, only.name),
      );
    }
    if (ready.ingredients.isEmpty && !ready.isPerWeight && ready.id == null) {
      return PortionDraft.fromLog(
        FoodLog(
          name: food.name,
          calories: food.calories.round(),
          protein: food.protein.round(),
          carbs: food.carbs.round(),
          fat: food.fat.round(),
        ),
        resolve: _catalogFood,
      );
    }
    return PortionDraft(ready);
  }

  /// Lo mismo para algo ya registrado, con los gramos que tenía.
  static PortionDraft draftForLog(FoodLog log) => draftFor(
    FoodResult(
      name: log.name,
      serving: 'porción',
      calories: log.calories.toDouble(),
      protein: log.protein.toDouble(),
      carbs: log.carbs.toDouble(),
      fat: log.fat.toDouble(),
      ingredients: log.ingredients,
    ),
  );

  /// Calcula una foto a partir de los ingredientes y gramos que devolvió la IA.
  ///
  /// Las calorías salen siempre del catálogo. Un ingrediente desconocido se
  /// busca por nombre y, si no aparece, queda en [FoodResult.unresolved] sin
  /// anular el resto del plato.
  static FoodResult? composePhoto(
    Map<String, dynamic> data,
    Map<String, CatalogEntry> catalog, {
    String source = 'Estimación por foto',
  }) {
    final rawName = data['name'];
    final parts = data['ingredients'];
    if (rawName is! String || rawName.trim().isEmpty || parts is! List) {
      return null;
    }
    final name = rawName.trim();
    final ingredients = <FoodIngredient>[];
    final unresolved = <String>[];
    void addPart(Object? part, {double? confidence}) {
      if (part is! Map) return;
      final amount = part['grams'];
      final label = part['name'];
      if (amount is! num || !amount.isFinite || amount < 1 || amount > 2000) {
        return;
      }
      final grams = amount.toDouble();
      final sure = confidence ?? part['confidence'];
      final needsConfirmation = sure is! num || !(sure >= .75);
      final id = _knownId(part['id'], label, catalog);
      if (id == null) {
        final word = label is String && label.trim().isNotEmpty
            ? label.trim()
            : null;
        if (word != null) unresolved.add(word);
        return;
      }
      final dish = _indexFor(catalog).dishes[id];
      if (dish != null) {
        final total = dish.ingredients.values.fold<double>(0, (a, b) => a + b);
        ingredients.addAll([
          for (final item in _dishIngredients(
            dish,
            catalog,
            factor: grams / total,
          ))
            needsConfirmation ? item.toConfirm() : item,
        ]);
        return;
      }
      ingredients.add(
        _ingredient(
          id,
          catalog[id]!.food,
          grams,
          needsConfirmation: needsConfirmation,
        ),
      );
    }

    parts.take(12).forEach(addPart);
    final missing = data['unresolved'];
    if (missing is List) {
      for (final part in missing.take(12)) {
        addPart(part, confidence: 0);
      }
    }
    if (ingredients.isEmpty) return null;
    final merged = _merge(ingredients);
    if (merged.fold<double>(0, (sum, i) => sum + i.grams) > 5000) return null;

    const units = {
      'unidad': 'unidades',
      'rebanada': 'rebanadas',
      'porcion': 'porciones',
      'plato': 'platos',
      'vaso': 'vasos',
      'taza': 'tazas',
    };
    final rawCount = data['servingCount'];
    final count = rawCount is num && rawCount.isFinite
        ? rawCount.toInt().clamp(1, 12)
        : 1;
    final rawUnit = '${data['servingUnit'] ?? ''}'
        .toLowerCase()
        .replaceAll('ó', 'o')
        .trim();
    final unit = units.containsKey(rawUnit) ? rawUnit : 'porcion';
    double sum(double Function(FoodIngredient i) value) =>
        merged.fold(0, (total, i) => total + value(i));
    return FoodResult(
      name: name.length > 100 ? name.substring(0, 100) : name,
      serving: count > 1
          ? '$count ${units[unit]}'
          : (unit == 'porcion' ? 'porción estimada' : '1 $unit'),
      source: source,
      details: [
        for (final i in merged)
          '${i.name} · ${i.grams.round()} g · '
              '${i.caloriesFor(i.grams).round()} kcal'
              '${i.needsConfirmation ? ' (por confirmar)' : ''}',
      ].join('\n'),
      description:
          'Ajusta los gramos o quita lo que no comiste antes de guardar.',
      detectedCount: count,
      detectedUnit: unit,
      ingredients: List.unmodifiable(merged),
      unresolved: unresolved,
      calories: sum((i) => i.caloriesFor(i.grams)),
      protein: sum((i) => i.proteinFor(i.grams)),
      carbs: sum((i) => i.carbsFor(i.grams)),
      fat: sum((i) => i.fatFor(i.grams)),
    );
  }

  /// Alimento o plato visible que corresponde al identificador o al nombre.
  static String? _knownId(
    Object? id,
    Object? label,
    Map<String, CatalogEntry> catalog,
  ) {
    final food = catalog[id]?.food;
    if (food != null) {
      final target = food.sameAs;
      if (target == null) return id as String;
      if (catalog.containsKey(target)) return target;
      return _indexFor(catalog).dishes.containsKey(target)
          ? target
          : id as String;
    }
    if (label is! String) return null;
    final tokens = foodTokens(label);
    final match = tokens.isEmpty
        ? null
        : _indexFor(catalog).vocabulary.matchAt(tokens, 0);
    return match != null && match.length == tokens.length ? match.id : null;
  }

  /// Identificador visible del alimento o plato que se llama exactamente así.
  static String? idFor(
    String? id,
    String name,
    Map<String, CatalogEntry> catalog,
  ) => id != null && _indexFor(catalog).dishes.containsKey(id)
      ? id
      : _knownId(id, name, catalog);

  /// Lo primero que se reconoce en un nombre escrito ("Avena con plátano" es
  /// avena), para mostrar su foto.
  static String? leadingIdFor(String name, Map<String, CatalogEntry> catalog) {
    final tokens = foodTokens(name);
    final vocabulary = _indexFor(catalog).vocabulary;
    for (var i = 0; i < tokens.length && i < 3; i++) {
      final match = vocabulary.exactAt(tokens, i);
      if (match != null) return match.id;
    }
    return null;
  }

  Future<List<FoodResult>> suggestDishes([String query = '']) async {
    final dishes = catalogDishes(await _loadCatalog());
    if (query.trim().isEmpty) return [for (final d in dishes) d.food];
    return FoodSearchService.localSearch(query, dishes);
  }

  /// Calcula una descripción como "2 huevos con media palta y café sin azúcar".
  ///
  /// Devuelve `null` si no reconoce ningún alimento; las palabras que no
  /// entiende quedan en [FoodResult.unresolved].
  Future<FoodResult?> analyzePrompt(String prompt) async {
    if (prompt.trim().length < 2) return null;
    final catalog = await _loadCatalog();
    final index = _indexFor(catalog);
    final meal = parseMealText(prompt, index.vocabulary);
    if (meal.foods.isEmpty) return null;

    if (meal.foods.length == 1) {
      final only = meal.foods.single;
      final food = catalog[only.id]?.food;
      if (food != null && food.serving == 'porción') {
        // Sin peso publicado no se puede calcular por gramos.
        if (only.isWeight) return null;
        if (only.quantity == null || only.quantity == 1) return food;
      }
    }

    final names = <String>[];
    final ingredients = <FoodIngredient>[];
    final listed = {for (final item in meal.foods) item.id};
    for (var i = 0; i < meal.foods.length; i++) {
      final item = meal.foods[i];
      final next = i + 1 < meal.foods.length ? meal.foods[i + 1].id : '';
      final dish =
          index.dishes[item.id] ??
          // "Medio pollo" es de pollería, no media pechuga.
          (item.id == 'chicken' && item.unit == null && (item.quantity ?? 1) < 1
              ? index.dishes['$_dishPrefix$_rotisserie']
              : null);
      if (dish != null) {
        final counted = _countedMain(dish, catalog, item);
        final factor = counted == null ? _dishFactor(dish, item) : 1.0;
        names.add(_named(dish.name, item, factor));
        ingredients.addAll([
          for (final part in _dishIngredients(
            dish,
            catalog,
            factor: factor,
            without: item.without,
          ))
            // Si también se escribió aparte, vale esa cantidad.
            if (!listed.contains(part.foodId))
              counted != null && part.foodId == dish.ingredients.keys.first
                  ? part.withGrams(counted)
                  : part,
        ]);
        continue;
      }
      final food = catalog[item.id]!.food;
      final prepared = item.head == null
          ? null
          : _prepare(item, food, catalog, withMilk: next.startsWith('milk'));
      if (prepared != null) {
        names.add(prepared.name);
        ingredients.addAll(prepared.ingredients);
        continue;
      }
      final grams = gramsFor(food, item);
      names.add(food.name.split(' (').first);
      ingredients.add(
        _ingredient(item.id, food, grams, needsConfirmation: !item.exact),
      );
      final oil = catalog['aceite_vegetal']?.food;
      if (item.fried && oil != null && !food.name.contains('frit')) {
        ingredients.add(_ingredient('aceite_vegetal', oil, grams * 0.08));
      }
    }
    if (ingredients.isEmpty) return null;

    final only = meal.foods.length == 1 ? meal.foods.single.id : null;
    return _compose(
      _mealName(names),
      _merge(ingredients),
      id: only,
      group: catalog[only]?.food.group ?? index.dishes[only]?.group,
      unresolved: meal.unresolved,
    );
  }

  /// Une el mismo alimento cuando aparece en dos partes de la comida.
  static List<FoodIngredient> _merge(List<FoodIngredient> parts) {
    final out = <String, FoodIngredient>{};
    for (final part in parts) {
      final key = part.foodId ?? part.name;
      final before = out[key];
      out[key] = before?.withGrams(before.grams + part.grams) ?? part;
    }
    return out.values.toList();
  }

  /// "3 alitas con papas" cuenta alitas, no platos: gramos del ingrediente
  /// principal cuando es una pieza (carne, ave, huevo, hamburguesa…).
  static double? _countedMain(
    DishTemplate dish,
    Map<String, CatalogEntry> catalog,
    ParsedFood item,
  ) {
    final quantity = item.quantity;
    if (quantity == null || quantity < 1) return null;
    if (item.unit != null && item.unit != 'unidad' && item.unit != 'pieza') {
      return null;
    }
    final main = catalog[dish.ingredients.keys.first]?.food;
    if (main == null ||
        _roleFor(main.group) != 'Proteína' && main.group != 'platos') {
      return null;
    }
    if (foodTokens(main.name).first != foodTokens(dish.name).first) return null;
    final each = main.portions['unidad'] ?? main.portions['pieza'];
    return each == null ? null : each * quantity * item.size;
  }

  static String _mealName(List<String> names) {
    if (names.length == 1) return names.first;
    String lower(String name) => '${name[0].toLowerCase()}${name.substring(1)}';
    if (names.length == 2) {
      final joiner = names.any((name) => name.contains(' con ')) ? 'y' : 'con';
      return '${names[0]} $joiner ${lower(names[1])}';
    }
    if (names.length == 3) {
      return '${names[0]}, ${lower(names[1])} y ${lower(names[2])}';
    }
    return '${names[0]}, ${lower(names[1])} y ${names.length - 2} más';
  }

  static String _named(String name, ParsedFood item, double factor) {
    if (item.isWeight || factor == 1) return name;
    if (factor == 0.5) return '$name, media porción';
    return factor == factor.roundToDouble() ? '$name x${factor.round()}' : name;
  }

  static double _dishFactor(DishTemplate dish, ParsedFood item) {
    final quantity = item.quantity ?? 1;
    final total = dish.ingredients.values.fold<double>(0, (a, b) => a + b);
    final grams = switch (item.unit) {
      'g' || 'ml' => 1.0,
      'taza' => 240.0,
      'cucharada' => 15.0,
      'cucharadita' => 5.0,
      _ => null,
    };
    final double factor;
    if (grams != null) {
      factor = quantity * grams / total;
    } else if (item.whole || (quantity < 1 && item.unit == null)) {
      factor = dish.id == _rotisserie ? quantity * 4 : quantity;
    } else {
      factor = quantity;
    }
    return (factor * item.size).clamp(0.05, 20);
  }

  /// Gramos (o ml) que representa la cantidad escrita para [food].
  static double gramsFor(FoodResult food, ParsedFood item) {
    final portions = food.serving == 'porción'
        ? const {'porción': _unknownPortion}
        : food.portions;
    final fallback = portions.isEmpty ? 100.0 : portions.values.first;
    final quantity = item.quantity;
    if (quantity == null) return fallback * item.size;
    if (item.isWeight) return quantity.clamp(0.1, 10000);

    double? first(List<String> keys) {
      for (final key in keys) {
        final grams = portions[key];
        if (grams != null) return grams;
      }
      return null;
    }

    final liquid = food.serving == '100 ml';
    final grams = switch (item.unit) {
      null || 'unidad' =>
        first(const [
              'unidad',
              'pieza',
              'tajada',
              'rebanada',
              'filete',
              'barra',
              'tableta',
              'lata',
              'copa',
              'vaso',
              'taza',
              'botella',
            ]) ??
            fallback,
      'pieza' =>
        first(const ['pieza', 'unidad', 'trozo', 'filete']) ?? fallback,
      'tajada' || 'rodaja' =>
        first(const ['tajada', 'rebanada', 'rodaja', 'lonja', 'trozo']) ??
            (fallback > 60 ? 30 : fallback),
      'trozo' =>
        first(const ['trozo', 'pieza', 'tajada', 'porción']) ?? fallback,
      'plato' =>
        first(const ['plato', 'porción']) ??
            (portions['taza'] == null ? fallback : portions['taza']! * 1.25),
      'taza' => portions['taza'] ?? (liquid ? 240.0 : 150.0),
      'vaso' => portions['vaso'] ?? (liquid ? 250.0 : portions['taza'] ?? 200),
      'copa' => portions['copa'] ?? 150.0,
      'shot' => portions['shot'] ?? 44.0,
      'lata' => portions['lata'] ?? (liquid ? 355.0 : fallback),
      'botella' => portions['botella'] ?? (liquid ? 500.0 : fallback),
      'caja' => portions['caja'] ?? (liquid ? 200.0 : fallback),
      'cucharada' => portions['cucharada'] ?? 15.0,
      'cucharadita' =>
        portions['cucharadita'] ?? (portions['cucharada'] ?? 15) / 3,
      'puñado' => portions['puñado'] ?? 30.0,
      'scoop' => portions['scoop'] ?? 30.0,
      'bola' => first(const ['bola', 'unidad']) ?? 60.0,
      'bolsa' ||
      'paquete' ||
      'sobre' => first(const ['bolsa', 'paquete', 'sobre']) ?? fallback,
      'barra' || 'tableta' => first(const ['barra', 'tableta']) ?? fallback,
      final unit => portions[unit] ?? fallback,
    };
    return (grams * quantity * item.size).clamp(0.1, 10000);
  }

  /// Preparaciones genéricas de un alimento: jugo, batido, sándwich, puré…
  static ({String name, List<FoodIngredient> ingredients})? _prepare(
    ParsedFood item,
    FoodResult food,
    Map<String, CatalogEntry> catalog, {
    required bool withMilk,
  }) {
    final isProduce = food.group == 'frutas' || food.group == 'verduras';
    final (title, main, extras) = switch (item.head) {
      'jugo' || 'refresco' when isProduce => (
        item.head == 'jugo' ? 'Jugo de' : 'Refresco de',
        140.0,
        {if (!withMilk) 'agua': 120.0, 'sugar': 10.0},
      ),
      'batido' || 'licuado' || 'smoothie' when isProduce => (
        'Batido de',
        120.0,
        {if (!withMilk) 'milk_whole': 200.0, 'sugar': 5.0},
      ),
      'sandwich' => ('Sándwich de', 60.0, {'pan_blanco': 56.0}),
      'tortilla' || 'omelette' when food.group != 'cereales' => (
        'Tortilla de',
        50.0,
        {'egg_scrambled': 110.0, 'aceite_vegetal': 5.0},
      ),
      'guiso' || 'estofado' || 'saltado' => (
        item.head == 'saltado' ? 'Saltado de' : 'Guiso de',
        160.0,
        {'onion': 40.0, 'tomato': 40.0, 'aceite_vegetal': 10.0},
      ),
      'pure' => ('Puré de', 200.0, {'milk_whole': 30.0, 'butter': 5.0}),
      _ => ('', 0.0, const <String, double>{}),
    };
    if (main == 0) return null;
    final total = extras.values.fold(main, (sum, grams) => sum + grams);
    final quantity = item.quantity ?? 1;
    final factor = (item.isWeight ? quantity / total : quantity) * item.size;
    return (
      name: '$title ${food.name.split(' (').first.toLowerCase()}',
      ingredients: [
        _ingredient(item.id, food, main * factor),
        for (final extra in extras.entries)
          if (catalog[extra.key]?.food case final added?)
            if (!_isExcluded(added, item.without))
              _ingredient(extra.key, added, extra.value * factor),
      ],
    );
  }
}
