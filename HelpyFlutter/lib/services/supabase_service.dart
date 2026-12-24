import 'dart:async';
import 'dart:convert';
import 'dart:io' show Platform;
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../models/focus_session.dart';
import '../models/food_log.dart';
import '../models/habit.dart';
import '../models/training_set.dart';
import '../models/user_profile.dart';
import '../models/workout_routine.dart';

class SupabaseSession {
  const SupabaseSession({
    required this.userId,
    required this.email,
    required this.accessToken,
    required this.refreshToken,
    required this.expiresAtMs,
  });

  final String userId;
  final String email;
  final String accessToken;
  final String refreshToken;
  final int expiresAtMs;

  bool get isExpired =>
      DateTime.now().millisecondsSinceEpoch >= expiresAtMs - 60000;

  Map<String, Object?> toJson() => {
    'user_id': userId,
    'email': email,
    'access_token': accessToken,
    'refresh_token': refreshToken,
    'expires_at_ms': expiresAtMs,
  };

  factory SupabaseSession.fromJson(Map<String, dynamic> map) => SupabaseSession(
    userId: (map['user_id'] as String?) ?? '',
    email: (map['email'] as String?) ?? '',
    accessToken: (map['access_token'] as String?) ?? '',
    refreshToken: (map['refresh_token'] as String?) ?? '',
    expiresAtMs: (map['expires_at_ms'] as num?)?.toInt() ?? 0,
  );
}

class SupabaseAuthResult {
  const SupabaseAuthResult({
    this.session,
    this.remoteUserId,
    this.emailConfirmationRequired = false,
    this.errorMessage,
  });

  final SupabaseSession? session;
  final String? remoteUserId;
  final bool emailConfirmationRequired;
  final String? errorMessage;

  bool get isOk => errorMessage == null;
}

class SupabaseService {
  static final instance = SupabaseService();

  static const defaultUrl = String.fromEnvironment(
    'HELPY_SUPABASE_URL',
    defaultValue: 'https://gcczueebdtrasvsfpihu.supabase.co',
  );
  static const defaultPublishableKey = String.fromEnvironment(
    'HELPY_SUPABASE_PUBLISHABLE_KEY',
    defaultValue: 'sb_publishable_aMq7y9Kw7kH-lvCz8ilF8A_jJLpuYb-',
  );

  /// Allows unit tests to disable live network calls when no mock client is supplied.
  static bool disableNetworkInTests = false;

  SupabaseService({String? url, String? publishableKey, http.Client? client})
    : _url = (url ?? defaultUrl).trim(),
      _publishableKey = (publishableKey ?? defaultPublishableKey).trim(),
      _injectedClient = client;

  final String _url;
  final String _publishableKey;
  final http.Client? _injectedClient;
  http.Client? _defaultClient;

  String? _lastSyncError;
  DateTime? _lastSyncedAt;

  String? get lastSyncError => _lastSyncError;
  DateTime? get lastSyncedAt => _lastSyncedAt;

  Uri? get _baseUri {
    final uri = Uri.tryParse(_url);
    return uri != null &&
            uri.scheme == 'https' &&
            uri.host.isNotEmpty &&
            uri.userInfo.isEmpty
        ? uri
        : null;
  }

  String? get configuredHost => _baseUri?.host;

  bool get isConfigured => _baseUri != null && _publishableKey.isNotEmpty;

  bool get _shouldSkipNetwork {
    if (!isConfigured) return true;
    if (_injectedClient != null) return false;
    if (disableNetworkInTests) return true;
    if (!kIsWeb && Platform.environment.containsKey('FLUTTER_TEST')) {
      return true;
    }
    return false;
  }

  http.Client get _http => _injectedClient ?? (_defaultClient ??= http.Client());

  Map<String, String> _headers({String? bearerToken, String? prefer}) => {
    'apikey': _publishableKey,
    'Authorization': 'Bearer ${bearerToken ?? _publishableKey}',
    'Content-Type': 'application/json',
    'Prefer': ?prefer,
  };

