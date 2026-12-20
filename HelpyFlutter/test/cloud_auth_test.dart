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

  test(
    'checkSession preserves local SQLite session on network/retryable error',
    () async {
      final db = _CloudProfileDb(
        activeSession: {
          'user_id': 7,
          'name': 'Helpy Offline',
          'email': 'offline@example.invalid',
          'supabase_id': '00000000-0000-4000-8000-000000000007',
          'created_at': 1700000000000,
        },
      );
      final client = SupabaseClient(
        'https://example.invalid',
        'test-publishable-key',
        authOptions: AuthClientOptions(pkceAsyncStorage: _MemoryPkceStorage()),
        httpClient: MockClient(
          (_) async => throw http.ClientException('network unreachable'),
        ),
      );
      final auth = AuthProvider(db: db, cloud: client);
      addTearDown(() async {
        auth.dispose();
        await client.dispose();
      });

      await auth.checkSession();
      expect(auth.isLoggedIn, isTrue);
      expect(auth.isOfflineSession, isTrue);
      expect(auth.userId, 7);
      expect(auth.userEmail, 'offline@example.invalid');
      expect(db.clearSessionCalls, 0);
    },
  );

  test(
    'sendEmailCode and verifyEmailCode support magicLink OTP sign-in',
    () async {
      final calls = <({String path, Map<String, dynamic> body})>[];
      final db = _CloudProfileDb();
      final client = SupabaseClient(
        'https://example.invalid',
        'test-publishable-key',
        authOptions: AuthClientOptions(pkceAsyncStorage: _MemoryPkceStorage()),
        httpClient: MockClient((request) async {
          final body = request.body.isNotEmpty
              ? jsonDecode(request.body) as Map<String, dynamic>
              : <String, dynamic>{};
          calls.add((path: request.url.path, body: body));
          if (request.url.path == '/auth/v1/otp') {
            return http.Response(
              '{}',
              200,
              headers: {'Content-Type': 'application/json'},
            );
          }
          if (request.url.path == '/auth/v1/verify') {
            return http.Response(
              jsonEncode({
                'access_token': 'magic-access-token',
                'token_type': 'bearer',
                'expires_in': 3600,
                'refresh_token': 'magic-refresh-token',
                'user': {
                  'id': '00000000-0000-4000-8000-000000000099',
                  'aud': 'authenticated',
                  'email': 'magic@example.invalid',
                  'created_at': '2026-12-20T00:00:00.000Z',
                  'user_metadata': {'name': 'Magic User'},
                },
              }),
              200,
              headers: {'Content-Type': 'application/json'},
            );
          }
          return http.Response('{}', 404);
        }),
      );
      final auth = AuthProvider(db: db, cloud: client);
      addTearDown(() async {
        auth.dispose();
        await client.dispose();
      });

      final sendErr = await auth.sendEmailCode(
        'Magic@example.invalid',
        flow: AuthCodeFlow.magicLink,
      );
      expect(sendErr, isNull);
      expect(calls.first.path, '/auth/v1/otp');
      expect(calls.first.body['email'], 'magic@example.invalid');
      expect(calls.first.body['create_user'], isFalse);

      final verifyErr = await auth.verifyEmailCode(
        email: 'magic@example.invalid',
        code: '123456',
        flow: AuthCodeFlow.magicLink,
      );
      expect(verifyErr, isNull);
      expect(calls.last.path, '/auth/v1/verify');
      expect(calls.last.body['type'], 'email');
      expect(calls.last.body['token'], '123456');
      expect(auth.isLoggedIn, isTrue);
      expect(auth.userEmail, 'magic@example.invalid');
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
  _CloudProfileDb({this.activeSession}) : super.forTest();

  final Map<String, Object?>? activeSession;
  int localRegistrations = 0;
  int clearSessionCalls = 0;

  @override
  Future<Map<String, Object?>?> getActiveSession() async => activeSession;

  @override
  Future<void> clearSession() async {
    clearSessionCalls++;
  }

  @override
  Future<String> createSession(int userId) async => 'test-session-token';

  @override
  Future<Map<String, Object?>?> openCloudUser({
    required String cloudId,
    required String email,
    required String name,
    int? verifiedLocalId,
  }) async => {
    'id': 42,
    'supabase_id': cloudId,
    'email': email,
    'name': name,
    'created_at': 1700000000000,
  };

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
