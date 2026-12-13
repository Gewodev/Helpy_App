import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../models/food_result.dart';
import 'api_config.dart';

/// Food search: FatSecret (if keys configured) with Open Food Facts as a
/// key-less fallback, so search works out of the box.
class FoodSearchService {
  static final FoodSearchService instance = FoodSearchService._();
  FoodSearchService._();

  static const _timeout = Duration(seconds: 12);
  final http.Client _client = http.Client();

  String? _token;
  DateTime _tokenExpiry = DateTime.fromMillisecondsSinceEpoch(0);

  /// Name of the source used by the last successful search.
  String lastSource = '';

  Future<List<FoodResult>> search(String query) async {
    final q = query.trim();
    if (q.length < 2) return [];

    if (ApiConfig.hasFatSecret) {
      final r = await _searchFatSecret(q);
      if (r.isNotEmpty) {
        lastSource = 'FatSecret';
        return r;
      }
    }
    final r = await _searchOpenFoodFacts(q);
    lastSource = 'Open Food Facts';
    return r;
  }

  // ---------------- FatSecret ----------------

  Future<String?> _getToken() async {
    if (_token != null && DateTime.now().isBefore(_tokenExpiry)) return _token;
    final creds =
        base64Encode(utf8.encode('${ApiConfig.fatSecretId}:${ApiConfig.fatSecretSecret}'));
    try {
      final res = await _client
          .post(
            Uri.parse('https://oauth.fatsecret.com/connect/token'),
            headers: {
              'Authorization': 'Basic $creds',
              'Content-Type': 'application/x-www-form-urlencoded',
            },
            body: {'grant_type': 'client_credentials', 'scope': 'basic'},
          )
          .timeout(_timeout);
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body) as Map<String, dynamic>;
        _token = data['access_token'] as String?;
        final expiresIn = (data['expires_in'] as num?)?.toInt() ?? 3600;
        _tokenExpiry = DateTime.now().add(Duration(seconds: expiresIn - 60));
        return _token;
      }
      debugPrint('FatSecret token ${res.statusCode}: ${res.body}');
    } catch (e) {
      debugPrint('FatSecret token error: $e');
    }
    return null;
  }

  Future<List<FoodResult>> _searchFatSecret(String q) async {
    final token = await _getToken();
    if (token == null) return [];
    try {
      final uri = Uri.https('platform.fatsecret.com', '/rest/server.api', {
        'method': 'foods.search',
        'search_expression': q,
        'format': 'json',
        'max_results': '20',
      });
      final res = await _client
          .get(uri, headers: {'Authorization': 'Bearer $token'}).timeout(_timeout);
      if (res.statusCode != 200) return [];
      final data = jsonDecode(res.body);
      if (data is! Map || data['error'] != null) {
        // e.g. IP not whitelisted in the FatSecret console.
        debugPrint('FatSecret error: ${data is Map ? data['error'] : data}');
        if (data is Map && data['error'] != null) _token = null;
        return [];
      }
      final raw = data['foods']?['food'];
      // FatSecret returns an object (not a list) when there is a single hit.
      final foods = raw is List ? raw : (raw is Map ? [raw] : const []);
      return foods.map<FoodResult>((item) {
        final desc = item['food_description'] as String? ?? '';
        int ex(String pattern) {
          final m = RegExp(pattern).firstMatch(desc);
          return m == null ? 0 : (double.tryParse(m.group(1)!)?.round() ?? 0);
        }

        final per = RegExp(r'^Per ([^-]+)-').firstMatch(desc)?.group(1)?.trim();
        return FoodResult(
          name: item['food_name'] as String? ?? '',
          brand: item['brand_name'] as String?,
          serving: per,
          calories: ex(r'Calories:\s*([0-9.]+)kcal'),
          protein: ex(r'Protein:\s*([0-9.]+)g'),
          fat: ex(r'Fat:\s*([0-9.]+)g'),
          carbs: ex(r'Carbs:\s*([0-9.]+)g'),
        );
      }).where((f) => f.name.isNotEmpty).toList();
    } catch (e) {
      debugPrint('FatSecret search error: $e');
      return [];
    }
  }

  // ---------------- Open Food Facts ----------------

  Future<List<FoodResult>> _searchOpenFoodFacts(String q) async {
    try {
      final uri = Uri.https('world.openfoodfacts.org', '/cgi/search.pl', {
        'search_terms': q,
        'search_simple': '1',
        'action': 'process',
        'json': '1',
        'page_size': '25',
        'fields': 'product_name,product_name_es,brands,nutriments',
      });
      final res = await _client
          .get(uri, headers: {'User-Agent': 'Helpy/1.0 (Android; contact@helpy.app)'})
          .timeout(_timeout);
      if (res.statusCode != 200) return [];
      final data = jsonDecode(res.body) as Map<String, dynamic>;
      final products = (data['products'] as List?) ?? const [];
      int n(Map m, String k) => ((m[k] as num?) ?? 0).round();
      return products
          .map<FoodResult?>((p) {
            final nm = (p['nutriments'] as Map?) ?? const {};
            final name = ((p['product_name_es'] as String?)?.trim().isNotEmpty ?? false)
                ? p['product_name_es'] as String
                : (p['product_name'] as String? ?? '');
            final kcal = n(nm, 'energy-kcal_100g');
            if (name.trim().isEmpty || kcal == 0) return null;
            return FoodResult(
              name: name.trim(),
              brand: (p['brands'] as String?)?.split(',').first.trim(),
              serving: '100 g',
              calories: kcal,
              protein: n(nm, 'proteins_100g'),
              carbs: n(nm, 'carbohydrates_100g'),
              fat: n(nm, 'fat_100g'),
            );
          })
          .whereType<FoodResult>()
          .toList();
    } catch (e) {
      debugPrint('OpenFoodFacts error: $e');
      return [];
    }
  }
}
