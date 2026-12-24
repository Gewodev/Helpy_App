import 'dart:math' as math;

/// Lee descripciones de comida en español ("2 huevos con media palta y un café
/// sin azúcar") y las separa en alimentos con cantidad, medida y exclusiones.
///
/// No conoce calorías: solo palabras. El catálogo llega como [FoodVocabulary].
class FoodVocabulary {
  FoodVocabulary(Iterable<({String id, List<String> names})> entries) {
    // Los nombres mandan sobre los alias cuando dos alimentos coinciden.
    final list = entries.toList(growable: false);
    for (final entry in list) {
      if (entry.names.isNotEmpty) _add(entry.names.first, entry.id);
    }
    for (final entry in list) {
      entry.names.skip(1).forEach((name) => _add(name, entry.id));
    }
    // "Pechuga de pollo asada" también responde a "pechuga de pollo".
    for (final entry in list) {
      if (entry.names.isEmpty) continue;
      final all = foodTokens(entry.names.first);
      final tokens = all
          .takeWhile((t) => t != '|' && !_joiners.contains(t))
          .toList();
      // Recortar "pechuga a la plancha con arroz" cambiaría el plato.
      if (entry.id.startsWith('dish:') && tokens.length < all.length) continue;
      for (var n = tokens.length; n > 1; n--) {
        _add(tokens.take(n).join(' '), entry.id);
      }
    }
  }

  static const maxWords = 9;

  final _exact = <String, String>{};
  final _byLength =
      <int, List<({List<String> tokens, List<String> sounds, String id})>>{};
  final _words = <String, Set<String>>{};

  void _add(String name, String id) {
    final tokens = foodTokens(name).where((t) => t != '|').toList();
    if (tokens.isEmpty) return;
    (_words[id] ??= {}).addAll(tokens);
    final key = tokens.join(' ');
    if (_exact.containsKey(key)) return;
    _exact[key] = id;
    (_byLength[tokens.length] ??= []).add((
      tokens: tokens,
      sounds: [for (final token in tokens) _sound(token)],
      id: id,
    ));
  }

  /// Todas las palabras con las que se puede nombrar un alimento.
  Set<String> wordsOf(String id) => _words[id] ?? const {};

  /// Alimento más largo que empieza en [start] sin corregir la escritura.
  ({String id, int length})? exactAt(List<String> tokens, int start) {
    for (
      var end = math.min(tokens.length, start + maxWords);
      end > start;
      end--
    ) {
      final id = _exact[tokens.sublist(start, end).join(' ')];
      if (id != null) return (id: id, length: end - start);
    }
    return null;
  }

  /// Alimento más largo que empieza en [start]. Prefiere la coincidencia exacta
  /// y tolera errores de tipeo antes de probar con menos palabras.
  ({String id, int length, bool exact})? matchAt(
    List<String> tokens,
    int start, {
    int minWords = 1,
  }) {
    var end = start;
    while (end < tokens.length &&
        tokens[end] != '|' &&
        end - start < maxWords) {
      end++;
    }
    final exact = exactAt(tokens, start);
    if (exact != null && exact.length >= minWords) {
      return (id: exact.id, length: exact.length, exact: true);
    }
    for (var n = end - start; n >= minWords; n--) {
      final slice = tokens.sublist(start, start + n);
      // Dos alimentos unidos por "con" o "y" se leen por separado.
      if (slice.first.length < 3) continue;
      final sounds = [for (final token in slice) _sound(token)];
      ({String id, int cost})? best;
      for (final entry in _byLength[n] ?? const []) {
        if (entry.sounds.first.codeUnitAt(0) != sounds.first.codeUnitAt(0)) {
          continue;
        }
        var cost = 0;
        for (var i = 0; i < n && cost < 4; i++) {
          if (entry.sounds[i] == sounds[i]) continue;
          cost += isTypoOf(slice[i], entry.tokens[i])
              ? editDistance(slice[i], entry.tokens[i])
              : 9;
        }
        if (cost < 4 && (best == null || cost < best.cost)) {
          best = (id: entry.id, cost: cost);
        }
      }
      if (best != null) return (id: best.id, length: n, exact: false);
    }
    return null;
  }
}

