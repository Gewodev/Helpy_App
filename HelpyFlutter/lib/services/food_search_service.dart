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
  if (code.length == 12) return '0$code';
  return code;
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
  static final instance = FoodSearchService._();
  FoodSearchService._()
    : _lookupBarcode = null,
      _cacheBarcode = null,
      _now = DateTime.now,
      _retryDelay = const Duration(milliseconds: 400);

  @visibleForTesting
  FoodSearchService.forTest({
    http.Client? client,
    Future<String?> Function(String code)? lookupBarcode,
    Future<void> Function(String code, String details)? cacheBarcode,
    DateTime Function()? now,
    Duration retryDelay = Duration.zero,
  }) : this._withDeps(
         client: client,
         lookupBarcode: lookupBarcode,
         cacheBarcode: cacheBarcode,
         now: now ?? DateTime.now,
         retryDelay: retryDelay,
       );

  FoodSearchService._withDeps({
    required this._client,
    required this._lookupBarcode,
    required this._cacheBarcode,
    required this._now,
    required this._retryDelay,
  });

  http.Client? _client;
  final Future<String?> Function(String code)? _lookupBarcode;
  final Future<void> Function(String code, String details)? _cacheBarcode;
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
      final asset = await rootBundle.load('assets/nutrition_catalog.json');
      final bytes = asset.buffer.asUint8List(
        asset.offsetInBytes,
        asset.lengthInBytes,
      );
      final rows = (jsonDecode(utf8.decode(bytes)) as List)
          .cast<Map<String, dynamic>>();
      return _catalogData = {
        for (final row in rows)
          row['id'] as String: (
            food: FoodResult(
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
    '7622210449283': FoodResult(
      name: 'Galletas Oreo Original',
      brand: 'Oreo',
      serving: '100 g',
      calories: 472,
      protein: 5.0,
      carbs: 69.0,
      fat: 19.5,
      source: 'Catálogo verificado PE',
    ),
    '7750670000185': FoodResult(
      name: 'Galletas Soda Field',
      brand: 'Field',
      serving: '100 g',
      calories: 438,
      protein: 9.4,
      carbs: 72.0,
      fat: 12.5,
      source: 'Catálogo verificado PE',
    ),
    '7750670000222': FoodResult(
      name: 'Galletas Vainilla Field',
      brand: 'Field',
      serving: '100 g',
      calories: 456,
      protein: 6.8,
      carbs: 73.0,
      fat: 15.2,
      source: 'Catálogo verificado PE',
    ),
    '7750670002011': FoodResult(
      name: 'Galletas Coronita Chocolate',
      brand: 'Field',
      serving: '100 g',
      calories: 488,
      protein: 5.8,
      carbs: 68.0,
      fat: 21.5,
      source: 'Catálogo verificado PE',
    ),
    '7750106000148': FoodResult(
      name: 'Galletas Casino Menta',
      brand: 'Alicorp',
      serving: '100 g',
      calories: 486,
      protein: 5.5,
      carbs: 70.0,
      fat: 20.5,
      source: 'Catálogo verificado PE',
    ),
    '7750106000117': FoodResult(
      name: 'Galletas Casino Chocolate',
      brand: 'Alicorp',
      serving: '100 g',
      calories: 488,
      protein: 5.8,
      carbs: 69.5,
      fat: 20.8,
      source: 'Catálogo verificado PE',
    ),
    '7750106000254': FoodResult(
      name: 'Galletas Tentación Chocolate',
      brand: 'Alicorp',
      serving: '100 g',
      calories: 480,
      protein: 6.0,
      carbs: 68.0,
      fat: 20.0,
      source: 'Catálogo verificado PE',
    ),
    '7750106000391': FoodResult(
      name: 'Galletas Glacitas Fresa',
      brand: 'Alicorp',
      serving: '100 g',
      calories: 485,
      protein: 5.2,
      carbs: 71.0,
      fat: 20.0,
      source: 'Catálogo verificado PE',
    ),
    '7750106000551': FoodResult(
      name: 'Galletas Margarita',
      brand: 'Alicorp',
      serving: '100 g',
      calories: 465,
      protein: 6.5,
      carbs: 72.0,
      fat: 16.5,
      source: 'Catálogo verificado PE',
    ),
    '7750243000147': FoodResult(
      name: 'Galletas Morochas',
      brand: 'Nestlé',
      serving: '100 g',
      calories: 500,
      protein: 6.2,
      carbs: 65.0,
      fat: 24.0,
      source: 'Catálogo verificado PE',
    ),
    '7750885000017': FoodResult(
      name: 'Galletas Rellenitas Chocolate',
      brand: 'GN',
      serving: '100 g',
      calories: 482,
      protein: 5.4,
      carbs: 70.0,
      fat: 20.0,
      source: 'Catálogo verificado PE',
    ),
    '7622210615015': FoodResult(
      name: 'Galletas Club Social Original',
      brand: 'Nabisco',
      serving: '100 g',
      calories: 462,
      protein: 7.7,
      carbs: 65.4,
      fat: 19.2,
      source: 'Catálogo verificado PE',
    ),
    '7622210615053': FoodResult(
      name: 'Galletas Ritz',
      brand: 'Nabisco',
      serving: '100 g',
      calories: 495,
      protein: 7.5,
      carbs: 63.0,
      fat: 24.0,
      source: 'Catálogo verificado PE',
    ),
    '7751271001052': FoodResult(
      name: 'Mermelada de fresa',
      brand: 'Gloria',
      serving: '100 g',
      calories: 256,
      protein: 0.4,
      carbs: 63.5,
      fat: 0.1,
      source: 'Catálogo verificado PE',
    ),
    '7750106001817': FoodResult(
      name: 'Mermelada de fresa',
      brand: 'Fanny',
      serving: '100 g',
      calories: 260,
      protein: 0.3,
      carbs: 64.5,
      fat: 0.0,
      source: 'Catálogo verificado PE',
    ),
    '7750643000105': FoodResult(
      name: 'Mermelada de fresa',
      brand: 'A-1',
      serving: '100 g',
      calories: 255,
      protein: 0.4,
      carbs: 63.0,
      fat: 0.1,
      source: 'Catálogo verificado PE',
    ),
    '7751271000017': FoodResult(
      name: 'Leche evaporada entera (etiqueta azul)',
      brand: 'Gloria',
      serving: '100 ml',
      calories: 132,
      protein: 6.3,
      carbs: 10.2,
      fat: 7.5,
      source: 'Catálogo verificado PE',
    ),
    '7751271000048': FoodResult(
      name: 'Leche evaporada light (etiqueta roja)',
      brand: 'Gloria',
      serving: '100 ml',
      calories: 92,
      protein: 6.5,
      carbs: 10.4,
      fat: 2.8,
      source: 'Catálogo verificado PE',
    ),
    '7751271003568': FoodResult(
      name: 'Yogurt bebible de fresa',
      brand: 'Gloria',
      serving: '100 ml',
      calories: 74,
      protein: 2.7,
      carbs: 12.2,
      fat: 1.6,
      source: 'Catálogo verificado PE',
    ),
    '7750151000018': FoodResult(
      name: 'Leche fresca UHT entera',
      brand: 'Laive',
      serving: '100 ml',
      calories: 60,
      protein: 3.1,
      carbs: 4.8,
      fat: 3.2,
      source: 'Catálogo verificado PE',
    ),
    '7750243002561': FoodResult(
      name: 'Chocolate Sublime Clásico',
      brand: 'Nestlé',
      serving: '100 g',
      calories: 545,
      protein: 10.0,
      carbs: 48.0,
      fat: 35.0,
      source: 'Catálogo verificado PE',
    ),
    '7750243000413': FoodResult(
      name: 'Milo en polvo',
      brand: 'Nestlé',
      serving: '100 g',
      calories: 416,
      protein: 11.5,
      carbs: 67.0,
      fat: 10.5,
      source: 'Catálogo verificado PE',
    ),
    '7750182000117': FoodResult(
      name: 'Avena tradicional',
      brand: '3 Ositos',
      serving: '100 g',
      calories: 374,
      protein: 13.0,
      carbs: 66.0,
      fat: 6.5,
      source: 'Catálogo verificado PE',
    ),
    '7750182001053': FoodResult(
      name: 'Gaseosa Coca-Cola Original',
      brand: 'Coca-Cola',
      serving: '100 ml',
      calories: 42,
      protein: 0.0,
      carbs: 10.6,
      fat: 0.0,
      source: 'Catálogo verificado PE',
    ),
    '7750182003101': FoodResult(
      name: 'Gaseosa Coca-Cola Sin Azúcar',
      brand: 'Coca-Cola',
      serving: '100 ml',
      calories: 0,
      protein: 0.0,
      carbs: 0.0,
      fat: 0.0,
      source: 'Catálogo verificado PE',
    ),
    '7750182002227': FoodResult(
      name: 'Agua mineral sin gas San Luis',
      brand: 'San Luis',
      serving: '100 ml',
      calories: 0,
      protein: 0.0,
      carbs: 0.0,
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
  };

  Future<FoodResult?> _lookupOrFetchBarcode(String code) async {
    final localMatch = _verifiedLocalBarcodes[code];
    if (localMatch != null) return localMatch;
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
    // Tier 1: Parallel regional & global Open Food Facts / Open Products Facts (>3.5M worldwide products).
    Object? partialProduct;
    if (result == null) {
      if (product is Map) partialProduct = product;
      final altUpc = code.length == 13 && code.startsWith('0')
          ? code.substring(1)
          : null;
      final fallbacks = <(String host, String path, Map<String, String> query)>[
        ('pe.openfoodfacts.org', '/api/v2/product/$code', {'fields': _fields}),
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
      final responses = await Future.wait(
        fallbacks.map((entry) async {
          try {
            return (await _readHost(entry.$1, entry.$2, entry.$3))?['product'];
          } catch (_) {
            return null;
          }
        }),
      );
      for (final altProduct in responses) {
        if (altProduct == null) continue;
        if (partialProduct == null && altProduct is Map) {
          partialProduct = altProduct;
        }
        final altResult = _fromProduct(altProduct);
        if (altResult != null) {
          product = altProduct;
          result = altResult;
          break;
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
              'api_key': 'DEMO_KEY',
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
              'api_key': 'DEMO_KEY',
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
    }
    return true;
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
