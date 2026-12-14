import 'dart:math' as math;
import '../models/food_result.dart';
import 'food_search_service.dart';

typedef CatalogEntry = ({FoodResult food, List<String> aliases});
typedef _DishTemplate = ({
  String id,
  String name,
  List<String> aliases,
  List<({String foodId, double grams})> ingredients,
});

/// On-device grounded nutrition RAG & Spanish meal prompt parser.
/// Retrieves entries from Helpy's local USDA catalog using BM25 scoring so
/// multi-ingredient natural language meals compute verified totals offline.
class FoodRagEngine {
  FoodRagEngine._({Future<Map<String, CatalogEntry>> Function()? loadCatalog})
    : _loadCatalog = loadCatalog ?? FoodSearchService.loadCatalog;

  static final FoodRagEngine instance = FoodRagEngine._();

  factory FoodRagEngine.forTest(
    Future<Map<String, CatalogEntry>> Function() loadCatalog,
  ) => FoodRagEngine._(loadCatalog: loadCatalog);

  final Future<Map<String, CatalogEntry>> Function() _loadCatalog;

  static const _stopwords = <String>{
    'de',
    'del',
    'la',
    'el',
    'los',
    'las',
    'con',
    'y',
    'e',
    'o',
    'u',
    'en',
    'al',
    'para',
    'por',
    'a',
    'plato',
    'porcion',
    'comida',
  };

  static const _numberWords = <String, double>{
    'un': 1,
    'una': 1,
    'uno': 1,
    'medio': 0.5,
    'media': 0.5,
    'mitad': 0.5,
    'dos': 2,
    'tres': 3,
    'cuatro': 4,
    'cinco': 5,
    'seis': 6,
  };