/// Alimento leído en el texto, con la cantidad tal como se escribió.
class ParsedFood {
  ParsedFood(this.id, {this.exact = true, this.head});

  final String id;

  /// `false` cuando se reconoció corrigiendo un error de tipeo.
  final bool exact;

  /// Preparación genérica: "jugo de mango" es mango con head "jugo".
  final String? head;
  double? quantity;

  /// Medida canónica: `g`, `ml`, `taza`, `cucharada`, `unidad`…
  String? unit;
  double size = 1;
  bool fried = false;

  /// "Pollo entero": la pieza completa, no una porción.
  bool whole = false;
  final without = <String>[];

  bool get isWeight => unit == 'g' || unit == 'ml';
}

typedef ParsedMeal = ({List<ParsedFood> foods, List<String> unresolved});

const _accents = {
  'á': 'a',
  'é': 'e',
  'í': 'i',
  'ó': 'o',
  'ú': 'u',
  'ü': 'u',
  '½': ' 1/2',
  '¼': ' 1/4',
  '¾': ' 3/4',
};

/// Palabras que no cambian el alimento: "pan de molde" = "pan molde".
const _articles = {
  'de',
  'del',
  'la',
  'el',
  'los',
  'las',
  'lo',
  'al',
  'a',
  'en',
  'su',
  'mi',
};

/// Otros nombres de la misma palabra, unificados en el alimento y en el texto.
const _sameWord = {
  'arros': 'arroz',
  'mais': 'maiz',
  'nues': 'nuez',
  'yogurt': 'yogur',
  'yoghurt': 'yogur',
  'yogourt': 'yogur',
  'yogurth': 'yogur',
  'cebiche': 'ceviche',
  'seviche': 'ceviche',
  'sebiche': 'ceviche',
  'sanguche': 'sandwich',
  'sanduche': 'sandwich',
  'sanguchito': 'sandwich',
  'emparedado': 'sandwich',
  'quinoa': 'quinua',
  'kinwa': 'quinua',
  'frijol': 'frejol',
  'poroto': 'frejol',
  'habichuela': 'frejol',
  'batata': 'camote',
  'boniato': 'camote',
  'patata': 'papa',
  'papita': 'papa',
  'aguacate': 'palta',
  'paltita': 'palta',
  'banana': 'platano',
  'banano': 'platano',
  'guineo': 'platano',
  'platanito': 'platano',
  'frutilla': 'fresa',
  'melocoton': 'durazno',
  'cacahuate': 'mani',
  'cacahuete': 'mani',
  'puerco': 'cerdo',
  'chancho': 'cerdo',
  'chanchito': 'cerdo',
  'pollito': 'pollo',
  'pancito': 'pan',
  'huevito': 'huevo',
  'quesito': 'queso',
  'arrocito': 'arroz',
  'ensaladita': 'ensalada',
  'tecito': 'te',
  'cafecito': 'cafe',
  'jugito': 'jugo',
  'zumo': 'jugo',
  'spaguetti': 'tallarin',
  'spaghetti': 'tallarin',
  'espagueti': 'tallarin',
  'espaguetti': 'tallarin',
  'spagueti': 'tallarin',
  'bolognesa': 'boloñesa',
  'bolonesa': 'boloñesa',
  'pancake': 'panqueque',
  'hotcake': 'panqueque',
  'burger': 'hamburguesa',
  'mayo': 'mayonesa',
  'coca-cola': 'coca',
  'zero': 'cero',
  'guisante': 'arveja',
  'alverja': 'arveja',
  'arverja': 'arveja',
  'remolacha': 'beterraga',
  'betarraga': 'beterraga',
  'cilantro': 'culantro',
  'ice': 'helado',
  'cream': 'crema',
  'beef': 'res',
  'chicken': 'pollo',
};

/// Terminan en "s" sin ser plural, o son números.
const _keepPlural = {'dos', 'tres', 'seis', 'mas', 'menos', 'gas', 'res'};

