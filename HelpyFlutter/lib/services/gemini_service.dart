import 'dart:convert';
import 'dart:typed_data';
import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/food_result.dart';
import '../models/training_set.dart';
import '../models/user_profile.dart';
import '../models/workout_routine.dart';
import 'connectivity_service.dart';
import 'food_search_service.dart';

class GeminiService {
  static final instance = GeminiService();
  static const _workerFallbackEndpoint =
      'https://helpy-photo.maxcerronbarrial.workers.dev/estimate';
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
    return _workerFallbackEndpoint;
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

  Uri? get _supabaseFnUri {
    final supa = _supabaseUrl.trim();
    if (supa.isEmpty) return null;
    final clean = supa.endsWith('/')
        ? supa.substring(0, supa.length - 1)
        : supa;
    final uri = Uri.tryParse('$clean/functions/v1/analyze-food');
    return uri != null && uri.scheme == 'https' && uri.host.isNotEmpty
        ? uri
        : null;
  }

  Uri? _workerSibling(String segment) {
    final base = _uri;
    if (base == null || base.path.contains('/functions/v1/')) return null;
    final p = base.path;
    final nextPath = p.endsWith('/estimate')
        ? '${p.substring(0, p.length - '/estimate'.length)}/$segment'
        : (p.isEmpty || p == '/' ? '/$segment' : '$p/$segment');
    return base.replace(path: nextPath);
  }

  Uri? get _routineUri => _workerSibling('routine') ?? _supabaseFnUri;
  Uri? get _labelUri => _workerSibling('label') ?? _supabaseFnUri;
  Uri? get _planUri => _workerSibling('plan');

