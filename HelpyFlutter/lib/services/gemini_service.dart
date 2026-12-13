import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:http/http.dart' as http;
import '../models/food_result.dart';

class GeminiService {
  static final GeminiService instance = GeminiService._();
  GeminiService._();

  String? get _apiKey => dotenv.env['GEMINI_API_KEY'];

  Future<FoodResult?> analyzeFoodImage(Uint8List imageBytes) async {
    final apiKey = _apiKey;
    if (apiKey == null || apiKey.isEmpty || apiKey == 'PLACEHOLDER') {
      return FoodResult(
        name: 'Ensalada César con Pollo',
        calories: 380,
        protein: 28,
        carbs: 12,
        fat: 24,
      );
    }

    final base64Image = base64Encode(imageBytes);

    final prompt = '''
Eres un experto nutricionista. Analiza esta imagen y estima las calorías, proteínas, carbohidratos y grasas.
Si es un código de barras o información nutricional, extrae los datos tal cual.
Si es un plato de comida, estima.
Responde ÚNICAMENTE en este formato JSON, nada más, sin blockquotes:
{
   "name": "Nombre o descripción corta (ej. Pechuga con ensalada)",
   "calories": 400,
   "protein": 35,
   "carbs": 20,
   "fat": 15
}
''';

    try {
      final response = await http.post(
        Uri.parse('https://generativelanguage.googleapis.com/v1beta/models/gemini-2.5-flash:generateContent?key=$apiKey'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'contents': [
            {
              'parts': [
                {'text': prompt},
                {
                  'inlineData': {
                    'mimeType': 'image/jpeg',
                    'data': base64Image,
                  }
                }
              ]
            }
          ],
          'generationConfig': {
            'responseMimeType': 'application/json',
          }
        }),
      );
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final text = data['candidates']?[0]?['content']?['parts']?[0]?['text'] as String?;
        if (text != null) {
          return FoodResult.fromJson(jsonDecode(text));
        }
      }
    } catch (e) {
      // Silently fail
    }
    return null;
  }
}