String _singular(String word) {
  if (word.length < 4 || !word.endsWith('s') || _keepPlural.contains(word)) {
    return word;
  }
  if (word.endsWith('ces')) return '${word.substring(0, word.length - 3)}z';
  if (word.length > 4 &&
      word.endsWith('es') &&
      'lnrdzj'.contains(word[word.length - 3])) {
    return word.substring(0, word.length - 2);
  }
  return word.substring(0, word.length - 1);
}

/// Divide un texto en palabras comparables; `|` marca comas y saltos de línea.
List<String> foodTokens(String text) {
  final normalized = text
      .toLowerCase()
      .replaceAllMapped(RegExp('[áéíóúü½¼¾]'), (m) => _accents[m[0]]!)
      .replaceAllMapped(RegExp(r'(\d)[.,](\d)'), (m) => '${m[1]}·${m[2]}')
      .replaceAllMapped(RegExp(r'(\d+)\s*/\s*(\d+)'), (m) {
        final bottom = double.parse(m[2]!);
        if (bottom == 0) return ' ';
        return '${(double.parse(m[1]!) / bottom).toStringAsFixed(3)} '
            .replaceAll('.', '·');
      })
      .replaceAll(RegExp(r'[,;+\n&]|\.(?:\s|$)'), ' | ')
      .replaceAllMapped(
        RegExp(r'(\d)([a-zñ])|([a-zñ])(\d)'),
        (m) => m[1] != null ? '${m[1]} ${m[2]}' : '${m[3]} ${m[4]}',
      )
      .replaceAll(RegExp(r'[^a-zñ0-9·|]+'), ' ')
      .replaceAll('·', '.')
      .trim();
  if (normalized.isEmpty) return const [];
  return [
    for (final raw in normalized.split(RegExp(r'\s+')))
      if (!_articles.contains(raw))
        _sameWord[raw] ?? _sameWord[_singular(raw)] ?? _singular(raw),
  ];
}

const _numbers = <String, double>{
  'un': 1,
  'una': 1,
  'uno': 1,
  'dos': 2,
  'tres': 3,
  'cuatro': 4,
  'cinco': 5,
  'seis': 6,
  'siete': 7,
  'ocho': 8,
  'nueve': 9,
  'diez': 10,
  'once': 11,
  'doce': 12,
  'quince': 15,
  'veinte': 20,
  'treinta': 30,
  'par': 2,
  'docena': 12,
};

const _fractions = <String, double>{
  'medio': 0.5,
  'media': 0.5,
  'mitad': 0.5,
  'cuarto': 0.25,
  'tercio': 1 / 3,
  'octavo': 0.125,
};

