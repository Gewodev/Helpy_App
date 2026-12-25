import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../database/database_helper.dart';
import '../services/cloud_backup.dart';
import '../services/connectivity_service.dart';

enum AuthCodeFlow { signup, recovery, magicLink }

class AuthProvider extends ChangeNotifier {
  final DatabaseHelper _db;
  final SupabaseClient? cloud;

  static const webAuthRedirectUrl =
      'https://gewodev.github.io/Helpy_App/auth-confirmed.html';
  static const nativeAuthRedirectUrl = 'helpy://auth-callback';

  static String get authRedirectUrl =>
      kIsWeb ? webAuthRedirectUrl : nativeAuthRedirectUrl;

  StreamSubscription<AuthState>? _authSub;
  bool _openingCloudProfile = false;

  AuthProvider({DatabaseHelper? db, this.cloud})
    : _db = db ?? DatabaseHelper.instance {
    final client = cloud;
    if (client != null) {
      _authSub = client.auth.onAuthStateChange.listen((data) {
        final event = data.event;
        final user = data.session?.user;
        if (user == null) return;
        if (event == AuthChangeEvent.signedIn ||
            event == AuthChangeEvent.tokenRefreshed ||
            event == AuthChangeEvent.userUpdated) {
          if (_cloudUserId == user.id && _isLoggedIn && !_isOfflineSession) {
            return;
          }
          unawaited(_handleAutoAuthUser(user));
        }
      });
    }
  }

  Future<void> _handleAutoAuthUser(User user) async {
    if (_disposed || _openingCloudProfile) return;
    _openingCloudProfile = true;
    try {
      final err = await _openCloudProfile(user);
      if (err == null && !_disposed) {
        _needsEmailConfirmation = false;
        _pendingConfirmationEmail = null;
        _notify();
      }
    } catch (_) {
    } finally {
      _openingCloudProfile = false;
    }
  }

  /// Checks whether the user already confirmed their email via link in Gmail
  /// without asking them to type the 6-digit code manually.
  Future<bool> checkEmailConfirmedSilently({
    required String email,
    String? password,
  }) async {
    final client = cloud;
    if (client == null || _disposed) return _isLoggedIn;
    if (_isLoggedIn && !_isOfflineSession) return true;
    final cleanEmail = email.trim().toLowerCase();
    try {
      final current = client.auth.currentUser;
      if (current != null &&
          (current.email?.trim().toLowerCase() == cleanEmail ||
              cleanEmail.isEmpty)) {
        final err = await _openCloudProfile(current, localPassword: password);
        if (err == null) {
          ConnectivityService.instance.markOnline();
          return true;
        }
      }
      if (password != null &&
          password.isNotEmpty &&
          _emailRe.hasMatch(cleanEmail)) {
        final res = await client.auth
            .signInWithPassword(email: cleanEmail, password: password)
            .timeout(const Duration(seconds: 6));
        final user = res.user;
        if (user != null) {
          final err = await _openCloudProfile(user, localPassword: password);
          if (err == null) {
            ConnectivityService.instance.markOnline();
            return true;
          }
        }
      }
    } catch (_) {
      // Still awaiting confirmation or offline; keep code screen ready.
    }
    return false;
  }

  bool _disposed = false;
  bool _isBusy = false;
  bool _isLoggedIn = false;
  bool _isOfflineSession = false;
  bool _needsEmailConfirmation = false;
  String? _pendingConfirmationEmail;
  int? _userId;
  String _userName = '';
  String _userEmail = '';
  DateTime? _memberSince;

  /// True while a login/register/google action is running (buttons only).
  bool get isBusy => _isBusy;
  bool get isLoggedIn => _isLoggedIn;
  bool get isOfflineSession => _isOfflineSession;
  bool get needsEmailConfirmation => _needsEmailConfirmation;
  String? get pendingConfirmationEmail => _pendingConfirmationEmail;
  bool get cloudEnabled => cloud != null;
  String? get cloudUserId => _cloudUserId;
  String? _cloudUserId;

