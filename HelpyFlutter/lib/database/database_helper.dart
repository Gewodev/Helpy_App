import 'dart:convert';
import 'dart:isolate';
import 'dart:math';
import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart' as p;
import '../models/focus_session.dart';
import '../models/food_log.dart';
import '../models/habit.dart';
import '../models/training_set.dart';
import '../models/user_profile.dart';
import '../models/workout_routine.dart';

/// Local SQLite store. All user data is scoped by `user_id`.
class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();
  DatabaseHelper._init();

  @visibleForTesting
  DatabaseHelper.forTest();

  static const int maxPhotoBytes = 512 * 1024;
  static const int maxAvatarBytes = 256 * 1024;
  static const int schemaVersion = 14;
  static const int _dbVersion = schemaVersion;
  Future<Database>? _dbFuture;

  /// Single shared open future: avoids opening the DB twice on concurrent calls.
  Future<Database> get database => _dbFuture ??= _open();

  Future<Database> _open() async {
    try {
      return await _initDB('helpy_database.db');
    } catch (_) {
      _dbFuture = null;
      rethrow;
    }
  }

  Future<Database> _initDB(String fileName) async {
    final path = p.join(await getDatabasesPath(), fileName);
    return openDatabase(
      path,
      version: _dbVersion,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
        try {
          await db.rawQuery('PRAGMA busy_timeout = 5000');
        } catch (_) {}
      },
      onOpen: (db) async {
        try {
          await db.rawQuery('PRAGMA journal_mode = WAL');
          await db.rawQuery('PRAGMA synchronous = NORMAL');
        } catch (_) {
          // Some virtual or read-only backends reject WAL changes cleanly.
        }
      },
      onCreate: (db, _) => _createAll(db),
      onUpgrade: _upgradeDB,
    );
  }

  Future<void> _createAll(Database db) async {
    final b = db.batch();
    b.execute('''
      CREATE TABLE users (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        email TEXT UNIQUE NOT NULL,
        password_hash TEXT,
        name TEXT NOT NULL,
        auth_provider TEXT NOT NULL DEFAULT 'email',
        google_id TEXT,
        created_at INTEGER NOT NULL
      )''');
    b.execute('''
      CREATE TABLE sessions (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        user_id INTEGER NOT NULL,
        token TEXT NOT NULL,
        logged_in_at INTEGER NOT NULL,
        FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
      )''');
    b.execute('''
      CREATE TABLE food_logs (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        user_id INTEGER,
        name TEXT NOT NULL,
        calories INTEGER NOT NULL,
        protein INTEGER NOT NULL,
        carbs INTEGER NOT NULL,
        fat INTEGER NOT NULL,
        meal_type TEXT NOT NULL DEFAULT 'almuerzo',
        timestamp INTEGER NOT NULL,
        ingredients_json TEXT
      )''');
    b.execute('''
      CREATE TABLE water_logs (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        user_id INTEGER,
        glasses INTEGER NOT NULL,
        timestamp INTEGER NOT NULL
      )''');
    _createV3Tables(b);
    _createV4Tables(b);
    _createV5Columns(b);
    _createV6Tables(b);
    _createV7Tables(b);
    _createV9Indexes(b);
    _createCloudIdentity(b);
    _createV11ProfileColumns(b);
    _createV13ProfileColumns(b);
    _createV14ProfileColumns(b);
    await b.commit(noResult: true);
  }

  void _createV3Tables(Batch b) {
    b.execute('''
      CREATE TABLE IF NOT EXISTS profiles (
        user_id INTEGER PRIMARY KEY,
        age REAL NOT NULL,
        weight REAL NOT NULL,
        height REAL NOT NULL,
        sex TEXT NOT NULL DEFAULT 'M',
        main_goal TEXT NOT NULL,
        activity_level TEXT NOT NULL,
        target_weight REAL,
        weekly_rate REAL NOT NULL DEFAULT 0.5,
        updated_at INTEGER NOT NULL,
        avatar_photo BLOB
      )''');
    b.execute('''
      CREATE TABLE IF NOT EXISTS weight_logs (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        user_id INTEGER NOT NULL,
        weight REAL NOT NULL,
        timestamp INTEGER NOT NULL
      )''');
    b.execute(
      'CREATE INDEX IF NOT EXISTS idx_food_user_ts ON food_logs(user_id, timestamp)',
    );
    b.execute(
      'CREATE INDEX IF NOT EXISTS idx_water_user_ts ON water_logs(user_id, timestamp)',
    );
    b.execute(
      'CREATE INDEX IF NOT EXISTS idx_weight_user_ts ON weight_logs(user_id, timestamp)',
    );
  }

  Future<bool> _hasColumn(Database db, String table, String column) async {
    final rows = await db.rawQuery('PRAGMA table_info($table)');
    return rows.any((row) => row['name'] == column);
  }

  Future<void> _upgradeDB(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await db.execute('''
        CREATE TABLE IF NOT EXISTS users (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          email TEXT UNIQUE NOT NULL,
          password_hash TEXT,
          name TEXT NOT NULL,
          auth_provider TEXT NOT NULL DEFAULT 'email',
          google_id TEXT,
          created_at INTEGER NOT NULL
        )''');
      await db.execute('''
        CREATE TABLE IF NOT EXISTS sessions (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          user_id INTEGER NOT NULL,
          token TEXT NOT NULL,
          logged_in_at INTEGER NOT NULL
        )''');
    }
    if (oldVersion < 3) {
      if (!await _hasColumn(db, 'food_logs', 'user_id')) {
        await db.execute('ALTER TABLE food_logs ADD COLUMN user_id INTEGER');
      }
      if (!await _hasColumn(db, 'water_logs', 'user_id')) {
        await db.execute('ALTER TABLE water_logs ADD COLUMN user_id INTEGER');
      }
      // Old records were shared. Import them only if attribution is unambiguous.
      const owner = '(SELECT MIN(id) FROM users HAVING COUNT(*) = 1)';
      await db.execute(
        'UPDATE food_logs SET user_id = $owner WHERE user_id IS NULL',
      );
      await db.execute(
        'UPDATE water_logs SET user_id = $owner WHERE user_id IS NULL',
      );
      final b = db.batch();
      _createV3Tables(b);
      await b.commit(noResult: true);
    }
    if (oldVersion < 4) {
      final b = db.batch();
      _createV4Tables(b);
      await b.commit(noResult: true);
    }
    if (oldVersion < 5) {
      final hasPhoto = await _hasColumn(db, 'food_logs', 'photo');
      final hasSessionId = await _hasColumn(db, 'training_sets', 'session_id');
      if (!hasPhoto || !hasSessionId) {
        final b = db.batch();
        if (!hasPhoto) {
          b.execute('ALTER TABLE food_logs ADD COLUMN photo BLOB');
        }
        if (!hasSessionId) {
          b.execute('ALTER TABLE training_sets ADD COLUMN session_id INTEGER');
        }
        await b.commit(noResult: true);
      }
    }
    if (oldVersion < 6) {
      final b = db.batch();
      _createV6Tables(b);
      await b.commit(noResult: true);
    }
    if (oldVersion < 7) {
      final hasAvatar = await _hasColumn(db, 'profiles', 'avatar_photo');
      final hasReminder = await _hasColumn(db, 'habits', 'reminder_time');
      final b = db.batch();
      if (!hasAvatar) {
        b.execute('ALTER TABLE profiles ADD COLUMN avatar_photo BLOB');
      }
      if (!hasReminder) {
        b.execute('ALTER TABLE habits ADD COLUMN reminder_time TEXT');
      }
      _createV7Tables(b);
      await b.commit(noResult: true);
    }
    if (oldVersion < 8) {
      final hasMealType = await _hasColumn(db, 'food_logs', 'meal_type');
      final hasTargetWeight = await _hasColumn(db, 'profiles', 'target_weight');
      final hasWeeklyRate = await _hasColumn(db, 'profiles', 'weekly_rate');
      if (!hasMealType || !hasTargetWeight || !hasWeeklyRate) {
        final b = db.batch();
        if (!hasMealType) {
          b.execute(
            "ALTER TABLE food_logs ADD COLUMN meal_type TEXT NOT NULL DEFAULT 'almuerzo'",
          );
        }
        if (!hasTargetWeight) {
          b.execute('ALTER TABLE profiles ADD COLUMN target_weight REAL');
        }
        if (!hasWeeklyRate) {
          b.execute(
            'ALTER TABLE profiles ADD COLUMN weekly_rate REAL NOT NULL DEFAULT 0.5',
          );
        }
        await b.commit(noResult: true);
      }
    }
    if (oldVersion < 9) {
      final b = db.batch();
      _createV9Indexes(b);
      await b.commit(noResult: true);
    }
    if (oldVersion < 10) {
      final b = db.batch();
      _createCloudIdentity(b);
      await b.commit(noResult: true);
    }
    if (oldVersion < 11) {
      await _migrateV11ProfileColumns(db);
    }
    if (oldVersion < 12) {
      if (!await _hasColumn(db, 'food_logs', 'ingredients_json')) {
        await db.execute(
          'ALTER TABLE food_logs ADD COLUMN ingredients_json TEXT',
        );
      }
    }
    if (oldVersion < 13) {
      await _migrateV13ProfileColumns(db);
    }
    if (oldVersion < 14) {
      if (!await _hasColumn(db, 'profiles', 'sync_water_health')) {
        await db.execute(
          'ALTER TABLE profiles ADD COLUMN sync_water_health INTEGER NOT NULL DEFAULT 1',
        );
      }
    }
  }

  void _createV14ProfileColumns(Batch batch) {
    batch.execute(
      'ALTER TABLE profiles ADD COLUMN sync_water_health INTEGER NOT NULL DEFAULT 1',
    );
  }

  void _createV13ProfileColumns(Batch batch) {
    batch.execute(
      'ALTER TABLE profiles ADD COLUMN show_height_tracking INTEGER NOT NULL DEFAULT 0',
    );
    batch.execute('ALTER TABLE profiles ADD COLUMN last_gender_change TEXT');
    batch.execute('ALTER TABLE profiles ADD COLUMN obstacles TEXT');
    batch.execute('ALTER TABLE profiles ADD COLUMN secondary_goals TEXT');
    batch.execute('ALTER TABLE profiles ADD COLUMN ai_plan_summary TEXT');
  }

  Future<void> _migrateV13ProfileColumns(Database db) async {
    const cols = <String, String>{
      'show_height_tracking': 'INTEGER NOT NULL DEFAULT 0',
      'last_gender_change': 'TEXT',
      'obstacles': 'TEXT',
      'secondary_goals': 'TEXT',
      'ai_plan_summary': 'TEXT',
    };
    for (final entry in cols.entries) {
      if (!await _hasColumn(db, 'profiles', entry.key)) {
        await db.execute(
          'ALTER TABLE profiles ADD COLUMN ${entry.key} ${entry.value}',
        );
      }
    }
  }

  void _createV11ProfileColumns(Batch batch) {
    batch.execute('ALTER TABLE profiles ADD COLUMN birth_date INTEGER');
    batch.execute('ALTER TABLE profiles ADD COLUMN body_fat_pct REAL');
    batch.execute(
      'ALTER TABLE profiles ADD COLUMN step_goal INTEGER NOT NULL DEFAULT 8000',
    );
    batch.execute(
      'ALTER TABLE profiles ADD COLUMN meals_per_day INTEGER NOT NULL DEFAULT 3',
    );
    batch.execute(
      'ALTER TABLE profiles ADD COLUMN sleep_hours INTEGER NOT NULL DEFAULT 7',
    );
    batch.execute('ALTER TABLE profiles ADD COLUMN allergies TEXT');
    batch.execute(
      'ALTER TABLE profiles ADD COLUMN include_burned_calories INTEGER NOT NULL DEFAULT 1',
    );
    batch.execute(
      'ALTER TABLE profiles ADD COLUMN calorie_rollover INTEGER NOT NULL DEFAULT 0',
    );
  }

  Future<void> _migrateV11ProfileColumns(Database db) async {
    const cols = <String, String>{
      'birth_date': 'INTEGER',
      'body_fat_pct': 'REAL',
      'step_goal': 'INTEGER NOT NULL DEFAULT 8000',
      'meals_per_day': 'INTEGER NOT NULL DEFAULT 3',
      'sleep_hours': 'INTEGER NOT NULL DEFAULT 7',
      'allergies': 'TEXT',
      'include_burned_calories': 'INTEGER NOT NULL DEFAULT 1',
      'calorie_rollover': 'INTEGER NOT NULL DEFAULT 0',
    };
    for (final entry in cols.entries) {
      if (!await _hasColumn(db, 'profiles', entry.key)) {
        await db.execute(
          'ALTER TABLE profiles ADD COLUMN ${entry.key} ${entry.value}',
        );
      }
    }
  }

  void _createCloudIdentity(Batch batch) {
    batch.execute('ALTER TABLE users ADD COLUMN supabase_id TEXT');
    batch.execute(
      'CREATE UNIQUE INDEX users_supabase_id ON users(supabase_id)',
    );
  }

  void _createV9Indexes(Batch batch) {
    batch.execute(
      'CREATE INDEX IF NOT EXISTS idx_training_user_session ON training_sets(user_id, session_id, timestamp)',
    );
    batch.execute(
      'CREATE INDEX IF NOT EXISTS idx_training_user_exercise ON training_sets(user_id, exercise_id)',
    );
    batch.execute(
      'CREATE INDEX IF NOT EXISTS idx_sessions_user ON sessions(user_id)',
    );
    batch.execute(
      'CREATE INDEX IF NOT EXISTS idx_users_google_id ON users(google_id)',
    );
    batch.execute(
      'CREATE INDEX IF NOT EXISTS idx_barcode_fetched ON barcode_cache(fetched_at)',
    );
    batch.execute('''
      CREATE TABLE IF NOT EXISTS app_settings (
        key TEXT PRIMARY KEY,
        value TEXT NOT NULL
      )''');
  }

  void _createV7Tables(Batch batch) {
    batch.execute('''
      CREATE TABLE IF NOT EXISTS height_logs (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        user_id INTEGER NOT NULL,
        height REAL NOT NULL,
        timestamp INTEGER NOT NULL
      )''');
    batch.execute(
      'CREATE INDEX IF NOT EXISTS idx_height_user_ts ON height_logs(user_id, timestamp)',
    );
  }

  void _createV6Tables(Batch batch) {
    batch.execute('''
      CREATE TABLE IF NOT EXISTS habits (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        user_id INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
        title TEXT NOT NULL,
        icon_key TEXT NOT NULL,
        color_value INTEGER NOT NULL,
        target_days INTEGER NOT NULL DEFAULT 7,
        reminder_time TEXT,
        created_at INTEGER NOT NULL
      )''');
    batch.execute(
      'CREATE INDEX IF NOT EXISTS idx_habits_user ON habits(user_id)',
    );
    batch.execute('''
      CREATE TABLE IF NOT EXISTS habit_logs (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        user_id INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
        habit_id INTEGER NOT NULL REFERENCES habits(id) ON DELETE CASCADE,
        day_key INTEGER NOT NULL,
        completed_at INTEGER NOT NULL,
        UNIQUE(habit_id, day_key)
      )''');
    batch.execute(
      'CREATE INDEX IF NOT EXISTS idx_habit_logs_user_day ON habit_logs(user_id, day_key)',
    );
    batch.execute('''
      CREATE TABLE IF NOT EXISTS focus_sessions (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        user_id INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
        label TEXT NOT NULL,
        duration_minutes INTEGER NOT NULL CHECK(duration_minutes > 0),
        completed_at INTEGER NOT NULL,
        tree_stage INTEGER NOT NULL DEFAULT 4
      )''');
    batch.execute(
      'CREATE INDEX IF NOT EXISTS idx_focus_user_ts ON focus_sessions(user_id, completed_at)',
    );
    batch.execute('''
      CREATE TABLE IF NOT EXISTS workout_routines (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        user_id INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
        name TEXT NOT NULL,
        location TEXT NOT NULL,
        exercise_ids TEXT NOT NULL,
        created_at INTEGER NOT NULL
      )''');
    batch.execute(
      'CREATE INDEX IF NOT EXISTS idx_routines_user ON workout_routines(user_id)',
    );
    batch.execute('''
      CREATE TABLE IF NOT EXISTS app_settings (
        key TEXT PRIMARY KEY,
        value TEXT NOT NULL
      )''');
  }

  void _createV5Columns(Batch batch) {
    batch.execute('ALTER TABLE food_logs ADD COLUMN photo BLOB');
    batch.execute('ALTER TABLE training_sets ADD COLUMN session_id INTEGER');
  }

  void _createV4Tables(Batch batch) {
    batch.execute('''
      CREATE TABLE IF NOT EXISTS training_sets (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        user_id INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
        exercise_id TEXT NOT NULL,
        load REAL NOT NULL CHECK(load >= 0),
        reps INTEGER NOT NULL CHECK(reps > 0),
        timestamp INTEGER NOT NULL
      )''');
    batch.execute(
      'CREATE INDEX IF NOT EXISTS idx_training_user_ts ON training_sets(user_id, timestamp)',
    );
    batch.execute('''
      CREATE TABLE IF NOT EXISTS barcode_cache (
        code TEXT PRIMARY KEY,
        details TEXT NOT NULL,
        fetched_at INTEGER NOT NULL
      )''');
  }

  Future<List<TrainingSet>> getTrainingSets(int userId) async {
    final db = await database;
    final rows = await db.rawQuery(
      '''
      SELECT exercise_id, load, reps, timestamp, session_id
      FROM training_sets
      WHERE user_id = ? AND (
        session_id IN (
          SELECT session_id FROM training_sets
          WHERE user_id = ? AND session_id IS NOT NULL
          GROUP BY session_id
          ORDER BY MAX(timestamp) DESC, MAX(id) DESC
          LIMIT $keptTrainingSessions
        )
        OR id IN (
          SELECT id FROM training_sets
          WHERE user_id = ? AND session_id IS NULL
          ORDER BY timestamp DESC, id DESC
          LIMIT $keptLegacySets
        )
      )
      ORDER BY timestamp DESC, id DESC
    ''',
      [userId, userId, userId],
    );
    return rows.map(TrainingSet.fromRow).toList();
  }

  Future<void> insertTrainingSets(int userId, List<TrainingSet> sets) async {
    if (sets.isEmpty) return;
    final db = await database;
    await db.transaction((txn) async {
      final batch = txn.batch();
      for (final set in sets) {
        batch.insert('training_sets', set.toRow(userId));
      }
      await batch.commit(noResult: true);
    });
  }

  Future<String?> lookupBarcode(String code) async {
    final db = await database;
    final since = DateTime.now()
        .subtract(const Duration(days: 30))
        .millisecondsSinceEpoch;
    final rows = await db.query(
      'barcode_cache',
      columns: ['details'],
      where: 'code = ? AND fetched_at >= ?',
      whereArgs: [code, since],
      limit: 1,
    );
    return rows.firstOrNull?['details'] as String?;
  }

  Future<void> cacheBarcode(String code, String details) async {
    final db = await database;
    await db.transaction((tx) async {
      await tx.insert('barcode_cache', {
        'code': code,
        'details': details,
        'fetched_at': DateTime.now().millisecondsSinceEpoch,
      }, conflictAlgorithm: ConflictAlgorithm.replace);
      await tx.rawDelete(
        'DELETE FROM barcode_cache WHERE code IN (SELECT code FROM barcode_cache ORDER BY fetched_at DESC LIMIT -1 OFFSET 250)',
      );
    });
  }

  // ---------------- Passwords (salted + stretched) ----------------

  static const _iterations = 10000;

  Future<String> _hashPassword(String password) async {
    final rnd = Random.secure();
    final salt = base64UrlEncode(
      List<int>.generate(16, (_) => rnd.nextInt(256)),
    );
    return 'v2\$$salt\$${await _stretchAsync(password, salt)}';
  }

  /// Runs the key stretching off the UI thread to keep animations smooth.
  Future<String> _stretchAsync(String password, String salt) =>
      Isolate.run(() => _stretch(password, salt));

  static String _stretch(String password, String salt) {
    final hmac = Hmac(sha256, utf8.encode(salt));
    var digest = hmac.convert(utf8.encode(password)).bytes;
    for (var i = 0; i < _iterations; i++) {
      digest = hmac.convert(digest).bytes;
    }
    return base64UrlEncode(digest);
  }

  static bool _constantTimeEquals(String a, String b) {
    if (a.length != b.length) return false;
    var diff = 0;
    for (var i = 0; i < a.length; i++) {
      diff |= a.codeUnitAt(i) ^ b.codeUnitAt(i);
    }
    return diff == 0;
  }

  Future<bool> _verifyPassword(String password, String stored) async {
    if (stored.startsWith('v2\$')) {
      final parts = stored.split('\$');
      if (parts.length != 3) return false;
      return _constantTimeEquals(
        await _stretchAsync(password, parts[1]),
        parts[2],
      );
    }
    // Legacy: unsalted sha256 hex.
    return _constantTimeEquals(
      sha256.convert(utf8.encode(password)).toString(),
      stored,
    );
  }

  String _randomToken() {
    final rnd = Random.secure();
    return base64UrlEncode(List<int>.generate(32, (_) => rnd.nextInt(256)));
  }

  // ---------------- Users & sessions ----------------

  Future<Map<String, Object?>?> openCloudUser({
    required String cloudId,
    required String email,
    required String name,
    int? verifiedLocalId,
  }) async {
    final db = await database;
    return db.transaction((tx) async {
      final remote = await tx.query(
        'users',
        where: 'supabase_id = ?',
        whereArgs: [cloudId],
        limit: 1,
      );
      if (remote.isNotEmpty) return remote.single;
      final local = await tx.query(
        'users',
        where: 'email = ?',
        whereArgs: [email],
        limit: 1,
      );
      final int id;
      if (local.isNotEmpty) {
        final existing = local.single;
        final oldSupabaseId = existing['supabase_id'] as String?;
        if (oldSupabaseId != null && oldSupabaseId != cloudId) {
          // Account was deleted and re-created in Supabase: clear stale local record.
          await tx.delete(
            'users',
            where: 'id = ?',
            whereArgs: [existing['id']],
          );
          id = await tx.insert('users', {
            'email': email,
            'name': name,
            'auth_provider': 'supabase',
            'supabase_id': cloudId,
            'created_at': DateTime.now().millisecondsSinceEpoch,
          });
        } else {
          final federated =
              existing['auth_provider'] == 'google' &&
              existing['google_id'] != null;
          if (!federated &&
              verifiedLocalId != null &&
              existing['id'] != verifiedLocalId) {
            return null;
          }
          id = existing['id'] as int;
          await tx.update(
            'users',
            {
              'name': name,
              'supabase_id': cloudId,
              'auth_provider': 'supabase',
              'password_hash': null,
            },
            where: 'id = ?',
            whereArgs: [id],
          );
        }
      } else {
        id = await tx.insert('users', {
          'email': email,
          'name': name,
          'auth_provider': 'supabase',
          'supabase_id': cloudId,
          'created_at': DateTime.now().millisecondsSinceEpoch,
        });
      }
      return (await tx.query('users', where: 'id = ?', whereArgs: [id])).single;
    });
  }

  Future<Map<String, Object?>?> createUser(
    String email,
    String password,
    String name, {
    String authProvider = 'email',
    String? googleId,
  }) async {
    final db = await database;
    final hash = authProvider == 'email' ? await _hashPassword(password) : null;
    try {
      final id = await db.insert('users', {
        'email': email.toLowerCase().trim(),
        'password_hash': hash,
        'name': name,
        'auth_provider': authProvider,
        'google_id': googleId,
        'created_at': DateTime.now().millisecondsSinceEpoch,
      });
      return (await db.query(
        'users',
        where: 'id = ?',
        whereArgs: [id],
      )).firstOrNull;
    } on DatabaseException {
      return null;
    }
  }

  Future<Map<String, Object?>?> findUserByEmail(String email) async {
    final db = await database;
    return (await db.query(
      'users',
      where: 'email = ?',
      whereArgs: [email.toLowerCase().trim()],
      limit: 1,
    )).firstOrNull;
  }

  Future<Map<String, Object?>?> findUserByGoogleId(String googleId) async {
    final db = await database;
    return (await db.query(
      'users',
      where: 'google_id = ?',
      whereArgs: [googleId],
      limit: 1,
    )).firstOrNull;
  }

  Future<void> linkGoogleId(int userId, String googleId) async {
    final db = await database;
    await db.update(
      'users',
      {'google_id': googleId},
      where: 'id = ?',
      whereArgs: [userId],
    );
  }

  Future<Map<String, Object?>?> authenticateUser(
    String email,
    String password,
  ) async {
    final user = await findUserByEmail(email);
    final stored = user?['password_hash'] as String?;
    if (user == null || stored == null) return null;
    if (!await _verifyPassword(password, stored)) return null;
    if (!stored.startsWith('v2\$')) {
      // Transparent upgrade of legacy hashes.
      final db = await database;
      await db.update(
        'users',
        {'password_hash': await _hashPassword(password)},
        where: 'id = ?',
        whereArgs: [user['id']],
      );
    }
    return user;
  }

  Future<String> createSession(int userId) async {
    final db = await database;
    final token = _randomToken();
    await db.transaction((txn) async {
      await txn.delete('sessions'); // one active session per device
      await txn.insert('sessions', {
        'user_id': userId,
        'token': token,
        'logged_in_at': DateTime.now().millisecondsSinceEpoch,
      });
    });
    return token;
  }

  Future<Map<String, Object?>?> getActiveSession() async {
    final db = await database;
    final rows = await db.rawQuery('''
      SELECT s.*, u.email, u.name, u.auth_provider, u.google_id, u.created_at, u.supabase_id
      FROM sessions s INNER JOIN users u ON u.id = s.user_id
      ORDER BY s.logged_in_at DESC LIMIT 1''');
    if (rows.isEmpty) return null;
    final s = rows.first;
    final now = DateTime.now().millisecondsSinceEpoch;
    final age = now - (s['logged_in_at'] as int);
    if (age > const Duration(days: 365).inMilliseconds) {
      await db.delete('sessions', where: 'id = ?', whereArgs: [s['id']]);
      return null;
    }
    try {
      await db.update(
        'sessions',
        {'logged_in_at': now},
        where: 'id = ?',
        whereArgs: [s['id']],
      );
    } catch (_) {}
    return s;
  }

  Future<void> clearSession() async {
    final db = await database;
    await db.delete('sessions');
  }

  Future<void> updateUserName(int userId, String name) async {
    final db = await database;
    await db.update(
      'users',
      {'name': name},
      where: 'id = ?',
      whereArgs: [userId],
    );
  }

  Future<void> updateLocalPasswordHash(int userId, String password) async {
    if (password.isEmpty) return;
    final db = await database;
    final hash = await _hashPassword(password);
    await db.update(
      'users',
      {'password_hash': hash},
      where: 'id = ?',
      whereArgs: [userId],
    );
  }

  static const _backupTables = <String>[
    'profiles',
    'food_logs',
    'water_logs',
    'weight_logs',
    'height_logs',
    'habits',
    'habit_logs',
    'focus_sessions',
    'workout_routines',
    'training_sets',
  ];

  /// Columnas que identifican un mismo registro en dos teléfonos.
  static const _backupIdentity = <String, List<String>>{
    'food_logs': ['timestamp', 'name'],
    'water_logs': ['timestamp', 'glasses'],
    'weight_logs': ['timestamp'],
    'height_logs': ['timestamp'],
    'habit_logs': ['habit_id', 'day_key'],
    'focus_sessions': ['completed_at', 'label'],
    'workout_routines': ['created_at', 'name'],
    'training_sets': ['timestamp', 'exercise_id', 'load', 'reps', 'session_id'],
  };
  static const _backupSettings = [
    'training_setup',
    'sport_discipline',
    'weekly_days',
    'builtin_schedules',
    'nutrition_plan',
    'focus_title',
    'focus_note',
    'reminders',
  ];

  Future<Map<String, Object?>> makePrivateBackup(int userId) async {
    final db = await database;
    return db.transaction((tx) async {
      final payload = <String, Object?>{'version': 1};
      for (final table in _backupTables) {
        final columns = await _backupColumns(tx, table);
        payload[table] = await tx.query(
          table,
          columns: columns,
          where: 'user_id = ?',
          whereArgs: [userId],
        );
      }
      final settings = <String, String>{};
      for (final name in _backupSettings) {
        final rows = await tx.query(
          'app_settings',
          columns: ['value'],
          where: 'key = ?',
          whereArgs: ['user_${userId}_$name'],
        );
        if (rows.firstOrNull?['value'] case final String value) {
          settings[name] = value;
        }
      }
      payload['training_settings'] = settings;
      payload['summary'] = {
        'foods': (payload['food_logs']! as List).length,
        'habits': (payload['habits']! as List).length,
        'workouts': {
          for (final set in payload['training_sets']! as List<Map>)
            set['session_id'] ?? set['timestamp'],
        }.length,
      };
      return payload;
    });
  }

  static Future<List<String>> _backupColumns(
    Transaction tx,
    String table,
  ) async {
    return (await tx.rawQuery('PRAGMA table_info($table)'))
        .where(
          (column) => column['type'] != 'BLOB' && column['name'] != 'user_id',
        )
        .map((column) => column['name'] as String)
        .toList();
  }

  /// Une una copia con los registros del teléfono: añade lo que falta y deja
  /// lo que ya estaba. O entra entera o no cambia nada.
  Future<void> mergePrivateBackup(
    int userId,
    Map<String, dynamic> payload,
  ) async {
    if (payload['version'] != 1) {
      throw const FormatException('Unsupported backup');
    }
    List<Map<String, dynamic>> rowsOf(String table) {
      final rows = payload[table];
      if (rows is! List) throw const FormatException('Invalid backup table');
      return [
        for (final row in rows)
          if (row is Map<String, dynamic>)
            row
          else
            throw const FormatException('Invalid backup row'),
      ];
    }

    final db = await database;
    await db.transaction((tx) async {
      final batch = tx.batch();
      final columns = {
        for (final table in _backupTables)
          table: await _backupColumns(tx, table),
      };
      Map<String, Object?> toLocal(String table, Map<String, dynamic> data) => {
        for (final column in columns[table]!)
          if (column != 'id' && data.containsKey(column)) column: data[column],
        'user_id': userId,
      };

      if (rowsOf('profiles').firstOrNull case final profile?) {
        await _mergeProfile(tx, userId, toLocal('profiles', profile));
      }
      final habitIds = await _mergeHabits(tx, userId, [
        for (final habit in rowsOf('habits'))
          (id: habit['id'], row: toLocal('habits', habit)),
      ]);

      for (final MapEntry(key: table, value: identity)
          in _backupIdentity.entries) {
        // Por recuento y no por conjunto: dos series iguales son dos series.
        final present = <String, int>{};
        String keyOf(Map<String, Object?> row) => identity
            .map((c) => row[c] is num ? (row[c]! as num).toDouble() : row[c])
            .join('\u0000');
        for (final row in await tx.query(
          table,
          columns: identity,
          where: 'user_id = ?',
          whereArgs: [userId],
        )) {
          present.update(keyOf(row), (n) => n + 1, ifAbsent: () => 1);
        }
        for (final data in rowsOf(table)) {
          final row = toLocal(table, data);
          if (table == 'habit_logs') {
            final habitId = habitIds[data['habit_id']];
            if (habitId == null) {
              throw const FormatException('Invalid backup habit');
            }
            row['habit_id'] = habitId;
          }
          final key = keyOf(row);
          final count = present[key] ?? 0;
          if (count > 0) {
            present[key] = count - 1;
          } else {
            batch.insert(table, row);
          }
        }
      }
      if (payload['training_settings'] case final Map settings) {
        for (final name in _backupSettings) {
          if (settings[name] case final String value) {
            batch.insert('app_settings', {
              'key': 'user_${userId}_$name',
              'value': value,
            }, conflictAlgorithm: ConflictAlgorithm.ignore);
          }
        }
      }
      await batch.commit(noResult: true);
    });
  }

  /// Gana el perfil más reciente. La foto del teléfono se conserva.
  static Future<void> _mergeProfile(
    Transaction tx,
    int userId,
    Map<String, Object?> row,
  ) async {
    final local = await tx.query(
      'profiles',
      columns: ['updated_at'],
      where: 'user_id = ?',
      whereArgs: [userId],
    );
    if (local.isEmpty) {
      await tx.insert('profiles', row);
    } else if ((row['updated_at'] as num? ?? 0) >
        (local.single['updated_at']! as num)) {
      await tx.update(
        'profiles',
        row,
        where: 'user_id = ?',
        whereArgs: [userId],
      );
    }
  }

  /// Empareja cada hábito de la copia con el del teléfono, aunque uno de los
  /// dos haya cambiado de nombre, y añade los que faltan.
  static Future<Map<Object?, int>> _mergeHabits(
    Transaction tx,
    int userId,
    List<({Object? id, Map<String, Object?> row})> habits,
  ) async {
    final free = [
      ...await tx.query(
        'habits',
        columns: ['id', 'title', 'created_at'],
        where: 'user_id = ?',
        whereArgs: [userId],
      ),
    ];
    String title(Map<String, Object?> habit) =>
        '${habit['title']}'.trim().toLowerCase();
    bool sameTitle(Map<String, Object?> a, Map<String, Object?> b) =>
        title(a) == title(b);
    bool sameStart(Map<String, Object?> a, Map<String, Object?> b) =>
        a['created_at'] == b['created_at'];
    final ids = <Object?, int>{};
    for (final matches in [
      (Map<String, Object?> a, Map<String, Object?> b) =>
          sameStart(a, b) && sameTitle(a, b),
      sameTitle,
      sameStart,
    ]) {
      for (final (:id, :row) in habits) {
        if (ids.containsKey(id)) continue;
        final i = free.indexWhere((local) => matches(local, row));
        if (i >= 0) ids[id] = free.removeAt(i)['id']! as int;
      }
    }
    for (final (:id, :row) in habits) {
      if (!ids.containsKey(id)) ids[id] = await tx.insert('habits', row);
    }
    return ids;
  }

  // ---------------- Profile ----------------

  Future<UserProfile?> getProfile(int userId) async {
    final db = await database;
    final rows = await db.query(
      'profiles',
      where: 'user_id = ?',
      whereArgs: [userId],
      limit: 1,
    );
    return rows.isEmpty ? null : UserProfile.fromMap(rows.first);
  }

  Future<void> saveProfile(
    int userId,
    UserProfile profile, {
    bool logWeight = true,
    bool logHeight = false,
    DateTime? weightDate,
  }) async {
    final db = await database;
    final now = DateTime.now().millisecondsSinceEpoch;
    final weightTs = weightDate?.millisecondsSinceEpoch ?? now;
    await db.transaction((txn) async {
      final existing = await txn.query(
        'profiles',
        columns: ['avatar_photo'],
        where: 'user_id = ?',
        whereArgs: [userId],
        limit: 1,
      );
      final avatar = existing.firstOrNull?['avatar_photo'];
      await txn.insert('profiles', {
        ...profile.toMap(userId),
        'avatar_photo': ?avatar,
      }, conflictAlgorithm: ConflictAlgorithm.replace);
      if (logWeight) {
        await txn.insert('weight_logs', {
          'user_id': userId,
          'weight': profile.weight,
          'timestamp': weightTs,
        });
      }
      if (logHeight) {
        await txn.insert('height_logs', {
          'user_id': userId,
          'height': profile.height,
          'timestamp': now,
        });
      }
    });
  }

  Future<Uint8List?> getProfilePhoto(int userId) async {
    final db = await database;
    final rows = await db.query(
      'profiles',
      columns: ['avatar_photo'],
      where: 'user_id = ?',
      whereArgs: [userId],
      limit: 1,
    );
    return rows.firstOrNull?['avatar_photo'] as Uint8List?;
  }

  Future<void> saveProfilePhoto(int userId, Uint8List? photo) async {
    if (photo != null && photo.length > maxAvatarBytes) {
      throw ArgumentError('La imagen de perfil supera el tamaño permitido.');
    }
    final db = await database;
    await db.transaction((txn) async {
      final updated = await txn.update(
        'profiles',
        {'avatar_photo': photo},
        where: 'user_id = ?',
        whereArgs: [userId],
      );
      if (updated == 0) {
        await txn.insert('profiles', {
          ...UserProfile.defaults.toMap(userId),
          'avatar_photo': photo,
        }, conflictAlgorithm: ConflictAlgorithm.replace);
      }
    });
  }

  Future<List<({DateTime date, double weight})>> getWeightHistory(
    int userId, {
    int limit = 90,
  }) async {
    final db = await database;
    final rows = await db.query(
      'weight_logs',
      where: 'user_id = ?',
      whereArgs: [userId],
      orderBy: 'timestamp DESC',
      limit: limit,
    );
    return rows.reversed
        .map(
          (r) => (
            date: DateTime.fromMillisecondsSinceEpoch(r['timestamp'] as int),
            weight: (r['weight'] as num).toDouble(),
          ),
        )
        .toList();
  }

  Future<List<({DateTime date, double height})>> getHeightHistory(
    int userId, {
    int limit = 90,
  }) async {
    final db = await database;
    final rows = await db.query(
      'height_logs',
      where: 'user_id = ?',
      whereArgs: [userId],
      orderBy: 'timestamp DESC',
      limit: limit,
    );
    return rows.reversed
        .map(
          (r) => (
            date: DateTime.fromMillisecondsSinceEpoch(r['timestamp'] as int),
            height: (r['height'] as num).toDouble(),
          ),
        )
        .toList();
  }

  // ---------------- Food ----------------

  Future<List<FoodLog>> getFoodLogs(
    int userId, {
    required int fromMs,
    int? untilMs,
  }) async {
    final db = await database;
    final maps = await db.query(
      'food_logs',
      columns: [
        'id',
        'name',
        'calories',
        'protein',
        'carbs',
        'fat',
        'meal_type',
        'timestamp',
        'ingredients_json',
        'photo IS NOT NULL AS has_photo',
      ],
      where: untilMs == null
          ? 'user_id = ? AND timestamp >= ?'
          : 'user_id = ? AND timestamp >= ? AND timestamp < ?',
      whereArgs: [userId, fromMs, ?untilMs],
      orderBy: 'timestamp DESC',
    );
    return maps.map(FoodLog.fromMap).toList();
  }

  static const int maxCachedFoodPhotos = 40;

  Future<int> insertFoodLog(int userId, FoodLog log, {Uint8List? photo}) async {
    if (photo != null && photo.length > maxPhotoBytes) {
      throw ArgumentError('La miniatura supera el tamaño permitido.');
    }
    final db = await database;
    final id = await db.insert('food_logs', {
      ...log.toMap()..remove('id'),
      'user_id': userId,
      'photo': photo,
    });
    if (photo != null) {
      // Caché LRU acotado: conserva solo las 40 miniaturas más recientes (~<1 MB)
      // sin borrar jamás las calorías ni macros históricos.
      await db.rawUpdate(
        '''
        UPDATE food_logs
        SET photo = NULL
        WHERE user_id = ?
          AND photo IS NOT NULL
          AND id NOT IN (
            SELECT id FROM food_logs
            WHERE user_id = ? AND photo IS NOT NULL
            ORDER BY timestamp DESC, id DESC
            LIMIT ?
          )
        ''',
        [userId, userId, maxCachedFoodPhotos],
      );
    }
    return id;
  }

  Future<int> updateFoodPortion(int userId, FoodLog log) async {
    final db = await database;
    return db.update(
      'food_logs',
      {
        'name': log.name,
        'calories': log.calories,
        'protein': log.protein,
        'carbs': log.carbs,
        'fat': log.fat,
        'meal_type': log.mealType,
        'ingredients_json': FoodLog.encodeIngredients(log.ingredients),
      },
      where: 'id = ? AND user_id = ?',
      whereArgs: [log.id, userId],
    );
  }

  Future<Uint8List?> getFoodPhoto(int userId, int id) async {
    final db = await database;
    final rows = await db.query(
      'food_logs',
      columns: ['photo'],
      where: 'id = ? AND user_id = ?',
      whereArgs: [id, userId],
      limit: 1,
    );
    return rows.firstOrNull?['photo'] as Uint8List?;
  }

  Future<int> deleteFoodLog(int userId, int id) async {
    final db = await database;
    return db.delete(
      'food_logs',
      where: 'id = ? AND user_id = ?',
      whereArgs: [id, userId],
    );
  }

  // ---------------- Water ----------------

  /// Calorías sumadas por día local, sin cargar los registros completos.
  Future<Map<int, int>> getCaloriesByDay(
    int userId, {
    required int fromMs,
    int? untilMs,
  }) async {
    final db = await database;
    final rows = await db.query(
      'food_logs',
      columns: ['calories', 'timestamp'],
      where: untilMs == null
          ? 'user_id = ? AND timestamp >= ?'
          : 'user_id = ? AND timestamp >= ? AND timestamp < ?',
      whereArgs: [userId, fromMs, ?untilMs],
    );
    final out = <int, int>{};
    for (final r in rows) {
      final d = DateTime.fromMillisecondsSinceEpoch(r['timestamp'] as int);
      final key = DateTime(d.year, d.month, d.day).millisecondsSinceEpoch;
      out[key] = (out[key] ?? 0) + (r['calories'] as num).round();
    }
    return out;
  }

  /// Returns glasses per day keyed by local midnight (ms).
  Future<Map<int, int>> getWaterByDay(
    int userId, {
    required int fromMs,
    int? untilMs,
  }) async {
    final db = await database;
    final rows = await db.query(
      'water_logs',
      columns: ['glasses', 'timestamp'],
      where: untilMs == null
          ? 'user_id = ? AND timestamp >= ?'
          : 'user_id = ? AND timestamp >= ? AND timestamp < ?',
      whereArgs: [userId, fromMs, ?untilMs],
    );
    final out = <int, int>{};
    for (final r in rows) {
      final d = DateTime.fromMillisecondsSinceEpoch(r['timestamp'] as int);
      final key = DateTime(d.year, d.month, d.day).millisecondsSinceEpoch;
      out[key] = (out[key] ?? 0) + (r['glasses'] as int);
    }
    return out;
  }

  Future<Set<int>> getArchivedActivityDays(int userId, int beforeMs) async {
    final db = await database;
    const sections = {
      'food_logs': 'timestamp',
      'water_logs': 'timestamp',
      'training_sets': 'timestamp',
      'habit_logs': 'day_key',
      'focus_sessions': 'completed_at',
    };
    final queries = sections.entries.map(
      (entry) =>
          "SELECT DISTINCT date(${entry.value} / 1000, 'unixepoch', 'localtime') AS day "
          'FROM ${entry.key} WHERE user_id = ?'
          '${entry.key == 'training_sets' ? '' : ' AND ${entry.value} < ?'}'
          '${entry.key == 'water_logs' ? ' AND glasses > 0' : ''}',
    );
    final rows = await db.rawQuery(queries.join(' UNION '), [
      for (final table in sections.keys) ...[
        userId,
        if (table != 'training_sets') beforeMs,
      ],
    ]);
    return {
      for (final row in rows)
        if (row['day'] case final String day)
          DateTime.parse(day).millisecondsSinceEpoch,
    };
  }

  Future<void> addWater(int userId, int glasses, DateTime at) async {
    final db = await database;
    await db.insert('water_logs', {
      'user_id': userId,
      'glasses': glasses,
      'timestamp': at.millisecondsSinceEpoch,
    });
  }

  Future<void> removeLastWater(int userId, DateTime day) async {
    final db = await database;
    final start = DateTime(day.year, day.month, day.day);
    final end = DateTime(day.year, day.month, day.day + 1);
    await db.rawDelete(
      '''
      DELETE FROM water_logs
      WHERE id = (
        SELECT id FROM water_logs
        WHERE user_id = ? AND timestamp >= ? AND timestamp < ?
        ORDER BY id DESC
        LIMIT 1
      ) AND user_id = ?
      ''',
      [
        userId,
        start.millisecondsSinceEpoch,
        end.millisecondsSinceEpoch,
        userId,
      ],
    );
  }

  // ---------------- Habits, Focus & Custom Routines (v6) ----------------

  Future<List<Habit>> getHabits(int userId) async {
    final db = await database;
    final rows = await db.query(
      'habits',
      where: 'user_id = ?',
      whereArgs: [userId],
      orderBy: 'created_at ASC, id ASC',
    );
    return rows.map(Habit.fromRow).toList();
  }

  Future<int> insertHabit(int userId, Habit habit) async {
    final db = await database;
    return db.insert('habits', habit.toRow(userId));
  }

  Future<void> updateHabit(int userId, Habit habit) async {
    final db = await database;
    final updated = await db.update(
      'habits',
      {
        'title': habit.title,
        'icon_key': habit.iconKey,
        'color_value': habit.colorValue,
        'target_days': habit.targetDaysPerWeek,
        'reminder_time': habit.reminderTime,
      },
      where: 'id = ? AND user_id = ?',
      whereArgs: [habit.id, userId],
    );
    if (updated == 0) throw StateError('Hábito no disponible.');
  }

  Future<void> deleteHabit(int userId, int habitId) async {
    final db = await database;
    await db.delete(
      'habits',
      where: 'id = ? AND user_id = ?',
      whereArgs: [habitId, userId],
    );
  }

  Future<void> updateHabitReminder(
    int userId,
    int habitId,
    String? reminderTime,
  ) async {
    final db = await database;
    await db.update(
      'habits',
      {'reminder_time': reminderTime},
      where: 'id = ? AND user_id = ?',
      whereArgs: [habitId, userId],
    );
  }

  Future<List<HabitLog>> getHabitLogs(
    int userId, {
    required int fromDayKey,
  }) async {
    final db = await database;
    final rows = await db.query(
      'habit_logs',
      where: 'user_id = ? AND day_key >= ?',
      whereArgs: [userId, fromDayKey],
      orderBy: 'day_key DESC',
    );
    return rows.map(HabitLog.fromRow).toList();
  }

  Future<bool> toggleHabitLog(int userId, int habitId, int dayKey) async {
    final db = await database;
    return db.transaction((txn) async {
      final ownsHabit = await txn.query(
        'habits',
        columns: ['id'],
        where: 'id = ? AND user_id = ?',
        whereArgs: [habitId, userId],
        limit: 1,
      );
      if (ownsHabit.isEmpty) {
        throw StateError('Hábito no disponible.');
      }
      final existing = await txn.query(
        'habit_logs',
        columns: ['id'],
        where: 'user_id = ? AND habit_id = ? AND day_key = ?',
        whereArgs: [userId, habitId, dayKey],
        limit: 1,
      );
      if (existing.isNotEmpty) {
        await txn.delete(
          'habit_logs',
          where: 'id = ? AND user_id = ?',
          whereArgs: [existing.first['id'], userId],
        );
        return false;
      }
      await txn.insert('habit_logs', {
        'user_id': userId,
        'habit_id': habitId,
        'day_key': dayKey,
        'completed_at': DateTime.now().millisecondsSinceEpoch,
      });
      return true;
    });
  }

  Future<List<FocusSession>> getFocusSessions(
    int userId, {
    required int fromMs,
  }) async {
    final db = await database;
    final rows = await db.query(
      'focus_sessions',
      where: 'user_id = ? AND completed_at >= ?',
      whereArgs: [userId, fromMs],
      orderBy: 'completed_at DESC',
    );
    return rows.map(FocusSession.fromRow).toList();
  }

  Future<int> insertFocusSession(int userId, FocusSession session) async {
    final db = await database;
    return db.insert('focus_sessions', session.toRow(userId));
  }

  Future<List<WorkoutRoutine>> getWorkoutRoutines(int userId) async {
    final db = await database;
    final rows = await db.query(
      'workout_routines',
      where: 'user_id = ?',
      whereArgs: [userId],
      orderBy: 'created_at DESC, id DESC',
    );
    return rows.map(WorkoutRoutine.fromRow).toList();
  }

  Future<int> insertWorkoutRoutine(int userId, WorkoutRoutine routine) async {
    final db = await database;
    return db.insert('workout_routines', routine.toRow(userId));
  }

  Future<void> updateWorkoutRoutine(int userId, WorkoutRoutine routine) async {
    final id = routine.id;
    if (id == null) return;
    final db = await database;
    await db.update(
      'workout_routines',
      routine.toRow(userId),
      where: 'id = ? AND user_id = ?',
      whereArgs: [id, userId],
    );
  }

  Future<void> deleteWorkoutRoutine(int userId, int routineId) async {
    final db = await database;
    await db.delete(
      'workout_routines',
      where: 'id = ? AND user_id = ?',
      whereArgs: [routineId, userId],
    );
  }

  Future<String?> getAppSetting(String key) async {
    final db = await database;
    final rows = await db.query(
      'app_settings',
      columns: ['value'],
      where: 'key = ?',
      whereArgs: [key],
      limit: 1,
    );
    return rows.isEmpty ? null : rows.first['value'] as String?;
  }

  Future<void> setAppSetting(String key, String value) async {
    final db = await database;
    await db.insert('app_settings', {
      'key': key,
      'value': value,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<bool> checkIntegrity() async {
    final db = await database;
    final rows = await db.rawQuery('PRAGMA quick_check');
    return rows.length == 1 && rows.first.values.first == 'ok';
  }
}