/// Medidas y su factor. `g` y `ml` ya vienen en gramos o mililitros.
const _units = <String, ({String unit, double factor})>{
  'g': (unit: 'g', factor: 1),
  'gr': (unit: 'g', factor: 1),
  'gramo': (unit: 'g', factor: 1),
  'kg': (unit: 'g', factor: 1000),
  'kilo': (unit: 'g', factor: 1000),
  'kilogramo': (unit: 'g', factor: 1000),
  'lb': (unit: 'g', factor: 453.6),
  'libra': (unit: 'g', factor: 453.6),
  'oz': (unit: 'g', factor: 28.35),
  'onza': (unit: 'g', factor: 28.35),
  'ml': (unit: 'ml', factor: 1),
  'cc': (unit: 'ml', factor: 1),
  'mililitro': (unit: 'ml', factor: 1),
  'l': (unit: 'ml', factor: 1000),
  'lt': (unit: 'ml', factor: 1000),
  'litro': (unit: 'ml', factor: 1000),
  'taza': (unit: 'taza', factor: 1),
  'tacita': (unit: 'taza', factor: 0.5),
  'tazon': (unit: 'plato', factor: 1),
  'bowl': (unit: 'plato', factor: 1),
  'bol': (unit: 'plato', factor: 1),
  'vaso': (unit: 'vaso', factor: 1),
  'vasito': (unit: 'vaso', factor: 0.6),
  'copa': (unit: 'copa', factor: 1),
  'botella': (unit: 'botella', factor: 1),
  'lata': (unit: 'lata', factor: 1),
  'latita': (unit: 'lata', factor: 1),
  'caja': (unit: 'caja', factor: 1),
  'cajita': (unit: 'caja', factor: 1),
  'sobre': (unit: 'sobre', factor: 1),
  'bolsa': (unit: 'bolsa', factor: 1),
  'bolsita': (unit: 'bolsa', factor: 1),
  'paquete': (unit: 'paquete', factor: 1),
  'paquetito': (unit: 'paquete', factor: 1),
  'barra': (unit: 'barra', factor: 1),
  'tableta': (unit: 'tableta', factor: 1),
  'cuadrito': (unit: 'cuadrito', factor: 1),
  'cuadradito': (unit: 'cuadrito', factor: 1),
  'cuadrado': (unit: 'cuadrito', factor: 1),
  'cucharada': (unit: 'cucharada', factor: 1),
  'cuchara': (unit: 'cucharada', factor: 1),
  'cda': (unit: 'cucharada', factor: 1),
  'cucharadita': (unit: 'cucharadita', factor: 1),
  'cucharita': (unit: 'cucharadita', factor: 1),
  'cdita': (unit: 'cucharadita', factor: 1),
  'cdta': (unit: 'cucharadita', factor: 1),
  'puñado': (unit: 'puñado', factor: 1),
  'punado': (unit: 'puñado', factor: 1),
  'tajada': (unit: 'tajada', factor: 1),
  'rebanada': (unit: 'tajada', factor: 1),
  'lonja': (unit: 'tajada', factor: 1),
  'loncha': (unit: 'tajada', factor: 1),
  'feta': (unit: 'tajada', factor: 1),
  'slice': (unit: 'tajada', factor: 1),
  'porcion': (unit: 'porción', factor: 1),
  'racion': (unit: 'porción', factor: 1),
  'plato': (unit: 'plato', factor: 1),
  'platito': (unit: 'plato', factor: 0.6),
  'platazo': (unit: 'plato', factor: 1.4),
  'rodaja': (unit: 'rodaja', factor: 1),
  'trozo': (unit: 'trozo', factor: 1),
  'pedazo': (unit: 'trozo', factor: 1),
  'pieza': (unit: 'unidad', factor: 1),
  'presa': (unit: 'pieza', factor: 1),
  'unidad': (unit: 'unidad', factor: 1),
  'und': (unit: 'unidad', factor: 1),
  'filete': (unit: 'filete', factor: 1),
  'palito': (unit: 'palito', factor: 1),
  'scoop': (unit: 'scoop', factor: 1),
  'medida': (unit: 'scoop', factor: 1),
  'bola': (unit: 'bola', factor: 1),
  'bolita': (unit: 'bola', factor: 1),
  'diente': (unit: 'diente', factor: 1),
  'hoja': (unit: 'hoja', factor: 1),
  'racimo': (unit: 'racimo', factor: 1),
  'shot': (unit: 'shot', factor: 1),
  'chupito': (unit: 'shot', factor: 1),
  'personal': (unit: 'personal', factor: 1),
  'familiar': (unit: 'familiar', factor: 1),
};

const _sizes = <String, double>{
  'pequeño': 0.75,
  'pequeña': 0.75,
  'pequeno': 0.75,
  'pequena': 0.75,
  'chico': 0.75,
  'chica': 0.75,
  'chiquito': 0.65,
  'chiquita': 0.65,
  'mini': 0.5,
  'mediano': 1,
  'mediana': 1,
  'grande': 1.35,
  'jumbo': 1.5,
  'gigante': 1.6,
  'doble': 2,
};