  Uri _authUri(String path) => _baseUri!.replace(path: '/auth/v1/$path');

  Uri _restUri(String table, [Map<String, String>? query]) => _baseUri!
      .replace(
        path: '/rest/v1/$table',
        queryParameters: query?.isEmpty == true ? null : query,
      );

  SupabaseSession? _parseSession(Map<String, dynamic> body, String fallbackEmail) {
    final accessToken = body['access_token'];
    final refreshToken = body['refresh_token'];
    final expiresIn = (body['expires_in'] as num?)?.toInt() ?? 3600;
    final user = body['user'];
    final userId = user is Map ? user['id'] : body['user_id'];
    final email = (user is Map ? user['email'] : null) ?? fallbackEmail;
    if (accessToken is! String ||
        accessToken.isEmpty ||
        userId is! String ||
        userId.isEmpty) {
      return null;
    }
    return SupabaseSession(
      userId: userId,
      email: email.toString(),
      accessToken: accessToken,
      refreshToken: refreshToken is String ? refreshToken : '',
      expiresAtMs: DateTime.now().millisecondsSinceEpoch + expiresIn * 1000,
    );
  }

  Future<SupabaseAuthResult> signUpWithEmail({
    required String email,
    required String password,
    required String name,
  }) async {
    if (_shouldSkipNetwork) return const SupabaseAuthResult();
    try {
      final response = await _http
          .post(
            _authUri('signup'),
            headers: _headers(),
            body: jsonEncode({
              'email': email.trim().toLowerCase(),
              'password': password,
              'data': {'full_name': name.trim()},
            }),
          )
          .timeout(const Duration(seconds: 8));
      final body = _decodeJsonMap(response.bodyBytes);
      if (response.statusCode >= 200 && response.statusCode < 300 && body != null) {
        final session = _parseSession(body, email);
        final rawUser = body['user'];
        final uid = (rawUser is Map ? rawUser['id'] : body['id']) as String?;
        return SupabaseAuthResult(
          session: session,
          remoteUserId: uid ?? session?.userId,
          emailConfirmationRequired: session == null,
        );
      }
      return SupabaseAuthResult(errorMessage: _extractError(body, response.statusCode));
    } on Exception {
      return const SupabaseAuthResult(
        errorMessage: 'Sin conexión para verificar tu cuenta en la nube ahora.',
      );
    }
  }

  Future<SupabaseAuthResult> signInWithEmail({
    required String email,
    required String password,
  }) async {
    if (_shouldSkipNetwork) return const SupabaseAuthResult();
    try {
      final response = await _http
          .post(
            _authUri('token').replace(queryParameters: {'grant_type': 'password'}),
            headers: _headers(),
            body: jsonEncode({
              'email': email.trim().toLowerCase(),
              'password': password,
            }),
          )
          .timeout(const Duration(seconds: 8));
      final body = _decodeJsonMap(response.bodyBytes);
      if (response.statusCode >= 200 && response.statusCode < 300 && body != null) {
        final session = _parseSession(body, email);
        if (session != null) {
          return SupabaseAuthResult(
            session: session,
            remoteUserId: session.userId,
          );
        }
      }
      return SupabaseAuthResult(errorMessage: _extractError(body, response.statusCode));
    } on Exception {
      return const SupabaseAuthResult(
        errorMessage: 'No se pudo conectar con Helpy Cloud ahora.',
      );
    }
  }

  Future<SupabaseSession?> refreshSession(SupabaseSession current) async {
    if (_shouldSkipNetwork || current.refreshToken.isEmpty) return current;
    try {
      final response = await _http
          .post(
            _authUri(
              'token',
            ).replace(queryParameters: {'grant_type': 'refresh_token'}),
            headers: _headers(),
            body: jsonEncode({'refresh_token': current.refreshToken}),
          )
          .timeout(const Duration(seconds: 8));
      final body = _decodeJsonMap(response.bodyBytes);
      if (response.statusCode >= 200 && response.statusCode < 300 && body != null) {
        return _parseSession(body, current.email) ?? current;
      }
    } on Exception {
      // Keep local work running offline.
    }
    return null;
  }

