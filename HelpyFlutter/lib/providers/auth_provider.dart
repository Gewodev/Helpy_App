import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import '../database/database_helper.dart';

class AuthProvider extends ChangeNotifier {
  static const googleClientId = String.fromEnvironment(
    'HELPY_GOOGLE_CLIENT_ID',
  );
  final DatabaseHelper _db;

  AuthProvider({DatabaseHelper? db}) : _db = db ?? DatabaseHelper.instance;

  bool _disposed = false;
  bool _isBusy = false;
  bool _isLoggedIn = false;
  int? _userId;
  String _userName = '';
  String _userEmail = '';
  DateTime? _memberSince;

  /// True while a login/register/google action is running (buttons only).
  bool get isBusy => _isBusy;
  bool get isLoggedIn => _isLoggedIn;
  int? get userId => _userId;
  String get userName => _userName;
  String get userEmail => _userEmail;
  DateTime? get memberSince => _memberSince;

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

  Future<void> checkSession() async {
    try {
      final session = await _db.getActiveSession();
      if (!_disposed && session != null) {
        _applyUser(session, id: session['user_id'] as int);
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
      await _db.createSession(user['id'] as int);
      if (!_disposed) _applyUser(user);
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
    if (email.trim().isEmpty) return 'Ingresa tu correo electrónico';
    if (password.isEmpty) return 'Ingresa tu contraseña';

    _setBusy(true);
    try {
      final user = await _db.authenticateUser(email, password);
      if (user == null) return 'Correo o contraseña incorrectos';
      await _db.createSession(user['id'] as int);
      if (!_disposed) _applyUser(user);
      return null;
    } catch (e) {
      debugPrint('login: $e');
      return 'Error inesperado al iniciar sesión';
    } finally {
      _setBusy(false);
    }
  }

  Future<String?> signInWithGoogle() async {
    if (_isBusy) return 'Hay una operación en curso. Espera un momento.';
    if (googleClientId.isEmpty) return 'Google Sign-In no está configurado.';
    _setBusy(true);
    try {
      final account = await GoogleSignIn(
        scopes: const ['email'],
        serverClientId: googleClientId,
      ).signIn();
      if (account == null) return 'Inicio de sesión cancelado';

      final email = account.email;
      final name = account.displayName ?? email.split('@').first;

      var user = await _db.findUserByGoogleId(account.id);
      if (user == null) {
        user = await _db.findUserByEmail(email);
        if (user != null) {
          return 'Ya existe un perfil local con este correo. Usa su contraseña.';
        }
      }
      user ??= await _db.createUser(
        email,
        '',
        name,
        authProvider: 'google',
        googleId: account.id,
      );
      if (user == null) return 'Error al iniciar sesión con Google';

      await _db.createSession(user['id'] as int);
      if (!_disposed) _applyUser(user);
      return null;
    } catch (e) {
      debugPrint('Google sign-in: $e');
      // Code 10 = DEVELOPER_ERROR: SHA-1 / package not registered in Google Cloud.
      return e.toString().contains('10:')
          ? 'Google Sign-In no está configurado (SHA-1 del proyecto).'
          : 'No se pudo conectar con Google.';
    } finally {
      _setBusy(false);
    }
  }

  Future<void> logout() async {
    if (_isBusy) return;
    _setBusy(true);
    try {
      try {
        if (googleClientId.isNotEmpty) {
          await GoogleSignIn(serverClientId: googleClientId).signOut();
        }
      } catch (_) {}
      await _db.clearSession();
      if (_disposed) return;
      _isLoggedIn = false;
      _userId = null;
      _userName = '';
      _userEmail = '';
      _memberSince = null;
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