  /// Public HTTPS origin used by fast L2/L3 barcode cascade (`/barcode/:code`).
  Uri? get barcodeBaseUri {
    final base = _uri;
    if (base == null || base.path.contains('/functions/v1/')) {
      return Uri.tryParse('https://helpy-photo.maxcerronbarrial.workers.dev');
    }
    final p = base.path;
    final root = p.endsWith('/estimate')
        ? p.substring(0, p.length - '/estimate'.length)
        : '';
    return base.replace(path: root, query: null);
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

  Map<String, String> _headersFor(
    Uri uri,
    String contentType, {
    String? task,
    String? gtin13,
  }) {
    final headers = <String, String>{'Content-Type': contentType};
    if (gtin13 != null && gtin13.trim().isNotEmpty) {
      headers['X-Helpy-GTIN13'] = gtin13.trim();
    }
    if (uri.path.contains('/functions/v1/')) {
      if (_supabasePublishableKey.isNotEmpty) {
        headers['apikey'] = _supabasePublishableKey;
      }
      final token = _currentBearerToken();
      if (token != null && token.isNotEmpty) {
        headers['Authorization'] = 'Bearer $token';
      }
      if (task != null) headers['X-Helpy-Task'] = task;
    }
    return headers;
  }

  Future<http.Response> _postWithFailover({
    required Uri primary,
    Uri? fallback,
    required String contentType,
    required Object body,
    String? task,
    String? gtin13,
    Duration timeout = const Duration(seconds: 22),
  }) async {
    final client = _client ??= http.Client();
    http.Response? lastResponse;
    try {
      lastResponse = await client
          .post(
            primary,
            headers: _headersFor(
              primary,
              contentType,
              task: task,
              gtin13: gtin13,
            ),
            body: body,
          )
          .timeout(timeout);
      ConnectivityService.instance.markOnline();
      if (lastResponse.statusCode != 401 &&
          lastResponse.statusCode != 429 &&
          lastResponse.statusCode < 500) {
        return lastResponse;
      }
    } on Exception catch (error) {
      if (fallback == null) {
        final offline = ConnectivityService.isNetworkError(error);
        if (offline) ConnectivityService.instance.markOffline();
        throw FormatException(
          offline
              ? 'Sin conexión a internet. Conéctate para que Helpy analice tu imagen.'
              : 'No pudimos conectar con el servicio de estimación. Puedes guardar la foto manualmente.',
        );
      }
    }

    if (fallback != null && fallback.toString() != primary.toString()) {
      final token = _currentBearerToken();
      final canTryFallback =
          !fallback.path.contains('/functions/v1/') ||
          (token != null && token.isNotEmpty);
      if (canTryFallback) {
        try {
          final res = await client
              .post(
                fallback,
                headers: _headersFor(
                  fallback,
                  contentType,
                  task: task,
                  gtin13: gtin13,
                ),
                body: body,
              )
              .timeout(timeout);
          ConnectivityService.instance.markOnline();
          return res;
        } on Exception {
          // Return primary response if available, else throw below.
        }
      }
    }

    if (lastResponse != null) return lastResponse;
    throw const FormatException(
      'Sin conexión a internet. Conéctate para que Helpy analice tu imagen.',
    );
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
    final fallback = uri.path.contains('/functions/v1/')
        ? Uri.tryParse(_workerFallbackEndpoint)
        : _supabaseFnUri;
    final response = await _postWithFailover(
      primary: uri,
      fallback: fallback,
      contentType: mimeType,
      body: bytes,
      task: 'estimate',
      timeout: const Duration(seconds: 24),
    );
    if (response.statusCode == 401) {
      throw const FormatException(
        'Inicia sesión en tu cuenta para usar el análisis visual de Helpy.',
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

  /// OCR fallback via Gemini Vision when on-device ML Kit cannot read a nutrition label.
  Future<FoodResult?> analyzeLabelImage(
    Uint8List bytes,
    String mimeType, {
    String? gtin13,
  }) async {
    final uri = _labelUri;
    if (uri == null) return null;
    if (mimeType != 'image/jpeg' && mimeType != 'image/png') {
      throw const FormatException('Elige una imagen JPG o PNG.');
    }
    if (bytes.isEmpty || bytes.length > 1500000) {
      throw const FormatException('La imagen debe pesar menos de 1,5 MB.');
    }
    final http.Response response;
    try {
      response = await _postWithFailover(
        primary: uri,
        fallback: _supabaseFnUri,
        contentType: mimeType,
        body: bytes,
        task: 'label',
        gtin13: gtin13,
        timeout: const Duration(seconds: 20),
      );
    } on FormatException {
      return null;
    }
    if (response.statusCode == 422) return null;
    if (response.statusCode == 429) {
      throw const FormatException('Se alcanzó el límite de lectura por ahora.');
    }
    if (response.statusCode != 200) return null;
    final Object? decoded;
    try {
      decoded = jsonDecode(utf8.decode(response.bodyBytes));
    } catch (_) {
      return null;
    }
    if (decoded is! Map<String, dynamic> || decoded['per100g'] is! Map) {
      return null;
    }
    final per = decoded['per100g'] as Map;
    final unit = (decoded['baseUnit'] as String?) == 'ml' ? 'ml' : 'g';
    final name = (decoded['productName'] as String?)?.trim() ?? '';
    if (name.isEmpty) return null;
    final brand = (decoded['brandName'] as String?)?.trim();
    final atwaterOk = decoded['atwaterOk'] != false;
    final delta = (decoded['atwaterDeltaPct'] as num?)?.toDouble();
    final notes = <String>[
      if (brand != null && brand.isNotEmpty) 'Marca $brand',
      if (!atwaterOk && delta != null)
        'Revisa los valores (diferencia energética ${delta.round()}%)',
      'Extraído por OCR desde la etiqueta',
    ];
    return FoodResult(
      name: normalizeFoodDisplayName(
        rawName: name,
        rawBrand: brand,
        unit: unit,
      ),
      brand: brand?.isNotEmpty == true ? brand : null,
      serving: '100 $unit',
      source: 'Lectura de etiqueta',
      description: notes.join(' · '),
      calories: (per['energyKcal'] as num?)?.toDouble() ?? 0,
      protein: (per['proteinG'] as num?)?.toDouble() ?? 0,
      carbs: (per['carbsG'] as num?)?.toDouble() ?? 0,
      fat: (per['fatG'] as num?)?.toDouble() ?? 0,
    );
  }

  /// Extracts a structured workout routine from a photo/screenshot.
  Future<WorkoutRoutine?> analyzeRoutineFromImage(
    Uint8List bytes,
    String mimeType, {
    double weightKg = 70,
  }) async {
    final uri = _routineUri;
    if (uri == null) throw StateError('Importación de rutinas no configurada');
    if (mimeType != 'image/jpeg' && mimeType != 'image/png') {
      throw const FormatException('Elige una imagen JPG o PNG.');
    }
    if (bytes.isEmpty || bytes.length > 1500000) {
      throw const FormatException('La imagen debe pesar menos de 1,5 MB.');
    }
    final response = await _postWithFailover(
      primary: uri,
      fallback: _supabaseFnUri,
      contentType: mimeType,
      body: bytes,
      task: 'routine',
      timeout: const Duration(seconds: 22),
    );
    if (response.statusCode == 422) return null;
    if (response.statusCode == 429) {
      throw const FormatException(
        'Se alcanzó el límite de análisis por ahora.',
      );
    }
    if (response.statusCode != 200) {
      throw const FormatException(
        'No pudimos interpretar la rutina en este momento.',
      );
    }
    final Object? decoded;
    try {
      decoded = jsonDecode(utf8.decode(response.bodyBytes));
    } catch (_) {
      return null;
    }
    if (decoded is! Map<String, dynamic>) return null;
    return parseAiRoutine(decoded, fallbackLocation: 'En casa');
  }

  Future<WorkoutRoutine?> analyzeRoutineFromText(
    String text, {
    double weightKg = 70,
    String goal = 'Fuerza',
    String level = 'Intermedio',
  }) async {
    final clean = text.trim();
    if (clean.length < 3) return null;
    final uri = _workerSibling('routine');
    if (uri != null) {
      try {
        final response = await (_client ??= http.Client())
            .post(
              uri,
              headers: const {'Content-Type': 'application/json'},
              body: jsonEncode({
                'text': clean,
                'weightKg': weightKg,
                'goal': goal,
                'level': level,
              }),
            )
            .timeout(const Duration(seconds: 15));
        if (response.statusCode == 200) {
          final decoded = jsonDecode(utf8.decode(response.bodyBytes));
          if (decoded is Map<String, dynamic>) {
            final parsed = parseAiRoutine(decoded);
            if (parsed != null) return parsed;
          }
        }
      } on Exception {
        // Fall back seamlessly to local deterministic exercise matcher offline.
      }
    }
    return parseRoutineTextOffline(clean);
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
    'aceite_ajonjoli',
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
  const allowedUnits = <String>{
    'unidad',
    'rebanada',
    'porcion',
    'plato',
    'vaso',
    'taza',
  };
  final rawCount = data['servingCount'];
  final detectedCount = rawCount is num && rawCount.isFinite
      ? rawCount.toInt().clamp(1, 12)
      : 1;
  final rawUnit = (data['servingUnit'] as String? ?? 'porcion')
      .toLowerCase()
      .replaceAll('ó', 'o')
      .trim();
  final detectedUnit = allowedUnits.contains(rawUnit) ? rawUnit : 'porcion';
  final servingLabel = detectedCount > 1
      ? '$detectedCount ${detectedUnit == 'porcion'
            ? 'porciones'
            : detectedUnit == 'unidad'
            ? 'unidades'
            : '${detectedUnit}s'}'
      : (detectedUnit == 'porcion' ? 'porción estimada' : '1 $detectedUnit');
  return FoodResult(
    name: name.trim(),
    serving: servingLabel,
    source: 'Estimación por foto',
    details: description.join('\n'),
    description:
        'Plato compuesto estimado desde tu foto (total visible). Ajusta los gramos o excluye cualquier ingrediente y condimento antes de guardar.',
    detectedCount: detectedCount,
    detectedUnit: detectedUnit,
    ingredients: List<FoodIngredient>.unmodifiable(structuredIngredients),
    calories: kcal,
    protein: proteins,
    carbs: carbs,
    fat: fat,
  );
}

WorkoutRoutine? parseAiRoutine(
  Map<String, dynamic> data, {
  String fallbackLocation = 'Gimnasio',
}) {
  final rawName = data['name'];
  final rawLocation = data['location'];
  final rawDays = data['days'];
  final rawExercises = data['exercises'];
  final rawWarmup = data['warmupIds'];
  final rawCooldown = data['cooldownIds'];
  final rawRest = data['restSeconds'];
  if (rawExercises is! List || rawExercises.isEmpty) return null;

  List<String> resolveStageIds(dynamic list) {
    if (list is! List) return const [];
    final stageSeen = <String>{};
    final out = <String>[];
    for (final rawId in list) {
      if (rawId is String &&
          exerciseById.containsKey(rawId) &&
          stageSeen.add(rawId)) {
        out.add(rawId);
        if (out.length >= 6) break;
      }
    }
    return out;
  }

  final warmupIds = resolveStageIds(rawWarmup);
  final cooldownIds = resolveStageIds(rawCooldown);
  final restSeconds = rawRest is num && rawRest.isFinite
      ? ((rawRest.toInt() / 15).round() * 15).clamp(30, 180)
      : 60;

  final seen = <String>{};
  final specs = <RoutineExerciseSpec>[];
  final ids = <String>[];
  for (final item in rawExercises) {
    if (item is! Map) continue;
    final id = item['id'];
    if (id is! String || !exerciseById.containsKey(id) || !seen.add(id)) {
      continue;
    }
    final ex = exerciseById[id]!;
    final sets = ((item['sets'] as num?)?.toInt() ?? 3).clamp(1, 8);
    final reps =
        ((item['reps'] as num?)?.toInt() ??
                (ex.isTimed ? ex.defaultHoldSeconds : 10))
            .clamp(1, 300);
    final durRaw = (item['durationSeconds'] as num?)?.toInt();
    final loadRaw = (item['loadKg'] as num?)?.toDouble();
    final loadKg = loadRaw != null && loadRaw > 0
        ? (loadRaw * 2).round() / 2.0
        : null;
    ids.add(id);
    specs.add(
      RoutineExerciseSpec(
        exerciseId: id,
        sets: sets,
        reps: reps,
        loadKg: ex.isTimed ? null : loadKg,
        durationSeconds: ex.isTimed || (durRaw != null && durRaw >= 10)
            ? (durRaw ?? reps).clamp(10, 300)
            : null,
      ),
    );
    if (ids.length >= 12) break;
  }
  if (ids.isEmpty) return null;

  final days = rawDays is List
      ? (rawDays
            .whereType<num>()
            .map((d) => d.toInt())
            .where((d) => d >= 1 && d <= 7)
            .toSet()
            .toList()
          ..sort())
      : <int>[];
  final locStr = rawLocation is String ? rawLocation.trim() : fallbackLocation;
  final cleanLoc = locStr == 'En casa' || locStr == 'Gimnasio'
      ? locStr
      : (ids.every((id) => exerciseById[id]!.isHomeFriendly)
            ? 'En casa'
            : 'Gimnasio');
  final name = rawName is String && rawName.trim().isNotEmpty
      ? rawName.trim()
      : 'Rutina importada';

  return WorkoutRoutine(
    name: name.length > 48 ? name.substring(0, 48).trim() : name,
    location: cleanLoc,
    exerciseIds: List.unmodifiable(ids),
    exerciseSpecs: List.unmodifiable(specs),
    warmupIds: List.unmodifiable(warmupIds),
    cooldownIds: List.unmodifiable(cooldownIds),
    restSeconds: restSeconds,
    scheduledWeekdays: List.unmodifiable(days),
    defaultSets: specs.first.sets,
    defaultReps: specs.first.reps,
    createdAt: DateTime.now().millisecondsSinceEpoch,
  );
}

WorkoutRoutine? parseRoutineTextOffline(String text) {
  final lower = FoodSearchService.normalizeQuery(text);
  if (lower.isEmpty) return null;

  const dayAliases = <String, int>{
    'lunes': 1,
    'martes': 2,
    'miercoles': 3,
    'jueves': 4,
    'viernes': 5,
    'sabado': 6,
    'domingo': 7,
  };
  final days = <int>[
    for (final e in dayAliases.entries)
      if (RegExp('\\b${e.key}\\b').hasMatch(lower)) e.value,
  ]..sort();

  const keywordIds = <String, String>{
    'ab coaster': 'Ab_Coaster_Knee_Tuck',
    'deslizador abdominal': 'Ab_Coaster_Knee_Tuck',
    'silla romana': 'Captains_Chair_Knee_Raise',
    'rodillas colgado': 'Hanging_Knee_Raise',
    'dominadas neutras': 'Neutral_Grip_Pullups',
    'dominadas': 'Pullups',
    'pullup': 'Pullups',
    'chinup': 'Chinups',
    'press de banca': 'Barbell_Bench_Press_-_Medium_Grip',
    'press banca': 'Barbell_Bench_Press_-_Medium_Grip',
    'flexiones': 'Pushups',
    'lagartijas': 'Pushups',
    'fondos': 'Bench_Dips',
    'sentadilla': 'Bodyweight_Squat',
    'peso muerto': 'Barbell_Deadlift',
    'zancadas': 'Dumbbell_Lunges',
    'plancha': 'Plank_Hold',
    'banda': 'Resistance_Band_Row',
    'liga': 'Resistance_Band_Row',
    'cuerda': 'Jump_Rope',
    'hip thrust': 'Barbell_Hip_Thrust',
    'curl': 'Dumbbell_Bicep_Curl',
    'remo': 'One_Arm_Dumbbell_Row',
    'hombro': 'Dumbbell_Shoulder_Press',
  };

  final lines = text
      .split(RegExp(r'[\n,;]+'))
      .map((s) => s.trim())
      .where((s) => s.isNotEmpty)
      .toList();
  final specs = <RoutineExerciseSpec>[];
  final seen = <String>{};

  for (final chunk in lines) {
    final chunkNorm = FoodSearchService.normalizeQuery(chunk);
    Exercise? match;
    for (final entry in keywordIds.entries) {
      if (chunkNorm.contains(entry.key)) {
        match = exerciseById[entry.value];
        if (match != null) break;
      }
    }
    match ??= exercises.where((ex) {
      final exNorm = FoodSearchService.normalizeQuery(ex.name);
      return chunkNorm.contains(exNorm) ||
          (chunkNorm.length >= 4 && exNorm.contains(chunkNorm));
    }).firstOrNull;
    if (match == null || !seen.add(match.id)) continue;

    final sr = RegExp(r'(\d+)\s*[x×]\s*(\d+)').firstMatch(chunkNorm);
    final loadM = RegExp(r'(\d+(?:[.,]\d+)?)\s*kg').firstMatch(chunkNorm);
    final sets = sr != null ? int.parse(sr.group(1)!).clamp(1, 8) : 3;
    final reps = sr != null
        ? int.parse(sr.group(2)!).clamp(1, 120)
        : (match.isTimed ? match.defaultHoldSeconds : 10);
    final loadKg = loadM != null
        ? double.tryParse(loadM.group(1)!.replaceAll(',', '.'))
        : null;
    specs.add(
      RoutineExerciseSpec(
        exerciseId: match.id,
        sets: sets,
        reps: reps,
        loadKg: match.isTimed ? null : loadKg,
        durationSeconds: match.isTimed ? reps.clamp(10, 300) : null,
      ),
    );
    if (specs.length >= 10) break;
  }
  if (specs.isEmpty) return null;

  final loc =
      lower.contains('casa') ||
          specs.every((s) => exerciseById[s.exerciseId]!.isHomeFriendly)
      ? 'En casa'
      : 'Gimnasio';
  return WorkoutRoutine(
    name: 'Rutina importada',
    location: loc,
    exerciseIds: List.unmodifiable([for (final s in specs) s.exerciseId]),
    exerciseSpecs: List.unmodifiable(specs),
    scheduledWeekdays: List.unmodifiable(days),
    defaultSets: specs.first.sets,
    defaultReps: specs.first.reps,
    createdAt: DateTime.now().millisecondsSinceEpoch,
  );
}

class PersonalizedPlanInsight {
  const PersonalizedPlanInsight({
    required this.source,
    required this.headline,
    required this.summary,
    required this.keyTips,
    required this.rhythmNote,
    required this.nutritionFocus,
    required this.trainingFocus,
    required this.calories,
    required this.proteinG,
    required this.carbsG,
    required this.fatG,
  });

  final String source;
  final String headline;
  final String summary;
  final List<String> keyTips;
  final String rhythmNote;
  final String nutritionFocus;
  final String trainingFocus;
  final int calories;
  final int proteinG;
  final int carbsG;
  final int fatG;
}

extension GeminiPersonalizedPlanExt on GeminiService {
  Future<PersonalizedPlanInsight> generatePersonalizedPlan(
    UserProfile profile, {
    required DietType dietType,
    required int weeklyDays,
    required int baseCalories,
    required int baseProtein,
    required int baseCarbs,
    required int baseFat,
    List<String> obstacles = const [],
    List<String> secondaryGoals = const [],
  }) async {
    final fallback = _buildLocalPlanInsight(
      profile,
      dietType: dietType,
      weeklyDays: weeklyDays,
      baseCalories: baseCalories,
      baseProtein: baseProtein,
      baseCarbs: baseCarbs,
      baseFat: baseFat,
      obstacles: obstacles,
      secondaryGoals: secondaryGoals,
    );
    final uri = _planUri;
    if (uri == null) return fallback;
    try {
      final client = _client ??= http.Client();
      final res = await client
          .post(
            uri,
            headers: _headersFor(uri, 'application/json'),
            body: jsonEncode({
              'sex': profile.sex,
              'age': profile.effectiveAge.round(),
              'heightCm': profile.height.round(),
              'weightKg': profile.weight,
              'targetWeightKg': profile.targetWeight,
              'weeklyRateKg': profile.weeklyRate,
              'mainGoal': profile.mainGoal,
              'activityLevel': profile.activityLevel,
              'weeklyDays': weeklyDays,
              'dietType': dietType.code,
              'obstacles': obstacles,
              'secondaryGoals': secondaryGoals,
              'allergies': profile.allergies,
              'bmr': profile.bmr.round(),
              'tdee': profile.tdee.round(),
              'targetCalories': baseCalories,
              'proteinG': baseProtein,
              'carbsG': baseCarbs,
              'fatG': baseFat,
            }),
          )
          .timeout(const Duration(seconds: 8));
      if (res.statusCode != 200) return fallback;
      final data = jsonDecode(utf8.decode(res.bodyBytes));
      if (data is! Map<String, dynamic>) return fallback;
      final summary = (data['summary'] as String? ?? '').trim();
      if (summary.isEmpty) return fallback;
      final rawTips = data['keyTips'];
      final tips = rawTips is List
          ? rawTips
                .map((e) => '$e'.trim())
                .where((s) => s.isNotEmpty)
                .take(3)
                .toList()
          : fallback.keyTips;
      final safeMin = profile.safeMinCalories;
      int clampNum(dynamic v, int base, int lo, int hi) {
        final n = (v is num) ? v.round() : base;
        final low = (base * 0.92).round().clamp(lo, hi);
        final high = (base * 1.08).round().clamp(lo, hi);
        return n.clamp(low, high);
      }

      return PersonalizedPlanInsight(
        source: (data['source'] as String? ?? 'helpy_ai').trim(),
        headline: (data['headline'] as String? ?? fallback.headline).trim(),
        summary: summary,
        keyTips: tips.isEmpty ? fallback.keyTips : tips,
        rhythmNote: (data['rhythmNote'] as String? ?? fallback.rhythmNote)
            .trim(),
        nutritionFocus:
            (data['nutritionFocus'] as String? ?? fallback.nutritionFocus)
                .trim(),
        trainingFocus:
            (data['trainingFocus'] as String? ?? fallback.trainingFocus).trim(),
        calories: clampNum(data['calories'], baseCalories, safeMin, 6000),
        proteinG: clampNum(
          data['proteinG'],
          baseProtein,
          (profile.weight * 1.2).round(),
          360,
        ),
        carbsG: clampNum(data['carbsG'], baseCarbs, 20, 900),
        fatG: clampNum(
          data['fatG'],
          baseFat,
          (profile.weight * 0.55).round(),
          250,
        ),
      );
    } catch (_) {
      return fallback;
    }
  }

  PersonalizedPlanInsight _buildLocalPlanInsight(
    UserProfile profile, {
    required DietType dietType,
    required int weeklyDays,
    required int baseCalories,
    required int baseProtein,
    required int baseCarbs,
    required int baseFat,
    required List<String> obstacles,
    required List<String> secondaryGoals,
  }) {
    final tdee = profile.tdee.round();
    final delta = baseCalories - tdee;
    final goalLower = profile.mainGoal.toLowerCase();
    final headline = goalLower.contains('bajar') || goalLower.contains('grasa')
        ? 'Déficit sostenible de ${delta.abs()} kcal/día'
        : goalLower.contains('aumentar') || goalLower.contains('musc')
        ? 'Superávit limpio de +${delta.abs()} kcal/día'
        : goalLower.contains('recomp')
        ? 'Recomposición corporal'
        : goalLower.contains('rendim') || goalLower.contains('fuerza')
        ? 'Fuerza y rendimiento'
        : 'Mantenimiento y energía';
    final obs = obstacles.isNotEmpty ? obstacles.first.toLowerCase() : null;
    final sec = secondaryGoals.isNotEmpty
        ? secondaryGoals.first.toLowerCase()
        : null;
    final ageNote = profile.isInBiologicalGrowthAge
        ? ' En tu etapa de desarrollo cuidamos tu energía sin déficits agresivos.'
        : '';
    final summary =
        'Con ${profile.weight.toStringAsFixed(1)} kg y $weeklyDays sesiones/sem, Helpy calibró $baseCalories kcal (mantenimiento $tdee kcal) para ${profile.mainGoal.toLowerCase()}${sec != null ? ' y $sec' : ''}${obs != null ? ', priorizando soluciones para $obs' : ''}.$ageNote';
    final rhythmNote =
        (profile.targetWeight != null &&
            profile.weeklyRate > 0 &&
            (profile.targetWeight! - profile.weight).abs() >= 0.5)
        ? 'Ritmo estimado: ${profile.weeklyRate.toStringAsFixed(2).replaceAll('.', ',')} kg/sem (~${((profile.targetWeight! - profile.weight).abs() / profile.weeklyRate).ceil()} sem hacia ${profile.targetWeight!.toStringAsFixed(1)} kg).'
        : 'Ritmo equilibrado para sostener energía, fuerza y constancia real.';
    return PersonalizedPlanInsight(
      source: 'helpy_deterministic',
      headline: headline,
      summary: summary,
      keyTips: [
        'Reparte $baseProtein g de proteína en 3–4 comidas para mayor saciedad y recuperación.',
        obs != null && (obs.contains('tiempo') || obs.contains('horario'))
            ? 'Prepara tus proteínas y carbohidratos base en bloque 2 veces por semana.'
            : 'Registra tus comidas y peso al menos 14 días para que Helpy recalibre tu gasto real.',
        weeklyDays >= 4
            ? 'Concentra carbohidratos antes y después de entrenar para sostener intensidad.'
            : 'Suma caminatas diarias (7 000–9 000 pasos) para mejorar tu gasto sin fatiga.',
      ],
      rhythmNote: rhythmNote,
      nutritionFocus:
          '${dietType.label}: $baseProtein g P · $baseCarbs g C · $baseFat g G.',
      trainingFocus: weeklyDays >= 5
          ? '$weeklyDays días/sem · Empuje/Tirón/Pierna o Torso/Pierna.'
          : weeklyDays >= 3
          ? '$weeklyDays días/sem · Torso/Pierna o Full Body progresivo.'
          : '$weeklyDays días/sem · Full Body eficiente de técnica sólida.',
      calories: baseCalories,
      proteinG: baseProtein,
      carbsG: baseCarbs,
      fatG: baseFat,
    );
  }
}
