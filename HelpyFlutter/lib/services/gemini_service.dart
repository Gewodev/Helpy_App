import 'dart:convert';
import 'dart:typed_data';
import 'package:http/http.dart' as http;
import '../models/food_result.dart';
import '../models/training_set.dart';
import '../models/workout_routine.dart';
import 'food_search_service.dart';

class GeminiService {
  static final instance = GeminiService();
  static const _defaultEndpoint = String.fromEnvironment('HELPY_PHOTO_API');

  GeminiService({
    String? endpoint,
    http.Client? client,
    Future<Map<String, ({FoodResult food, List<String> aliases})>> Function()?
    loadCatalog,
  }) : this._withDeps(
         endpoint: endpoint ?? _defaultEndpoint,
         client: client,
         loadCatalog: loadCatalog ?? FoodSearchService.loadCatalog,
       );

  GeminiService._withDeps({
    required this._endpoint,
    required this._client,
    required this._loadCatalog,
  });

  final String _endpoint;
  http.Client? _client;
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

  Uri? get _routineUri {
    final base = _uri;
    if (base == null) return null;
    final p = base.path;
    final nextPath = p.endsWith('/estimate')
        ? '${p.substring(0, p.length - '/estimate'.length)}/routine'
        : (p.isEmpty || p == '/' ? '/routine' : '$p/routine');
    return base.replace(path: nextPath);
  }

  Uri? get _labelUri {
    final base = _uri;
    if (base == null) return null;
    final p = base.path;
    final nextPath = p.endsWith('/estimate')
        ? '${p.substring(0, p.length - '/estimate'.length)}/label'
        : (p.isEmpty || p == '/' ? '/label' : '$p/label');
    return base.replace(path: nextPath);
  }

  /// Scan-to-Add OCR via Gemini Vision fallback when on-device ML Kit cannot read a nutrition label.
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
    final headers = <String, String>{
      'Content-Type': mimeType,
      if (gtin13 != null && gtin13.trim().isNotEmpty)
        'X-Helpy-GTIN13': gtin13.trim(),
    };
    final http.Response response;
    try {
      response = await (_client ??= http.Client())
          .post(uri, headers: headers, body: bytes)
          .timeout(const Duration(seconds: 18));
    } on Exception {
      return null;
    }
    if (response.statusCode == 422) return null;
    if (response.statusCode == 429) {
      throw const FormatException('Se alcanzó el límite de lectura por ahora.');
    }
    if (response.statusCode != 200) return null;
    final decoded = jsonDecode(utf8.decode(response.bodyBytes));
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
      source: 'Lectura IA de etiqueta',
      description: notes.join(' · '),
      calories: (per['energyKcal'] as num?)?.toDouble() ?? 0,
      protein: (per['proteinG'] as num?)?.toDouble() ?? 0,
      carbs: (per['carbsG'] as num?)?.toDouble() ?? 0,
      fat: (per['fatG'] as num?)?.toDouble() ?? 0,
    );
  }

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
    final http.Response response;
    try {
      response = await (_client ??= http.Client())
          .post(uri, headers: {'Content-Type': mimeType}, body: bytes)
          .timeout(const Duration(seconds: 18));
    } on Exception {
      throw const FormatException(
        'No pudimos conectar para leer la imagen de tu rutina.',
      );
    }
    if (response.statusCode == 422) return null;
    if (response.statusCode == 429) {
      throw const FormatException('Se alcanzó el límite de análisis por ahora.');
    }
    if (response.statusCode != 200) {
      throw const FormatException(
        'No pudimos interpretar la rutina en este momento.',
      );
    }
    final decoded = jsonDecode(utf8.decode(response.bodyBytes));
    if (decoded is! Map<String, dynamic>) return null;
    return parseAiRoutine(decoded, fallbackLocation: 'En casa');
  }

  Future<WorkoutRoutine?> analyzeRoutineFromText(
    String text, {
    double weightKg = 70,
  }) async {
    final clean = text.trim();
    if (clean.length < 3) return null;
    final uri = _routineUri;
    if (uri != null) {
      try {
        final response = await (_client ??= http.Client())
            .post(
              uri,
              headers: {'Content-Type': 'application/json'},
              body: jsonEncode({'text': clean, 'weightKg': weightKg}),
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

WorkoutRoutine? parseAiRoutine(
  Map<String, dynamic> data, {
  String fallbackLocation = 'Gimnasio',
}) {
  final rawName = data['name'];
  final rawLocation = data['location'];
  final rawDays = data['days'];
  final rawExercises = data['exercises'];
  if (rawExercises is! List || rawExercises.isEmpty) return null;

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
    final reps = ((item['reps'] as num?)?.toInt() ?? (ex.isTimed ? ex.defaultHoldSeconds : 10))
        .clamp(1, 300);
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
        durationSeconds: ex.isTimed ? reps.clamp(10, 300) : null,
      ),
    );
    if (ids.length >= 10) break;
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
    'banda': 'Band_Row',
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

  final loc = lower.contains('casa') ||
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