  static const List<_DishTemplate> _compoundDishes = [
    (
      id: 'arroz_con_pollo',
      name: 'Arroz con pollo y palta',
      aliases: [
        'arroz con pollo',
        'pollo con arroz',
        'plato de arroz con pollo',
      ],
      ingredients: [
        (foodId: 'rice', grams: 160),
        (foodId: 'chicken', grams: 150),
        (foodId: 'avocado', grams: 50),
      ],
    ),
    (
      id: 'lomo_saltado',
      name: 'Lomo saltado casero',
      aliases: ['lomo saltado', 'carne con arroz y papa', 'res con verduras'],
      ingredients: [
        (foodId: 'beef_lean', grams: 150),
        (foodId: 'potato', grams: 130),
        (foodId: 'rice', grams: 140),
        (foodId: 'tomato', grams: 60),
        (foodId: 'onion', grams: 45),
        (foodId: 'olive_oil', grams: 10),
      ],
    ),
    (
      id: 'huevos_tostada',
      name: 'Huevos revueltos con pan integral',
      aliases: ['huevos revueltos', 'huevo con pan', 'desayuno de huevos'],
      ingredients: [
        (foodId: 'egg_scrambled', grams: 120),
        (foodId: 'whole_bread', grams: 60),
        (foodId: 'avocado', grams: 40),
      ],
    ),
    (
      id: 'avena_platano',
      name: 'Avena con plátano y maní',
      aliases: ['avena con platano', 'bowl de avena', 'porridge de avena'],
      ingredients: [
        (foodId: 'oats', grams: 55),
        (foodId: 'milk_skim', grams: 220),
        (foodId: 'banana', grams: 110),
        (foodId: 'peanut_butter', grams: 15),
      ],
    ),
    (
      id: 'pechuga_ensalada',
      name: 'Pechuga a la plancha con arroz y ensalada',
      aliases: [
        'pechuga con ensalada',
        'pollo con ensalada',
        'almuerzo fitness',
      ],
      ingredients: [
        (foodId: 'chicken', grams: 160),
        (foodId: 'brown_rice', grams: 150),
        (foodId: 'lettuce', grams: 70),
        (foodId: 'tomato', grams: 70),
        (foodId: 'olive_oil', grams: 8),
      ],
    ),
    (
      id: 'bowl_salmon',
      name: 'Bowl de salmón, arroz y palta',
      aliases: ['bowl de salmon', 'poke de salmon', 'salmon con arroz'],
      ingredients: [
        (foodId: 'salmon', grams: 140),
        (foodId: 'rice', grams: 150),
        (foodId: 'avocado', grams: 60),
        (foodId: 'cucumber', grams: 50),
      ],
    ),
    (
      id: 'pasta_carne',
      name: 'Pasta con salsa de tomate y carne',
      aliases: ['pasta bolonesa', 'fideos con carne', 'tallarines rojos'],
      ingredients: [
        (foodId: 'pasta', grams: 180),
        (foodId: 'ground_beef', grams: 120),
        (foodId: 'tomato_sauce', grams: 90),
      ],
    ),
    (
      id: 'yogur_fruta_avena',
      name: 'Yogur griego con fresas y avena',
      aliases: ['yogur con fruta', 'yogurt con avena', 'parfait'],
      ingredients: [
        (foodId: 'greek_yogurt', grams: 170),
        (foodId: 'strawberries', grams: 80),
        (foodId: 'oats', grams: 30),
        (foodId: 'honey', grams: 10),
      ],
    ),
    (
      id: 'tacos_pollo',
      name: 'Tacos de pollo con palta',
      aliases: ['tacos de pollo', 'fajitas de pollo', 'wraps de pollo'],
      ingredients: [
        (foodId: 'chicken', grams: 140),
        (foodId: 'corn_tortilla', grams: 90),
        (foodId: 'avocado', grams: 50),
        (foodId: 'tomato', grams: 50),
      ],
    ),
    (
      id: 'ceviche_pescado',
      name: 'Ceviche de pescado con camote y choclo',
      aliases: ['ceviche', 'cebiche de pescado'],
      ingredients: [
        (foodId: 'white_fish', grams: 170),
        (foodId: 'sweet_potato', grams: 100),
        (foodId: 'corn', grams: 70),
        (foodId: 'onion', grams: 40),
        (foodId: 'lemon_juice', grams: 35),
      ],
    ),
    (
      id: 'sandwich_pavo',
      name: 'Sándwich integral de pavo y queso',
      aliases: ['sandwich de pavo', 'pan con pavo', 'tostada de pavo'],
      ingredients: [
        (foodId: 'whole_bread', grams: 65),
        (foodId: 'turkey_breast', grams: 90),
        (foodId: 'fresh_cheese', grams: 35),
        (foodId: 'tomato', grams: 40),
      ],
    ),
    (
      id: 'batido_proteina',
      name: 'Batido de proteína con plátano y avena',
      aliases: ['batido de proteina', 'licuado de proteina', 'shake proteico'],
      ingredients: [
        (foodId: 'whey_protein', grams: 30),
        (foodId: 'banana', grams: 110),
        (foodId: 'oats', grams: 30),
        (foodId: 'milk_skim', grams: 250),
      ],
    ),
    (
      id: 'lentejas_huevo',
      name: 'Arroz con lentejas y huevo',
      aliases: ['lentejas con arroz', 'menestra con huevo'],
      ingredients: [
        (foodId: 'lentil', grams: 160),
        (foodId: 'rice', grams: 140),
        (foodId: 'egg', grams: 100),
      ],
    ),
    (
      id: 'bife_papa',
      name: 'Carne asada con papa y ensalada',
      aliases: ['bife con papa', 'carne con papas', 'filete de res'],
      ingredients: [
        (foodId: 'beef_lean', grams: 160),
        (foodId: 'potato', grams: 170),
        (foodId: 'lettuce', grams: 60),
        (foodId: 'tomato', grams: 60),
      ],
    ),
    (
      id: 'quinoa_camaron',
      name: 'Quinoa salteada con camarones',
      aliases: ['quinoa con camarones', 'camarones con quinoa'],
      ingredients: [
        (foodId: 'quinoa', grams: 160),
        (foodId: 'shrimp', grams: 130),
        (foodId: 'broccoli', grams: 90),
        (foodId: 'olive_oil', grams: 8),
      ],
    ),
    (
      id: 'tortilla_espinaca',
      name: 'Tortilla de huevo con espinaca y queso',
      aliases: ['omelette de espinaca', 'tortilla de espinaca'],
      ingredients: [
        (foodId: 'egg', grams: 150),
        (foodId: 'spinach', grams: 60),
        (foodId: 'fresh_cheese', grams: 35),
      ],
    ),
    (
      id: 'ensalada_cesar',
      name: 'Ensalada César con pollo y pan',
      aliases: ['ensalada cesar', 'ensalada de pollo'],
      ingredients: [
        (foodId: 'chicken', grams: 140),
        (foodId: 'lettuce', grams: 90),
        (foodId: 'tomato', grams: 60),
        (foodId: 'fresh_cheese', grams: 30),
        (foodId: 'whole_bread', grams: 35),
        (foodId: 'olive_oil', grams: 10),
      ],
    ),
    (
      id: 'pollo_pure',
      name: 'Pechuga de pollo con puré de papa',
      aliases: ['pollo con pure', 'pechuga con pure'],
      ingredients: [
        (foodId: 'chicken', grams: 155),
        (foodId: 'potato', grams: 200),
        (foodId: 'butter', grams: 10),
        (foodId: 'milk_skim', grams: 50),
      ],
    ),
    (
      id: 'pescado_horno',
      name: 'Filete de pescado con camote y brócoli',
      aliases: [
        'pescado al horno',
        'pescado con brocoli',
        'pescado con camote',
      ],
      ingredients: [
        (foodId: 'white_fish', grams: 170),
        (foodId: 'sweet_potato', grams: 140),
        (foodId: 'broccoli', grams: 100),
        (foodId: 'olive_oil', grams: 8),
        (foodId: 'lemon_juice', grams: 20),
      ],
    ),
    (
      id: 'tostada_palta_huevo',
      name: 'Tostadas integrales con palta y huevo',
      aliases: [
        'tostada con palta',
        'pan con palta y huevo',
        'toast de aguacate',
      ],
      ingredients: [
        (foodId: 'whole_bread', grams: 70),
        (foodId: 'avocado', grams: 70),
        (foodId: 'egg', grams: 100),
      ],
    ),
    (
      id: 'panqueques_avena',
      name: 'Panqueques de avena y plátano',
      aliases: [
        'panqueques de avena',
        'hotcakes de avena',
        'tortitas de avena',
      ],
      ingredients: [
        (foodId: 'oats', grams: 55),
        (foodId: 'egg', grams: 100),
        (foodId: 'banana', grams: 105),
        (foodId: 'honey', grams: 10),
      ],
    ),
    (
      id: 'bowl_atun',
      name: 'Bowl de atún con arroz, palta y pepino',
      aliases: ['bowl de atun', 'ensalada de atun con arroz', 'atun con arroz'],
      ingredients: [
        (foodId: 'tuna_water', grams: 130),
        (foodId: 'rice', grams: 140),
        (foodId: 'avocado', grams: 55),
        (foodId: 'cucumber', grams: 60),
        (foodId: 'tomato', grams: 50),
      ],
    ),
  ];

