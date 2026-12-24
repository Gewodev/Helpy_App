import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import '../database/database_helper.dart';
import '../models/food_result.dart';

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
  return code.length == 12 ? '0$code' : code;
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

String gs1RegionForBarcode(String gtin13, {String fallback = 'PE'}) {
  final prefix = gtin13.length >= 3 ? gtin13.substring(0, 3) : '';
  return switch (prefix) {
    '775' => 'PE',
    '777' => 'BO',
    '778' || '779' => 'AR',
    '780' => 'CL',
    '784' => 'PY',
    '786' => 'EC',
    '770' || '771' => 'CO',
    '750' => 'MX',
    '840' || '841' || '842' || '843' => 'ES',
    _ => fallback,
  };
}

/// Atwater traffic light validator accounting for 2 kcal/g dietary fiber.
({bool ok, double deltaPct, double estimatedKcal}) atwaterCheck(
  double kcal,
  double protein,
  double carbs,
  double fat, {
  double fiber = 0,
}) {
  if (!kcal.isFinite ||
      !protein.isFinite ||
      !carbs.isFinite ||
      !fat.isFinite ||
      kcal < 0 ||
      kcal > 950 ||
      protein < 0 ||
      carbs < 0 ||
      fat < 0) {
    return (ok: false, deltaPct: 100, estimatedKcal: 0);
  }
  final fib = fiber.isFinite && fiber > 0 ? fiber : 0.0;
  final netCarbs = (carbs - fib).clamp(0.0, 100.0);
  final est = 4.0 * protein + 4.0 * netCarbs + 2.0 * fib + 9.0 * fat;
  if (kcal < 25 && est < 35) {
    return (ok: true, deltaPct: 0, estimatedKcal: est);
  }
  final denom = kcal < 1 ? 1.0 : kcal;
  final delta = ((kcal - est).abs() / denom) * 100.0;
  return (ok: delta <= 25.0, deltaPct: delta, estimatedKcal: est);
}

class BarcodeLookupOutcome {
  const BarcodeLookupOutcome({
    required this.gtin13,
    required this.region,
    required this.sourceLayer,
    this.food,
    this.actionRequired,
    this.prefillName,
    this.prefillBrand,
    this.atwaterOk = true,
  });

  final String gtin13;
  final String region;
  final String sourceLayer;
  final FoodResult? food;
  final String? actionRequired;
  final String? prefillName;
  final String? prefillBrand;
  final bool atwaterOk;
}

class FoodSearchService {
  static final instance = FoodSearchService._();
  static const _defaultEdgeEndpoint = String.fromEnvironment('HELPY_PHOTO_API');

  FoodSearchService._()
    : _lookupBarcode = null,
      _cacheBarcode = null,
      _edgeEndpoint = _defaultEdgeEndpoint,
      _now = DateTime.now,
      _retryDelay = const Duration(milliseconds: 400);

  @visibleForTesting
  FoodSearchService.forTest({
    http.Client? client,
    Future<String?> Function(String code)? lookupBarcode,
    Future<void> Function(String code, String details)? cacheBarcode,
    String edgeEndpoint = '',
    DateTime Function()? now,
    Duration retryDelay = Duration.zero,
  }) : this._withDeps(
         client: client,
         lookupBarcode: lookupBarcode,
         cacheBarcode: cacheBarcode,
         edgeEndpoint: edgeEndpoint,
         now: now ?? DateTime.now,
         retryDelay: retryDelay,
       );

  FoodSearchService._withDeps({
    required this._client,
    required this._lookupBarcode,
    required this._cacheBarcode,
    required this._edgeEndpoint,
    required this._now,
    required this._retryDelay,
  });

  http.Client? _client;
  final Future<String?> Function(String code)? _lookupBarcode;
  final Future<void> Function(String code, String details)? _cacheBarcode;
  final String _edgeEndpoint;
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
      'product_name,product_name_es,generic_name,generic_name_es,brands,quantity,product_quantity,nutriments,product_quantity_unit,serving_size,serving_quantity';