  CloudBackup? get backup {
    final client = cloud;
    final local = _userId;
    final owner = _cloudUserId;
    if (client == null || local == null || owner == null) return null;
    return CloudBackup(client, local, owner, db: _db);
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

  void clearConfirmationPrompt() {
    _needsEmailConfirmation = false;
    _pendingConfirmationEmail = null;
    _notify();
  }

  void _applyUser(Map<String, Object?> user, {int? id, bool offline = false}) {
    _userId = id ?? user['id'] as int;
    _userName = user['name'] as String;
    _userEmail = user['email'] as String;
    _cloudUserId = user['supabase_id'] as String?;
    final created = user['created_at'] as int?;
    _memberSince = created == null
        ? null
        : DateTime.fromMillisecondsSinceEpoch(created);
    _isOfflineSession = offline;
    _isLoggedIn = true;
    _needsEmailConfirmation = false;
  }

  bool _isExplicitRevocation(AuthException error) {
    if (error is AuthRetryableFetchException) return false;
    final code = (error.code ?? '').toLowerCase();
    final status = error.statusCode ?? '';
    const explicitRevokedCodes = {'user_not_found', 'user_banned'};
    return (status == '401' || status == '403') &&
        explicitRevokedCodes.contains(code);
  }

  /// Offline-first session restore: opens the persisted SQLite session
  /// immediately without blocking on the network, then refreshes/validates
  /// with Supabase only when online. Never logs users out on network, reboot,
  /// offline-to-online transitions, or expired JWT errors.
  Future<void> checkSession() async {
    Map<String, Object?>? session;
    try {
      session = await _db.getActiveSession();
      if (session != null && !_disposed) {
        final hasCloudId = session['supabase_id'] != null;
        _applyUser(session, id: session['user_id'] as int, offline: hasCloudId);
        _notify();
      }
    } catch (_) {}

    final client = cloud;
    if (client == null) return;

    User? remote = client.auth.currentUser;
    if (client.auth.currentSession != null) {
      try {
        if (client.auth.currentSession?.isExpired == true) {
          await client.auth.refreshSession().timeout(
            const Duration(seconds: 5),
          );
        }
        final verified = await client.auth.getUser().timeout(
          const Duration(seconds: 5),
        );
        remote = verified.user;
        ConnectivityService.instance.markOnline();
      } on AuthRetryableFetchException {
        ConnectivityService.instance.markOffline();
        return;
      } on AuthException catch (error) {
        if (_isExplicitRevocation(error)) {
          try {
            await client.auth.signOut(scope: SignOutScope.local);
          } catch (_) {}
          try {
            await _db.clearSession();
          } catch (_) {}
          if (!_disposed) {
            _isLoggedIn = false;
            _isOfflineSession = false;
            _userId = null;
            _userName = '';
            _userEmail = '';
            _cloudUserId = null;
            _memberSince = null;
            _notify();
          }
        }
        return;
      } catch (error) {
        if (ConnectivityService.isNetworkError(error)) {
          ConnectivityService.instance.markOffline();
        }
        // Keep local SQLite session intact on any transient failure.
        return;
      }
    }

    if (remote != null) {
      try {
        await _openCloudProfile(remote);
      } catch (_) {}
    } else if (session != null && session['supabase_id'] != null) {
      // Keep local cloud-linked session active offline rather than logging out.
      if (!_disposed && !_isLoggedIn) {
        _applyUser(session, id: session['user_id'] as int, offline: true);
        _notify();
      }
    }
  }

  /// Silently re-validates/refreshes the cloud token on resume or reconnect
  /// without ever disconnecting the active local session on failure.
  Future<void> refreshCloudSilently() async {
    final client = cloud;
    if (!_isLoggedIn || !_isOfflineSession || client == null || _disposed) {
      return;
    }
    try {
      if (client.auth.currentSession == null) return;
      if (client.auth.currentSession?.isExpired == true) {
        await client.auth.refreshSession().timeout(const Duration(seconds: 5));
      }
      final verified = await client.auth.getUser().timeout(
        const Duration(seconds: 5),
      );
      if (verified.user != null && !_disposed) {
        _isOfflineSession = false;
        ConnectivityService.instance.markOnline();
        _notify();
      }
    } catch (_) {
      // Stay seamlessly logged in locally.
    }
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
    _needsEmailConfirmation = false;
    _pendingConfirmationEmail = null;
    try {
      final client = cloud;
      if (client != null) {
        final response = await client.auth.signUp(
          email: email,
          password: password,
          emailRedirectTo: authRedirectUrl,
          data: {'name': name},
        );
        ConnectivityService.instance.markOnline();
        final user = response.user;
        if (user != null && response.session != null) {
          return await _openCloudProfile(user, localPassword: password);
        }
        if (user != null) {
          _pendingConfirmationEmail = email;
          _needsEmailConfirmation = true;
          _notify();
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
        'over_email_send_rate_limit' =>
          'Demasiados intentos recientes. Espera unos segundos e inténtalo de nuevo.',
        'email_address_invalid' => 'El correo electrónico no es válido.',
        'signup_disabled' => 'El registro no está disponible temporalmente.',
        _ => 'No se pudo crear la cuenta. Inténtalo de nuevo.',
      };
    } catch (error) {
      if (ConnectivityService.isNetworkError(error)) {
        ConnectivityService.instance.markOffline();
      }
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
    final cleanEmail = email.trim().toLowerCase();
    if (cleanEmail.isEmpty) return 'Ingresa tu correo electrónico';
    if (password.isEmpty) return 'Ingresa tu contraseña';

    _setBusy(true);
    _needsEmailConfirmation = false;
    try {
      final client = cloud;
      if (client != null && !localOnly) {
        try {
          final response = await client.auth.signInWithPassword(
            email: cleanEmail,
            password: password,
          );
          ConnectivityService.instance.markOnline();
          final user = response.user;
          if (user == null) return 'No se pudo iniciar sesión.';
          _pendingConfirmationEmail = null;
          return await _openCloudProfile(user, localPassword: password);
        } on AuthRetryableFetchException {
          ConnectivityService.instance.markOffline();
          final localUser = await _db.authenticateUser(cleanEmail, password);
          if (localUser != null) {
            await _db.createSession(localUser['id'] as int);
            if (!_disposed) _applyUser(localUser, offline: true);
            return null;
          }
          return 'Sin conexión a internet. Conéctate para iniciar sesión por primera vez en este dispositivo.';
        } on AuthException catch (error) {
          if (error.code == 'email_not_confirmed') {
            _needsEmailConfirmation = true;
            _pendingConfirmationEmail = cleanEmail;
            _notify();
            return 'Tu correo está registrado, pero aún no ha sido confirmado. Revisa tu bandeja o pulsa «Reenviar correo».';
          }
          return switch (error.code) {
            'invalid_credentials' => 'Correo o contraseña incorrectos.',
            _ => 'No se pudo iniciar sesión. Inténtalo de nuevo.',
          };
        } catch (error) {
          if (ConnectivityService.isNetworkError(error)) {
            ConnectivityService.instance.markOffline();
            final localUser = await _db.authenticateUser(cleanEmail, password);
            if (localUser != null) {
              await _db.createSession(localUser['id'] as int);
              if (!_disposed) _applyUser(localUser, offline: true);
              return null;
            }
          }
          return 'No se pudo iniciar sesión. Comprueba la conexión.';
        }
      }
      final user = await _db.authenticateUser(cleanEmail, password);
      if (user == null) return 'Correo o contraseña incorrectos';
      if (cloud?.auth.currentSession != null) {
        await cloud!.auth.signOut(scope: SignOutScope.local);
      }
      await _db.createSession(user['id'] as int);
      if (!_disposed) _applyUser(user);
      return null;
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
    final profileId = profile['id'] as int;
    if (localPassword != null && localPassword.isNotEmpty) {
      try {
        await _db.updateLocalPasswordHash(profileId, localPassword);
      } catch (_) {}
    }
    await _db.createSession(profileId);
    if (!_disposed) {
      _applyUser(profile, offline: false);
      _notify();
    }
    return null;
  }

  Future<String?> sendEmailCode(
    String email, {
    bool recovery = false,
    AuthCodeFlow? flow,
  }) async {
    final client = cloud;
    final cleanEmail = email.trim().toLowerCase();
    final effectiveFlow =
        flow ?? (recovery ? AuthCodeFlow.recovery : AuthCodeFlow.signup);
    if (client == null || !_emailRe.hasMatch(cleanEmail)) {
      return 'Ingresa un correo válido.';
    }
    try {
      switch (effectiveFlow) {
        case AuthCodeFlow.recovery:
          await client.auth.resetPasswordForEmail(
            cleanEmail,
            redirectTo: authRedirectUrl,
          );
        case AuthCodeFlow.magicLink:
          await client.auth.signInWithOtp(
            email: cleanEmail,
            shouldCreateUser: false,
            emailRedirectTo: authRedirectUrl,
          );
        case AuthCodeFlow.signup:
          await client.auth.resend(
            type: OtpType.signup,
            email: cleanEmail,
            emailRedirectTo: authRedirectUrl,
          );
      }
      ConnectivityService.instance.markOnline();
      return null;
    } on AuthException catch (error) {
      final code = (error.code ?? '').toLowerCase();
      if (effectiveFlow == AuthCodeFlow.recovery && code == 'user_not_found') {
        return null;
      }
      if (effectiveFlow == AuthCodeFlow.magicLink &&
          (code == 'user_not_found' || code == 'otp_disabled')) {
        return 'No encontramos una cuenta con ese correo. Crea una cuenta primero.';
      }
      if (code == 'over_email_send_rate_limit') {
        return 'Espera un minuto antes de solicitar otro correo.';
      }
      return 'No se pudo enviar el correo. Espera un momento e inténtalo de nuevo.';
    } catch (_) {
      return 'Comprueba tu conexión e inténtalo de nuevo.';
    }
  }

  Future<String?> verifyEmailCode({
    required String email,
    required String code,
    bool recovery = false,
    AuthCodeFlow? flow,
    String? password,
  }) async {
    final client = cloud;
    final cleanEmail = email.trim().toLowerCase();
    final cleanCode = code.trim();
    final effectiveFlow =
        flow ?? (recovery ? AuthCodeFlow.recovery : AuthCodeFlow.signup);
    if (client == null || !RegExp(r'^\d{6}$').hasMatch(cleanCode)) {
      return 'Ingresa el código de 6 dígitos.';
    }
    if (effectiveFlow == AuthCodeFlow.recovery &&
        (password == null || password.length < 6)) {
      return 'Usa una contraseña de al menos 6 caracteres.';
    }
    final otpType = switch (effectiveFlow) {
      AuthCodeFlow.recovery => OtpType.recovery,
      AuthCodeFlow.magicLink => OtpType.email,
      AuthCodeFlow.signup => OtpType.signup,
    };
    try {
      final response = await client.auth.verifyOTP(
        email: cleanEmail,
        token: cleanCode,
        type: otpType,
      );
      if (effectiveFlow == AuthCodeFlow.recovery) {
        try {
          await client.auth.updateUser(UserAttributes(password: password));
          final localUser = await _db.findUserByEmail(cleanEmail);
          final localId = localUser?['id'] as int?;
          if (localId != null && password != null && password.isNotEmpty) {
            try {
              await _db.updateLocalPasswordHash(localId, password);
            } catch (_) {}
          }
        } finally {
          await client.auth.signOut(scope: SignOutScope.local);
        }
        return null;
      }
      final user = response.user;
      if (user == null) {
        return effectiveFlow == AuthCodeFlow.magicLink
            ? 'No se pudo iniciar sesión con ese código.'
            : 'No se pudo confirmar el correo.';
      }
      return await _openCloudProfile(user, localPassword: password);
    } on AuthException catch (error) {
      final errCode = (error.code ?? '').toLowerCase();
      return switch (errCode) {
        'otp_expired' ||
        'invalid_otp' => 'El código venció o es incorrecto. Solicita otro.',
        'same_password' => 'Elige una contraseña diferente a la actual.',
        'weak_password' =>
          'Usa una contraseña más segura (mínimo 6 caracteres).',
        _ => 'No se pudo completar la verificación. Inténtalo de nuevo.',
      };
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
      _isOfflineSession = false;
      _needsEmailConfirmation = false;
      _pendingConfirmationEmail = null;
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
    unawaited(_authSub?.cancel());
    super.dispose();
  }
}
