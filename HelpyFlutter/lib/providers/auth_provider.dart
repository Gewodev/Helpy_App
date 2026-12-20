import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../database/database_helper.dart';
import '../services/cloud_backup.dart';

class AuthProvider extends ChangeNotifier {
  final DatabaseHelper _db;
  final SupabaseClient? cloud;

  AuthProvider({DatabaseHelper? db, this.cloud})
    : _db = db ?? DatabaseHelper.instance;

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
  bool get cloudEnabled => cloud != null;
  String? get cloudUserId => _cloudUserId;
  String? _cloudUserId;

  CloudBackup? get backup {
    final client = cloud;
    final local = _userId;
    final owner = _cloudUserId;
    if (client == null || local == null || owner == null) return null;
    return CloudBackup(client, local, owner);
  }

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
    _cloudUserId = user['supabase_id'] as String?;
    final created = user['created_at'] as int?;
    _memberSince = created == null
        ? null
        : DateTime.fromMillisecondsSinceEpoch(created);
    _isLoggedIn = true;
  }

  Future<void> checkSession() async {
    try {
      final client = cloud;
      User? remote = client?.auth.currentUser;
      if (client != null && client.auth.currentSession != null) {
        try {
          final verified = await client.auth.getUser();
          remote = verified.user;
        } on AuthException {
          await client.auth.signOut(scope: SignOutScope.local);
          await _db.clearSession();
          remote = null;
          _notify();
          return;
        } catch (_) {
          // Offline or transient network error: keep cached session.
        }
      }
      final session = await _db.getActiveSession();
      if (remote != null) {
        final error = await _openCloudProfile(remote);
        if (error == null) return;
      }
      if (!_disposed &&
          session != null &&
          session['supabase_id'] == null &&
          remote == null) {
        _applyUser(session, id: session['user_id'] as int);
      } else if (session != null &&
          session['supabase_id'] != null &&
          remote == null) {
        await _db.clearSession();
      }
    } catch (_) {}
    _notify();
  }

  Future<String?> register(String name, String email, String password) async {
    if (_isBusy) return 'Hay una operación en curso. Espera un momento.';
    name = name.trim();
    email = email.trim().toLowerCase();
    if (name.isEmpty) return 'Ingresa tu nombre';
    if (!_emailRe.hasMatch(email)) return 'Correo electrónico inválido';
    if (password.length < 6) {
      return 'La contraseña debe tener al menos 6 caracteres';
    }

    _setBusy(true);
    try {
      final client = cloud;
      if (client != null) {
        final response = await client.auth.signUp(
          email: email,
          password: password,
          data: {'name': name},
        );
        final user = response.user;
        if (user != null && response.session != null) {
          return await _openCloudProfile(user, localPassword: password);
        }
        if (user != null) {
          return null;
        }
        return 'No se pudo completar el registro. Inténtalo de nuevo.';
      }
      if (await _db.findUserByEmail(email) != null) {
        return 'Este correo ya está registrado';
      }
      final user = await _db.createUser(email, password, name);
      if (user == null) return 'Error al crear la cuenta';
      await _db.createSession(user['id'] as int);
      if (!_disposed) _applyUser(user);
      return null;
    } on AuthException catch (error) {
      return switch (error.code) {
        'user_already_exists' =>
          'Este correo ya está registrado. Inicia sesión.',
        'weak_password' => 'La contraseña debe tener al menos 6 caracteres.',
        'invalid_credentials' => 'Correo o contraseña incorrectos.',
        _ => 'No se pudo crear la cuenta. Inténtalo de nuevo.',
      };
    } catch (_) {
      return 'No se pudo crear la cuenta. Comprueba la conexión e inténtalo de nuevo.';
    } finally {
      _setBusy(false);
    }
  }

  Future<String?> login(
    String email,
    String password, {
    bool localOnly = false,
  }) async {
    if (_isBusy) return 'Hay una operación en curso. Espera un momento.';
    if (email.trim().isEmpty) return 'Ingresa tu correo electrónico';
    if (password.isEmpty) return 'Ingresa tu contraseña';

    _setBusy(true);
    try {
      final client = cloud;
      if (client != null && !localOnly) {
        final response = await client.auth.signInWithPassword(
          email: email.trim().toLowerCase(),
          password: password,
        );
        final user = response.user;
        if (user == null) return 'No se pudo iniciar sesión.';
        return await _openCloudProfile(user, localPassword: password);
      }
      final user = await _db.authenticateUser(email, password);
      if (user == null) return 'Correo o contraseña incorrectos';
      if (cloud?.auth.currentSession != null) {
        await cloud!.auth.signOut(scope: SignOutScope.local);
      }
      await _db.createSession(user['id'] as int);
      if (!_disposed) _applyUser(user);
      return null;
    } on AuthException catch (error) {
      return switch (error.code) {
        'invalid_credentials' => 'Correo o contraseña incorrectos.',
        'email_not_confirmed' =>
          'Confirma tu correo o vuelve a intentarlo en unos segundos.',
        _ => 'No se pudo iniciar sesión. Inténtalo de nuevo.',
      };
    } catch (_) {
      return 'No se pudo iniciar sesión. Comprueba la conexión.';
    } finally {
      _setBusy(false);
    }
  }

  Future<String?> _openCloudProfile(User user, {String? localPassword}) async {
    final email = user.email?.trim().toLowerCase();
    if (email == null) {
      return 'No se pudo leer el correo de tu cuenta.';
    }
    final local = localPassword == null
        ? null
        : await _db.authenticateUser(email, localPassword);
    final name = user.userMetadata?['name'];
    final profile = await _db.openCloudUser(
      cloudId: user.id,
      email: email,
      name: name is String && name.trim().isNotEmpty
          ? name.trim()
          : email.split('@').first,
      verifiedLocalId: local?['id'] as int?,
    );
    if (profile == null) {
      await cloud?.auth.signOut(scope: SignOutScope.local);
      return 'Este dispositivo tiene un perfil local con ese correo. Usa la contraseña original para vincularlo.';
    }
    await _db.createSession(profile['id'] as int);
    if (!_disposed) {
      _applyUser(profile);
      _notify();
    }
    return null;
  }

  Future<String?> sendEmailCode(String email, {required bool recovery}) async {
    final client = cloud;
    email = email.trim().toLowerCase();
    if (client == null || !_emailRe.hasMatch(email)) {
      return 'Ingresa un correo válido.';
    }
    try {
      if (recovery) {
        await client.auth.resetPasswordForEmail(email);
      } else {
        await client.auth.resend(type: OtpType.signup, email: email);
      }
      return null;
    } on AuthException catch (error) {
      if (recovery && error.code == 'user_not_found') return null;
      return 'No se pudo enviar el código. Espera un momento e inténtalo de nuevo.';
    } catch (_) {
      return 'Comprueba tu conexión e inténtalo de nuevo.';
    }
  }

  Future<String?> verifyEmailCode({
    required String email,
    required String code,
    required bool recovery,
    String? password,
  }) async {
    final client = cloud;
    if (client == null || !RegExp(r'^\d{6}$').hasMatch(code.trim())) {
      return 'Ingresa el código de seis dígitos.';
    }
    if (recovery && (password == null || password.length < 6)) {
      return 'Usa una contraseña de al menos seis caracteres.';
    }
    try {
      final response = await client.auth.verifyOTP(
        email: email.trim().toLowerCase(),
        token: code.trim(),
        type: recovery ? OtpType.recovery : OtpType.signup,
      );
      if (recovery) {
        try {
          await client.auth.updateUser(UserAttributes(password: password));
        } finally {
          await client.auth.signOut(scope: SignOutScope.local);
        }
        return null;
      }
      final user = response.user;
      if (user == null) return 'No se pudo confirmar el correo.';
      return await _openCloudProfile(user, localPassword: password);
    } on AuthException catch (error) {
      return error.code == 'otp_expired'
          ? 'El código venció o es incorrecto. Solicita otro.'
          : 'No se pudo completar la verificación. Inténtalo de nuevo.';
    } catch (_) {
      return 'Comprueba tu conexión e inténtalo de nuevo.';
    }
  }

  Future<void> logout() async {
    if (_isBusy) return;
    _setBusy(true);
    try {
      try {
        await cloud?.auth.signOut(scope: SignOutScope.local);
      } catch (_) {}
      await _db.clearSession();
      if (_disposed) return;
      _isLoggedIn = false;
      _userId = null;
      _userName = '';
      _userEmail = '';
      _cloudUserId = null;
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
