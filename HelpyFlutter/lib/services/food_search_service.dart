import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';
import '../database/database_helper.dart';
import '../models/food_result.dart';
import 'dish_book.dart';
import 'food_text_parser.dart' show isTypoOf;
import 'gemini_service.dart';

String? normalizeRetailBarcode(String value, {bool upce = false}) {
  var code = value.replaceAll(RegExp(r'[\s-]+'), '');
  if (!RegExp(r'^(?:\d{8}|\d{12}|\d{13}|\d{14})$').hasMatch(code)) return null;
  if (upce) {
    if (code.length != 8 || !(code.startsWith('0') || code.startsWith('1'))) {
      return null;
    }
    final prefix = code[0];
    final digit = code[6];
    final check = code[7];
    code = switch (digit) {
      '0' || '1' || '2' =>
        '$prefix${code.substring(1, 3)}${digit}0000${code.substring(3, 6)}$check',
      '3' => '$prefix${code.substring(1, 4)}00000${code.substring(4, 6)}$check',
      '4' => '$prefix${code.substring(1, 5)}00000${code[5]}$check',
      _ => '$prefix${code.substring(1, 6)}0000$digit$check',
    };
  }
  var sum = 0;
  for (var i = 0; i < code.length; i++) {
    sum += (code.codeUnitAt(i) - 48) * ((code.length - 1 - i).isOdd ? 3 : 1);
  }
  if (sum % 10 != 0) return null;
  if (code.length == 12) return '0$code';
  // Un GTIN-14 de caja (indicador 1 a 8) lleva dentro el código de la unidad,
  // que es el que se vende y el que conocen los catálogos.
  if (code.length == 14 && RegExp('^[0-8]').hasMatch(code)) {
    return _withCheckDigit(code.substring(1, 13));
  }
  return code;
}

String _withCheckDigit(String body) {
  var sum = 0;
  for (var i = 0; i < body.length; i++) {
    sum += (body.codeUnitAt(i) - 48) * ((body.length - i).isOdd ? 3 : 1);
  }
  return '$body${(10 - sum % 10) % 10}';
}

/// Maps a normalized GTIN-13 GS1 country prefix to its ISO-3166-1 alpha-2 region.
String? gs1RegionFromBarcode(String gtin13) {
  if (gtin13.length != 13) return null;
  final p3 = gtin13.substring(0, 3);
  return switch (p3) {
    '775' => 'PE',
    '777' => 'BO',
    '778' || '779' => 'AR',
    '780' => 'CL',
    '784' => 'PY',
    '786' => 'EC',
    '770' || '771' => 'CO',
    '750' => 'MX',
    _ => null,
  };
}

/// FAO / Atwater consistency check with real fiber (2 kcal/g) and label rounding tolerance.
bool isAtwaterConsistent({
  required double kcal,
  required double protein,
  required double carbs,
  required double fat,
  double fiber = 0,
}) {
  if (!kcal.isFinite || !protein.isFinite || !carbs.isFinite || !fat.isFinite) {
    return false;
  }
  if (kcal < 0 || protein < 0 || carbs < 0 || fat < 0 || kcal > 950) {
    return false;
  }
  final cleanFiber = fiber.isFinite && fiber > 0 ? fiber : 0.0;
  final netCarbs = (carbs - cleanFiber).clamp(0.0, carbs);
  final estimated =
      4.0 * protein + 4.0 * netCarbs + 2.0 * cleanFiber + 9.0 * fat;
  if (kcal < 25 && estimated < 35) return true;
  return ((kcal - estimated).abs() / (kcal < 1 ? 1.0 : kcal)) <= 0.25;
}

/// Extracts a valid EAN/UPC/GTIN barcode from a raw scan payload, QR Digital Link URL,
/// GS1 (01) string or Open Food Facts product URL.
String? extractBarcodeFromScan(String raw, {bool upce = false}) {
  final trimmed = raw.trim();
  if (trimmed.isEmpty) return null;
  final direct = normalizeRetailBarcode(trimmed, upce: upce);
  if (direct != null) return direct;

  String? pickValid(String candidate) {
    if (candidate.length == 14 && candidate.startsWith('0')) {
      final asEan13 = normalizeRetailBarcode(candidate.substring(1));
      if (asEan13 != null) return asEan13;
    }
    return normalizeRetailBarcode(candidate);
  }

  final patterns = <RegExp>[
    RegExp(r'/01/(\d{8,14})(?:[/?#]|$)'),
    RegExp(r'\(01\)(\d{8,14})'),
    RegExp(r'/product/(\d{8,14})(?:[/?#]|$)'),
    RegExp(
      r'[?&](?:gtin|ean|upc|barcode|code)=(\d{8,14})(?:&|$)',
      caseSensitive: false,
    ),
    RegExp(r'\b(\d{8,14})\b'),
  ];
  for (final pattern in patterns) {
    for (final match in pattern.allMatches(trimmed)) {
      final candidate = match.group(1);
      if (candidate == null) continue;
      final valid = pickValid(candidate);
      if (valid != null) return valid;
    }
  }
  return null;
}

String _titleCaseWord(String word) {
  if (word.isEmpty) return word;
  // Handle apostrophe prefixes such as D'ONOFRIO -> D'Onofrio.
  final apoIdx = word.indexOf("'");
  if (apoIdx > 0 && apoIdx + 1 < word.length) {
    final left = word.substring(0, apoIdx);
    final right = word.substring(apoIdx + 1);
    return '${_titleCaseWord(left)}\'${_titleCaseWord(right)}';
  }
  final lower = word.toLowerCase();
  if (lower == 'uht' || lower == 'bbq' || lower == 'dh') {
    return lower.toUpperCase();
  }
  return '${lower[0].toUpperCase()}${lower.substring(1)}';
}

String? cleanProductBrand(String? rawBrand) {
  final raw = rawBrand?.split(',').first.trim() ?? '';
  if (raw.isEmpty) return null;
  final collapsed = raw.replaceAll(RegExp(r'\s+'), ' ');
  final hasUpper = collapsed.contains(RegExp(r'[A-ZÁÉÍÓÚÜÑ]'));
  final hasLower = collapsed.contains(RegExp(r'[a-záéíóúüñ]'));
  if (hasUpper && hasLower) {
    return collapsed;
  }
  const connectors = {'de', 'del', 'la', 'el', 'y'};
  final tokens = collapsed.split(' ');
  return [
    for (var i = 0; i < tokens.length; i++)
      i > 0 && connectors.contains(tokens[i].toLowerCase())
          ? tokens[i].toLowerCase()
          : _titleCaseWord(tokens[i]),
  ].join(' ');
}

String? _formatNetQuantity(
  String? quantity,
  String? productQuantity,
  String? unit,
) {
  final rawQty = (quantity ?? '').trim();
  final match = RegExp(
    r'(\d+(?:[.,]\d+)?)\s*(ml|l|lt|lts|litros?|g|gr|gramos?|kg)\b',
    caseSensitive: false,
  ).firstMatch(rawQty);
  if (match != null) {
    final numStr = match.group(1)!.replaceAll('.0', '').replaceAll(',0', '');
    final u = match.group(2)!.toLowerCase();
    final normUnit = (u == 'l' || u.startsWith('lt') || u.startsWith('litro'))
        ? 'L'
        : (u.startsWith('g') && !u.startsWith('kg'))
        ? 'g'
        : u;
    return '$numStr $normUnit';
  }
  final pq = (productQuantity ?? '').trim();
  final pVal = double.tryParse(pq.replaceAll(',', '.'));
  if (pVal != null && pVal > 0 && pVal <= 10000) {
    final numStr = pVal == pVal.roundToDouble() ? '${pVal.round()}' : pq;
    return '$numStr ${unit ?? 'g'}';
  }
  return null;
}

/// Normalizes noisy retail product titles, appends non-duplicate brand casing,
/// and standardizes net weight/volume formatting (e.g. `Leche evaporada entera Gloria 250 ml`).
String normalizeFoodDisplayName({
  required String rawName,
  String? rawBrand,
  String? quantity,
  String? productQuantity,
  String? unit,
}) {
  var name = rawName.trim().replaceAll(RegExp(r'\s+'), ' ');
  if (name.isEmpty) return name;

  final hasUpper = name.contains(RegExp(r'[A-ZÁÉÍÓÚÜÑ]'));
  final hasLower = name.contains(RegExp(r'[a-záéíóúüñ]'));
  if (!hasLower || !hasUpper) {
    name = '${name[0].toUpperCase()}${name.substring(1).toLowerCase()}';
  }

  const accentFixes = <String, String>{
    'paneton': 'panetón',
    'clasico': 'clásico',
    'clasica': 'clásica',
    'azucar': 'azúcar',
    'lacteo': 'lácteo',
    'proteina': 'proteína',
    'cafe': 'café',
    'atun': 'atún',
    'jamon': 'jamón',
    'platano': 'plátano',
  };
  for (final entry in accentFixes.entries) {
    name = name.replaceAllMapped(
      RegExp('\\b${entry.key}\\b', caseSensitive: false),
      (m) {
        final orig = m.group(0)!;
        final isCap = orig[0] == orig[0].toUpperCase();
        final fixed = entry.value;
        return isCap ? '${fixed[0].toUpperCase()}${fixed.substring(1)}' : fixed;
      },
    );
  }
  name = name.replaceAllMapped(
    RegExp(r'\b(uht|light|zero|fit)\b', caseSensitive: false),
    (m) {
      final w = m.group(0)!.toLowerCase();
      return w == 'uht' ? 'UHT' : '${w[0].toUpperCase()}${w.substring(1)}';
    },
  );

  final brand = cleanProductBrand(rawBrand);
  if (brand != null && brand.isNotEmpty) {
    final brandPattern = RegExp(
      '\\b${RegExp.escape(brand)}\\b',
      caseSensitive: false,
    );
    if (brandPattern.hasMatch(name)) {
      name = name.replaceAll(brandPattern, brand);
    } else if (!name.toLowerCase().contains(brand.toLowerCase())) {
      name = '$name $brand';
    }
  }

  final qtyLabel = _formatNetQuantity(quantity, productQuantity, unit);
  if (qtyLabel != null) {
    final compactName = name.toLowerCase().replaceAll(' ', '');
    final compactQty = qtyLabel.toLowerCase().replaceAll(' ', '');
    if (!compactName.contains(compactQty)) {
      name = '$name $qtyLabel';
    }
  }
  return name.trim();
}

class FoodSearchService {
  static const _usdaApiKey = String.fromEnvironment(
    'USDA_FDC_API_KEY',
    defaultValue: 'DEMO_KEY',
  );
  static final instance = FoodSearchService._();
  FoodSearchService._()
    : _lookupBarcode = null,
      _cacheBarcode = null,
      _workerBarcodeBaseUri = _defaultWorkerBarcodeBaseUri,
      _enableCloudSearch = true,
      _now = DateTime.now,
      _retryDelay = const Duration(milliseconds: 400);

