import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import '../database/database_helper.dart';

class AuthProvider extends ChangeNotifier {
  final DatabaseHelper _db = DatabaseHelper.instance;

  bool _isLoading = false;
  bool _isLoggedIn = false;
  int? _userId;
  String _userName = '';
  String _userEmail = '';

  bool get isLoading => _isLoading;
  bool get isLoggedIn => _isLoggedIn;
  int? get userId => _userId;
  String get userName => _userName;
  String get userEmail => _userEmail;

  Future<void> checkSession() async {
    _isLoading = true;
    notifyListeners();

    final session = await _db.getActiveSession();
    if (session != null) {
      _isLoggedIn = true;
      _userId = session['user_id'] as int;
      _userName = session['name'] as String;
      _userEmail = session['email'] as String;
    }

    _isLoading = false;
    notifyListeners();
  }

  Future<String?> register(String name, String email, String password) async {
    if (name.trim().isEmpty) return 'Ingresa tu nombre';
    if (email.trim().isEmpty) return 'Ingresa tu correo electrónico';
    if (!email.contains('@') || !email.contains('.'))
      return 'Correo electrónico inválido';
    if (password.length < 6)
      return 'La contraseña debe tener al menos 6 caracteres';

    _isLoading = true;
    notifyListeners();

    final existing = await _db.findUserByEmail(email);
    if (existing != null) {
      _isLoading = false;
      notifyListeners();
      return 'Este correo ya está registrado';
    }

    final user = await _db.createUser(email, password, name.trim());
    if (user == null) {
      _isLoading = false;
      notifyListeners();
      return 'Error al crear la cuenta';
    }

    _userId = user['id'] as int;
    _userName = user['name'] as String;
    _userEmail = user['email'] as String;
    await _db.createSession(_userId!);
    _isLoggedIn = true;
    _isLoading = false;
    notifyListeners();
    return null;
  }

  Future<String?> login(String email, String password) async {
    if (email.trim().isEmpty) return 'Ingresa tu correo electrónico';
    if (password.isEmpty) return 'Ingresa tu contraseña';

    _isLoading = true;
    notifyListeners();

    final user = await _db.authenticateUser(email, password);
    if (user == null) {
      _isLoading = false;
      notifyListeners();
      return 'Correo o contraseña incorrectos';
    }

    _userId = user['id'] as int;
    _userName = user['name'] as String;
    _userEmail = user['email'] as String;
    await _db.createSession(_userId!);
    _isLoggedIn = true;
    _isLoading = false;
    notifyListeners();
    return null;
  }

  Future<String?> signInWithGoogle() async {
    try {
      _isLoading = true;
      notifyListeners();

      final GoogleSignIn googleSignIn = GoogleSignIn();
      final GoogleSignInAccount? account = await googleSignIn.signIn();

      if (account == null) {
        _isLoading = false;
        notifyListeners();
        return 'Inicio de sesión cancelado';
      }

      final String email = account.email;
      final String name = account.displayName ?? email.split('@').first;
      final String googleId = account.id;

      Map<String, dynamic>? user = await _db.findUserByGoogleId(googleId);
      user ??= await _db.findUserByEmail(email);

      user ??= await _db.createUser(
        email,
        '',
        name,
        authProvider: 'google',
        googleId: googleId,
      );

      if (user == null) {
        _isLoading = false;
        notifyListeners();
        return 'Error al iniciar sesión con Google';
      }

      _userId = user['id'] as int;
      _userName = user['name'] as String;
      _userEmail = user['email'] as String;
      await _db.createSession(_userId!);
      _isLoggedIn = true;
      _isLoading = false;
      notifyListeners();
      return null;
    } catch (e) {
      _isLoading = false;
      notifyListeners();
      return 'Error al conectar con Google. Verifica tu configuración.';
    }
  }

  Future<void> logout() async {
    try {
      await GoogleSignIn().signOut();
    } catch (_) {}
    await _db.clearSession();
    _isLoggedIn = false;
    _userId = null;
    _userName = '';
    _userEmail = '';
    notifyListeners();
  }

  void updateName(String name) {
    _userName = name;
    if (_userId != null) {
      _db.updateUserName(_userId!, name);
    }
    notifyListeners();
  }
}
