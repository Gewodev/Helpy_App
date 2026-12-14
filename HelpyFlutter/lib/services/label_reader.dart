import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import '../models/food_result.dart';

Future<FoodResult?> readFoodLabel(String imagePath) async {
  final recognizer = TextRecognizer(script: TextRecognitionScript.latin);
  try {
    final result = await recognizer.processImage(
      InputImage.fromFilePath(imagePath),
    );
    return parseFoodLabel(result.text);
  } finally {
    await recognizer.close();
  }
}

FoodResult? parseFoodLabel(String text) {
  final normalized = text
      .replaceAll('\r', '')
      .toLowerCase()
      .replaceAll('á', 'a')
      .replaceAll('é', 'e')
      .replaceAll('í', 'i')
      .replaceAll('ó', 'o')
      .replaceAll('ú', 'u');
  final basis = RegExp(r'\b100\s*(ml|g)\b').allMatches(normalized).toList();
  if (basis.length != 1 ||
      RegExp(
        r'\b(?:por\s+(?:porcion|racion)|per\s+serving)\b',
      ).hasMatch(normalized)) {
    return null;
  }
  double? metric(String titles, String units) {
    final rows = normalized
        .split('\n')
        .where((row) => RegExp('^\\s*(?:$titles)\\b').hasMatch(row));
    if (rows.length != 1) return null;
    var row = rows.single;
    if (units == 'kcal') {
      final kj = RegExp(r'\b\d+(?:[.,]\d+)?\s*kj\b');
      if (kj.allMatches(row).length > 1) return null;
      row = row.replaceFirst(kj, '');
    }
    if (RegExp(r'\d+(?:[.,]\d+)?').allMatches(row).length != 1) return null;
    final values = RegExp('(\\d+(?:[.,]\\d+)?)\\s*$units\\b').allMatches(row);
    if (values.length != 1) return null;
    return double.tryParse(values.single[1]!.replaceAll(',', '.'));
  }

  final kcal = metric('energia|valor energetico|calorias|energy', 'kcal');
  final protein = metric(r'proteinas?|proteins?', 'g');
  final carbs = metric(
    r'carbohidratos(?: totales?)?|hidratos de carbono|carbohydrates?',
    'g',
  );
  final fat = metric(
    r'grasas? totales?|lipidos(?: totales?)?|grasas?(?!\s+(?:saturadas?|trans))|total fat',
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
  return FoodResult(
    name: 'Producto de la etiqueta',
    serving: '100 ${basis.single[1]}',
    source: 'Lectura en el dispositivo',
    calories: kcal,
    protein: protein,
    carbs: carbs,
    fat: fat,
  );
}