  static Future<Map<String, ({FoodResult food, List<String> aliases})>>?
  _catalog;
  static Map<String, ({FoodResult food, List<String> aliases})>? _catalogData;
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
      final file = await rootBundle.loadString('assets/nutrition_catalog.json');
      final rows = (jsonDecode(file) as List).cast<Map<String, dynamic>>();
      return _catalogData = {
        for (final row in rows)
          row['id'] as String: (
            food: FoodResult(
              name: row['name'] as String,
              source: 'USDA FoodData Central',
              serving: '100 g',
              calories: (row['calories'] as num).toDouble(),
              protein: (row['protein'] as num).toDouble(),
              carbs: (row['carbs'] as num).toDouble(),
              fat: (row['fat'] as num).toDouble(),
            ),
            aliases: (row['aliases'] as List).cast<String>(),
          ),
      };
    } catch (_) {
      _catalog = null;
      rethrow;
    }
  }

  static List<FoodResult> localSearch(
    String query,
    Iterable<({FoodResult food, List<String> aliases})> catalog,
  ) {
    final input = normalizeQuery(query);
    if (input.isEmpty) return catalog.map((row) => row.food).toList();
    final terms = input.split(' ');
    final matches = <({FoodResult food, int rank, int position})>[];
    var position = 0;
    for (final row in catalog) {
      final names = [
        row.food.name,
        ...row.aliases,
      ].map(normalizeQuery).toList();
      final rank = names.contains(input)
          ? 0
          : names.any((name) => name.startsWith(input))
          ? 1
          : terms.every((term) => names.any((name) => name.contains(term)))
          ? 2
          : null;
      if (rank != null) {
        matches.add((food: row.food, rank: rank, position: position));
      }
      position++;
    }
    matches.sort((a, b) {
      final order = a.rank.compareTo(b.rank);
      return order == 0 ? a.position.compareTo(b.position) : order;
    });
    return matches.map((row) => row.food).toList();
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

  Future<List<FoodResult>> _searchProducts(String query) async {
    final page = await _read('/cgi/search.pl', {
      'search_terms': query,
      'search_simple': '1',
      'action': 'process',
      'json': '1',
      'lc': 'es',
      'page_size': '15',
      'fields': _fields,
    });
    final products = page?['products'];
    if (products is! List) return const [];
    return products.map(_fromProduct).whereType<FoodResult>().toList();
  }

  Uri? _edgeUri(String route, [Map<String, String>? query]) {
    final base = Uri.tryParse(_edgeEndpoint.trim());
    if (base == null ||
        base.scheme != 'https' ||
        base.host.isEmpty ||
        base.userInfo.isNotEmpty) {
      return null;
    }
    return Uri.https(
      base.authority,
      route,
      query?.isEmpty == true ? null : query,
    );
  }

  Future<BarcodeLookupOutcome?> _tryEdgeBarcode(
    String gtin13,
    String region,
  ) async {
    final uri = _edgeUri('/barcode/$gtin13', {'region': region});
    if (uri == null) return null;
    try {
      final response = await (_client ??= http.Client())
          .get(uri, headers: _headers)
          .timeout(const Duration(seconds: 6));
      if (response.statusCode != 200) return null;
      final decoded = jsonDecode(utf8.decode(response.bodyBytes));
      if (decoded is! Map<String, dynamic>) return null;
      final layer = (decoded['sourceLayer'] as String?) ?? 'L2_EDGE';
      if (decoded['found'] == true && decoded['per100g'] is Map) {
        final per = decoded['per100g'] as Map;
        final kcal = (per['energyKcal'] as num?)?.toDouble() ?? 0;
        final p = (per['proteinG'] as num?)?.toDouble() ?? 0;
        final c = (per['carbsG'] as num?)?.toDouble() ?? 0;
        final f = (per['fatG'] as num?)?.toDouble() ?? 0;
        final name = (decoded['productName'] as String?)?.trim() ?? '';
        if (name.isEmpty) return null;
        final brand = cleanProductBrand(decoded['brandName'] as String?);
        final unit = (decoded['baseUnit'] as String?) == 'ml' ? 'ml' : 'g';
        final servingSize = (decoded['servingSize'] as String?)?.trim();
        final displayName = normalizeFoodDisplayName(
          rawName: name,
          rawBrand: brand,
          quantity: servingSize,
          unit: unit,
        );
        final sourceLabel = switch (layer) {
          'L2_SUPABASE' => 'Helpy Cloud',
          'L4_FATSECRET_V3' => 'FatSecret',
          _ => 'Open Food Facts',
        };
        final food = FoodResult(
          name: displayName,
          brand: brand,
          serving: '100 $unit',
          source: sourceLabel,
          description: servingSize != null && servingSize.isNotEmpty
              ? 'Porción sugerida: $servingSize'
              : null,
          calories: kcal,
          protein: p,
          carbs: c,
          fat: f,
        );
        final rawToCache = jsonEncode({
          'product_name_es': displayName,
          'brands': brand,
          'product_quantity_unit': unit,
          'serving_size': servingSize,
          'nutriments': {
            'energy-kcal_100g': kcal,
            'proteins_100g': p,
            'carbohydrates_100g': c,
            'fat_100g': f,
          },
        });
        try {
          if (_cacheBarcode != null) {
            await _cacheBarcode(gtin13, rawToCache);
          } else {
            await DatabaseHelper.instance.cacheBarcode(gtin13, rawToCache);
          }
        } catch (_) {}
        return BarcodeLookupOutcome(
          gtin13: gtin13,
          region: region,
          sourceLayer: layer,
          food: food,
          atwaterOk: decoded['atwaterOk'] != false,
        );
      }
      if (decoded['actionRequired'] == 'TRIGGER_LABEL_OCR') {
        final prefill = decoded['prefill'];
        return BarcodeLookupOutcome(
          gtin13: gtin13,
          region: region,
          sourceLayer: layer,
          actionRequired: 'TRIGGER_LABEL_OCR',
          prefillName: prefill is Map ? prefill['productName'] as String? : null,
          prefillBrand: prefill is Map ? prefill['brandName'] as String? : null,
        );
      }
    } catch (_) {
      // Fall back to direct OFF lookup if Edge API is offline or unreachable.
    }
    return null;
  }

  /// Stores a validated Scan-to-Add OCR product locally so future scans resolve in <2 ms offline.
  Future<void> cacheResolvedFood(String rawCode, FoodResult food) async {
    final gtin = normalizeRetailBarcode(rawCode) ?? rawCode.trim();
    if (!RegExp(r'^\d{8,14}$').hasMatch(gtin)) return;
    final unit = food.serving?.toLowerCase().contains('ml') == true ? 'ml' : 'g';
    final encoded = jsonEncode({
      'product_name_es': food.name,
      'brands': food.brand,
      'product_quantity_unit': unit,
      'serving_size': food.serving,
      'nutriments': {
        'energy-kcal_100g': food.calories,
        'proteins_100g': food.protein,
        'carbohydrates_100g': food.carbs,
        'fat_100g': food.fat,
      },
    });
    if (_cacheBarcode != null) {
      await _cacheBarcode(gtin, encoded);
    } else {
      await DatabaseHelper.instance.cacheBarcode(gtin, encoded);
    }
  }

  Future<BarcodeLookupOutcome> byBarcodeDetailed(String code) async {
    final clean = code.trim();
    final region = gs1RegionForBarcode(clean);
    if (!RegExp(r'^\d{8,14}$').hasMatch(clean)) {
      return BarcodeLookupOutcome(
        gtin13: clean,
        region: region,
        sourceLayer: 'INVALID',
      );
    }
    // L1: SQLite local cache (<2 ms, $0)
    try {
      final cached = await (_lookupBarcode != null
          ? _lookupBarcode(clean)
          : DatabaseHelper.instance.lookupBarcode(clean));
      if (cached != null) {
        final result = _fromProduct(jsonDecode(cached));
        if (result != null) {
          return BarcodeLookupOutcome(
            gtin13: clean,
            region: region,
            sourceLayer: 'L1_SQLITE',
            food: result,
          );
        }
      }
    } catch (_) {}

    // L2-L4: Helpy Edge Cascade (Edge Cache -> Supabase L2 -> OFF L3 -> FatSecret L4)
    final edge = await _tryEdgeBarcode(clean, region);
    if (edge != null) {
      if (edge.food != null || edge.sourceLayer == 'L5_MISS') {
        return edge;
      }
    }

    // Direct L3 OFF fallback when Edge API isn't configured or unreachable.
    final fallback = await _lookupOrFetchBarcode(clean);
    if (fallback != null) {
      final check = atwaterCheck(
        fallback.calories,
        fallback.protein,
        fallback.carbs,
        fallback.fat,
      );
      return BarcodeLookupOutcome(
        gtin13: clean,
        region: region,
        sourceLayer: 'L3_OFF_DIRECT',
        food: fallback,
        atwaterOk: check.ok,
      );
    }
    return BarcodeLookupOutcome(
      gtin13: clean,
      region: region,
      sourceLayer: 'L5_MISS',
      actionRequired: 'TRIGGER_LABEL_OCR',
    );
  }

  Future<FoodResult?> byBarcode(String code) {
    final clean = code.trim();
    if (!RegExp(r'^\d{8,14}$').hasMatch(clean)) {
      return SynchronousFuture(null);
    }
    final inFlight = _inFlightBarcodes[clean];
    if (inFlight != null) return inFlight;
    late final Future<FoodResult?> request;
    request = byBarcodeDetailed(clean)
        .then((outcome) => outcome.food)
        .whenComplete(() {
          if (identical(_inFlightBarcodes[clean], request)) {
            _inFlightBarcodes.remove(clean);
          }
        });
    _inFlightBarcodes[clean] = request;
    return request;
  }

  Future<FoodResult?> _lookupOrFetchBarcode(String code) async {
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
    var product = (await _read('/api/v2/product/$code', {
      'fields': _fields,
    }))?['product'];
    var result = _fromProduct(product);
    // Some UPC-A entries on Open Food Facts are indexed as 12 digits without leading 0.
    if (result == null && code.length == 13 && code.startsWith('0')) {
      final altProduct = (await _read('/api/v2/product/${code.substring(1)}', {
        'fields': _fields,
      }))?['product'];
      final altResult = _fromProduct(altProduct);
      if (altResult != null) {
        product = altProduct;
        result = altResult;
      }
    }
    // Fallback to Peru/LATAM then Spain/Hispanic regional indexes when global lookup misses.
    if (result == null) {
      for (final host in const [
        'pe.openfoodfacts.org',
        'es.openfoodfacts.org',
      ]) {
        if (result != null) break;
        try {
          var regionalProduct = (await _readHost(
            host,
            '/api/v2/product/$code',
            {'fields': _fields},
          ))?['product'];
          var regionalResult = _fromProduct(regionalProduct);
          if (regionalResult == null &&
              code.length == 13 &&
              code.startsWith('0')) {
            regionalProduct = (await _readHost(
              host,
              '/api/v2/product/${code.substring(1)}',
              {'fields': _fields},
            ))?['product'];
            regionalResult = _fromProduct(regionalProduct);
          }
          if (regionalResult != null) {
            product = regionalProduct;
            result = regionalResult;
          }
        } catch (_) {
          // Keep best-effort regional lookup non-fatal when global 404 already occurred.
        }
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
    }
    return result;
  }

  Future<Map<String, dynamic>?> _read(String path, Map<String, String> query) =>
      _readHost('world.openfoodfacts.org', path, query);

  Future<Map<String, dynamic>?> _readHost(
    String host,
    String path,
    Map<String, String> query,
  ) async {
    final client = _client ??= http.Client();
    final uri = Uri.https(host, path, query);
    for (var attempt = 0; attempt < 2; attempt++) {
      _checkRateLimitCooldown(_now());
      final http.Response response;
      try {
        response = await client
            .get(uri, headers: _headers)
            .timeout(const Duration(seconds: 10));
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
    return FoodResult(
      name: displayName,
      brand: brand,
      serving: '100 $unit',
      source: 'Open Food Facts',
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