/// Preparaciones que van tras el alimento y no lo cambian.
final _cooking = RegExp(
  r'^(plancha|horno|vapor|parrilla|brasa|sancochad|hervid|cocid|cocinad|asad|'
  r'guisad|picad|rallad|fresc|crud|natural|caser|pelad|enter|desmenuzad|'
  r'deshilachad|trozad|peruan|clasic|tradicional|normal|simple|comun|caliente|'
  r'fri[ao]$|tibi|congelad|molid|organic|escurrid|cortad|tostad|maduro|madura|'
  r'magr|san[ao]$|light|criol)',
);
final _friedWord = RegExp(r'^(frit|saltead|saltad|empanizad|apanad|rebozad)');

/// Palabras de la frase que no son comida.
const _fillers = {
  'me',
  'comi',
  'comido',
  'comiendo',
  'comer',
  'como',
  'desayune',
  'desayuno',
  'almorce',
  'almuerzo',
  'cene',
  'cena',
  'merende',
  'merienda',
  'lonche',
  'tome',
  'tomar',
  'bebi',
  'hoy',
  'ayer',
  'hice',
  'prepare',
  'quiero',
  'registra',
  'registrar',
  'agrega',
  'agregar',
  'anota',
  'fue',
  'era',
  'he',
  'tambien',
  'ademas',
  'luego',
  'despue',
  'extra',
  'aprox',
  'aproximadamente',
  'uno',
  'uña',
  'solo',
  'etc',
  'para',
  'por',
  'que',
  'nada',
  'mucho',
  'mucha',
  'bastante',
  'algo',
  'rico',
  'rica',
  'delicioso',
  'mañana',
  'tarde',
  'noche',
  'se',
  'estoy',
  'estaba',
  'poquito',
};

const _joiners = {'con', 'y', 'e', 'mas', 'o', 'junto', 'acompañado', 'ni'};

/// "jugo de mango", "guiso de zapallo": la palabra genérica más un alimento.
const foodHeads = {
  'jugo',
  'refresco',
  'batido',
  'licuado',
  'smoothie',
  'sandwich',
  'tortilla',
  'omelette',
  'ensalada',
  'guiso',
  'estofado',
  'saltado',
  'pure',
};

/// Productos cuyo sabor no cambia el alimento: "helado de lúcuma".
const _flavored = {
  'helado',
  'yogur',
  'pizza',
  'empanada',
  'torta',
  'keke',
  'queque',
  'pastel',
  'galleta',
  'mermelada',
  'hamburguesa',
  'pie',
  'nectar',
  'te',
  'infusion',
  'mate',
  'gaseosa',
  'cerveza',
  'caramelo',
  'cereal',
  'raviol',
  'ravioli',
  'gelatina',
  'sopa',
  'crema',
  'ceviche',
  'taco',
  'burrito',
  'sushi',
  'maki',
  'quesadilla',
  'waffle',
  'croqueta',
  'muffin',
  'cupcake',
  'dona',
  'milkshake',
  'ramen',
  'curry',
  'risotto',
  'lasaña',
  'arepa',
  'tamal',
  'raspadilla',
  'flan',
};

