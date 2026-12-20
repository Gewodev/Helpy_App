import 'dart:convert';
import 'dart:typed_data';
import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/food_result.dart';
import 'food_search_service.dart';

class GeminiService {
  static final instance = GeminiService();
  static const _defaultEndpoint = String.fromEnvironment('HELPY_PHOTO_API');
  static const _supabaseUrl = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: 'https://gcczueebdtrasvsfpihu.supabase.co',
  );
  static const _supabasePublishableKey = String.fromEnvironment(
    'SUPABASE_PUBLISHABLE_KEY',
    defaultValue: 'sb_publishable_aMq7y9Kw7kH-lvCz8ilF8A_jJLpuYb-',
  );

  static String _resolveDefaultEndpoint() {
    final explicit = _defaultEndpoint.trim();
    if (explicit.isNotEmpty) return explicit;
    final supa = _supabaseUrl.trim();
    if (supa.isNotEmpty) {
      final clean = supa.endsWith('/')
          ? supa.substring(0, supa.length - 1)
          : supa;
      return '$clean/functions/v1/analyze-food';
    }
    return '';
  }

  GeminiService({
    String? endpoint,
    http.Client? client,
    String? Function()? accessTokenProvider,
    Future<Map<String, ({FoodResult food, List<String> aliases})>> Function()?
    loadCatalog,
  }) : this._withDeps(
         endpoint: endpoint ?? _resolveDefaultEndpoint(),
         client: client,
         accessTokenProvider: accessTokenProvider,
         loadCatalog: loadCatalog ?? FoodSearchService.loadCatalog,
       );

  GeminiService._withDeps({
    required this._endpoint,
    required this._client,
    required this._accessTokenProvider,
    required this._loadCatalog,
  });

  final String _endpoint;
  http.Client? _client;
  final String? Function()? _accessTokenProvider;
  final Future<Map<String, ({FoodResult food, List<String> aliases})>>
  Function()
  _loadCatalog;

  Uri? get _uri {
    final uri = Uri.tryParse(_endpoint.trim());
    return uri != null &&
            uri.scheme == 'https' &&
            uri.host.isNotEmpty &&
            uri.userInfo.isEmpty
        ? uri
        : null;
  }

  String? get configuredHost => _uri?.host;

  bool get isConfigured => _uri != null;

  String? _currentBearerToken() {
    if (_accessTokenProvider != null) return _accessTokenProvider();
    try {
      return Supabase.instance.client.auth.currentSession?.accessToken;
    } catch (_) {
      return null;
    }
  }

  Future<FoodResult?> analyzeFoodImage(Uint8List bytes, String mimeType) async {
    final uri = _uri;
    if (uri == null) throw StateError('Estimación de platos no configurada');
    if (mimeType != 'image/jpeg' && mimeType != 'image/png') {
      throw const FormatException('Elige una imagen JPG o PNG.');
    }
    if (bytes.isEmpty || bytes.length > 1500000) {
      throw const FormatException('La imagen debe pesar menos de 1,5 MB.');
    }
    final headers = <String, String>{'Content-Type': mimeType};
    final isSupabaseFn = uri.path.contains('/functions/v1/');
    if (isSupabaseFn) {
      if (_supabasePublishableKey.isNotEmpty) {
        headers['apikey'] = _supabasePublishableKey;
      }
      final token = _currentBearerToken();
      if (token != null && token.isNotEmpty) {
        headers['Authorization'] = 'Bearer $token';
      }
    }
    final http.Response response;
    try {
      response = await (_client ??= http.Client())
          .post(uri, headers: headers, body: bytes)
          .timeout(const Duration(seconds: 24));
    } on Exception {
      throw const FormatException(
        'No pudimos conectar con el servicio de estimación. Puedes guardar la foto manualmente.',
      );
    }
    if (response.statusCode == 401) {
      throw const FormatException(
        'Inicia sesión en tu cuenta en la nube para usar el análisis por foto con IA.',
      );
    }
    if (response.statusCode == 422) return null;
    if (response.statusCode == 413) {
      throw const FormatException('La imagen debe pesar menos de 1,5 MB.');
    }
    if (response.statusCode == 415) {
      throw const FormatException('Elige una imagen JPG o PNG.');
    }
    if (response.statusCode == 429) {
      String? code;
      try {
        final err = jsonDecode(utf8.decode(response.bodyBytes));
        if (err is Map && err['error'] is String) {
          code = err['error'] as String;
        }
      } catch (_) {}
      throw FormatException(
        code == 'daily_limit'
            ? 'Se alcanzó el límite diario de análisis por hoy.'
            : 'Se alcanzó el límite de análisis por ahora.',
      );
    }
    if (response.statusCode != 200) {
      throw const FormatException(
        'La estimación no está disponible por ahora.',
      );
    }
    final Object? json;
    try {
      json = jsonDecode(utf8.decode(response.bodyBytes));
    } catch (_) {
      throw const FormatException(
        'La estimación no está disponible por ahora.',
      );
    }
    if (json is! Map<String, dynamic>) return null;
    final catalog = await _loadCatalog();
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
  final structuredIngredients = <FoodIngredient>[];
  const condimentIds = <String>{
    'salsa_soya',
    'kion',
    'aji_amarillo',
    'rocoto',
    'culantro',
    'albahaca',
    'lemon_juice',
    'mayonesa_ligera',
    'olive_oil',
    'aceituna',
    'tomato_sauce',
    'honey',
    'butter',
    'salsa_criolla',
    'salsa_huancaina',
    'salsa_ocopa',
    'sugar',
  };
  for (final part in parts) {
    if (part is! Map) return null;
    final id = part['id'];
    final amount = part['grams'];
    final confidence = part['confidence'];
    final food = catalog[id];
    if (food == null ||
        food.serving == 'porción' ||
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
    final grams = amount.toDouble();
    final factor = grams / 100.0;
    final partKcal = (food.calories * factor).round();
    final needsConfirm = confidence < .75;
    kcal += food.calories * factor;
    proteins += food.protein * factor;
    carbs += food.carbs * factor;
    fat += food.fat * factor;
    total += grams;
    description.add(
      '${food.name} · ${grams.round()} g · $partKcal kcal${needsConfirm ? ' (por confirmar)' : ''}',
    );
    structuredIngredients.add(
      FoodIngredient(
        name: food.name,
        grams: grams,
        caloriesPer100g: food.calories,
        proteinPer100g: food.protein,
        carbsPer100g: food.carbs,
        fatPer100g: food.fat,
        role: condimentIds.contains(id) ? 'Condimento' : 'Ingrediente',
        needsConfirmation: needsConfirm,
      ),
    );
  }
  if (total > 1500) return null;
  return FoodResult(
    name: name.trim(),
    serving: 'porción estimada',
    source: 'Estimación por foto',
    details: description.join('\n'),
    description:
        'Plato compuesto estimado desde tu foto. Ajusta los gramos o excluye cualquier ingrediente y condimento antes de guardar.',
    ingredients: List<FoodIngredient>.unmodifiable(structuredIngredients),
    calories: kcal,
    protein: proteins,
    carbs: carbs,
    fat: fat,
  );
}
