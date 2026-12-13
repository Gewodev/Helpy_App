import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../models/food_result.dart';
import 'api_config.dart';

class GeminiException implements Exception {
  final String message;
  const GeminiException(this.message);
  @override
  String toString() => message;
}

/// Food photo / label analysis with Gemini (REST, structured JSON output).
class GeminiService {
  static final GeminiService instance = GeminiService._();
  GeminiService._();

  static const _model = 'gemini-2.5-flash';
  static const _timeout = Duration(seconds: 40);

  static const _prompt = '''
Eres un nutricionista experto. Analiza la imagen.
- Si es un plato de comida: identifícalo y estima la porción visible.
- Si es una etiqueta nutricional o un empaque: extrae los valores por porción.
- Si no hay comida en la imagen: devuelve name "Sin comida" y todos los valores en 0.
Responde en español.''';

  Future<FoodResult> analyzeFoodImage(Uint8List imageBytes, {String mode = 'Comida'}) async {
    final apiKey = ApiConfig.geminiKey;
    if (apiKey == null) {
      throw const GeminiException(
          'IA no configurada: agrega GEMINI_API_KEY en assets/.env y reinstala la app.');
    }

    final body = jsonEncode({
      'contents': [
        {
          'parts': [
            {'text': '$_prompt\nModo seleccionado: $mode.'},
            {
              'inline_data': {'mime_type': 'image/jpeg', 'data': base64Encode(imageBytes)}
            },
          ]
        }
      ],
      'generationConfig': {
        'temperature': 0.2,
        'responseMimeType': 'application/json',
        'responseSchema': {
          'type': 'OBJECT',
          'properties': {
            'name': {'type': 'STRING'},
            'serving': {'type': 'STRING'},
            'calories': {'type': 'INTEGER'},
            'protein': {'type': 'INTEGER'},
            'carbs': {'type': 'INTEGER'},
            'fat': {'type': 'INTEGER'},
          },
          'required': ['name', 'calories', 'protein', 'carbs', 'fat'],
        },
      },
    });

    final http.Response res;
    try {
      res = await http
          .post(
            Uri.parse(
                'https://generativelanguage.googleapis.com/v1beta/models/$_model:generateContent'),
            headers: {'Content-Type': 'application/json', 'x-goog-api-key': apiKey},
            body: body,
          )
          .timeout(_timeout);
    } catch (e) {
      debugPrint('Gemini network error: $e');
      throw const GeminiException('Sin conexión. Revisa tu internet e inténtalo de nuevo.');
    }

    if (res.statusCode != 200) {
      debugPrint('Gemini ${res.statusCode}: ${res.body}');
      throw GeminiException(switch (res.statusCode) {
        400 || 403 => 'La API key de Gemini no es válida.',
        429 => 'Límite de uso de la IA alcanzado. Intenta más tarde.',
        _ => 'El servicio de IA falló (${res.statusCode}).',
      });
    }

    try {
      final data = jsonDecode(res.body) as Map<String, dynamic>;
      final text = data['candidates']?[0]?['content']?['parts']?[0]?['text'] as String?;
      if (text == null) throw const FormatException('empty');
      return FoodResult.fromJson(jsonDecode(text) as Map<String, dynamic>);
    } catch (e) {
      debugPrint('Gemini parse error: $e');
      throw const GeminiException('No se pudo interpretar la imagen. Prueba otra foto.');
    }
  }
}