ParsedMeal parseMealText(String text, FoodVocabulary vocabulary) {
  final tokens = foodTokens(text);
  // "Pollo entero a la brasa": la palabra parte el nombre del plato.
  final whole = tokens.remove('entero');
  final foods = <ParsedFood>[];
  final unresolved = <String>[];
  double? quantity;
  String? unit;
  var unitFactor = 1.0;
  var size = 1.0;
  var i = 0;

  void resetAmount() {
    quantity = null;
    unit = null;
    unitFactor = 1;
    size = 1;
  }

  /// Lee un número en [at]; devuelve cuántas palabras ocupa.
  ({double value, int length})? numberAt(int at) {
    if (at >= tokens.length) return null;
    final word = tokens[at];
    final digit = double.tryParse(word);
    final next = at + 1 < tokens.length ? tokens[at + 1] : '';
    if (digit != null) {
      final fraction = double.tryParse(next);
      if (fraction != null && fraction < 1 && digit >= 1) {
        return (value: digit + fraction, length: 2); // 1 1/2
      }
      if (next == 'docena') return (value: digit * 12, length: 2);
      if (next == 'cuarto') return (value: digit / 4, length: 2);
      if (next == 'octavo') return (value: digit / 8, length: 2);
      return (value: digit, length: 1);
    }
    final fraction = _fractions[word];
    if (fraction != null) {
      return next == 'docena'
          ? (value: 6, length: 2)
          : (value: fraction, length: 1);
    }
    final value = _numbers[word];
    if (value == null) return null;
    if (next == 'docena' || next == 'par') {
      return (value: value * _numbers[next]!, length: 2);
    }
    if (next == 'cuarto') return (value: value / 4, length: 2);
    if (next == 'tercio') return (value: value / 3, length: 2);
    if (next == 'octavo') return (value: value / 8, length: 2);
    return (value: value, length: 1);
  }

  /// "y medio", "y cuarto" tras un número o una medida.
  double andFractionAt(int at) => at + 1 < tokens.length && tokens[at] == 'y'
      ? (_fractions[tokens[at + 1]] ?? 0)
      : 0;

  ParsedFood addFood(
    ({String id, int length, bool exact}) match, {
    String? head,
  }) {
    final food = ParsedFood(match.id, exact: match.exact, head: head)
      ..size = size
      ..whole = whole;
    if (quantity != null || unit != null) {
      food
        ..quantity = (quantity ?? 1) * unitFactor
        ..unit = unit;
    }
    foods.add(food);
    resetAmount();
    return food;
  }

  /// Consume lo que describe al alimento recién leído: tamaño, cocción y
  /// cantidad escrita después ("pollo a la plancha 200 g").
  void readTail(ParsedFood food) {
    while (i < tokens.length) {
      final word = tokens[i];
      if (_sizes.containsKey(word)) {
        food.size *= _sizes[word]!;
      } else if (_friedWord.hasMatch(word)) {
        food.fried = true;
      } else if (word == 'personal' || word == 'familiar') {
        food
          ..quantity ??= 1
          ..unit = word;
      } else if (!_cooking.hasMatch(word)) {
        break;
      }
      i++;
    }
    if (food.quantity != null || i >= tokens.length) return;
    var at = i;
    if (tokens[at] == 'x' || tokens[at] == 'por') at++;
    final number = numberAt(at);
    if (number == null) return;
    final after = at + number.length;
    final measure = after < tokens.length ? _units[tokens[after]] : null;
    final end = measure == null ? after : after + 1;
    final closes =
        end >= tokens.length ||
        tokens[end] == '|' ||
        _joiners.contains(tokens[end]);
    if (!closes) return;
    food
      ..quantity = number.value * (measure?.factor ?? 1)
      ..unit = measure?.unit;
    i = end;
  }

  while (i < tokens.length) {
    final word = tokens[i];
    if (word == '|') {
      resetAmount();
      i++;
      continue;
    }
    if (word == 'sin') {
      final match = vocabulary.matchAt(tokens, i + 1);
      final length = match?.length ?? 1;
      if (foods.isNotEmpty) {
        foods.last.without.addAll(
          tokens
              .skip(i + 1)
              .take(length)
              .where((t) => t != '|' && !_joiners.contains(t)),
        );
      }
      i += 1 + length;
      continue;
    }

    var match = vocabulary.matchAt(tokens, i, minWords: 2);
    if (match == null) {
      final number = numberAt(i);
      if (number != null) {
        quantity = (quantity != null && number.value < 1)
            ? quantity! * number.value
            : number.value;
        i += number.length;
        final half = andFractionAt(i);
        if (half > 0) {
          quantity = quantity! + half;
          i += 2;
        }
        continue;
      }
      final measure = _units[word];
      if (measure != null) {
        unit = measure.unit;
        unitFactor = measure.factor;
        quantity ??= 1;
        i++;
        final half = andFractionAt(i);
        if (half > 0) {
          quantity = quantity! + half;
          i += 2;
        }
        continue;
      }
      if (_sizes.containsKey(word)) {
        size *= _sizes[word]!;
        i++;
        continue;
      }
      if (word == 'poco' || word == 'poquito') {
        quantity = 0.5;
        i++;
        continue;
      }
      final next = i + 1 < tokens.length ? tokens[i + 1] : '|';
      if (foodHeads.contains(word) &&
          next != '|' &&
          next != 'con' &&
          next != 'sin') {
        final inner = vocabulary.matchAt(tokens, i + 1);
        if (inner != null) {
          i += 1 + inner.length;
          if (word == 'ensalada') {
            // Una ensalada "de" algo es la suma de lo que lleva.
            readTail(addFood(inner));
          } else {
            final food = addFood(inner, head: word);
            readTail(food);
          }
          continue;
        }
      }
      if (_joiners.contains(word) || _fillers.contains(word)) {
        i++;
        continue;
      }
      match = vocabulary.matchAt(tokens, i);
    }
    if (match == null) {
      if (!_cooking.hasMatch(word) && word.length > 1) unresolved.add(word);
      i++;
      continue;
    }
    // "Copa de vino tinto": la medida va aparte si así se lee un nombre más
    // largo que "copa de vino".
    final measure = _units[word];
    if (measure != null) {
      final inner = vocabulary.matchAt(tokens, i + 1);
      if (inner != null && inner.length >= match.length) {
        unit = measure.unit;
        unitFactor = measure.factor;
        i++;
        match = inner;
      }
    }
    final food = addFood(match);
    i += match.length;
    if (match.length == 1 && _flavored.contains(word)) {
      // El sabor puede ser cualquier palabra o alimento pegado al producto.
      final flavor = i < tokens.length ? tokens[i] : '|';
      if (flavor != '|' &&
          flavor != 'sin' &&
          !_joiners.contains(flavor) &&
          !_sizes.containsKey(flavor) &&
          !_cooking.hasMatch(flavor) &&
          numberAt(i) == null) {
        i += vocabulary.matchAt(tokens, i)?.length ?? 1;
      }
    }
    readTail(food);
  }
  return (foods: foods, unresolved: unresolved);
}