  Future<void> signOut(String accessToken) async {
    if (_shouldSkipNetwork || accessToken.isEmpty) return;
    try {
      await _http
          .post(_authUri('logout'), headers: _headers(bearerToken: accessToken))
          .timeout(const Duration(seconds: 5));
    } on Exception {
      // Ignore network errors during local sign-out.
    }
  }

  Future<bool> upsertProfile(
    SupabaseSession session,
    UserProfile profile, {
    required String displayName,
    required String sportDiscipline,
    required int weeklyTrainingDays,
  }) => _upsert(
    session,
    'profiles',
    onConflict: 'user_id',
    rows: [
      {
        'user_id': session.userId,
        'display_name': displayName,
        'age': profile.age,
        'sex': profile.sex,
        'weight_kg': profile.weight,
        'height_cm': profile.height,
        'activity_level': profile.activityLevel,
        'main_goal': profile.mainGoal,
        'target_weight_kg': profile.targetWeight,
        'weekly_rate_kg': profile.weeklyRate,
        'sport_discipline': sportDiscipline,
        'weekly_training_days': weeklyTrainingDays,
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      },
    ],
  );

  Future<bool> upsertFoodLog(SupabaseSession session, FoodLog log) {
    if (log.id == null) return Future.value(false);
    return _upsert(
      session,
      'food_logs',
      onConflict: 'user_id,local_id',
      rows: [
        {
          'user_id': session.userId,
          'local_id': log.id,
          'name': log.name,
          'calories': log.calories,
          'protein': log.protein,
          'carbs': log.carbs,
          'fat': log.fat,
          'meal_type': log.mealType,
          'has_photo': log.hasPhoto,
          'recorded_at_ms': log.timestamp,
        },
      ],
    );
  }

  Future<bool> deleteFoodLog(SupabaseSession session, int localId) => _delete(
    session,
    'food_logs',
    {'user_id': 'eq.${session.userId}', 'local_id': 'eq.$localId'},
  );

  Future<bool> upsertWaterLog(
    SupabaseSession session, {
    required int localId,
    required int amountMl,
    required int recordedAtMs,
  }) => _upsert(
    session,
    'water_logs',
    onConflict: 'user_id,local_id',
    rows: [
      {
        'user_id': session.userId,
        'local_id': localId,
        'amount_ml': amountMl,
        'recorded_at_ms': recordedAtMs,
      },
    ],
  );

  Future<bool> upsertWeightLog(
    SupabaseSession session, {
    required int localId,
    required double weightKg,
    required int recordedAtMs,
  }) => _upsert(
    session,
    'weight_logs',
    onConflict: 'user_id,local_id',
    rows: [
      {
        'user_id': session.userId,
        'local_id': localId,
        'weight_kg': weightKg,
        'recorded_at_ms': recordedAtMs,
      },
    ],
  );

  Future<bool> upsertHeightLog(
    SupabaseSession session, {
    required int localId,
    required double heightCm,
    required int recordedAtMs,
  }) => _upsert(
    session,
    'height_logs',
    onConflict: 'user_id,local_id',
    rows: [
      {
        'user_id': session.userId,
        'local_id': localId,
        'height_cm': heightCm,
        'recorded_at_ms': recordedAtMs,
      },
    ],
  );

  Future<bool> upsertHabit(
    SupabaseSession session,
    Habit habit, {
    int? intervalDays,
  }) {
    if (habit.id == null) return Future.value(false);
    return _upsert(
      session,
      'habits',
      onConflict: 'user_id,local_id',
      rows: [
        {
          'user_id': session.userId,
          'local_id': habit.id,
          'title': habit.title,
          'icon_key': habit.iconKey,
          'color_value': habit.colorValue,
          'target_days': habit.targetDaysPerWeek,
          'interval_days': ?intervalDays,
          'reminder_time': habit.reminderTime,
          'created_at_ms': habit.createdAt,
        },
      ],
    );
  }

