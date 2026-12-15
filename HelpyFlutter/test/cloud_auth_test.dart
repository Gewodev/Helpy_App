import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:helpy_flutter/database/database_helper.dart';
import 'package:helpy_flutter/providers/auth_provider.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  test(
    'Supabase registration requests email verification before opening a profile',
    () async {
      final requests = <String>[];
      final db = _CloudProfileDb();
      final client = SupabaseClient(
        'https://example.invalid',
        'test-publishable-key',
        authOptions: AuthClientOptions(pkceAsyncStorage: _MemoryPkceStorage()),
        httpClient: MockClient((request) async {
          requests.add(request.url.path);
          final body = jsonDecode(request.body) as Map<String, dynamic>;
          expect(body['email'], 'example@example.invalid');
          return http.Response(
            jsonEncode({
              'id': '00000000-0000-4000-8000-000000000001',
              'aud': 'authenticated',
              'email': 'example@example.invalid',
              'created_at': '2026-12-15T00:00:00.000Z',
              'user_metadata': {'name': 'Helpy'},
            }),
            200,
            headers: {'Content-Type': 'application/json'},
          );
        }),
      );
      final auth = AuthProvider(db: db, cloud: client);
      addTearDown(() async {
        auth.dispose();
        await client.dispose();
      });

      expect(
        await auth.register(
          'Helpy',
          'Example@example.invalid',
          'demo-test-password',
        ),
        isNull,
      );
      expect(requests, ['/auth/v1/signup']);
      expect(auth.isLoggedIn, isFalse);
      expect(db.localRegistrations, 0);
    },
  );
}

class _MemoryPkceStorage extends GotrueAsyncStorage {
  final _values = <String, String>{};

  @override
  Future<String?> getItem({required String key}) async => _values[key];

  @override
  Future<void> setItem({required String key, required String value}) async {
    _values[key] = value;
  }

  @override
  Future<void> removeItem({required String key}) async {
    _values.remove(key);
  }
}

class _CloudProfileDb extends DatabaseHelper {
  _CloudProfileDb() : super.forTest();

  int localRegistrations = 0;

  @override
  Future<Map<String, Object?>?> findUserByEmail(String email) async => null;

  @override
  Future<Map<String, Object?>?> createUser(
    String email,
    String password,
    String name, {
    String authProvider = 'email',
    String? googleId,
  }) async {
    localRegistrations++;
    return null;
  }
}
