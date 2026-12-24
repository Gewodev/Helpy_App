import 'dart:convert';
import 'package:flutter/foundation.dart';
import '../database/database_helper.dart';
import '../services/supabase_service.dart';

class AuthProvider extends ChangeNotifier {
  static const googleClientId = '';
  final DatabaseHelper _db;
  final SupabaseService _supabase;

  AuthProvider({DatabaseHelper? db, SupabaseService? supabase})
    : _db = db ?? DatabaseHelper.instance,
      _supabase = supabase ?? SupabaseService.instance;

  bool _disposed = false;
  bool _isBusy = false;
  bool _isLoggedIn = false;
  int? _userId;
  String _userName = '';
  String _userEmail = '';
  DateTime? _memberSince;
  SupabaseSession? _supabaseSession;
  String? _cloudNotice;

  /// True while a login/register action is running (buttons only).
  bool get isBusy => _isBusy;
  bool get isLoggedIn => _isLoggedIn;
  int? get userId => _userId;
  String get userName => _userName;
  String get userEmail => _userEmail;
  DateTime? get memberSince => _memberSince;
  SupabaseSession? get supabaseSession => _supabaseSession;
  String? get cloudNotice => _cloudNotice;
  bool get isCloudConnected => _supabaseSession != null;

  static final _emailRe = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]{2,}$');

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  void _setBusy(bool v) {
    _isBusy = v;
    _notify();
  }

  void _applyUser(Map<String, Object?> user, {int? id}) {
    _userId = id ?? user['id'] as int;
    _userName = user['name'] as String;
    _userEmail = user['email'] as String;
    final created = user['created_at'] as int?;
    _memberSince = created == null
        ? null
        : DateTime.fromMillisecondsSinceEpoch(created);
    _isLoggedIn = true;
  }

  String _supaSessionKey(int userId) => 'user_${userId}_supa_session';

  Future<SupabaseSession?> _loadStoredSupabaseSession(int userId) async {
    try {
      final raw = await _db.getAppSetting(_supaSessionKey(userId));
      if (raw == null || raw.isEmpty) return null;
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return null;
      final parsed = SupabaseSession.fromJson(
        Map<String, dynamic>.from(decoded),
      );
      if (parsed.accessToken.isEmpty || parsed.userId.isEmpty) return null;
      return parsed;
    } catch (_) {
      return null;
    }
  }

  Future<void> _saveStoredSupabaseSession(
    int userId,
    SupabaseSession? session,
  ) async {
    try {
      await _db.setAppSetting(
        _supaSessionKey(userId),
        session == null ? '' : jsonEncode(session.toJson()),
      );
    } catch (_) {}
  }

  Future<void> checkSession() async {
    try {
      final session = await _db.getActiveSession();
      if (!_disposed && session != null) {
        final uid = session['user_id'] as int;
        _applyUser(session, id: uid);
        var supa = await _loadStoredSupabaseSession(uid);
        if (supa != null && supa.isExpired) {
          supa = await _supabase.refreshSession(supa);
          await _saveStoredSupabaseSession(uid, supa);
        }
        if (!_disposed && _userId == uid) {
          _supabaseSession = supa;
        }
      }
    } catch (e) {
      debugPrint('checkSession: $e');
    }
    _notify();
  }

  Future<String?> register(String name, String email, String password) async {
    if (_isBusy) return 'Hay una operación en curso. Espera un momento.';
    name = name.trim();
    email = email.trim();
    if (name.isEmpty) return 'Ingresa tu nombre';
    if (!_emailRe.hasMatch(email)) return 'Correo electrónico inválido';
    if (password.length < 6) {
      return 'La contraseña debe tener al menos 6 caracteres';
    }

    _setBusy(true);
    try {
      if (await _db.findUserByEmail(email) != null) {
        return 'Este correo ya está registrado';
      }
      final user = await _db.createUser(email, password, name);
      if (user == null) return 'Error al crear la cuenta';
      final uid = user['id'] as int;
      await _db.createSession(uid);

      final cloud = await _supabase.signUpWithEmail(
        email: email,
        password: password,
        name: name,
      );
      if (!_disposed) {
        _applyUser(user);
        _supabaseSession = cloud.session;
        _cloudNotice = cloud.session != null
            ? null
            : (cloud.emailConfirmationRequired
                  ? 'Cuenta local creada. Confirma tu correo para activar el respaldo privado.'
                  : cloud.errorMessage);
      }
      if (cloud.session != null) {
        await _saveStoredSupabaseSession(uid, cloud.session);
      }
      return null;
    } catch (e) {
      debugPrint('register: $e');
      return 'Error inesperado al crear la cuenta';
    } finally {
      _setBusy(false);
    }
  }

  Future<String?> login(String email, String password) async {
    if (_isBusy) return 'Hay una operación en curso. Espera un momento.';
    final cleanEmail = email.trim();
    if (cleanEmail.isEmpty) return 'Ingresa tu correo electrónico';
    if (password.isEmpty) return 'Ingresa tu contraseña';

    _setBusy(true);
    try {
      var user = await _db.authenticateUser(cleanEmail, password);
      final cloud = await _supabase.signInWithEmail(
        email: cleanEmail,
        password: password,
      );
      if (user == null && cloud.session != null) {
        // Re-create local offline mirror when logging into an existing cloud account on a new device.
        final existing = await _db.findUserByEmail(cleanEmail);
        if (existing == null) {
          user = await _db.createUser(
            cleanEmail,
            password,
            cleanEmail.split('@').first,
          );
        }
      }
      if (user == null) {
        return cloud.errorMessage ?? 'Correo o contraseña incorrectos';
      }
      final uid = user['id'] as int;
      await _db.createSession(uid);
      final effectiveCloud =
          cloud.session ?? await _loadStoredSupabaseSession(uid);
      if (cloud.session != null) {
        await _saveStoredSupabaseSession(uid, cloud.session);
      }
      if (!_disposed) {
        _applyUser(user);
        _supabaseSession = effectiveCloud;
        _cloudNotice = effectiveCloud != null ? null : cloud.errorMessage;
      }
      return null;
    } catch (e) {
      debugPrint('login: $e');
      return 'Error inesperado al iniciar sesión';
    } finally {
      _setBusy(false);
    }
  }

  Future<void> logout() async {
    if (_isBusy) return;
    _setBusy(true);
    try {
      final token = _supabaseSession?.accessToken;
      if (token != null && token.isNotEmpty) {
        await _supabase.signOut(token);
      }
      await _db.clearSession();
      if (_disposed) return;
      _isLoggedIn = false;
      _userId = null;
      _userName = '';
      _userEmail = '';
      _memberSince = null;
      _supabaseSession = null;
      _cloudNotice = null;
    } finally {
      _setBusy(false);
    }
  }

  Future<void> updateName(String name) async {
    name = name.trim();
    final userId = _userId;
    if (name.isEmpty || userId == null) return;
    await _db.updateUserName(userId, name);
    if (!_disposed && _userId == userId) {
      _userName = name;
      _notify();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