  static List<String> _tokenize(String input) {
    final norm = FoodSearchService.normalizeQuery(input);
    return norm
        .split(' ')
        .map((t) => t.trim())
        .where((t) => t.length >= 2 && !_stopwords.contains(t))
        .toList();
  }

  static FoodResult? _buildFromTemplate(
    _DishTemplate template,
    Map<String, CatalogEntry> catalog,
  ) {
    var kcal = 0.0, protein = 0.0, carbs = 0.0, fat = 0.0;
    final lines = <String>[];
    for (final ing in template.ingredients) {
      final entry = catalog[ing.foodId];
      if (entry == null) continue;
      final scaled = entry.food.forPortion(ing.grams);
      kcal += scaled.calories;
      protein += scaled.protein;
      carbs += scaled.carbs;
      fat += scaled.fat;
      lines.add('${entry.food.name} · ${ing.grams.round()} g');
    }
    if (lines.isEmpty || kcal <= 0) return null;
    return FoodResult(
      name: template.name,
      serving: 'porción',
      calories: kcal.roundToDouble(),
      protein: protein.roundToDouble(),
      carbs: carbs.roundToDouble(),
      fat: fat.roundToDouble(),
      source: 'Estimación RAG local',
      details: lines.join('\n'),
    );
  }

  Future<List<FoodResult>> suggestDishes([String query = '']) async {
    final catalog = await _loadCatalog();
    final tokens = _tokenize(query);
    if (tokens.isEmpty) {
      return [for (final t in _compoundDishes) ?_buildFromTemplate(t, catalog)];
    }
    final scored = <({double score, FoodResult food})>[];
    for (final template in _compoundDishes) {
      final hay = FoodSearchService.normalizeQuery(
        '${template.name} ${template.aliases.join(' ')}',
      );
      var hits = 0.0;
      for (final tok in tokens) {
        if (hay.contains(tok)) hits += 1.0;
      }
      if (hits == 0) continue;
      final built = _buildFromTemplate(template, catalog);
      if (built != null) scored.add((score: hits, food: built));
    }
    scored.sort((a, b) => b.score.compareTo(a.score));
    return scored.map((s) => s.food).toList();
  }

