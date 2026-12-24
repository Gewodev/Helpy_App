import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:helpy_flutter/database/database_helper.dart';
import 'package:helpy_flutter/models/food_log.dart';
import 'package:helpy_flutter/models/habit.dart';
import 'package:helpy_flutter/models/training_set.dart';
import 'package:helpy_flutter/models/user_profile.dart';
import 'package:helpy_flutter/services/cloud_backup.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

const _owner = '00000000-0000-4000-8000-000000000001';

/// Copia en la nube contra SQLite real y un servidor de mentira con la misma
/// regla que Supabase: una fila por cuenta y escritura condicionada a la fecha.
void main() {
  late Directory root;
  late _BackupServer server;

  setUpAll(sqfliteFfiInit);
  setUp(() {
    root = Directory.systemTemp.createTempSync('helpy_copia_');
    server = _BackupServer();
    databaseFactory = databaseFactoryFfiNoIsolate;
  });
  tearDown(() => root.deleteSync(recursive: true));

  Future<_Phone> phone(String name) async {
    final dir = Directory('${root.path}/$name')..createSync();
    await databaseFactory.setDatabasesPath(dir.path);
    final db = DatabaseHelper.forTest();
    await db.database;
    final user = await db.openCloudUser(
      cloudId: _owner,
      email: 'gus@example.invalid',
      name: 'Gus',
    );
    final client = await server.signedClient();
    final id = user!['id'] as int;
    addTearDown(() async {
      await (await db.database).close();
      await client.dispose();
    });
    return (
      db: db,
      userId: id,
      backup: CloudBackup(client, id, _owner, db: db),
    );
  }

  test('un teléfono nuevo recupera todo lo guardado', () async {
    final old = await phone('viejo');
    await _fill(old);
    await old.db.setAppSetting(
      'user_${old.userId}_nutrition_plan',
      '{"diet":"variada","calories":2100}',
    );
    final saved = await old.backup.save();
    expect(saved.foods, 2);
    expect(saved.habits, 1);

    final fresh = await phone('nuevo');
    expect(await fresh.db.getProfile(fresh.userId), isNull);
    final info = await fresh.backup.info();
    expect(info!.foods, 2);
    expect(info.savedAt.isUtc, isFalse);
    await fresh.backup.restore();

    expect((await fresh.db.getProfile(fresh.userId))!.weight, 74.5);
    expect((await fresh.db.getFoodLogs(fresh.userId, fromMs: 0)).length, 2);
    final habit = (await fresh.db.getHabits(fresh.userId)).single;
    expect(habit.title, 'Leer 20 minutos');
    final logs = await fresh.db.getHabitLogs(fresh.userId, fromDayKey: 0);
    expect(logs.length, 3);
    expect(logs.every((l) => l.habitId == habit.id), isTrue);
    expect((await fresh.db.getTrainingSets(fresh.userId)).length, 3);
    expect(
      await fresh.db.getAppSetting('user_${fresh.userId}_nutrition_plan'),
      contains('2100'),
    );
  });

  test('guardar desde otro teléfono no pisa la copia buena', () async {
    final old = await phone('viejo');
    await _fill(old);
    await old.backup.save();
    final before = jsonEncode(server.row!['payload']);

    final fresh = await phone('nuevo');
    await fresh.db.saveProfile(fresh.userId, UserProfile.defaults);
    await expectLater(
      fresh.backup.save(),
      throwsA(isA<BackupFromOtherPhone>()),
    );
    expect(jsonEncode(server.row!['payload']), before);

    await fresh.db.insertFoodLog(fresh.userId, _food('Ceviche', 900));
    final union = await fresh.backup.mergeAndSave();
    expect(union.foods, 3);
    expect(
      (server.row!['payload'] as Map)['food_logs'],
      hasLength(3),
      reason: 'La copia queda con lo de los dos teléfonos',
    );
  });

  test('restaurar dos veces no duplica y conserva las fotos locales', () async {
    final a = await phone('a');
    await _fill(a);
    await a.backup.save();
    final photo = Uint8List.fromList([1, 2, 3]);
    final id = await a.db.insertFoodLog(
      a.userId,
      _food('Con foto', 1200),
      photo: photo,
    );
    await a.backup.restore();
    await a.backup.restore();
    expect((await a.db.getFoodLogs(a.userId, fromMs: 0)).length, 3);
    expect(await a.db.getFoodPhoto(a.userId, id), photo);
    expect((await a.db.getHabits(a.userId)).length, 1);
    expect((await a.db.getHabitLogs(a.userId, fromDayKey: 0)).length, 3);
    expect((await a.db.getTrainingSets(a.userId)).length, 3);
    expect((await a.db.getWeightHistory(a.userId)).length, 1);
  });

  test('el mismo teléfono guarda seguido y lo borrado no vuelve', () async {
    final a = await phone('a');
    await _fill(a);
    await a.backup.save();
    final foods = await a.db.getFoodLogs(a.userId, fromMs: 0);
    await a.db.deleteFoodLog(a.userId, foods.first.id!);
    final again = await a.backup.save();
    expect(again.foods, 1);
    expect(await a.backup.lastSavedAt(), isNotNull);
  });

  test('una copia dañada no toca los datos del teléfono', () async {
    final a = await phone('a');
    await _fill(a);
    await a.backup.save();
    final payload = Map<String, dynamic>.from(server.row!['payload'] as Map);
    payload['training_sets'] = [
      {'exercise_id': 'x', 'load': -4, 'reps': 0, 'timestamp': 1},
    ];
    payload['food_logs'] = [
      ...payload['food_logs'] as List,
      {
        'id': 99,
        'name': 'Nuevo',
        'calories': 1,
        'protein': 1,
        'carbs': 1,
        'fat': 1,
        'meal_type': 'cena',
        'timestamp': 5,
      },
    ];
    server.row!['payload'] = payload;
    await expectLater(a.backup.restore(), throwsA(anything));
    expect((await a.db.getFoodLogs(a.userId, fromMs: 0)).length, 2);
  });

  test('sin copia en la nube no hay nada que ofrecer', () async {
    final a = await phone('a');
    expect(await a.backup.info(), isNull);
    expect(await a.backup.restore(), isNull);
  });
}