  static Uri? _defaultWorkerBarcodeBaseUri() =>
      GeminiService.instance.barcodeBaseUri;

  @visibleForTesting
  FoodSearchService.forTest({
    http.Client? client,
    Future<String?> Function(String code)? lookupBarcode,
    Future<void> Function(String code, String details)? cacheBarcode,
    Uri? Function()? workerBarcodeBaseUri,
    bool enableCloudSearch = false,
    DateTime Function()? now,
    Duration retryDelay = Duration.zero,
  }) : this._withDeps(
         client: client,
         lookupBarcode: lookupBarcode,
         cacheBarcode: cacheBarcode,
         workerBarcodeBaseUri: workerBarcodeBaseUri,
         enableCloudSearch: enableCloudSearch,
         now: now ?? DateTime.now,
         retryDelay: retryDelay,
       );

  FoodSearchService._withDeps({
    required this._client,
    required this._lookupBarcode,
    required this._cacheBarcode,
    required this._workerBarcodeBaseUri,
    required this._enableCloudSearch,
    required this._now,
    required this._retryDelay,
  });

  http.Client? _client;
  final bool _enableCloudSearch;
  final Future<String?> Function(String code)? _lookupBarcode;
  final Future<void> Function(String code, String details)? _cacheBarcode;
  final Uri? Function()? _workerBarcodeBaseUri;
  final DateTime Function() _now;
  final Duration _retryDelay;
  DateTime? _rateLimitedUntil;
  final _recentQueries =
      <String, ({DateTime at, Future<List<FoodResult>> result})>{};
  final _searchStarts = <DateTime>[];
  final _inFlightBarcodes = <String, Future<FoodResult?>>{};
  static const _headers = {
    'User-Agent': 'Helpy/1.0 (https://github.com/Gewodev/Helpy_App)',
  };
  static const _fields =
      'code,product_name,product_name_es,generic_name,generic_name_es,brands,quantity,product_quantity,nutriments,product_quantity_unit,serving_size,serving_quantity,image_front_small_url,image_front_thumb_url';

