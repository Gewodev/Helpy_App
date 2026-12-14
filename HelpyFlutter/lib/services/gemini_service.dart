import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../database/database_helper.dart';
import '../models/food_result.dart';
import 'food_search_service.dart';

/// Validates and normalizes an HTTPS Helpy Photo Worker URL.
String? normalizePhotoEndpoint(String? raw) {
  final trimmed = raw?.trim();
  if (trimmed == null || trimmed.isEmpty) return null;
  final uri = Uri.tryParse(trimmed);
  if (uri == null ||
      uri.scheme != 'https' ||
      uri.host.isEmpty ||
      uri.userInfo.isNotEmpty) {
    return null;
  }
  if (uri.path.isEmpty || uri.path == '/') {
    return uri.replace(path: '/estimate').toString();
  }
  return uri.toString();
}

class GeminiService {
  static final instance = GeminiService();
  static const settingKey = 'photo_api_endpoint';
  static const _defaultEndpoint = String.fromEnvironment('HELPY_PHOTO_API');

  GeminiService({
    String? endpoint,
    http.Client? client,
    Future<Map<String, ({FoodResult food, List<String> aliases})>> Function()?
    loadCatalog,
  }) : this._withDeps(
         compileEndpoint: endpoint ?? _defaultEndpoint,
         client: client,
         loadCatalog: loadCatalog ?? FoodSearchService.loadCatalog,
       );

  GeminiService._withDeps({
    required this._compileEndpoint,
    required this._client,
    required this._loadCatalog,
  });

  final String _compileEndpoint;
  String? _customEndpoint;
  http.Client? _client;
  final Future<Map<String, ({FoodResult food, List<String> aliases})>>
  Function()
  _loadCatalog;

  /// Increments when runtime photo AI configuration changes so UI can rebuild.
  final ValueNotifier<int> configRevision = ValueNotifier<int>(0);

  String get effectiveEndpoint => _customEndpoint ?? _compileEndpoint;

  bool get hasCustomEndpoint => _customEndpoint != null;

  String? get configuredHost => _uri?.host;

  Uri? get _uri {
    final normalized = normalizePhotoEndpoint(effectiveEndpoint);
    return normalized == null ? null : Uri.tryParse(normalized);
  }

  bool get isConfigured => _uri != null;

  /// Updates the runtime HTTPS endpoint override. Pass null/empty to revert.
  bool setCustomEndpoint(String? raw) {
    final trimmed = raw?.trim();
    if (trimmed == null || trimmed.isEmpty) {
      if (_customEndpoint != null) {
        _customEndpoint = null;
        configRevision.value++;
      }
      return true;
    }
    final normalized = normalizePhotoEndpoint(trimmed);
    if (normalized == null) return false;
    if (_customEndpoint != normalized) {
      _customEndpoint = normalized;
      configRevision.value++;
    }
    return true;
  }

  Future<void> loadSavedEndpoint({DatabaseHelper? db}) async {
    final saved = await (db ?? DatabaseHelper.instance).getSetting(settingKey);
    if (saved != null && saved.trim().isNotEmpty) {
      setCustomEndpoint(saved);
    }
  }

  Future<bool> saveCustomEndpoint(String? raw, {DatabaseHelper? db}) async {
    if (!setCustomEndpoint(raw)) return false;
    await (db ?? DatabaseHelper.instance).setSetting(
      settingKey,
      _customEndpoint,
    );
    return true;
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
    final http.Response response;
    try {
      response = await (_client ??= http.Client())
          .post(uri, headers: {'Content-Type': mimeType}, body: bytes)
          .timeout(const Duration(seconds: 18));
    } on Exception {
      throw const FormatException(
        'No pudimos conectar con el servicio de estimación. Puedes guardar la foto manualmente.',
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
