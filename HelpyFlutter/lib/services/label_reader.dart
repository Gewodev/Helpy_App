import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import '../models/food_result.dart';

class LabelReadOutcome {
  const LabelReadOutcome({
    required this.food,
    required this.needsServingPrompt,
    this.detectedServingGrams,
    this.unit = 'g',
  });

  final FoodResult food;
  final bool needsServingPrompt;
  final double? detectedServingGrams;
  final String unit;
}

Future<FoodResult?> readFoodLabel(String imagePath) async {
  final outcome = await readFoodLabelDetailed(imagePath);
  return outcome?.food;
}

Future<LabelReadOutcome?> readFoodLabelDetailed(String imagePath) async {
  final recognizer = TextRecognizer(script: TextRecognitionScript.latin);
  try {
    final result = await recognizer.processImage(
      InputImage.fromFilePath(imagePath),
    );
    return parseFoodLabelDetailed(result.text);
  } finally {
    await recognizer.close();
  }
}

FoodResult? parseFoodLabel(String text) {
  final outcome = parseFoodLabelDetailed(text);
  if (outcome == null || outcome.needsServingPrompt) return null;
  return outcome.food;
}

LabelReadOutcome? parseFoodLabelDetailed(String text) {
  final normalized = text
      .replaceAll('\r', '')
      .toLowerCase()
      .replaceAll('á', 'a')
      .replaceAll('é', 'e')
      .replaceAll('í', 'i')
      .replaceAll('ó', 'o')
      .replaceAll('ú', 'u');

  final basis100 = RegExp(r'\b100\s*(ml|g)\b').allMatches(normalized).toList();
  final servingMatch = RegExp(
    r'(?:porcion|racion|serving(?:\s+size)?)\s*[:\-]?\s*(?:[a-z0-9\s/]*?\()?\s*(\d+(?:[.,]\d+)?)\s*(ml|g)\b',
  ).firstMatch(normalized);
  final hasPerServingText = RegExp(
    r'\b(?:por\s+(?:porcion|racion)|per\s+serving)\b',
  ).hasMatch(normalized);

  double? metric(String titles, String units) {
    final rows = normalized
        .split('\n')
        .where((row) => RegExp('^\\s*(?:$titles)\\b').hasMatch(row))
        .toList();
    if (rows.isEmpty) return null;
    for (final rawRow in rows) {
      var row = rawRow;
      if (units == 'kcal') {
        row = row.replaceAll(RegExp(r'\b\d+(?:[.,]\d+)?\s*kj\b'), '');
      }
      final match = RegExp('(\\d+(?:[.,]\\d+)?)\\s*$units\\b').firstMatch(row);
      if (match != null) {
        return double.tryParse(match.group(1)!.replaceAll(',', '.'));
      }
      // Fallback: numeric token right after the label without explicit unit (e.g. "Calorías 140")
      if (units == 'kcal') {
        final bare = RegExp(
          '(?:$titles)\\s*[:\\-]?\\s*(\\d+(?:[.,]\\d+)?)\\b',
        ).firstMatch(row);
        if (bare != null) {
          return double.tryParse(bare.group(1)!.replaceAll(',', '.'));
        }
      }
    }
    return null;
  }

  final kcal = metric(
    r'energia|valor energetico|calorias|contenido energetico|energy|calories',
    'kcal',
  );
  final protein = metric(r'proteinas?|proteins?', 'g');
  final carbs = metric(
    r'carbohidratos(?: totales?)?|hidratos de carbono|carbohydrates?(?: total)?',
    'g',
  );
  final fat = metric(
    r'grasas? totales?|lipidos(?: totales?)?|grasas?(?!\s+(?:saturadas?|trans))|total fat|fat(?!\s+(?:saturated|trans))',
    'g',
  );

  if (kcal == null ||
      protein == null ||
      carbs == null ||
      fat == null ||
      kcal > 950 ||
      protein > 100 ||
      carbs > 100 ||
      fat > 100) {
    return null;
  }

  // Case 1: Clear 100 g / 100 ml column without conflicting per-serving-only header
  if (basis100.length == 1 && !hasPerServingText) {
    final unit = basis100.single.group(1) ?? 'g';
    return LabelReadOutcome(
      food: FoodResult(
        name: 'Producto de la etiqueta',
        serving: '100 $unit',
        source: 'Lectura en el dispositivo',
        calories: kcal,
        protein: protein,
        carbs: carbs,
        fat: fat,
      ),
      needsServingPrompt: false,
      detectedServingGrams: 100,
      unit: unit,
    );
  }

  // Case 2: Detected explicit serving size (e.g. "Porción: 30 g") — normalize to 100 g/ml
  if (servingMatch != null) {
    final grams = double.tryParse(servingMatch.group(1)!.replaceAll(',', '.'));
    final unit = servingMatch.group(2) ?? 'g';
    if (grams != null && grams >= 5 && grams <= 1000) {
      final scale = 100.0 / grams;
      final normKcal = kcal * scale;
      if (normKcal <= 950) {
        return LabelReadOutcome(
          food: FoodResult(
            name: 'Producto de la etiqueta',
            serving: '100 $unit',
            source:
                'Lectura en el dispositivo (porción ${grams.round()} $unit)',
            calories: normKcal,
            protein: (protein * scale).clamp(0, 100),
            carbs: (carbs * scale).clamp(0, 100),
            fat: (fat * scale).clamp(0, 100),
          ),
          needsServingPrompt: false,
          detectedServingGrams: grams,
          unit: unit,
        );
      }
    }
  }

  // Case 3: Values found, but serving size is missing or ambiguous -> ask the user!
  final unit = basis100.isNotEmpty ? (basis100.first.group(1) ?? 'g') : 'g';
  return LabelReadOutcome(
    food: FoodResult(
      name: 'Producto de la etiqueta',
      serving: '100 $unit',
      source: 'Lectura en el dispositivo',
      calories: kcal,
      protein: protein,
      carbs: carbs,
      fat: fat,
    ),
    needsServingPrompt: true,
    unit: unit,
  );
}