  /// Parses natural Spanish descriptions such as "2 huevos con 100g de arroz y media palta"
  /// or dish prompts such as "plato de arroz con pollo" strictly grounded against USDA items.
  Future<FoodResult?> analyzePrompt(String prompt) async {
    final trimmed = prompt.trim();
    if (trimmed.length < 2) return null;
    final catalog = await _loadCatalog();
    final normalized = FoodSearchService.normalizeQuery(trimmed);

    final hasExplicitList =
        RegExp(r'[,+]').hasMatch(trimmed) ||
        RegExp(r'\b\d+\s*(g|gr|kg|ml)\b').hasMatch(normalized);

    if (!hasExplicitList) {
      for (final template in _compoundDishes) {
        final nameNorm = FoodSearchService.normalizeQuery(template.name);
        if (normalized == nameNorm ||
            template.aliases.any(
              (a) =>
                  normalized == a ||
                  normalized.contains(a) ||
                  a.contains(normalized),
            )) {
          final dish = _buildFromTemplate(template, catalog);
          if (dish != null) return dish;
        }
      }
    }

    final clauses = trimmed
        .split(
          RegExp(
            r'\s*(?:,|;|\+|\by\b|\bcon\b|\bmás\b|\bmas\b)\s*',
            caseSensitive: false,
          ),
        )
        .map((c) => c.trim())
        .where((c) => c.isNotEmpty)
        .toList();
    if (clauses.isEmpty) return null;

    var totalKcal = 0.0;
    var totalProtein = 0.0;
    var totalCarbs = 0.0;
    var totalFat = 0.0;
    final matchedNames = <String>[];
    final detailLines = <String>[];

    for (final clause in clauses) {
      final parsed = _parseClause(clause, catalog);
      if (parsed == null) continue;
      final scaled = parsed.entry.food.forPortion(parsed.grams);
      totalKcal += scaled.calories;
      totalProtein += scaled.protein;
      totalCarbs += scaled.carbs;
      totalFat += scaled.fat;
      matchedNames.add(parsed.entry.food.name);
      detailLines.add('${parsed.entry.food.name} · ${parsed.grams.round()} g');
    }

    if (detailLines.isEmpty) {
      final dishes = await suggestDishes(trimmed);
      return dishes.firstOrNull;
    }

    final displayName = matchedNames.length == 1
        ? matchedNames.first
        : matchedNames.take(3).join(' + ');

    return FoodResult(
      name: displayName,
      serving: 'porción',
      calories: totalKcal.roundToDouble(),
      protein: totalProtein.roundToDouble(),
      carbs: totalCarbs.roundToDouble(),
      fat: totalFat.roundToDouble(),
      source: 'Estimación RAG local',
      details: detailLines.join('\n'),
    );
  }

  static ({CatalogEntry entry, double grams})? _parseClause(
    String clause,
    Map<String, CatalogEntry> catalog,
  ) {
    final norm = FoodSearchService.normalizeQuery(clause);
    double? quantity;
    final numMatch = RegExp(
      r'(\d+(?:[.,]\d+)?)\s*(kg|g|gr|gramos?|ml|tazas?|vasos?|bowls?|filetes?|pechugas?|punados?|cdas?|cucharadas?|cditas?|unid(?:ad)?es?|piezas?|platos?|rebanadas?)?',
    ).firstMatch(norm);
    String unit = '';
    if (numMatch != null) {
      quantity = double.tryParse(numMatch.group(1)!.replaceAll(',', '.'));
      unit = numMatch.group(2) ?? '';
    } else {
      for (final word in norm.split(' ')) {
        if (_numberWords.containsKey(word)) {
          quantity = _numberWords[word];
          break;
        }
      }
      if (norm.contains('taza') ||
          norm.contains('vaso') ||
          norm.contains('bowl')) {
        unit = 'taza';
      }
      if (norm.contains('cucharada') || norm.contains('cda')) unit = 'cda';
      if (norm.contains('punado')) unit = 'punado';
      if (norm.contains('filete') || norm.contains('pechuga')) unit = 'filete';
    }

    final foodQuery = norm
        .replaceAll(
          RegExp(
            r'\b\d+(?:[.,]\d+)?\s*(kg|g|gr|gramos?|ml|tazas?|vasos?|bowls?|filetes?|pechugas?|punados?|cdas?|cucharadas?|cditas?|unid(?:ad)?es?|piezas?|platos?|rebanadas?)?\b',
          ),
          ' ',
        )
        .replaceAll(
          RegExp(
            r'\b(un|una|uno|medio|media|mitad|dos|tres|cuatro|cinco|seis)\b',
          ),
          ' ',
        )
        .trim();

    final queryTokens = _tokenize(foodQuery.isEmpty ? norm : foodQuery);
    if (queryTokens.isEmpty) return null;

    final entry = _bm25BestMatch(queryTokens, catalog);
    if (entry == null) return null;

    final grams = _resolveGrams(
      entry.food,
      quantity ?? 1.0,
      unit,
      quantity != null,
    );
    return (entry: entry, grams: grams);
  }

