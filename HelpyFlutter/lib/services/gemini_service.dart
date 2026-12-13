import 'dart:convert';
import 'dart:typed_data';
import 'package:http/http.dart' as http;
import '../models/food_result.dart';
import 'food_search_service.dart';

class GeminiService {
  static final instance = GeminiService();
  static const _endpoint = String.fromEnvironment('HELPY_PHOTO_API');
  final _client = http.Client();

  Uri? get _uri {
    final uri = Uri.tryParse(_endpoint);
    return uri != null && uri.scheme == 'https' && uri.host.isNotEmpty
        ? uri
        : null;
  }

  bool get isConfigured => _uri != null;

  Future<FoodResult?> analyzeFoodImage(Uint8List bytes, String mimeType) async {
    final uri = _uri;
    if (uri == null) throw StateError('Estimación de platos no configurada');
    if (bytes.isEmpty || bytes.length > 1500000) {
      throw const FormatException('La imagen debe pesar menos de 1,5 MB.');
    }
    final response = await _client
        .post(uri, headers: {'Content-Type': mimeType}, body: bytes)
        .timeout(const Duration(seconds: 18));
    if (response.statusCode == 422) return null;
    if (response.statusCode == 429) {
      throw const FormatException(
        'Se alcanzó el límite de análisis por ahora.',
      );
    }
    if (response.statusCode != 200) {
      throw const FormatException(
        'La estimación no está disponible por ahora.',
      );
    }
    final json = jsonDecode(utf8.decode(response.bodyBytes));
    if (json is! Map<String, dynamic>) return null;
    final catalog = await FoodSearchService.loadCatalog();
    return calculatePhotoNutrition(json, {
      for (final item in catalog.entries) item.key: item.value.food,
    });
  }
}

FoodResult? calculatePhotoNutrition(
  Map<String, dynamic> data,
  Map<String, FoodResult> catalog,
) {
  final name = data['name'];
  final parts = data['ingredients'];
  if (name is! String ||
      name.trim().isEmpty ||
      name.length > 100 ||
      parts is! List ||
      parts.isEmpty ||
      parts.length > 8) {
    return null;
  }
  var kcal = 0.0, proteins = 0.0, carbs = 0.0, fat = 0.0, total = 0.0;
  final description = <String>[];
  for (final part in parts) {
    if (part is! Map) return null;
    final amount = part['grams'];
    final confidence = part['confidence'];
    final food = catalog[part['id']];
    if (food == null ||
        amount is! num ||
        !amount.isFinite ||
        amount < 1 ||
        amount > 900 ||
        confidence is! num ||
        !confidence.isFinite ||
        confidence < 0 ||
        confidence > 1) {
      return null;
    }
    final factor = amount / 100;
    kcal += food.calories * factor;
    proteins += food.protein * factor;
    carbs += food.carbs * factor;
    fat += food.fat * factor;
    total += amount;
    description.add(
      '${food.name} · ${amount.round()} g${confidence < .75 ? ' (por confirmar)' : ''}',
    );
  }
  if (total > 1500) return null;
  return FoodResult(
    name: name.trim(),
    serving: 'porción estimada',
    source: 'Estimación por foto · datos USDA',
    details: description.join('\n'),
    calories: kcal,
    protein: proteins,
    carbs: carbs,
    fat: fat,
  );
}
