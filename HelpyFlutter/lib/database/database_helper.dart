import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart' as p;
import '../models/food_log.dart';
import '../models/water_log.dart';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();
  static Database? _database;

  DatabaseHelper._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('helpy_database.db');
    return _database!;
  }

  Future<Database> _initDB(String fileName) async {
    final dbPath = await getDatabasesPath();
    final path = p.join(dbPath, fileName);
    return await openDatabase(path, version: 2, onCreate: _createDB, onUpgrade: _upgradeDB);
  }

  Future<void> _createDB(Database db, int version) async {
    await db.execute('''
      CREATE TABLE food_logs (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        calories INTEGER NOT NULL,
        protein INTEGER NOT NULL,
        carbs INTEGER NOT NULL,
        fat INTEGER NOT NULL,
        timestamp INTEGER NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE water_logs (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        glasses INTEGER NOT NULL,
        timestamp INTEGER NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE users (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        email TEXT UNIQUE NOT NULL,
        password_hash TEXT,
        name TEXT NOT NULL,
        auth_provider TEXT NOT NULL DEFAULT 'email',
        google_id TEXT,
        created_at INTEGER NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE sessions (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        user_id INTEGER NOT NULL,
        token TEXT NOT NULL,
        logged_in_at INTEGER NOT NULL,
        FOREIGN KEY (user_id) REFERENCES users(id)
      )
    ''');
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
        )
      ''');
      await db.execute('''
        CREATE TABLE IF NOT EXISTS sessions (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          user_id INTEGER NOT NULL,
          token TEXT NOT NULL,
          logged_in_at INTEGER NOT NULL,
          FOREIGN KEY (user_id) REFERENCES users(id)
        )
      ''');
    }
  }

  String _hashPassword(String password) {
    final bytes = utf8.encode(password);
    return sha256.convert(bytes).toString();
  }

  Future<Map<String, dynamic>?> createUser(String email, String password, String name, {String authProvider = 'email', String? googleId}) async {
    final db = await database;
    try {
      final id = await db.insert('users', {
        'email': email.toLowerCase().trim(),
        'password_hash': authProvider == 'email' ? _hashPassword(password) : null,
        'name': name,
        'auth_provider': authProvider,
        'google_id': googleId,
        'created_at': DateTime.now().millisecondsSinceEpoch,
      });
      return (await db.query('users', where: 'id = ?', whereArgs: [id])).firstOrNull;
    } catch (_) {
      return null;
    }
  }

  Future<Map<String, dynamic>?> findUserByEmail(String email) async {
    final db = await database;
    final results = await db.query('users', where: 'email = ?', whereArgs: [email.toLowerCase().trim()]);
    return results.firstOrNull;
  }

  Future<Map<String, dynamic>?> findUserByGoogleId(String googleId) async {
    final db = await database;
    final results = await db.query('users', where: 'google_id = ?', whereArgs: [googleId]);
    return results.firstOrNull;
  }

  Future<Map<String, dynamic>?> authenticateUser(String email, String password) async {
    final user = await findUserByEmail(email);
    if (user == null) return null;
    if (user['password_hash'] == null) return null;
    if (user['password_hash'] != _hashPassword(password)) return null;
    return user;
  }

  Future<String> createSession(int userId) async {
    final db = await database;
    final token = _hashPassword('${userId}_${DateTime.now().millisecondsSinceEpoch}');
    await db.insert('sessions', {
      'user_id': userId,
      'token': token,
      'logged_in_at': DateTime.now().millisecondsSinceEpoch,
    });
    return token;
  }

  Future<Map<String, dynamic>?> getActiveSession() async {
    final db = await database;
    final sessions = await db.rawQuery('''
      SELECT s.*, u.email, u.name, u.auth_provider, u.google_id
      FROM sessions s
      INNER JOIN users u ON u.id = s.user_id
      ORDER BY s.logged_in_at DESC
      LIMIT 1
    ''');
    if (sessions.isEmpty) return null;
    final s = sessions.first;
    final sessionAge = DateTime.now().millisecondsSinceEpoch - (s['logged_in_at'] as int);
    if (sessionAge > 30 * 24 * 60 * 60 * 1000) {
      await db.delete('sessions', where: 'id = ?', whereArgs: [s['id']]);
      return null;
    }
    return s;
  }

  Future<void> clearSession() async {
    final db = await database;
    await db.delete('sessions');
  }

  Future<void> updateUserName(int userId, String name) async {
    final db = await database;
    await db.update('users', {'name': name}, where: 'id = ?', whereArgs: [userId]);
  }

  Future<List<FoodLog>> getAllFoodLogs() async {
    final db = await database;
    final maps = await db.query('food_logs', orderBy: 'timestamp DESC');
    return maps.map((m) => FoodLog.fromMap(m)).toList();
  }

  Future<int> insertFoodLog(FoodLog foodLog) async {
    final db = await database;
    return await db.insert('food_logs', foodLog.toMap());
  }

  Future<int> deleteFoodLogById(int id) async {
    final db = await database;
    return await db.delete('food_logs', where: 'id = ?', whereArgs: [id]);
  }

  Future<int?> getWaterGlassesForDay(int startOfDay) async {
    final db = await database;
    final result = await db.rawQuery(
      'SELECT SUM(glasses) as total FROM water_logs WHERE timestamp >= ?',
      [startOfDay],
    );
    return result.first['total'] as int?;
  }

  Future<int> addWater(WaterLog waterLog) async {
    final db = await database;
    return await db.insert('water_logs', waterLog.toMap());
  }

  Future<void> removeLastWater() async {
    final db = await database;
    final startOfDay = DateTime(DateTime.now().year, DateTime.now().month, DateTime.now().day).millisecondsSinceEpoch;
    final result = await db.rawQuery(
      'SELECT id FROM water_logs WHERE timestamp >= ? ORDER BY id DESC LIMIT 1',
      [startOfDay],
    );
    if (result.isNotEmpty) {
      await db.delete('water_logs', where: 'id = ?', whereArgs: [result.first['id']]);
    }
  }

  Future<void> close() async {
    final db = await database;
    db.close();
    _database = null;
  }
}