  static double _resolveGrams(
    FoodResult food,
    double qty,
    String unit,
    bool hasQty,
  ) {
    if (unit.startsWith('kg')) return (qty * 1000).clamp(10, 1500);
    if (unit == 'g' ||
        unit == 'gr' ||
        unit.startsWith('gramo') ||
        unit == 'ml') {
      return qty.clamp(1, 1500);
    }
    if (unit.startsWith('taza') ||
        unit.startsWith('vaso') ||
        unit.startsWith('bowl')) {
      return (qty * 200).clamp(20, 1000);
    }
    if (unit.startsWith('filete') || unit.startsWith('pechuga')) {
      return (qty * 150).clamp(50, 800);
    }
    if (unit.startsWith('punado')) return (qty * 30).clamp(10, 200);
    if (unit.startsWith('cda') || unit.startsWith('cucharada')) {
      return (qty * 15).clamp(5, 300);
    }
    if (unit.startsWith('cdita')) return (qty * 5).clamp(2, 100);
    if (!hasQty) return 100;

    final lowerName = FoodSearchService.normalizeQuery(food.name);
    if (lowerName.contains('huevo')) return (qty * 55).clamp(20, 600);
    if (lowerName.contains('pan') || lowerName.contains('tortilla')) {
      return (qty * 35).clamp(15, 500);
    }
    if (lowerName.contains('palta') || lowerName.contains('aguacate')) {
      return (qty * 140).clamp(20, 600);
    }
    if (lowerName.contains('manzana') ||
        lowerName.contains('platano') ||
        lowerName.contains('naranja')) {
      return (qty * 120).clamp(30, 800);
    }
    if (lowerName.contains('proteina')) return (qty * 30).clamp(10, 300);
    return (qty * 120).clamp(15, 1000);
  }

  static CatalogEntry? _bm25BestMatch(
    List<String> queryTokens,
    Map<String, CatalogEntry> catalog,
  ) {
    final docs = catalog.values.toList();
    if (docs.isEmpty) return null;

    final docTokensList = <List<String>>[];
    final df = <String, int>{};
    var totalLen = 0;

    for (final entry in docs) {
      final tokens = _tokenize('${entry.food.name} ${entry.aliases.join(' ')}');
      docTokensList.add(tokens);
      totalLen += tokens.length;
      for (final unique in tokens.toSet()) {
        df[unique] = (df[unique] ?? 0) + 1;
      }
    }

    final avgdl = math.max(1.0, totalLen / docs.length);
    const k1 = 1.4;
    const b = 0.7;

    var bestScore = 0.0;
    CatalogEntry? bestEntry;

    for (var i = 0; i < docs.length; i++) {
      final docTokens = docTokensList[i];
      if (docTokens.isEmpty) continue;
      final tf = <String, int>{};
      for (final tok in docTokens) {
        tf[tok] = (tf[tok] ?? 0) + 1;
      }

      var score = 0.0;
      for (final qt in queryTokens) {
        var freq = tf[qt] ?? 0;
        if (freq == 0 && qt.length >= 4) {
          for (final dt in docTokens) {
            if (dt.startsWith(qt) || qt.startsWith(dt)) {
              freq = 1;
              break;
            }
          }
        }
        if (freq == 0) continue;
        final docFreq = df[qt] ?? 1;
        final idf = math.log(
          (docs.length - docFreq + 0.5) / (docFreq + 0.5) + 1.0,
        );
        final denom = freq + k1 * (1 - b + b * (docTokens.length / avgdl));
        score += idf * ((freq * (k1 + 1)) / denom);
      }

      // Bonus for exact normalized alias containment.
      final entryNorm = FoodSearchService.normalizeQuery(
        '${docs[i].food.name} ${docs[i].aliases.join(' ')}',
      );
      final qJoined = queryTokens.join(' ');
      if (entryNorm.contains(qJoined)) {
        score += 3.5;
      }

      if (score > bestScore) {
        bestScore = score;
        bestEntry = docs[i];
      }
    }

    return bestScore > 0 ? bestEntry : null;
  }
}
