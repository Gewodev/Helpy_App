import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import '../database/database_helper.dart';
import '../models/food_result.dart';

String? normalizeRetailBarcode(String value, {bool upce = false}) {
  var code = value.trim();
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

class FoodSearchService {
  static final instance = FoodSearchService._();
  FoodSearchService._();

  http.Client? _client;
  final _recentQueries =
      <String, ({DateTime at, Future<List<FoodResult>> result})>{};
  final _searchStarts = <DateTime>[];
  static const _headers = {
    'User-Agent': 'Helpy/1.0 (https://github.com/Gewodev/Helpy_App)',
  };
  static const _fields =
      'product_name,product_name_es,brands,nutriments,product_quantity_unit';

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

  Future<List<FoodResult>> search(String query) async {
    final key = normalizeQuery(query);
    if (key.length < 2) return const [];
    final now = DateTime.now();
    _recentQueries.removeWhere(
      (_, value) => now.difference(value.at) >= const Duration(minutes: 10),
    );
    final hit = _recentQueries[key];
    if (hit != null) return hit.result;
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
      'page_size': '15',
      'fields': _fields,
    });
    final products = page?['products'];
    if (products is! List) return const [];
    return products.map(_fromProduct).whereType<FoodResult>().toList();
  }

  Future<FoodResult?> byBarcode(String code) async {
    final db = DatabaseHelper.instance;
    try {
      final cached = await db.lookupBarcode(code);
      if (cached != null) {
        final result = _fromProduct(jsonDecode(cached));
        if (result != null) return result;
      }
    } catch (_) {
      // A cache failure must not prevent direct lookup.
    }
    final product = (await _read('/api/v2/product/$code', {
      'fields': _fields,
    }))?['product'];
    final result = _fromProduct(product);
    if (result != null) {
      try {
        await db.cacheBarcode(code, jsonEncode(product));
      } catch (_) {}
    }
    return result;
  }

  Future<Map<String, dynamic>?> _read(
    String path,
    Map<String, String> query,
  ) async {
    final response = await (_client ??= http.Client())
        .get(
          Uri.https('world.openfoodfacts.org', path, query),
          headers: _headers,
        )
        .timeout(const Duration(seconds: 10));
    if (response.statusCode == 404) return null;
    if (response.statusCode != 200) {
      throw const FormatException('Catálogo no disponible');
    }
    return jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
  }

  FoodResult? _fromProduct(Object? raw) {
    if (raw is! Map || raw['nutriments'] is! Map) return null;
    final n = raw['nutriments'] as Map;
    final names = [raw['product_name_es'], raw['product_name']]
        .whereType<String>()
        .map((name) => name.trim())
        .where((name) => name.isNotEmpty);
    if (names.isEmpty) return null;
    double? read(String key) {
      final value = double.tryParse('${n[key]}');
      return value != null && value.isFinite && value >= 0 ? value : null;
    }

    final kj = read('energy-kj_100g') ?? read('energy_100g');
    final kcal = read('energy-kcal_100g') ?? (kj == null ? null : kj / 4.184);
    final protein = read('proteins_100g');
    final carbs = read('carbohydrates_100g');
    final fat = read('fat_100g');
    if (kcal == null ||
        protein == null ||
        carbs == null ||
        fat == null ||
        kcal > 950 ||
        protein > 100 ||
        carbs > 100 ||
        fat > 100) {
      return null;
    }
    final unit = raw['product_quantity_unit'] == 'ml' ? 'ml' : 'g';
    return FoodResult(
      name: names.first,
      brand: raw['brands'] is String
          ? (raw['brands'] as String).split(',').first.trim()
          : null,
      serving: '100 $unit',
      source: 'Open Food Facts',
      calories: kcal,
      protein: protein,
      carbs: carbs,
      fat: fat,
    );
  }
}