/// Si [typed] es [word] con un error de tipeo razonable para su largo.
bool isTypoOf(String typed, String word) {
  if (typed == word || _sound(typed) == _sound(word)) return true;
  final length = math.min(typed.length, word.length);
  if (length < 5 || (typed.length - word.length).abs() > 2) return false;
  if (_sound(typed).codeUnitAt(0) != _sound(word).codeUnitAt(0)) return false;
  return editDistance(typed, word) <= (length >= 8 ? 2 : 1);
}

/// Escritura según suena en español: "sanaoria" y "zanahoria" coinciden.
String _sound(String word) => word
    .replaceAll('ch', '#')
    .replaceAll(RegExp('^h|(?<=[a-zñ])h'), '')
    .replaceAll('v', 'b')
    .replaceAll('ll', 'y')
    .replaceAll('z', 's')
    .replaceAll(RegExp('c(?=[ei])'), 's')
    .replaceAll(RegExp('qu(?=[ei])|c'), 'k')
    .replaceAllMapped(RegExp(r'([a-zñ])\1'), (m) => m[1]!);

/// Distancia de edición; intercambiar dos letras seguidas cuenta como un error.
int editDistance(String a, String b) {
  var before = List<int>.filled(b.length + 1, 0);
  var previous = List<int>.generate(b.length + 1, (j) => j);
  for (var i = 1; i <= a.length; i++) {
    final current = List<int>.filled(b.length + 1, i);
    for (var j = 1; j <= b.length; j++) {
      final same = a.codeUnitAt(i - 1) == b.codeUnitAt(j - 1);
      var cost = math.min(
        math.min(current[j - 1], previous[j]) + 1,
        previous[j - 1] + (same ? 0 : 1),
      );
      if (i > 1 &&
          j > 1 &&
          a.codeUnitAt(i - 1) == b.codeUnitAt(j - 2) &&
          a.codeUnitAt(i - 2) == b.codeUnitAt(j - 1)) {
        cost = math.min(cost, before[j - 2] + 1);
      }
      current[j] = cost;
    }
    before = previous;
    previous = current;
  }
  return previous[b.length];
}