typedef _Phone = ({DatabaseHelper db, int userId, CloudBackup backup});

FoodLog _food(String name, int minute) => FoodLog(
  name: name,
  calories: 400,
  protein: 20,
  carbs: 40,
  fat: 10,
  timestamp: DateTime(2026, 12, 20, 0, minute).millisecondsSinceEpoch,
);

Future<void> _fill(_Phone phone) async {
  final (:db, :userId, backup: _) = phone;
  await db.saveProfile(userId, UserProfile.defaults.copyWith(weight: 74.5));
  await db.insertFoodLog(userId, _food('Avena', 480));
  await db.insertFoodLog(userId, _food('Lomo saltado', 800));
  await db.addWater(userId, 1, DateTime(2026, 12, 20, 9));
  final habit = await db.insertHabit(
    userId,
    const Habit(
      title: 'Leer 20 minutos',
      iconKey: 'book',
      colorValue: 0xFF5856D6,
      createdAt: 1700000000000,
    ),
  );
  for (var d = 18; d <= 20; d++) {
    await db.toggleHabitLog(userId, habit, habitDayKey(DateTime(2026, 12, d)));
  }
  // Tres series iguales de la misma sesión: son tres, no una repetida.
  await db.insertTrainingSets(userId, [
    for (var i = 0; i < 3; i++)
      TrainingSet(
        exerciseId: exercises.first.id,
        load: 40,
        reps: 10,
        date: DateTime(2026, 12, 20, 18),
        sessionId: 1700000000000000,
      ),
  ]);
}

class _BackupServer {
  Map<String, dynamic>? row;
  var _tick = 0;

  String _stamp() {
    _tick++;
    return '2026-12-20T10:00:${_tick.toString().padLeft(2, '0')}.123456+00:00';
  }

  Future<SupabaseClient> signedClient() async {
    final client = SupabaseClient(
      'https://example.invalid',
      'test-publishable-key',
      authOptions: AuthClientOptions(pkceAsyncStorage: _MemoryPkceStorage()),
      httpClient: MockClient(_handle),
    );
    await client.auth.signInWithPassword(
      email: 'gus@example.invalid',
      password: 'demo-test-password',
    );
    return client;
  }

  Future<http.Response> _handle(http.Request request) async {
    http.Response json(Object? body, [int status = 200]) => http.Response(
      jsonEncode(body),
      status,
      headers: {'Content-Type': 'application/json; charset=utf-8'},
      request: request,
    );
    if (request.url.path == '/auth/v1/token') {
      String part(Object value) =>
          base64Url.encode(utf8.encode(jsonEncode(value))).replaceAll('=', '');
      final exp = DateTime.now().millisecondsSinceEpoch ~/ 1000 + 3600;
      return json({
        'access_token':
            '${part({'alg': 'HS256', 'typ': 'JWT'})}.${part({'sub': _owner, 'exp': exp})}.c2ln',
        'token_type': 'bearer',
        'expires_in': 3600,
        'expires_at': exp,
        'refresh_token': 'r',
        'user': {
          'id': _owner,
          'aud': 'authenticated',
          'email': 'gus@example.invalid',
          'created_at': '2026-12-15T00:00:00.000Z',
          'user_metadata': {'name': 'Gus'},
        },
      });
    }
    expect(request.url.path, '/rest/v1/helpy_backups');
    final query = request.url.queryParameters;
    Map<String, dynamic> view(Map<String, dynamic> row) {
      final payload = row['payload'] as Map;
      return {
        for (final column in (query['select'] ?? '*').split(','))
          if (column == 'summary:payload->summary')
            'summary': payload['summary']
          else
            column: row[column],
      };
    }

    switch (request.method) {
      case 'GET':
        expect(query['owner_id'], 'eq.$_owner');
        return json([if (row != null) view(row!)]);
      case 'POST':
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        if (row != null) return json({'code': '23505', 'message': 'dup'}, 409);
        row = {...body, 'updated_at': _stamp()};
        return json([view(row!)], 201);
      case 'PATCH':
        final match =
            row != null && query['updated_at'] == 'eq.${row!['updated_at']}';
        if (!match) return json([]);
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        row = {...row!, ...body, 'updated_at': _stamp()};
        return json([view(row!)]);
    }
    fail('Petición inesperada: ${request.method} ${request.url}');
  }
}

class _MemoryPkceStorage extends GotrueAsyncStorage {
  final _values = <String, String>{};

  @override
  Future<String?> getItem({required String key}) async => _values[key];

  @override
  Future<void> removeItem({required String key}) async => _values.remove(key);

  @override
  Future<void> setItem({required String key, required String value}) async =>
      _values[key] = value;
}