  Future<bool> upsertHabitLog(
    SupabaseSession session, {
    required int habitLocalId,
    required int dayKey,
    required int completedAtMs,
  }) => _upsert(
    session,
    'habit_logs',
    onConflict: 'user_id,habit_local_id,day_key',
    rows: [
      {
        'user_id': session.userId,
        'habit_local_id': habitLocalId,
        'day_key': dayKey,
        'completed_at_ms': completedAtMs,
      },
    ],
  );

  Future<bool> deleteHabitLog(
    SupabaseSession session, {
    required int habitLocalId,
    required int dayKey,
  }) => _delete(session, 'habit_logs', {
    'user_id': 'eq.${session.userId}',
    'habit_local_id': 'eq.$habitLocalId',
    'day_key': 'eq.$dayKey',
  });

  Future<bool> upsertFocusSession(
    SupabaseSession session,
    FocusSession focusSession, {
    required int localId,
  }) => _upsert(
    session,
    'focus_sessions',
    onConflict: 'user_id,local_id',
    rows: [
      {
        'user_id': session.userId,
        'local_id': localId,
        'label': focusSession.label,
        'duration_minutes': focusSession.durationMinutes,
        'completed_at_ms': focusSession.completedAt,
        'tree_stage': focusSession.treeStage,
      },
    ],
  );

  Future<bool> upsertWorkoutRoutine(
    SupabaseSession session,
    WorkoutRoutine routine,
  ) {
    if (routine.id == null) return Future.value(false);
    final payload = routine.toRow(0)['exercise_ids'] as String;
    Object? decodedPayload;
    try {
      decodedPayload = jsonDecode(payload);
    } catch (_) {
      decodedPayload = routine.exerciseIds;
    }
    return _upsert(
      session,
      'workout_routines',
      onConflict: 'user_id,local_id',
      rows: [
        {
          'user_id': session.userId,
          'local_id': routine.id,
          'name': routine.name,
          'location': routine.location,
          'exercise_payload': decodedPayload,
          'created_at_ms': routine.createdAt,
        },
      ],
    );
  }

  Future<bool> upsertTrainingSets(
    SupabaseSession session,
    List<TrainingSet> sets,
  ) {
    if (sets.isEmpty) return Future.value(true);
    return _upsert(
      session,
      'training_sets',
      onConflict: 'user_id,local_key',
      rows: [
        for (var i = 0; i < sets.length; i++)
          {
            'user_id': session.userId,
            'local_key':
                '${sets[i].date.millisecondsSinceEpoch}_${sets[i].sessionId ?? 0}_${sets[i].exerciseId}_$i',
            'exercise_id': sets[i].exerciseId,
            'load_kg': sets[i].load,
            'reps': sets[i].reps,
            'session_id': sets[i].sessionId,
            'recorded_at_ms': sets[i].date.millisecondsSinceEpoch,
          },
      ],
    );
  }

  Future<Map<String, dynamic>?> resolveBarcodeL2(String gtin13) async {
    if (_shouldSkipNetwork || !RegExp(r'^\d{13}$').hasMatch(gtin13)) {
      return null;
    }
    try {
      final response = await _http
          .post(
            _baseUri!.replace(path: '/rest/v1/rpc/resolve_barcode_l2'),
            headers: _headers(),
            body: jsonEncode({'p_gtin13': gtin13}),
          )
          .timeout(const Duration(seconds: 5));
      if (response.statusCode >= 200 && response.statusCode < 300) {
        return _decodeJsonMap(response.bodyBytes);
      }
    } on Exception {
      // Offline / L2 unavailable; caller continues cascade.
    }
    return null;
  }

