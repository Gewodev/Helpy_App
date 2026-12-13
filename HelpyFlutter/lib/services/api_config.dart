import 'package:flutter_dotenv/flutter_dotenv.dart';

/// Central place to read API keys. Treats placeholders as "not configured".
class ApiConfig {
  static const _placeholders = {'', 'PLACEHOLDER', 'MY_GEMINI_API_KEY', 'YOUR_KEY_HERE'};

  static String? _read(String key) {
    if (!dotenv.isInitialized) return null;
    final v = dotenv.env[key]?.trim();
    if (v == null || _placeholders.contains(v)) return null;
    return v;
  }

  static String? get geminiKey => _read('GEMINI_API_KEY');
  static String? get fatSecretId => _read('FATSECRET_CLIENT_ID');
  static String? get fatSecretSecret => _read('FATSECRET_CLIENT_SECRET');

  static bool get hasGemini => geminiKey != null;
  static bool get hasFatSecret => fatSecretId != null && fatSecretSecret != null;
}
