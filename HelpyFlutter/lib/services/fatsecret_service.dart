import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter_dotenv/flutter_dotenv.dart';
import '../models/food_result.dart';

class FatSecretService {
  static final FatSecretService instance = FatSecretService._();
  FatSecretService._();

  String? _cachedToken;

  String? get _clientId => dotenv.env['FATSECRET_CLIENT_ID'];
  String? get _clientSecret => dotenv.env['FATSECRET_CLIENT_SECRET'];

  Future<String?> _getAccessToken() async {
    if (_cachedToken != null) return _cachedToken;

    final clientId = _clientId;
    final clientSecret = _clientSecret;
    if (clientId == null || clientSecret == null || clientId.isEmpty || clientSecret.isEmpty) {
      return null;
    }

    final creds = base64Encode(utf8.encode('$clientId:$clientSecret'));
    try {
      final response = await http.post(
        Uri.parse('https://oauth.fatsecret.com/connect/token'),
        headers: {
          'Authorization': 'Basic $creds',
          'Content-Type': 'application/x-www-form-urlencoded',
        },
        body: {'grant_type': 'client_credentials', 'scope': 'basic'},
      );
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        _cachedToken = data['access_token'] as String?;
        return _cachedToken;
      }
    } catch (e) {
      // Silently fail
    }
    return null;
  }

  Future<List<FoodResult>> searchFood(String query) async {
    final token = await _getAccessToken();
    if (token == null) return [];

    try {
      final response = await http.get(
        Uri.parse(
            'https://platform.fatsecret.com/rest/server.api?method=foods.search&search_expression=$query&format=json&max_results=10'),
        headers: {'Authorization': 'Bearer $token'},
      );
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final foods = data['foods']?['food'] as List<dynamic>?;
        if (foods == null) return [];
        return foods.map((item) {
          final rawDesc = item['food_description'] as String? ?? '';
          int extract(String pattern) {
            final regex = RegExp(pattern);
            final match = regex.firstMatch(rawDesc);
            if (match != null && match.groupCount >= 1) {
              return double.tryParse(match.group(1)!)?.toInt() ?? 0;
            }
            return 0;
          }
          final calories = extract(r'Calories:\s*([0-9.]+)kcal');
          final protein = extract(r'Protein:\s*([0-9.]+)g');
          final fat = extract(r'Fat:\s*([0-9.]+)g');
          final carbs = extract(r'Carbs:\s*([0-9.]+)g');
          return FoodResult(
            name: item['food_name'] as String? ?? '',
            calories: calories,
            protein: protein,
            carbs: carbs,
            fat: fat,
          );
        }).toList();
      }
    } catch (e) {
      // Silently fail
    }
    return [];
  }
}