  Future<Map<String, dynamic>?> submitScanToAdd(
    SupabaseSession session, {
    required String gtin13,
    required String canonicalName,
    String? brandName,
    String? servingSize,
    String baseUnit = 'g',
    required double energyKcal,
    required double proteinG,
    required double carbsG,
    double fiberG = 0,
    required double fatG,
    double? sodiumMg,
    Map<String, Object?> payloadJson = const {},
  }) async {
    if (_shouldSkipNetwork) return null;
    try {
      final response = await _http
          .post(
            _baseUri!.replace(path: '/rest/v1/rpc/submit_scan_to_add'),
            headers: _headers(bearerToken: session.accessToken),
            body: jsonEncode({
              'p_gtin13': gtin13,
              'p_canonical_name': canonicalName,
              'p_brand_name': brandName,
              'p_serving_size': servingSize,
              'p_base_unit': baseUnit,
              'p_energy_kcal': energyKcal,
              'p_protein_g': proteinG,
              'p_carbs_g': carbsG,
              'p_fiber_g': fiberG,
              'p_fat_g': fatG,
              'p_sodium_mg': sodiumMg,
              'p_payload_json': payloadJson,
            }),
          )
          .timeout(const Duration(seconds: 6));
      if (response.statusCode >= 200 && response.statusCode < 300) {
        return _decodeJsonMap(response.bodyBytes);
      }
    } on Exception {
      // Non-fatal: local SQLite cache already stores the scanned product.
    }
    return null;
  }

  Future<bool> _upsert(
    SupabaseSession session,
    String table, {
    required String onConflict,
    required List<Map<String, Object?>> rows,
  }) async {
    if (_shouldSkipNetwork || rows.isEmpty) return false;
    try {
      final response = await _http
          .post(
            _restUri(table, {'on_conflict': onConflict}),
            headers: _headers(
              bearerToken: session.accessToken,
              prefer: 'resolution=merge-duplicates,return=minimal',
            ),
            body: jsonEncode(rows),
          )
          .timeout(const Duration(seconds: 6));
      if (response.statusCode >= 200 && response.statusCode < 300) {
        _lastSyncError = null;
        _lastSyncedAt = DateTime.now();
        return true;
      }
      _lastSyncError = _extractError(
        _decodeJsonMap(response.bodyBytes),
        response.statusCode,
      );
    } on Exception {
      _lastSyncError = 'Sin conexión';
    }
    return false;
  }

  Future<bool> _delete(
    SupabaseSession session,
    String table,
    Map<String, String> query,
  ) async {
    if (_shouldSkipNetwork) return false;
    try {
      final response = await _http
          .delete(
            _restUri(table, query),
            headers: _headers(bearerToken: session.accessToken),
          )
          .timeout(const Duration(seconds: 6));
      if (response.statusCode >= 200 && response.statusCode < 300) {
        _lastSyncError = null;
        _lastSyncedAt = DateTime.now();
        return true;
      }
      _lastSyncError = _extractError(
        _decodeJsonMap(response.bodyBytes),
        response.statusCode,
      );
    } on Exception {
      _lastSyncError = 'Sin conexión';
    }
    return false;
  }

  Map<String, dynamic>? _decodeJsonMap(List<int> bytes) {
    if (bytes.isEmpty) return null;
    try {
      final decoded = jsonDecode(utf8.decode(bytes));
      return decoded is Map ? Map<String, dynamic>.from(decoded) : null;
    } catch (_) {
      return null;
    }
  }

  String _extractError(Map<String, dynamic>? body, int status) {
    final msg =
        body?['msg'] ??
        body?['message'] ??
        body?['error_description'] ??
        body?['error'];
    if (msg is String && msg.trim().isNotEmpty) {
      final lower = msg.toLowerCase();
      if (lower.contains('invalid login credentials')) {
        return 'Correo o contraseña incorrectos.';
      }
      if (lower.contains('email not confirmed')) {
        return 'Confirma tu correo electrónico para sincronizar en la nube.';
      }
      if (lower.contains('already registered')) {
        return 'Este correo ya está registrado.';
      }
      return msg.trim();
    }
    return 'Error de sincronización ($status)';
  }
}