  static const _supabaseUrl = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: 'https://gcczueebdtrasvsfpihu.supabase.co',
  );
  static const _supabasePublishableKey = String.fromEnvironment(
    'SUPABASE_PUBLISHABLE_KEY',
    defaultValue: 'sb_publishable_aMq7y9Kw7kH-lvCz8ilF8A_jJLpuYb-',
  );

  static Future<Map<String, FoodResult>>? _barcodesFuture;
  static Map<String, FoodResult>? _barcodesData;
  static List<_BarcodeIndexEntry>? _barcodeIndex;
  static final Map<String, List<String>> _catalogNormCache = {};
  static final Map<String, String?> _productImageCache = {};
  static final Map<String, Future<String?>> _productImageInFlight = {};
  static int _activeImageRequests = 0;
  static final List<Completer<void>> _imageWaiters = [];

  /// Loads 10,500+ verified offline barcodes (`assets/barcodes_pe.json`) in a
  /// background isolate and builds a pre-normalized search index (< 2 ms queries).
  static Future<Map<String, FoodResult>> loadVerifiedBarcodes() {
    final cached = _barcodesData;
    if (cached != null) return SynchronousFuture(cached);
    return _barcodesFuture ??= _readVerifiedBarcodes();
  }

  static Future<Map<String, FoodResult>> _readVerifiedBarcodes() async {
    try {
      final asset = await rootBundle.load('assets/barcodes_pe.json');
      final bytes = asset.buffer.asUint8List(
        asset.offsetInBytes,
        asset.lengthInBytes,
      );
      final parsed = await compute(_parseBarcodesIsolate, bytes);
      final merged = <String, FoodResult>{
        ..._verifiedLocalBarcodes,
        ...parsed.map,
      };
      final coreIndex = <_BarcodeIndexEntry>[
        for (final entry in _verifiedLocalBarcodes.entries)
          if (!parsed.map.containsKey(entry.key))
            _buildBarcodeIndexEntry(entry.key, entry.value),
      ];
      _barcodeIndex = [...coreIndex, ...parsed.index];
      return _barcodesData = merged;
    } catch (_) {
      // Pure unit tests without asset bundle still get the inline core map.
      _barcodesFuture = null;
      return <String, FoodResult>{..._verifiedLocalBarcodes};
    }
  }

  /// Lazily resolves a verified OpenFoodFacts product image URL via our cached
  /// Cloudflare Worker route (TTL 30 d) with memory caching and concurrency limit 4.
  static Future<String?> resolveProductImageUrl(String rawBarcode) {
    final code = rawBarcode.replaceAll(RegExp(r'\D+'), '');
    if (code.length < 8) return SynchronousFuture(null);
    if (_productImageCache.containsKey(code)) {
      return SynchronousFuture(_productImageCache[code]);
    }
    return _productImageInFlight[code] ??= _fetchProductImageUrl(code);
  }

  static Future<String?> _fetchProductImageUrl(String code) async {
    if (_activeImageRequests >= 4) {
      final waiter = Completer<void>();
      _imageWaiters.add(waiter);
      await waiter.future;
    }
    _activeImageRequests++;
    try {
      final uri = Uri.https(
        'helpy-photo.maxcerronbarrial.workers.dev',
        '/product-image/$code',
      );
      final res = await http
          .get(uri, headers: const {'Accept': 'application/json'})
          .timeout(const Duration(seconds: 4));
      String? url;
      if (res.statusCode == 200) {
        final decoded = jsonDecode(utf8.decode(res.bodyBytes));
        if (decoded is Map) {
          final rawUrl = decoded['imageUrl']?.toString().trim();
          if (rawUrl != null && rawUrl.startsWith('https://')) {
            url = rawUrl;
          }
        }
      }
      _productImageCache[code] = url;
      return url;
    } catch (_) {
      _productImageCache[code] = null;
      return null;
    } finally {
      _productImageInFlight.remove(code);
      _activeImageRequests--;
      if (_imageWaiters.isNotEmpty) {
        _imageWaiters.removeAt(0).complete();
      }
    }
  }

  static Future<Map<String, ({FoodResult food, List<String> aliases})>>?
  _catalog;
  static Map<String, ({FoodResult food, List<String> aliases})>? _catalogData;

  /// Catálogo ya leído, o `null` si todavía se está cargando.
  static Map<String, ({FoodResult food, List<String> aliases})>?
  get catalogNow => _catalogData;

  static Future<Map<String, ({FoodResult food, List<String> aliases})>>
  loadCatalog() {
    final cached = _catalogData;
    return cached == null
        ? (_catalog ??= _readCatalog())
        : SynchronousFuture(cached);
  }

  static Future<Map<String, ({FoodResult food, List<String> aliases})>>
  _readCatalog() async {
    try {
      final asset = await rootBundle.load('assets/nutrition_catalog.json');
      final bytes = asset.buffer.asUint8List(
        asset.offsetInBytes,
        asset.lengthInBytes,
      );
      final rows = (jsonDecode(utf8.decode(bytes)) as List)
          .cast<Map<String, dynamic>>();
      await DishBook.load();
      final data = {
        for (final row in rows)
          row['id'] as String: (
            food: FoodResult(
              id: row['id'] as String,
              group: row['group'] as String?,
              sameAs: row['same'] as String?,
              portions: {
                for (final p in (row['portions'] as Map? ?? const {}).entries)
                  p.key as String: (p.value as num).toDouble(),
              },
              name: row['name'] as String,
              source: row['source'] as String? ?? 'Catálogo local',
              serving: row['serving'] as String? ?? '100 g',
              description: row['description'] as String?,
              calories: (row['calories'] as num).toDouble(),
              protein: (row['protein'] as num).toDouble(),
              carbs: (row['carbs'] as num).toDouble(),
              fat: (row['fat'] as num).toDouble(),
            ),
            aliases: (row['aliases'] as List).cast<String>(),
          ),
      };
      _catalogNormCache.clear();
      for (final entry in data.values) {
        _catalogNormCache[entry.food.name] = [
          normalizeQuery(entry.food.name),
          ...entry.aliases.map(normalizeQuery),
        ];
      }
      return _catalogData = data;
    } catch (_) {
      _catalog = null;
      rethrow;
    }
  }

  /// Puesto de un resultado que solo coincide corrigiendo la escritura.
  static const typoRank = 9;

  /// Busca por nombre y alias sin conexión, del parecido más exacto al menos.
  static List<FoodResult> localSearch(
    String query,
    Iterable<({FoodResult food, List<String> aliases})> catalog,
  ) => [for (final row in rankedSearch(query, catalog)) row.food];

  /// Igual que [localSearch], con el puesto de cada resultado: 0 es el nombre
  /// exacto y [typoRank] una corrección.
  static List<({FoodResult food, int rank})> rankedSearch(
    String query,
    Iterable<({FoodResult food, List<String> aliases})> catalog,
  ) {
    final visible = catalog.where((row) => row.food.sameAs == null);
    final input = normalizeQuery(query);
    if (input.isEmpty) {
      return [for (final row in visible) (food: row.food, rank: 0)];
    }
    final terms = input.split(' ');
    final matches = <({FoodResult food, int rank, int position})>[];
    final rest = <({FoodResult food, List<String> names, int position})>[];
    var position = 0;
    for (final row in visible) {
      final names =
          _catalogNormCache[row.food.name] ??
          [row.food.name, ...row.aliases].map(normalizeQuery).toList();
      final rank = _nameRank(input, terms, names);
      if (rank != null) {
        matches.add((food: row.food, rank: rank, position: position));
      } else {
        rest.add((food: row.food, names: names, position: position));
      }
      position++;
    }
    if (matches.isEmpty) {
      // Sin coincidencias: tolera errores de tipeo ("brocli", "pachamanka").
      for (final row in rest) {
        final close = row.names.any((name) {
          final words = name.split(' ');
          return terms.every((t) => words.any((w) => isTypoOf(t, w)));
        });
        if (close) {
          matches.add((food: row.food, rank: typoRank, position: row.position));
        }
      }
    }
    matches.sort((a, b) {
      final order = a.rank.compareTo(b.rank);
      return order == 0 ? a.position.compareTo(b.position) : order;
    });
    return [for (final row in matches) (food: row.food, rank: row.rank)];
  }

  static int? _nameRank(String input, List<String> terms, List<String> names) {
    if (names.contains(input)) return 0;
    int? best;
    for (var i = 0; i < names.length; i++) {
      final name = names[i];
      final int rank;
      if (name.startsWith(input)) {
        rank = i == 0 ? 1 : 2;
      } else {
        final words = name.split(' ');
        if (terms.every((t) => words.any((w) => w.startsWith(t)))) {
          rank = i == 0 ? 3 : 4;
        } else if (terms.every((t) => t.length > 3 && name.contains(t))) {
          rank = 5;
        } else {
          continue;
        }
      }
      if (best == null || rank < best) best = rank;
    }
    if (best != null) return best;
    // Términos repartidos entre el nombre y sus alias ("palta aguacate").
    final words = {for (final name in names) ...name.split(' ')};
    return terms.every((t) => words.any((w) => w.startsWith(t))) ? 6 : null;
  }

  static String normalizeQuery(String value) {
    const accents = {
      'á': 'a',
      'é': 'e',
      'í': 'i',
      'ó': 'o',
      'ú': 'u',
      'ü': 'u',
    };
    return value
        .toLowerCase()
        .replaceAllMapped(RegExp('[áéíóúü]'), (match) => accents[match[0]]!)
        .replaceAll(RegExp(r'[^a-zñ0-9]+'), ' ')
        .trim();
  }

  void _checkRateLimitCooldown(DateTime now) {
    final until = _rateLimitedUntil;
    if (until != null && now.isBefore(until)) {
      throw const FormatException(
        'El catálogo alcanzó su límite temporal. Intenta en unos segundos.',
      );
    }
  }

  Future<List<FoodResult>> search(String query) async {
    final key = normalizeQuery(query);
    if (key.length < 2) return const [];
    final now = _now();
    _recentQueries.removeWhere(
      (_, value) => now.difference(value.at) >= const Duration(minutes: 10),
    );
    final hit = _recentQueries[key];
    if (hit != null) return hit.result;
    _checkRateLimitCooldown(now);
    _searchStarts.removeWhere(
      (start) => now.difference(start) >= const Duration(minutes: 1),
    );
    if (_searchStarts.length >= 8) {
      throw const FormatException(
        'Espera un momento antes de consultar otro producto.',
      );
    }
    _searchStarts.add(now);
    if (_recentQueries.length >= 24) {
      _recentQueries.remove(_recentQueries.keys.first);
    }
    final result = _searchProducts(query);
    _recentQueries[key] = (at: now, result: result);
    try {
      return await result;
    } catch (_) {
      if (identical(_recentQueries[key]?.result, result)) {
        _recentQueries.remove(key);
      }
      rethrow;
    }
  }

  /// Instant offline search across all verified barcodes/packaged products
  /// by name, brand, or code (e.g. "leche gloria", "pan bimbo").
  static List<FoodResult> searchLocalBarcodes(
    String query,
    Map<String, FoodResult> barcodes, {
    int limit = 30,
  }) {
    final input = normalizeQuery(query);
    if (input.length < 2 || barcodes.isEmpty) return const [];
    final terms = input.split(' ').where((t) => t.isNotEmpty).toList();
    if (terms.isEmpty) return const [];
    final scored = <({FoodResult food, int score, int len})>[];
    final preIndex = identical(barcodes, _barcodesData) ? _barcodeIndex : null;
    if (preIndex != null) {
      for (final item in preIndex) {
        int score;
        if (item.code == input) {
          score = 120;
        } else if (item.name == input ||
            item.combined == input ||
            item.reverse == input) {
          score = 100;
        } else if (item.combined.startsWith(input) ||
            item.reverse.startsWith(input)) {
          score = 82;
        } else if (item.combined.contains(input) ||
            item.reverse.contains(input)) {
          score = 68;
        } else if (terms.every(item.combined.contains)) {
          score = 52;
        } else {
          continue;
        }
        scored.add((
          food: item.food,
          score: score + item.boost,
          len: item.food.name.length,
        ));
      }
    } else {
      for (final entry in barcodes.entries) {
        final item = _buildBarcodeIndexEntry(entry.key, entry.value);
        int score;
        if (item.code == input) {
          score = 120;
        } else if (item.name == input ||
            item.combined == input ||
            item.reverse == input) {
          score = 100;
        } else if (item.combined.startsWith(input) ||
            item.reverse.startsWith(input)) {
          score = 82;
        } else if (item.combined.contains(input) ||
            item.reverse.contains(input)) {
          score = 68;
        } else if (terms.every(item.combined.contains)) {
          score = 52;
        } else {
          continue;
        }
        scored.add((
          food: item.food,
          score: score + item.boost,
          len: item.food.name.length,
        ));
      }
    }
    scored.sort((a, b) {
      final cmp = b.score.compareTo(a.score);
      return cmp != 0 ? cmp : a.len.compareTo(b.len);
    });
    return scored.take(limit).map((row) => row.food).toList();
  }

  Future<List<FoodResult>> _searchWorkerFoods(String query) async {
    try {
      final uri = Uri.https(
        'helpy-photo.maxcerronbarrial.workers.dev',
        '/foods/search',
        {'q': query, 'region': 'PE', 'limit': '25'},
      );
      final response = await (_client ??= http.Client())
          .get(uri, headers: const {'Accept': 'application/json'})
          .timeout(const Duration(seconds: 5));
      if (response.statusCode != 200) return const [];
      final decoded = jsonDecode(utf8.decode(response.bodyBytes));
      final rows = decoded is Map ? decoded['results'] : null;
      if (rows is! List) return const [];
      final out = <FoodResult>[];
      for (final raw in rows) {
        if (raw is! Map) continue;
        final name = raw['name']?.toString().trim() ?? '';
        final per = raw['per100g'];
        if (name.isEmpty || per is! Map) continue;
        final unit = raw['baseUnit'] == 'ml' ? 'ml' : 'g';
        final brand = raw['brand']?.toString().trim();
        final img = raw['imageUrl']?.toString().trim();
        final idStr = raw['id']?.toString();
        final barcode = (idStr != null && RegExp(r'^\d{8,14}$').hasMatch(idStr))
            ? idStr
            : null;
        out.add(
          FoodResult(
            name: name,
            brand: (brand == null || brand.isEmpty) ? null : brand,
            serving: '100 $unit',
            barcode: barcode,
            imageUrl: (img != null && img.startsWith('https://')) ? img : null,
            calories: (per['energyKcal'] as num?)?.toDouble() ?? 0,
            protein: (per['proteinG'] as num?)?.toDouble() ?? 0,
            carbs: (per['carbsG'] as num?)?.toDouble() ?? 0,
            fat: (per['fatG'] as num?)?.toDouble() ?? 0,
            source: raw['source']?.toString() ?? 'Helpy Cloud',
          ),
        );
      }
      return out;
    } catch (_) {
      return const [];
    }
  }

  Future<List<FoodResult>> _searchProducts(String query) async {
    final offFuture =
        _read('/cgi/search.pl', {
          'search_terms': query,
          'search_simple': '1',
          'action': 'process',
          'json': '1',
          'lc': 'es',
          'page_size': _enableCloudSearch ? '20' : '15',
          'fields': _fields,
        }).then((page) {
          final products = page?['products'];
          if (products is! List) return const <FoodResult>[];
          return products.map(_fromProduct).whereType<FoodResult>().toList();
        });
    if (!_enableCloudSearch) return offFuture;
    final results = await Future.wait<List<FoodResult>>([
      _searchWorkerFoods(query),
      offFuture.catchError((_) => const <FoodResult>[]),
    ]);
    final seen = <String>{};
    final merged = <FoodResult>[];
    for (final list in results) {
      for (final item in list) {
        final key = normalizeQuery('${item.name} ${item.brand ?? ''}');
        if (key.isNotEmpty && seen.add(key)) merged.add(item);
      }
    }
    return merged;
  }

  Future<FoodResult?> byBarcode(String code) {
    final clean = code.trim();
    if (!RegExp(r'^\d{8,14}$').hasMatch(clean)) {
      return SynchronousFuture(null);
    }
    final inFlight = _inFlightBarcodes[clean];
    if (inFlight != null) return inFlight;
    late final Future<FoodResult?> request;
    request = _lookupOrFetchBarcode(clean).whenComplete(() {
      if (identical(_inFlightBarcodes[clean], request)) {
        _inFlightBarcodes.remove(clean);
      }
    });
    _inFlightBarcodes[clean] = request;
    return request;
  }

  @visibleForTesting
  static Map<String, FoodResult> get verifiedLocalBarcodesForTest =>
      _verifiedLocalBarcodes;

  /// Catálogo local verificado (Open Food Facts PE / GS1 Mod-10 + Atwater) para
  /// resolución instantánea offline de códigos de barras frecuentes en Perú (775).
  static const Map<String, FoodResult> _verifiedLocalBarcodes = {
    '7751271021975': FoodResult(
      name: 'Leche evaporada entera',
      brand: 'Gloria',
      serving: '100 g',
      calories: 131,
      protein: 6.0,
      carbs: 9.9,
      fat: 7.5,
      source: 'Catálogo verificado PE',
    ),
    '7751271019545': FoodResult(
      name: 'Leche fresca entera UHT',
      brand: 'Gloria',
      serving: '100 ml',
      calories: 60,
      protein: 2.9,
      carbs: 4.8,
      fat: 3.15,
      source: 'Catálogo verificado PE',
    ),
    '7751271037242': FoodResult(
      name: 'Bebida láctea alta en proteínas sin lactosa chocolate',
      brand: 'Gloria',
      serving: '100 ml',
      calories: 58,
      protein: 6.3,
      carbs: 6.5,
      fat: 0.5,
      source: 'Catálogo verificado PE',
    ),
    '7750151007221': FoodResult(
      name: 'Mezcla láctea sin lactosa',
      brand: 'Laive',
      serving: '100 g',
      calories: 105,
      protein: 4.0,
      carbs: 14.0,
      fat: 4.0,
      source: 'Catálogo verificado PE',
    ),
    '7750106003094': FoodResult(
      name: 'Galletas de soda',
      brand: 'San Jorge',
      serving: '100 g',
      calories: 438,
      protein: 8.0,
      carbs: 74.0,
      fat: 12.0,
      source: 'Catálogo verificado PE',
    ),
    '7750526000895': FoodResult(
      name: 'Papas artesanales con sal',
      brand: 'Inka Chips',
      serving: '100 g',
      calories: 500,
      protein: 7.1,
      carbs: 60.7,
      fat: 25.0,
      source: 'Catálogo verificado PE',
    ),
    '7750526000017': FoodResult(
      name: 'Inka Corn original',
      brand: 'Inka Corn',
      serving: '100 g',
      calories: 437,
      protein: 6.0,
      carbs: 72.0,
      fat: 15.0,
      source: 'Catálogo verificado PE',
    ),
    '7754159001465': FoodResult(
      name: 'Avena tradicional en hojuelas',
      brand: 'Santa Catalina',
      serving: '100 g',
      calories: 374,
      protein: 14.0,
      carbs: 66.0,
      fat: 6.0,
      source: 'Catálogo verificado PE',
    ),
    '7750727004074': FoodResult(
      name: 'Tostadas integrales',
      brand: 'Bimbo',
      serving: '100 g',
      calories: 341,
      protein: 16.7,
      carbs: 51.9,
      fat: 7.4,
      source: 'Catálogo verificado PE',
    ),
    '7750632006187': FoodResult(
      name: 'Yogurt griego descremado natural',
      brand: 'Danlac',
      serving: '100 g',
      calories: 50,
      protein: 7.4,
      carbs: 4.7,
      fat: 0.0,
      source: 'Catálogo verificado PE',
    ),
    '7750408003235': FoodResult(
      name: 'Filete de atún en aceite vegetal',
      brand: 'Campomar',
      serving: '100 g',
      calories: 346,
      protein: 21.5,
      carbs: 0.0,
      fat: 28.9,
      source: 'Catálogo verificado PE',
    ),
    '7758574003578': FoodResult(
      name: 'Piqueo Snax',
      brand: 'Frito Lay',
      serving: '100 g',
      calories: 520,
      protein: 6.0,
      carbs: 53.0,
      fat: 31.0,
      source: 'Catálogo verificado PE',
    ),
    '7750236000246': FoodResult(
      name: 'Gaseosa Inca Kola',
      brand: 'Inca Kola',
      serving: '100 ml',
      calories: 24,
      protein: 0.0,
      carbs: 6.0,
      fat: 0.0,
      source: 'Catálogo verificado PE',
    ),
    '7751271027526': FoodResult(
      name: 'Yogurt Gloria Bebible 1 kg',
      brand: 'Gloria',
      serving: '100 ml',
      calories: 73,
      protein: 2.8,
      carbs: 10.1,
      fat: 2.4,
      source: 'Catálogo verificado PE',
    ),
    '7750182006088': FoodResult(
      name: 'Gaseosa Inca Kola 600 ml',
      brand: 'Inca Kola',
      serving: '100 ml',
      calories: 21,
      protein: 0.0,
      carbs: 5.2,
      fat: 0.0,
      source: 'Catálogo verificado PE',
    ),
    '7750182001243': FoodResult(
      name: 'Gaseosa Inca Kola Retornable 3 L',
      brand: 'Inca Kola',
      serving: '100 ml',
      calories: 19,
      protein: 0.0,
      carbs: 4.3,
      fat: 0.0,
      source: 'Catálogo verificado PE',
    ),
    '7750243052641': FoodResult(
      name: 'Galletas Casino Vainilla 43 g',
      brand: 'Alicorp',
      serving: '100 g',
      calories: 488,
      protein: 5.5,
      carbs: 67.4,
      fat: 21.2,
      source: 'Catálogo verificado PE',
    ),
    '7622201714826': FoodResult(
      name: 'Galleta de Soda Field 32 g',
      brand: 'Field',
      serving: '100 g',
      calories: 405,
      protein: 9.5,
      carbs: 75.0,
      fat: 7.8,
      source: 'Catálogo verificado PE',
    ),
    '7750885020473': FoodResult(
      name: 'Avena Clásica 3 Ositos',
      brand: '3 Ositos',
      serving: '100 g',
      calories: 352,
      protein: 11.7,
      carbs: 55.8,
      fat: 8.0,
      source: 'Catálogo verificado PE',
    ),
    '7750885024761': FoodResult(
      name: 'Avena Precocida Clásica 3 Ositos',
      brand: '3 Ositos',
      serving: '100 g',
      calories: 352,
      protein: 11.7,
      carbs: 55.8,
      fat: 8.0,
      source: 'Catálogo verificado PE',
    ),
    '7750885020589': FoodResult(
      name: 'Avena Precocida con Quinua 3 Ositos',
      brand: '3 Ositos',
      serving: '100 g',
      calories: 384,
      protein: 11.5,
      carbs: 57.4,
      fat: 8.3,
      source: 'Catálogo verificado PE',
    ),
    '7750243072311': FoodResult(
      name: 'Filete de Atún en Aceite Primor',
      brand: 'Primor',
      serving: '100 g',
      calories: 160,
      protein: 22.0,
      carbs: 0.0,
      fat: 8.0,
      source: 'Catálogo verificado PE',
    ),
    '7752056002400': FoodResult(
      name: 'Pan Integral Unión',
      brand: 'Unión',
      serving: '100 g',
      calories: 247,
      protein: 9.5,
      carbs: 44.0,
      fat: 3.5,
      source: 'Catálogo verificado PE',
    ),
    '7750727003749': FoodResult(
      name: 'Pan Blanco Bimbo',
      brand: 'Bimbo',
      serving: '100 g',
      calories: 255,
      protein: 8.5,
      carbs: 49.5,
      fat: 2.5,
      source: 'Catálogo verificado PE',
    ),
    '8445290419484': FoodResult(
      name: 'Chocolate Sublime con Maní',
      brand: 'D\'Onofrio',
      serving: '100 g',
      calories: 545,
      protein: 9.5,
      carbs: 52.0,
      fat: 33.5,
      source: 'Catálogo verificado PE',
    ),
    '7750151008945': FoodResult(
      name: 'Leche de tarro Sin Lactosa',
      brand: 'Laive',
      serving: '100 g',
      calories: 119,
      protein: 6,
      carbs: 9.3,
      fat: 6.4,
      source: 'Catálogo verificado PE',
    ),
    '7750151008686': FoodResult(
      name: 'Leche Sbelt 0% Grasa UHT',
      brand: 'Laive',
      serving: '100 g',
      calories: 32,
      protein: 3,
      carbs: 4.8,
      fat: 0,
      source: 'Catálogo verificado PE',
    ),
    '7750151008099': FoodResult(
      name: 'Vio bebida de coco',
      brand: 'Laive',
      serving: '100 ml',
      calories: 27,
      protein: 0.4,
      carbs: 1.5,
      fat: 2,
      source: 'Catálogo verificado PE',
    ),
    '7750151008471': FoodResult(
      name: 'Yogurt probiótico vainilla francesa',
      brand: 'Laive',
      serving: '100 g',
      calories: 64,
      protein: 2.7,
      carbs: 10,
      fat: 1.5,
      source: 'Catálogo verificado PE',
    ),
    '7750151003834': FoodResult(
      name: 'Queso Crema',
      brand: 'Laive',
      serving: '100 g',
      calories: 332,
      protein: 3.6,
      carbs: 7.1,
      fat: 32.1,
      source: 'Catálogo verificado PE',
    ),
    '7750151009485': FoodResult(
      name: 'Yogurt griego natural',
      brand: 'Laive',
      serving: '100 g',
      calories: 79,
      protein: 5,
      carbs: 9,
      fat: 2.7,
      source: 'Catálogo verificado PE',
    ),
    '7750243286145': FoodResult(
      name: 'Spaghetti',
      brand: 'Alicorp',
      serving: '100 g',
      calories: 350,
      protein: 13,
      carbs: 73,
      fat: 2,
      source: 'Catálogo verificado PE',
    ),
    '7750243053334': FoodResult(
      name: 'Refresco Frutísimos con stevia',
      brand: 'Negrita',
      serving: '100 g',
      calories: 0,
      protein: 0,
      carbs: 0.1,
      fat: 0.3,
      source: 'Catálogo verificado PE',
    ),
    '7750243042949': FoodResult(
      name: 'Aceite vegetal',
      brand: 'Primor',
      serving: '100 g',
      calories: 929,
      protein: 0,
      carbs: 0,
      fat: 100,
      source: 'Catálogo verificado PE',
    ),
    '7750243052054': FoodResult(
      name: 'Margarina Manty Clásica',
      brand: 'Alicorp',
      serving: '100 g',
      calories: 429,
      protein: 0,
      carbs: 0,
      fat: 42.9,
      source: 'Catálogo verificado PE',
    ),
    '7750885016933': FoodResult(
      name: 'Harina sin preparar',
      brand: 'Molitalia',
      serving: '100 g',
      calories: 340,
      protein: 9.7,
      carbs: 73.2,
      fat: 0.9,
      source: 'Catálogo verificado PE',
    ),
    '7750885020152': FoodResult(
      name: 'Pomarola',
      brand: 'Molitalia',
      serving: '100 g',
      calories: 42,
      protein: 1.6,
      carbs: 8,
      fat: 0.4,
      source: 'Catálogo verificado PE',
    ),
    '7750885021203': FoodResult(
      name: 'Galletas Frac Menta',
      brand: 'Costa',
      serving: '100 g',
      calories: 485,
      protein: 5.6,
      carbs: 67.3,
      fat: 21.5,
      source: 'Catálogo verificado PE',
    ),
    '7750182001809': FoodResult(
      name: 'Inca Kola sin azúcar',
      brand: 'Inca Kola',
      serving: '100 ml',
      calories: 0,
      protein: 0,
      carbs: 0,
      fat: 0,
      source: 'Catálogo verificado PE',
    ),
    '7750106000277': FoodResult(
      name: 'Galletas Soda Gourmet',
      brand: 'San Jorge',
      serving: '100 g',
      calories: 437,
      protein: 8,
      carbs: 75,
      fat: 12,
      source: 'Catálogo verificado PE',
    ),
    '7750106002974': FoodResult(
      name: 'Galletas crackers multigranos',
      brand: 'San Jorge',
      serving: '100 g',
      calories: 433,
      protein: 10,
      carbs: 73.3,
      fat: 10,
      source: 'Catálogo verificado PE',
    ),
    '7750106001465': FoodResult(
      name: 'Galletas de Soda',
      brand: 'San Jorge',
      serving: '100 g',
      calories: 437,
      protein: 8,
      carbs: 74,
      fat: 12,
      source: 'Catálogo verificado PE',
    ),
    '7750243038973': FoodResult(
      name: 'Salsa Roja Completa',
      brand: 'Don Vittorio',
      serving: '100 g',
      calories: 67,
      protein: 1,
      carbs: 7,
      fat: 4,
      source: 'Catálogo verificado PE',
    ),
    '7750243286152': FoodResult(
      name: 'Tallarín/Linguini',
      brand: 'Don Vittorio',
      serving: '100 g',
      calories: 350,
      protein: 12,
      carbs: 73,
      fat: 2,
      source: 'Catálogo verificado PE',
    ),
    '7750243072588': FoodResult(
      name: 'Pasta Fettuccine',
      brand: 'Don Vittorio',
      serving: '100 g',
      calories: 350,
      protein: 13.8,
      carbs: 73.8,
      fat: 1.9,
      source: 'Catálogo verificado PE',
    ),
    '7750243043816': FoodResult(
      name: 'Salsa Roja',
      brand: 'Don Vittorio',
      serving: '100 g',
      calories: 67,
      protein: 1,
      carbs: 7,
      fat: 4,
      source: 'Catálogo verificado PE',
    ),
    '7750243037563': FoodResult(
      name: 'Fideos Tornillo',
      brand: 'Don Vittorio',
      serving: '100 g',
      calories: 350,
      protein: 12,
      carbs: 75,
      fat: 0,
      source: 'Catálogo verificado PE',
    ),
    '7750243037570': FoodResult(
      name: 'Fideos Coditos',
      brand: 'Don Vittorio',
      serving: '100 g',
      calories: 350,
      protein: 12,
      carbs: 75,
      fat: 0,
      source: 'Catálogo verificado PE',
    ),
    '7750243046107': FoodResult(
      name: 'Mayonesa clásica',
      brand: 'AlaCena',
      serving: '100 g',
      calories: 667,
      protein: 0,
      carbs: 6.7,
      fat: 73.3,
      source: 'Catálogo verificado PE',
    ),
    '7750243046114': FoodResult(
      name: 'Mayonesa',
      brand: 'AlaCena',
      serving: '100 g',
      calories: 733,
      protein: 0.1,
      carbs: 0.3,
      fat: 80,
      source: 'Catálogo verificado PE',
    ),
    '7750243066198': FoodResult(
      name: 'Salsa Huancaína',
      brand: 'AlaCena',
      serving: '100 g',
      calories: 333,
      protein: 3.3,
      carbs: 30,
      fat: 21.7,
      source: 'Catálogo verificado PE',
    ),
    '7750243087315': FoodResult(
      name: 'Ketchup sin azúcares añadidos',
      brand: 'AlaCena',
      serving: '100 g',
      calories: 33,
      protein: 1.3,
      carbs: 7.3,
      fat: 0,
      source: 'Catálogo verificado PE',
    ),
    '8410109050882': FoodResult(
      name: 'Chocolate Negro 70% 0% Azúcares Añadidos',
      brand: 'Valor',
      serving: '100 g',
      calories: 481,
      protein: 11,
      carbs: 34,
      fat: 36,
      source: 'Catálogo verificado LATAM',
    ),
    '0038000184949': FoodResult(
      name: 'Crema y Cebolla',
      brand: 'Pringles',
      serving: '100 g',
      calories: 544,
      protein: 4.8,
      carbs: 60,
      fat: 32,
      source: 'Catálogo verificado LATAM',
    ),
    '0038000846755': FoodResult(
      name: 'Pringles Queso',
      brand: 'Pringles',
      serving: '100 g',
      calories: 525,
      protein: 5,
      carbs: 62.5,
      fat: 27.5,
      source: 'Catálogo verificado LATAM',
    ),
    '7752056002486': FoodResult(
      name: 'Granola con miel de abeja',
      brand: 'Unión',
      serving: '100 g',
      calories: 480,
      protein: 13.3,
      carbs: 63.3,
      fat: 19.3,
      source: 'Catálogo verificado PE',
    ),
    '7750182001267': FoodResult(
      name: 'Néctar de durazno',
      brand: 'Frugos del Valle',
      serving: '100 ml',
      calories: 19.6,
      protein: 0,
      carbs: 4.89,
      fat: 0,
      source: 'Catálogo verificado PE',
    ),
    '7750182003346': FoodResult(
      name: 'Bebida de durazno 1 L',
      brand: 'Frugos del Valle',
      serving: '100 g',
      calories: 39,
      protein: 0,
      carbs: 9.8,
      fat: 0,
      source: 'Catálogo verificado PE',
    ),
    '7750182003377': FoodResult(
      name: 'Bebida de naranja 1 L',
      brand: 'Frugos del Valle',
      serving: '100 g',
      calories: 18,
      protein: 0,
      carbs: 4,
      fat: 0,
      source: 'Catálogo verificado PE',
    ),
    '7750632005258': FoodResult(
      name: 'Yogurt frutado con aguaymanto',
      brand: 'Danlac',
      serving: '100 g',
      calories: 82.1,
      protein: 3.9,
      carbs: 10.1,
      fat: 2.9,
      source: 'Catálogo verificado PE',
    ),
    '7750632007191': FoodResult(
      name: 'Yogurt Line Deslactosado Piña Pitahaya',
      brand: 'Danlac',
      serving: '100 g',
      calories: 44.2,
      protein: 4,
      carbs: 6.7,
      fat: 0,
      source: 'Catálogo verificado PE',
    ),
    '7750632005111': FoodResult(
      name: 'Yogurt Griego Natural',
      brand: 'Danlac',
      serving: '100 g',
      calories: 94.7,
      protein: 6.6,
      carbs: 4.9,
      fat: 5.4,
      source: 'Catálogo verificado PE',
    ),
    '7750632005883': FoodResult(
      name: 'Yogurt natural con probióticos',
      brand: 'Danlac',
      serving: '100 g',
      calories: 94.7,
      protein: 6.56,
      carbs: 4.88,
      fat: 5.44,
      source: 'Catálogo verificado PE',
    ),
    '7750632006224': FoodResult(
      name: 'Yogur Griego con Arándano',
      brand: 'Danlac',
      serving: '100 g',
      calories: 50.4,
      protein: 6.88,
      carbs: 5.31,
      fat: 0,
      source: 'Catálogo verificado PE',
    ),
    '7750632007092': FoodResult(
      name: 'Yogurt frutado maracumango',
      brand: 'Danlac',
      serving: '100 g',
      calories: 80.6,
      protein: 3.81,
      carbs: 10,
      fat: 2.81,
      source: 'Catálogo verificado PE',
    ),
    '7750632005210': FoodResult(
      name: 'Yogurt de fresa',
      brand: 'Danlac',
      serving: '100 g',
      calories: 107,
      protein: 3.7,
      carbs: 15.9,
      fat: 3.2,
      source: 'Catálogo verificado PE',
    ),
    '7750632006514': FoodResult(
      name: 'Yogurt Griego Con Mango',
      brand: 'Danlac',
      serving: '100 g',
      calories: 44,
      protein: 6.7,
      carbs: 4.1,
      fat: 0,
      source: 'Catálogo verificado PE',
    ),
    '7750632006668': FoodResult(
      name: 'Leche Deslactosada Light UHT',
      brand: 'Danlac',
      serving: '100 g',
      calories: 49,
      protein: 3.2,
      carbs: 4.9,
      fat: 1.8,
      source: 'Catálogo verificado PE',
    ),
    '7750632007665': FoodResult(
      name: 'Yogurt Frutado Con Chirimoya',
      brand: 'Danlac',
      serving: '100 g',
      calories: 81.3,
      protein: 3.88,
      carbs: 9.94,
      fat: 2.88,
      source: 'Catálogo verificado PE',
    ),
    '7750632007368': FoodResult(
      name: 'Yogurt Griego Aguaymanto Con Zanahoria',
      brand: 'Danlac',
      serving: '100 g',
      calories: 49.1,
      protein: 6.88,
      carbs: 5.19,
      fat: 0,
      source: 'Catálogo verificado PE',
    ),
    '7750632007207': FoodResult(
      name: 'Yogurt descremado deslactosado frutado con fresa',
      brand: 'Danlac',
      serving: '100 g',
      calories: 43.8,
      protein: 4,
      carbs: 6.7,
      fat: 0,
      source: 'Catálogo verificado PE',
    ),
    '7750632007740': FoodResult(
      name: 'Yogurt Griego con Arándano Descremado',
      brand: 'Danlac',
      serving: '100 g',
      calories: 78,
      protein: 10.4,
      carbs: 8.6,
      fat: 0,
      source: 'Catálogo verificado PE',
    ),
    '7750632008082': FoodResult(
      name: 'Yogurt deslactosado granadilla y linaza',
      brand: 'Danlac',
      serving: '100 g',
      calories: 52,
      protein: 4.2,
      carbs: 7.9,
      fat: 0.4,
      source: 'Catálogo verificado PE',
    ),
    '7750632005449': FoodResult(
      name: 'Leche Sabor Chocolate',
      brand: 'Danlac',
      serving: '100 ml',
      calories: 65.3,
      protein: 3.4,
      carbs: 5.35,
      fat: 3.35,
      source: 'Catálogo verificado PE',
    ),
    '7750632008228': FoodResult(
      name: 'Yogurt guindón con higo y linaza',
      brand: 'Danlac',
      serving: '100 g',
      calories: 52.2,
      protein: 4.1,
      carbs: 8.1,
      fat: 0.4,
      source: 'Catálogo verificado PE',
    ),
    '7751271034081': FoodResult(
      name: 'Leche Reconstituida',
      brand: 'Gloria',
      serving: '100 g',
      calories: 131,
      protein: 6,
      carbs: 9.9,
      fat: 7.5,
      source: 'Catálogo verificado PE',
    ),
    '7751271034135': FoodResult(
      name: 'Leche Light',
      brand: 'Gloria',
      serving: '100 g',
      calories: 99,
      protein: 6,
      carbs: 9.9,
      fat: 3.7,
      source: 'Catálogo verificado PE',
    ),
    '7751271034180': FoodResult(
      name: 'Leche Zero Lacto',
      brand: 'Gloria',
      serving: '100 g',
      calories: 90,
      protein: 6,
      carbs: 3.7,
      fat: 5.5,
      source: 'Catálogo verificado PE',
    ),
    '7751271036290': FoodResult(
      name: 'Leche Entera UHT',
      brand: 'Gloria',
      serving: '100 ml',
      calories: 59,
      protein: 2.9,
      carbs: 4.8,
      fat: 3.1,
      source: 'Catálogo verificado PE',
    ),
    '7751271031769': FoodResult(
      name: 'Mezcla Láctea Familiar',
      brand: 'Bonlé',
      serving: '100 g',
      calories: 119,
      protein: 4,
      carbs: 12.3,
      fat: 6,
      source: 'Catálogo verificado PE',
    ),
    '7751271034043': FoodResult(
      name: 'Leche Slim Triple Zero',
      brand: 'Gloria',
      serving: '100 ml',
      calories: 32,
      protein: 3,
      carbs: 4.95,
      fat: 0,
      source: 'Catálogo verificado PE',
    ),
    '7751271033626': FoodResult(
      name: 'Leche Zero Lacto parcialmente descremada UHT',
      brand: 'Gloria',
      serving: '100 ml',
      calories: 44.5,
      protein: 3.05,
      carbs: 4.75,
      fat: 1.45,
      source: 'Catálogo verificado PE',
    ),
    '7751271033794': FoodResult(
      name: 'Mantequilla Con Sal',
      brand: 'Gloria',
      serving: '100 g',
      calories: 723,
      protein: 0.6,
      carbs: 0,
      fat: 80,
      source: 'Catálogo verificado PE',
    ),
    '7751271038263': FoodResult(
      name: 'Leche Light Zero Lacto',
      brand: 'Gloria',
      serving: '100 g',
      calories: 74,
      protein: 6,
      carbs: 3.7,
      fat: 3.7,
      source: 'Catálogo verificado PE',
    ),
    '7751271036320': FoodResult(
      name: 'Leche sabor chocolate UHT',
      brand: 'Gloria',
      serving: '100 ml',
      calories: 56.1,
      protein: 2.9,
      carbs: 5.5,
      fat: 2.5,
      source: 'Catálogo verificado PE',
    ),
    '7751271011693': FoodResult(
      name: 'Yogurt bebible de lúcuma',
      brand: 'Gloria',
      serving: '100 g',
      calories: 89,
      protein: 2.8,
      carbs: 14.1,
      fat: 2.4,
      source: 'Catálogo verificado PE',
    ),
    '7750727005835': FoodResult(
      name: 'Salmas clásicas',
      brand: 'Sanissimo',
      serving: '100 g',
      calories: 394.7,
      protein: 7.9,
      carbs: 64.1,
      fat: 4.7,
      source: 'Catálogo verificado PE',
    ),
    '7750168001694': FoodResult(
      name: 'Galletas Club Social integral',
      brand: 'Nabisco',
      serving: '100 g',
      calories: 423,
      protein: 7.7,
      carbs: 65.4,
      fat: 15.4,
      source: 'Catálogo verificado PE',
    ),
    '7750151008150': FoodResult(
      name: 'Leche evaporada light',
      brand: 'Laive',
      serving: '100 ml',
      calories: 98,
      protein: 6,
      carbs: 9.6,
      fat: 4,
      source: 'Catálogo verificado PE',
    ),
    '7754487121415': FoodResult(
      name: 'Salsa de soya',
      brand: 'Aji-No-Sillao',
      serving: '100 ml',
      calories: 53.3,
      protein: 4,
      carbs: 6.7,
      fat: 0,
      source: 'Catálogo verificado PE',
    ),
    '7750243067997': FoodResult(
      name: 'Aceite vegetal',
      brand: 'Primor',
      serving: '100 ml',
      calories: 900,
      protein: 0,
      carbs: 0,
      fat: 100,
      source: 'Catálogo verificado PE',
    ),
    '7756305001015': FoodResult(
      name: 'Yogurt griego original',
      brand: 'Vakimu',
      serving: '100 g',
      calories: 52,
      protein: 4.6,
      carbs: 1.4,
      fat: 3.1,
      source: 'Catálogo verificado PE',
    ),
    '7755073003511': FoodResult(
      name: 'Yogurt griego natural deslactosado',
      brand: 'Tigo',
      serving: '100 g',
      calories: 70,
      protein: 8,
      carbs: 9,
      fat: 0,
      source: 'Catálogo verificado PE',
    ),
    '7754487001687': FoodResult(
      name: 'Sopa instantánea sabor pollo',
      brand: 'Ajinomoto',
      serving: '100 g',
      calories: 470,
      protein: 10,
      carbs: 57.5,
      fat: 20,
      source: 'Catálogo verificado PE',
    ),
    '7750670010238': FoodResult(
      name: 'Bebida rehidratante tropical',
      brand: 'Sporade',
      serving: '100 ml',
      calories: 9.4,
      protein: 0,
      carbs: 0,
      fat: 0,
      source: 'Catálogo verificado PE',
    ),
    '7750243294881': FoodResult(
      name: 'Fideos codo rayado',
      brand: 'Alicorp',
      serving: '100 g',
      calories: 351,
      protein: 12,
      carbs: 75,
      fat: 1.7,
      source: 'Catálogo verificado PE',
    ),
    '7758574005824': FoodResult(
      name: 'Los Cuates',
      brand: 'Karinto',
      serving: '100 g',
      calories: 558,
      protein: 7.0,
      carbs: 51.2,
      fat: 34.9,
      source: 'Catálogo verificado PE',
    ),
    '7752285104814': FoodResult(
      name: 'Maicena',
      brand: 'Duryea',
      serving: '100 g',
      calories: 350,
      protein: 0,
      carbs: 85,
      fat: 0,
      source: 'Catálogo verificado PE',
    ),
    '7751271036313': FoodResult(
      name: 'Leche sin lactosa Zero Lacto',
      brand: 'Gloria',
      serving: '100 ml',
      calories: 44.5,
      protein: 3.1,
      carbs: 4.8,
      fat: 1.4,
      source: 'Catálogo verificado PE',
    ),
    '7750632007566': FoodResult(
      name: 'Yogurt griego de fresa y plátano',
      brand: 'Vigor',
      serving: '100 g',
      calories: 85,
      protein: 5.4,
      carbs: 9.6,
      fat: 2.7,
      source: 'Catálogo verificado PE',
    ),
    '7750632006507': FoodResult(
      name: 'Yogurt griego descremado',
      brand: 'Danlac',
      serving: '100 g',
      calories: 43.5,
      protein: 7.4,
      carbs: 3.0,
      fat: 0,
      source: 'Catálogo verificado PE',
    ),
    '7750463001412': FoodResult(
      name: 'Café liofilizado',
      brand: 'Altomayo',
      serving: '100 g',
      calories: 355.1,
      protein: 20.9,
      carbs: 67.2,
      fat: 0.3,
      source: 'Catálogo verificado PE',
    ),
    '7750020541177': FoodResult(
      name: 'Galletas saladitas',
      brand: 'Bell\'s',
      serving: '100 g',
      calories: 478.3,
      protein: 6.5,
      carbs: 71.7,
      fat: 17.4,
      source: 'Catálogo verificado PE',
    ),
    '7759826004923': FoodResult(
      name: 'Cereal Life Protein',
      brand: 'Ángel',
      serving: '100 g',
      calories: 400,
      protein: 20,
      carbs: 70,
      fat: 2.5,
      source: 'Catálogo verificado PE',
    ),
    '7758574003462': FoodResult(
      name: 'Avena tradicional',
      brand: 'Quaker',
      serving: '100 g',
      calories: 390,
      protein: 12,
      carbs: 58,
      fat: 8,
      source: 'Catálogo verificado PE',
    ),
    '7752748004514': FoodResult(
      name: 'Cocoa en polvo',
      brand: 'Winter\'s',
      serving: '100 g',
      calories: 390,
      protein: 25,
      carbs: 48,
      fat: 10,
      source: 'Catálogo verificado PE',
    ),
  };

  Future<({Object? raw, FoodResult? food, Object? partial})>
  _firstNonNullProduct(List<Future<({Object? raw, FoodResult? food})?>> tasks) {
    if (tasks.isEmpty) {
      return SynchronousFuture((raw: null, food: null, partial: null));
    }
    final completer =
        Completer<({Object? raw, FoodResult? food, Object? partial})>();
    var remaining = tasks.length;
    Object? partial;
    for (final task in tasks) {
      task
          .then((hit) {
            if (completer.isCompleted) return;
            if (hit != null) {
              if (hit.food != null) {
                completer.complete((
                  raw: hit.raw,
                  food: hit.food,
                  partial: partial ?? hit.raw,
                ));
                return;
              }
              if (partial == null && hit.raw is Map) {
                partial = hit.raw;
              }
            }
            if (--remaining == 0 && !completer.isCompleted) {
              completer.complete((raw: null, food: null, partial: partial));
            }
          })
          .catchError((Object _) {
            if (completer.isCompleted) return;
            if (--remaining == 0 && !completer.isCompleted) {
              completer.complete((raw: null, food: null, partial: partial));
            }
          });
    }
    return completer.future;
  }

  Future<({Object? raw, FoodResult? food})?> _readWorkerBarcode(
    Uri base,
    String code,
  ) async {
    final client = _client ??= http.Client();
    final prefix = base.path.endsWith('/')
        ? base.path.substring(0, base.path.length - 1)
        : base.path;
    final uri = base.replace(path: '$prefix/barcode/$code', query: null);
    try {
      final response = await client
          .get(uri, headers: _headers)
          .timeout(const Duration(milliseconds: 4500));
      if (response.statusCode != 200) return null;
      final decoded = jsonDecode(utf8.decode(response.bodyBytes));
      if (decoded is! Map) return null;
      final rawProduct = decoded['product'];
      if (rawProduct is! Map) return null;
      if (decoded['found'] == false) return null;
      return (raw: rawProduct, food: _fromProduct(rawProduct));
    } catch (_) {
      return null;
    }
  }

  Future<({Object? raw, FoodResult? food})?> _readSupabaseVerifiedBarcode(
    String code,
  ) async {
    if (_supabaseUrl.isEmpty || _supabasePublishableKey.isEmpty) return null;
    final base = Uri.tryParse(_supabaseUrl);
    if (base == null || base.scheme != 'https') return null;
    final uri = base.replace(
      path: '/rest/v1/verified_barcodes',
      queryParameters: {
        'select': 'gtin13,name,brand,serving,calories,protein,carbs,fat,source',
        'gtin13': 'eq.$code',
        'limit': '1',
      },
    );
    final client = _client ??= http.Client();
    try {
      final response = await client
          .get(
            uri,
            headers: {
              'apikey': _supabasePublishableKey,
              'Accept': 'application/json',
            },
          )
          .timeout(const Duration(milliseconds: 3500));
      if (response.statusCode != 200) return null;
      final decoded = jsonDecode(utf8.decode(response.bodyBytes));
      if (decoded is! List || decoded.isEmpty) return null;
      final row = decoded.first;
      if (row is! Map) return null;
      final name = row['name']?.toString().trim() ?? '';
      if (name.isEmpty) return null;
      final brand = row['brand']?.toString().trim();
      final serving = row['serving']?.toString().trim() ?? '100 g';
      final kcal = (row['calories'] as num?)?.toDouble();
      final p = (row['protein'] as num?)?.toDouble() ?? 0.0;
      final c = (row['carbs'] as num?)?.toDouble() ?? 0.0;
      final f = (row['fat'] as num?)?.toDouble() ?? 0.0;
      if (kcal == null ||
          !isAtwaterConsistent(kcal: kcal, protein: p, carbs: c, fat: f)) {
        return null;
      }
      final food = FoodResult(
        name: name,
        brand: (brand == null || brand.isEmpty) ? null : brand,
        serving: serving,
        calories: kcal,
        protein: p,
        carbs: c,
        fat: f,
        source: row['source']?.toString() ?? 'Comunidad verificada',
      );
      final raw = {
        'code': code,
        'product_name_es': name,
        'brands': brand ?? '',
        'serving_size': serving,
        'nutriments': {
          'energy-kcal_100g': kcal,
          'proteins_100g': p,
          'carbohydrates_100g': c,
          'fat_100g': f,
        },
      };
      return (raw: raw, food: food);
    } catch (_) {
      return null;
    }
  }

  Future<FoodResult?> _lookupOrFetchBarcode(String code) async {
    final localMatch = _verifiedLocalBarcodes[code];
    if (localMatch != null) return localMatch;
    if (_workerBarcodeBaseUri != null) {
      final assetMap = await loadVerifiedBarcodes();
      final assetMatch = assetMap[code];
      if (assetMatch != null) return assetMatch;
    }
    try {
      final cached = await (_lookupBarcode != null
          ? _lookupBarcode(code)
          : DatabaseHelper.instance.lookupBarcode(code));
      if (cached != null) {
        final result = _fromProduct(jsonDecode(cached));
        if (result != null) return result;
      }
    } catch (_) {
      // A cache failure must not prevent direct lookup.
    }

    Object? product;
    FoodResult? result;
    Object? partialProduct;
    final workerBase = _workerBarcodeBaseUri?.call();
    final fastRaceUsed = workerBase != null;
    final isPeru = gs1RegionFromBarcode(code) == 'PE';

    if (fastRaceUsed) {
      final fastHit = await _firstNonNullProduct([
        _readSupabaseVerifiedBarcode(code),
        _readWorkerBarcode(workerBase, code),
        if (isPeru)
          _readHost('pe.openfoodfacts.org', '/api/v2/product/$code', {
                'fields': _fields,
              }, timeout: const Duration(seconds: 6))
              .then((data) {
                final raw = data?['product'];
                return raw == null ? null : (raw: raw, food: _fromProduct(raw));
              })
              .catchError((Object _) => null),
        _readHost('world.openfoodfacts.org', '/api/v2/product/$code', {
              'fields': _fields,
            }, timeout: const Duration(seconds: 6))
            .then((data) {
              final raw = data?['product'];
              return raw == null ? null : (raw: raw, food: _fromProduct(raw));
            })
            .catchError((Object _) => null),
      ]);
      product = fastHit.raw;
      result = fastHit.food;
      partialProduct ??= fastHit.partial;
    } else {
      product = (await _read('/api/v2/product/$code', {
        'fields': _fields,
      }))?['product'];
      result = _fromProduct(product);
      // Some UPC-A entries on Open Food Facts are indexed as 12 digits without leading 0.
      if (result == null && code.length == 13 && code.startsWith('0')) {
        final altProduct = (await _read(
          '/api/v2/product/${code.substring(1)}',
          {'fields': _fields},
        ))?['product'];
        final altResult = _fromProduct(altProduct);
        if (altResult != null) {
          product = altProduct;
          result = altResult;
        }
      }
    }

    // Tier 1: Parallel regional & global Open Food Facts / Open Products Facts (>3.5M worldwide products).
    if (result == null) {
      if (product is Map) partialProduct ??= product;
      final altUpc = code.length == 13 && code.startsWith('0')
          ? code.substring(1)
          : null;
      final fallbacks = <(String host, String path, Map<String, String> query)>[
        if (!(fastRaceUsed && isPeru))
          (
            'pe.openfoodfacts.org',
            '/api/v2/product/$code',
            {'fields': _fields},
          ),
        ('es.openfoodfacts.org', '/api/v2/product/$code', {'fields': _fields}),
        ('mx.openfoodfacts.org', '/api/v2/product/$code', {'fields': _fields}),
        ('us.openfoodfacts.org', '/api/v2/product/$code', {'fields': _fields}),
        ('world.openfoodfacts.org', '/api/v0/product/$code.json', const {}),
        (
          'world.openproductsfacts.org',
          '/api/v2/product/$code',
          {'fields': _fields},
        ),
        if (altUpc != null)
          (
            'us.openfoodfacts.org',
            '/api/v2/product/$altUpc',
            {'fields': _fields},
          ),
      ];
      final fallbackHit = await _firstNonNullProduct(
        fallbacks
            .map(
              (entry) =>
                  _readHost(
                        entry.$1,
                        entry.$2,
                        entry.$3,
                        timeout: const Duration(seconds: 6),
                      )
                      .then((data) {
                        final raw = data?['product'];
                        return raw == null
                            ? null
                            : (raw: raw, food: _fromProduct(raw));
                      })
                      .catchError((Object _) => null),
            )
            .toList(growable: false),
      );
      if (fallbackHit.food != null) {
        product = fallbackHit.raw;
        result = fallbackHit.food;
      } else {
        partialProduct ??= fallbackHit.partial;
      }
    }
    if (result != null) {
      try {
        final encoded = jsonEncode(product);
        if (_cacheBarcode != null) {
          await _cacheBarcode(code, encoded);
        } else {
          await DatabaseHelper.instance.cacheBarcode(code, encoded);
        }
      } catch (_) {}
      return result;
    }

    // Tier 2: USDA FoodData Central Branded Foods (400,000+ official GTIN/UPC products with full verified macros).
    final usdaMatch = await _lookupUsdaBrandedBarcode(code);
    if (usdaMatch != null) {
      try {
        await saveScannedBarcodeProduct(code, usdaMatch);
      } catch (_) {}
      return usdaMatch;
    }

    // Tier 3: Worldwide product-identity + automatic nutrition auto-enrichment (zero manual typing).
    final partialIdentity = _extractPartialIdentity(partialProduct);
    final identity = partialIdentity ?? await _lookupUpcItemDbIdentity(code);
    if (identity != null) {
      return await _enrichIdentifiedProduct(
        code: code,
        displayName: identity.name,
        brand: identity.brand,
      );
    }
    return null;
  }

  FoodResult? _parseUsdaBrandedItem(Map<Object?, Object?> item) {
    final desc = item['description']?.toString().trim() ?? '';
    if (desc.isEmpty) return null;
    final brand = cleanProductBrand(
      item['brandName']?.toString() ?? item['brandOwner']?.toString(),
    );
    double? kcal;
    double? protein;
    double? carbs;
    double? fat;
    final nutrients = item['foodNutrients'];
    if (nutrients is List) {
      for (final n in nutrients) {
        if (n is! Map) continue;
        final numId =
            n['nutrientNumber']?.toString() ??
            n['nutrientId']?.toString() ??
            '';
        final unit = n['unitName']?.toString().toUpperCase() ?? '';
        final val = n['value'];
        final v = val is num
            ? val.toDouble()
            : double.tryParse(val?.toString() ?? '');
        if (v == null || !v.isFinite || v < 0) continue;
        if ((numId == '208' || numId == '1008') &&
            (unit == 'KCAL' || unit.isEmpty)) {
          kcal = v;
        } else if (numId == '203' || numId == '1003') {
          protein = v;
        } else if (numId == '205' || numId == '1005') {
          carbs = v;
        } else if (numId == '204' || numId == '1004') {
          fat = v;
        }
      }
    }
    if (kcal == null && (protein != null || carbs != null || fat != null)) {
      kcal = (protein ?? 0) * 4 + (carbs ?? 0) * 4 + (fat ?? 0) * 9;
    }
    if (kcal == null || kcal > 950) return null;
    final p = (protein ?? 0.0).clamp(0.0, 100.0);
    final c = (carbs ?? 0.0).clamp(0.0, 100.0);
    final f = (fat ?? 0.0).clamp(0.0, 100.0);
    final servUnit = item['servingSizeUnit']?.toString().toLowerCase() == 'ml'
        ? 'ml'
        : 'g';
    return FoodResult(
      name: normalizeFoodDisplayName(rawName: desc, rawBrand: brand),
      brand: brand,
      serving: '100 $servUnit',
      calories: kcal,
      protein: p,
      carbs: c,
      fat: f,
      source: 'USDA Branded (GTIN)',
    );
  }

  Future<FoodResult?> _lookupUsdaBrandedBarcode(String code) async {
    final candidates = <String>{
      code,
      if (code.length == 13 && code.startsWith('0')) code.substring(1),
    };
    for (final queryCode in candidates) {
      try {
        final data =
            await _readHost('api.nal.usda.gov', '/fdc/v1/foods/search', {
              'api_key': _usdaApiKey,
              'query': queryCode,
              'dataType': 'Branded',
              'pageSize': '5',
            });
        final foods = data?['foods'];
        if (foods is! List || foods.isEmpty) continue;
        for (final item in foods) {
          if (item is! Map) continue;
          final rawGtin =
              item['gtinUpc']?.toString().replaceAll(RegExp(r'\D+'), '') ?? '';
          final normGtin = rawGtin.length == 12 ? '0$rawGtin' : rawGtin;
          if (rawGtin != queryCode && normGtin != code) continue;
          final parsed = _parseUsdaBrandedItem(item);
          if (parsed != null) return parsed;
        }
      } catch (_) {
        // Non-fatal: continue to next candidate or tier.
      }
    }
    return null;
  }

  ({String name, String? brand})? _extractPartialIdentity(Object? raw) {
    if (raw is! Map) return null;
    final names = [
      raw['product_name_es'],
      raw['product_name'],
      raw['generic_name_es'],
      raw['generic_name'],
    ].whereType<String>().map((name) => name.trim()).where((n) => n.isNotEmpty);
    if (names.isEmpty) return null;
    final brand = cleanProductBrand(raw['brands']?.toString());
    final displayName = normalizeFoodDisplayName(
      rawName: names.first,
      rawBrand: brand,
    );
    return (name: displayName, brand: brand);
  }

  Future<({String name, String? brand})?> _lookupUpcItemDbIdentity(
    String code,
  ) async {
    try {
      final data = await _readHost('api.upcitemdb.com', '/prod/trial/lookup', {
        'upc': code,
      });
      final items = data?['items'];
      if (items is! List || items.isEmpty) return null;
      final first = items.first;
      if (first is! Map) return null;
      final title = first['title']?.toString().trim() ?? '';
      if (title.isEmpty) return null;
      final brand = cleanProductBrand(first['brand']?.toString());
      return (
        name: normalizeFoodDisplayName(rawName: title, rawBrand: brand),
        brand: brand,
      );
    } catch (_) {
      return null;
    }
  }

  /// Auto-fills verified macros for an identified barcode product using sibling
  /// SKUs (Open Food Facts / USDA Branded) or our official nutrition catalog.
  Future<FoodResult> _enrichIdentifiedProduct({
    required String code,
    required String displayName,
    String? brand,
  }) async {
    FoodResult? macroSource;
    // 3A. Sibling SKU with full nutriments in Open Food Facts or local catalog.
    try {
      final matches = await search(displayName);
      for (final match in matches) {
        if (match.calories > 0 ||
            RegExp(
              r'\b(agua|water|zero|sin\s+az[uú]car|diet|light)\b',
              caseSensitive: false,
            ).hasMatch(displayName)) {
          macroSource = match;
          break;
        }
      }
    } catch (_) {}

    // 3B. USDA Branded Foods by exact product name + brand.
    if (macroSource == null) {
      try {
        final data =
            await _readHost('api.nal.usda.gov', '/fdc/v1/foods/search', {
              'api_key': _usdaApiKey,
              'query': displayName,
              'dataType': 'Branded',
              'pageSize': '3',
            });
        final foods = data?['foods'];
        if (foods is List) {
          for (final item in foods) {
            if (item is! Map) continue;
            final parsed = _parseUsdaBrandedItem(item);
            if (parsed != null) {
              macroSource = parsed;
              break;
            }
          }
        }
      } catch (_) {}
    }

    if (macroSource != null) {
      final enriched = FoodResult(
        name: displayName,
        brand: brand ?? macroSource.brand,
        serving: macroSource.serving,
        calories: macroSource.calories,
        protein: macroSource.protein,
        carbs: macroSource.carbs,
        fat: macroSource.fat,
        source: 'Código de barras · ${macroSource.source}',
      );
      try {
        await saveScannedBarcodeProduct(code, enriched);
      } catch (_) {}
      return enriched;
    }

    return FoodResult(
      name: displayName,
      brand: brand,
      serving: '100 g',
      calories: 0,
      protein: 0,
      carbs: 0,
      fat: 0,
      source: 'Producto detectado · escanea tabla nutricional',
    );
  }

  /// Persists a user-verified Scan-to-Add OCR label product into the local L1/L2 barcode cache.
  Future<bool> saveScannedBarcodeProduct(
    String rawCode,
    FoodResult food,
  ) async {
    final gtin13 = normalizeRetailBarcode(rawCode);
    if (gtin13 == null) return false;
    if (!isAtwaterConsistent(
      kcal: food.calories,
      protein: food.protein,
      carbs: food.carbs,
      fat: food.fat,
    )) {
      return false;
    }
    final payload = jsonEncode({
      'code': gtin13,
      'product_name_es': food.name,
      'brands': food.brand ?? '',
      'serving_size': food.serving,
      'nutriments': {
        'energy-kcal_100g': food.calories,
        'proteins_100g': food.protein,
        'carbohydrates_100g': food.carbs,
        'fat_100g': food.fat,
      },
    });
    if (_cacheBarcode != null) {
      await _cacheBarcode(gtin13, payload);
    } else {
      await DatabaseHelper.instance.cacheBarcode(gtin13, payload);
      // Fire-and-forget community flywheel sync for signed-in cloud users.
      unawaited(_publishVerifiedBarcodeToCloud(gtin13, food));
    }
    return true;
  }

  Future<void> _publishVerifiedBarcodeToCloud(
    String gtin13,
    FoodResult food,
  ) async {
    try {
      final client = Supabase.instance.client;
      final user = client.auth.currentUser;
      if (user == null) return;
      await client
          .from('verified_barcodes')
          .upsert({
            'gtin13': gtin13,
            'name': food.name.trim().length > 120
                ? food.name.trim().substring(0, 120)
                : food.name.trim(),
            'brand': food.brand?.trim(),
            'serving': food.serving,
            'calories': food.calories,
            'protein': food.protein,
            'carbs': food.carbs,
            'fat': food.fat,
            'source': 'Comunidad verificada',
            'created_by': user.id,
          }, onConflict: 'gtin13')
          .timeout(const Duration(seconds: 5));
    } catch (_) {
      // Non-fatal: local SQLite cache already holds the verified product.
    }
  }

  Future<Map<String, dynamic>?> _read(String path, Map<String, String> query) =>
      _readHost('world.openfoodfacts.org', path, query);

  Future<Map<String, dynamic>?> _readHost(
    String host,
    String path,
    Map<String, String> query, {
    Duration timeout = const Duration(seconds: 10),
  }) async {
    final client = _client ??= http.Client();
    final uri = Uri.https(host, path, query);
    for (var attempt = 0; attempt < 2; attempt++) {
      _checkRateLimitCooldown(_now());
      final http.Response response;
      try {
        response = await client.get(uri, headers: _headers).timeout(timeout);
      } on Exception {
        if (attempt == 0) {
          if (_retryDelay > Duration.zero) {
            await Future<void>.delayed(_retryDelay);
          }
          continue;
        }
        throw const FormatException(
          'No pudimos conectar con Open Food Facts. Revisa tu conexión.',
        );
      }
      if (response.statusCode == 404) return null;
      if (response.statusCode == 429) {
        final raw = int.tryParse(response.headers['retry-after']?.trim() ?? '');
        final seconds = (raw ?? 30).clamp(10, 120);
        _rateLimitedUntil = _now().add(Duration(seconds: seconds));
        throw const FormatException(
          'El catálogo alcanzó su límite temporal. Intenta en unos segundos.',
        );
      }
      if (response.statusCode == 502 ||
          response.statusCode == 503 ||
          response.statusCode == 504) {
        if (attempt == 0) {
          if (_retryDelay > Duration.zero) {
            await Future<void>.delayed(_retryDelay);
          }
          continue;
        }
        throw const FormatException('Catálogo no disponible');
      }
      if (response.statusCode != 200) {
        throw const FormatException('Catálogo no disponible');
      }
      try {
        final decoded = jsonDecode(utf8.decode(response.bodyBytes));
        if (decoded is Map<String, dynamic>) return decoded;
      } catch (_) {}
      throw const FormatException('Catálogo no disponible');
    }
    throw const FormatException('Catálogo no disponible');
  }

  FoodResult? _fromProduct(Object? raw) {
    if (raw is! Map || raw['nutriments'] is! Map) return null;
    final n = raw['nutriments'] as Map;
    final names = [
      raw['product_name_es'],
      raw['product_name'],
      raw['generic_name_es'],
      raw['generic_name'],
    ].whereType<String>().map((name) => name.trim()).where((n) => n.isNotEmpty);
    if (names.isEmpty) return null;

    double? parsePositive(Object? candidate) {
      if (candidate is num) {
        final v = candidate.toDouble();
        return v.isFinite && v >= 0 ? v : null;
      }
      if (candidate is String) {
        final v = double.tryParse(candidate.trim().replaceAll(',', '.'));
        return v != null && v.isFinite && v >= 0 ? v : null;
      }
      return null;
    }

    double? read(String key) => parsePositive(n[key]);

    final kj = read('energy-kj_100g') ?? read('energy_100g');
    final kcalUnit = n['energy-kcal_unit']?.toString().trim().toLowerCase();
    final kcalValue =
        (kcalUnit == null || kcalUnit.isEmpty || kcalUnit == 'kcal')
        ? read('energy-kcal_value')
        : null;
    var kcal =
        read('energy-kcal_100g') ??
        read('energy-kcal') ??
        kcalValue ??
        (kj == null ? null : kj / 4.184);
    var protein = read('proteins_100g') ?? read('proteins');
    var carbs = read('carbohydrates_100g') ?? read('carbohydrates');
    var fat = read('fat_100g') ?? read('fat');

    if (kcal == null && protein == null && carbs == null && fat == null) {
      final servingQty = parsePositive(raw['serving_quantity']);
      if (servingQty != null && servingQty > 0 && servingQty <= 2000) {
        final factor = 100 / servingQty;
        final kjServ = read('energy-kj_serving') ?? read('energy_serving');
        final kcalServ =
            read('energy-kcal_serving') ??
            (kjServ == null ? null : kjServ / 4.184);
        if (kcalServ != null) kcal = kcalServ * factor;
        final pServ = read('proteins_serving');
        final cServ = read('carbohydrates_serving');
        final fServ = read('fat_serving');
        if (pServ != null) protein = pServ * factor;
        if (cServ != null) carbs = cServ * factor;
        if (fServ != null) fat = fServ * factor;
      }
    }

    if (kcal == null && (protein != null || carbs != null || fat != null)) {
      kcal = (protein ?? 0) * 4 + (carbs ?? 0) * 4 + (fat ?? 0) * 9;
    }
    if (kcal == null) return null;

    final p = protein ?? 0.0;
    final c = carbs ?? 0.0;
    final f = fat ?? 0.0;
    if (kcal > 950 || p > 100 || c > 100 || f > 100) {
      return null;
    }

    final qtyUnit = raw['product_quantity_unit']
        ?.toString()
        .trim()
        .toLowerCase();
    final servingText = raw['serving_size']?.toString() ?? '';
    final isMl =
        qtyUnit == 'ml' ||
        (qtyUnit == null &&
            RegExp(r'\bml\b', caseSensitive: false).hasMatch(servingText));
    final unit = isMl ? 'ml' : 'g';
    final rawBrand = raw['brands']?.toString();
    final brand = cleanProductBrand(rawBrand);
    final qtyLabel = _formatNetQuantity(
      raw['quantity']?.toString(),
      raw['product_quantity']?.toString(),
      unit,
    );
    final displayName = normalizeFoodDisplayName(
      rawName: names.first,
      rawBrand: rawBrand,
      quantity: raw['quantity']?.toString(),
      productQuantity: raw['product_quantity']?.toString(),
      unit: unit,
    );
    final descParts = <String>[
      if (brand != null && brand.isNotEmpty) 'Marca $brand',
      if (qtyLabel != null) 'Envase $qtyLabel',
      if (servingText.trim().isNotEmpty)
        'Porción sugerida: ${servingText.trim()}',
    ];
    final rawCode = raw['code']?.toString().replaceAll(RegExp(r'\D+'), '');
    final barcode =
        (rawCode != null && rawCode.length >= 8 && rawCode.length <= 14)
        ? rawCode
        : null;
    final imgSmall = raw['image_front_small_url']?.toString().trim();
    final imgThumb = raw['image_front_thumb_url']?.toString().trim();
    final imgUrl = (imgSmall != null && imgSmall.startsWith('https://'))
        ? imgSmall
        : (imgThumb != null && imgThumb.startsWith('https://'))
        ? imgThumb
        : null;
    return FoodResult(
      name: displayName,
      brand: brand,
      serving: '100 $unit',
      source: 'Open Food Facts',
      barcode: barcode,
      imageUrl: imgUrl,
      description: descParts.isEmpty
          ? null
          : 'Producto empaquetado · ${descParts.join(' · ')}',
      calories: kcal,
      protein: p,
      carbs: c,
      fat: f,
    );
  }
}

class _BarcodeIndexEntry {
  const _BarcodeIndexEntry({
    required this.code,
    required this.food,
    required this.brand,
    required this.name,
    required this.combined,
    required this.reverse,
    required this.boost,
  });

  final String code;
  final FoodResult food;
  final String brand;
  final String name;
  final String combined;
  final String reverse;
  final int boost;
}

_BarcodeIndexEntry _buildBarcodeIndexEntry(String code, FoodResult food) {
  final brand = FoodSearchService.normalizeQuery(food.brand ?? '');
  final name = FoodSearchService.normalizeQuery(food.name);
  final combined = brand.isEmpty ? name : '$brand $name';
  final reverse = brand.isEmpty ? name : '$name $brand';
  var boost = 0;
  if (code.startsWith('775')) {
    boost += 14;
  } else if (const ['750', '770', '780', '779', '786'].any(code.startsWith)) {
    boost += 6;
  }
  final src = food.source ?? '';
  if (src.contains('PE') || src.contains('verificado')) {
    boost += 4;
  }
  return _BarcodeIndexEntry(
    code: code,
    food: food,
    brand: brand,
    name: name,
    combined: combined,
    reverse: reverse,
    boost: boost,
  );
}

({Map<String, FoodResult> map, List<_BarcodeIndexEntry> index})
_parseBarcodesIsolate(Uint8List bytes) {
  final rows = (jsonDecode(utf8.decode(bytes)) as List)
      .cast<Map<String, dynamic>>();
  final map = <String, FoodResult>{};
  final index = <_BarcodeIndexEntry>[];
  for (final row in rows) {
    final code = row['code'] as String?;
    final name = row['name'] as String?;
    if (code == null || name == null || name.isEmpty) continue;
    final brand = (row['brand'] as String?)?.trim();
    final unit = row['unit'] == 'ml' ? 'ml' : 'g';
    final rawImg = row['img']?.toString().trim();
    final food = FoodResult(
      name: name,
      brand: (brand == null || brand.isEmpty) ? null : brand,
      serving: '100 $unit',
      barcode: code,
      imageUrl: (rawImg != null && rawImg.startsWith('https://'))
          ? rawImg
          : null,
      calories: (row['kcal'] as num).toDouble(),
      protein: (row['p'] as num).toDouble(),
      carbs: (row['c'] as num).toDouble(),
      fat: (row['f'] as num).toDouble(),
      source: row['src'] as String? ?? 'Catálogo verificado PE',
    );
    map[code] = food;
    index.add(_buildBarcodeIndexEntry(code, food));
  }
  return (map: map, index: index);
}
