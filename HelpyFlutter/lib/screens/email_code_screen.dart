import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../providers/auth_provider.dart';
import '../theme/app_colors.dart';
import '../widgets/common_widgets.dart';
import 'login_screen.dart';

class EmailCodeScreen extends StatefulWidget {
  const EmailCodeScreen({
    super.key,
    required this.email,
    this.recovery = false,
    this.flow,
    this.localPassword,
  });

  final String email;
  final bool recovery;
  final AuthCodeFlow? flow;
  final String? localPassword;

  @override
  State<EmailCodeScreen> createState() => _EmailCodeScreenState();
}

class _EmailCodeScreenState extends State<EmailCodeScreen>
    with WidgetsBindingObserver {
  final _code = TextEditingController();
  final _codeFocus = FocusNode();
  final _password = TextEditingController();
  final _confirmPassword = TextEditingController();
  Timer? _timer;
  int _cooldownSeconds = 60;
  bool _obscurePass = true;
  bool _obscureConfirm = true;
  bool _busy = false;
  bool _checkingLink = false;
  String? _error;

  AuthCodeFlow get _flow =>
      widget.flow ??
      (widget.recovery ? AuthCodeFlow.recovery : AuthCodeFlow.signup);

  bool get _isRecovery => _flow == AuthCodeFlow.recovery;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _code.addListener(_onCodeChanged);
    _codeFocus.addListener(() {
      if (mounted) setState(() {});
    });
    _startCooldown();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && !_isRecovery) {
      unawaited(_checkConfirmedLink());
    }
  }

  Future<void> _checkConfirmedLink() async {
    if (_checkingLink || _busy || !mounted) return;
    _checkingLink = true;
    try {
      final confirmed = await context
          .read<AuthProvider>()
          .checkEmailConfirmedSilently(
            email: widget.email,
            password: widget.localPassword,
          );
      if (confirmed && mounted) {
        Navigator.of(context).popUntil((route) => route.isFirst);
      }
    } finally {
      _checkingLink = false;
    }
  }

  void _onCodeChanged() {
    if (!mounted) return;
    if (_code.text.length == 6) {
      HapticFeedback.lightImpact();
      if (!_isRecovery && !_busy) {
        Future.microtask(_submit);
      }
    }
    setState(() {});
  }

  void _startCooldown() {
    _timer?.cancel();
    setState(() => _cooldownSeconds = 60);
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_cooldownSeconds <= 1) {
        timer.cancel();
        setState(() => _cooldownSeconds = 0);
      } else {
        setState(() => _cooldownSeconds -= 1);
      }
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    _code.removeListener(_onCodeChanged);
    _code.dispose();
    _codeFocus.dispose();
    _password.dispose();
    _confirmPassword.dispose();
    super.dispose();
  }

  int _passwordStrength(String value) {
    if (value.isEmpty) return 0;
    var score = 0;
    if (value.length >= 6) score++;
    if (value.length >= 8 &&
        RegExp(r'[A-Z]').hasMatch(value) &&
        RegExp(r'[a-z]').hasMatch(value)) {
      score++;
    }
    if (RegExp(r'\d').hasMatch(value) &&
        (value.length >= 10 || RegExp(r'[^A-Za-z0-9]').hasMatch(value))) {
      score++;
    }
    return score.clamp(1, 3);
  }

  Future<void> _pasteCode() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final raw = data?.text ?? '';
    final match = RegExp(r'\d{6}').firstMatch(raw);
    if (!mounted) return;
    if (match == null) {
      showToast(
        context,
        'No encontramos un código de 6 dígitos en el portapapeles.',
        error: true,
      );
      return;
    }
    final digits = match.group(0)!;
    _code.value = TextEditingValue(
      text: digits,
      selection: TextSelection.collapsed(offset: digits.length),
    );
    HapticFeedback.selectionClick();
    setState(() => _error = null);
  }

  Future<void> _submit() async {
    if (_busy) return;
    FocusScope.of(context).unfocus();
    final digits = _code.text.trim();
    if (!RegExp(r'^\d{6}$').hasMatch(digits)) {
      setState(() => _error = 'Ingresa los 6 dígitos enviados a tu correo.');
      return;
    }
    if (_isRecovery) {
      if (_password.text.length < 6) {
        setState(
          () =>
              _error = 'La nueva contraseña debe tener al menos 6 caracteres.',
        );
        return;
      }
      if (_password.text != _confirmPassword.text) {
        setState(() => _error = 'Las contraseñas no coinciden.');
        return;
      }
    }

    setState(() {
      _busy = true;
      _error = null;
    });
    final error = await context.read<AuthProvider>().verifyEmailCode(
      email: widget.email,
      code: digits,
      flow: _flow,
      password: _isRecovery ? _password.text : widget.localPassword,
    );
    if (!mounted) return;
    if (error != null) {
      setState(() {
        _busy = false;
        _error = error;
      });
      return;
    }
    final navigator = Navigator.of(context);
    navigator.popUntil((route) => route.isFirst);
    if (_isRecovery) {
      navigator.push(
        MaterialPageRoute<void>(builder: (_) => const LoginScreen()),
      );
      showToast(
        navigator.context,
        'Contraseña actualizada. Ya puedes iniciar sesión.',
      );
    } else if (_flow == AuthCodeFlow.magicLink) {
      showToast(navigator.context, 'Sesión iniciada correctamente.');
    }
  }

  Future<void> _resend() async {
    if (_busy || _cooldownSeconds > 0) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    final error = await context.read<AuthProvider>().sendEmailCode(
      widget.email,
      flow: _flow,
    );
    if (!mounted) return;
    setState(() {
      _busy = false;
      _error = error;
    });
    if (error == null) {
      _startCooldown();
      showToast(context, 'Enviamos un nuevo código de 6 dígitos.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = HelpyTokens.of(context);
    final text = Theme.of(context).textTheme;
    final badgeLabel = switch (_flow) {
      AuthCodeFlow.signup => 'Verificación de correo',
      AuthCodeFlow.magicLink => 'Código mágico',
      AuthCodeFlow.recovery => 'Recuperación segura',
    };
    final title = switch (_flow) {
      AuthCodeFlow.signup => 'Confirma tu correo',
      AuthCodeFlow.magicLink => 'Entra con tu código',
      AuthCodeFlow.recovery => 'Crea una nueva clave',
    };
    final subtitle = switch (_flow) {
      AuthCodeFlow.signup =>
        'Escribe el código de 6 dígitos que enviamos para activar tu cuenta.',
      AuthCodeFlow.magicLink =>
        'Introduce el código de un solo uso para iniciar sesión sin contraseña.',
      AuthCodeFlow.recovery =>
        'Ingresa el código de 6 dígitos de tu correo y elige tu nueva contraseña.',
    };
    final ctaLabel = switch (_flow) {
      AuthCodeFlow.signup => 'Confirmar correo',
      AuthCodeFlow.magicLink => 'Iniciar sesión',
      AuthCodeFlow.recovery => 'Actualizar contraseña',
    };
    final strength = _passwordStrength(_password.text);
    final strengthLabel = switch (strength) {
      1 => 'Débil',
      2 => 'Media',
      3 => 'Segura',
      _ => '',
    };
    final strengthColor = switch (strength) {
      1 => c.danger,
      2 => c.warning,
      3 => c.success,
      _ => c.border,
    };
    final mismatch =
        _confirmPassword.text.isNotEmpty &&
        _password.text != _confirmPassword.text;

    return Scaffold(
      appBar: AppBar(centerTitle: true),
      body: SafeArea(
        top: false,
        child: ResponsiveBody(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(22, 8, 22, 28),
            children: [
              const Center(child: LogoMark(size: 50)),
              const SizedBox(height: 12),
              Center(
                child: PillBadge(
                  label: badgeLabel,
                  background: c.tint,
                  foreground: c.accent,
                  borderColor: c.border,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                title,
                textAlign: TextAlign.center,
                style: text.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.4,
                  color: c.ink,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                subtitle,
                textAlign: TextAlign.center,
                style: text.bodyMedium?.copyWith(color: c.inkSoft, height: 1.4),
              ),
              const SizedBox(height: 12),
              Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: c.tint,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: c.border),
                  ),
                  child: Wrap(
                    crossAxisAlignment: WrapCrossAlignment.center,
                    alignment: WrapAlignment.center,
                    spacing: 6,
                    runSpacing: 2,
                    children: [
                      Icon(
                        Icons.mail_outline_rounded,
                        size: 15,
                        color: c.inkSoft,
                      ),
                      Text(
                        widget.email,
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: c.ink,
                        ),
                      ),
                      InkWell(
                        onTap: _busy ? null : () => Navigator.pop(context),
                        child: Text(
                          'Cambiar',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: c.accent,
                            decoration: TextDecoration.underline,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 18),
              BezelCard(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    GestureDetector(
                      onTap: () => _codeFocus.requestFocus(),
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          Opacity(
                            opacity: 0.01,
                            child: SizedBox(
                              height: 54,
                              child: TextField(
                                controller: _code,
                                focusNode: _codeFocus,
                                autofocus: true,
                                keyboardType: TextInputType.number,
                                textInputAction: _isRecovery
                                    ? TextInputAction.next
                                    : TextInputAction.done,
                                autofillHints: const [
                                  AutofillHints.oneTimeCode,
                                ],
                                maxLength: 6,
                                inputFormatters: [
                                  FilteringTextInputFormatter.digitsOnly,
                                ],
                                decoration: const InputDecoration(
                                  counterText: '',
                                  border: InputBorder.none,
                                  labelText: 'Código de 6 dígitos',
                                ),
                                onSubmitted: (_) {
                                  if (!_isRecovery && !_busy) _submit();
                                },
                              ),
                            ),
                          ),
                          IgnorePointer(
                            child: Row(
                              children: [
                                for (var i = 0; i < 6; i++) ...[
                                  if (i > 0) const SizedBox(width: 6),
                                  Expanded(
                                    child: _OtpDigitBox(
                                      digit: i < _code.text.length
                                          ? _code.text[i]
                                          : '',
                                      active:
                                          _codeFocus.hasFocus &&
                                          ((i == _code.text.length) ||
                                              (i == 5 &&
                                                  _code.text.length == 6)),
                                      c: c,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 8,
                      runSpacing: 4,
                      children: [
                        TextButton.icon(
                          onPressed: _busy ? null : _pasteCode,
                          icon: const Icon(
                            Icons.content_paste_rounded,
                            size: 16,
                          ),
                          label: const Text('Pegar código'),
                          style: TextButton.styleFrom(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            minimumSize: Size.zero,
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                        ),
                        Text(
                          'Expira en 10 min',
                          style: TextStyle(fontSize: 11.5, color: c.inkFaint),
                        ),
                      ],
                    ),
                    if (_isRecovery) ...[
                      const SizedBox(height: 14),
                      Divider(color: c.border, height: 1),
                      const SizedBox(height: 14),
                      TextField(
                        controller: _password,
                        obscureText: _obscurePass,
                        textInputAction: TextInputAction.next,
                        autofillHints: const [AutofillHints.newPassword],
                        onChanged: (_) => setState(() {}),
                        decoration: InputDecoration(
                          labelText: 'Nueva contraseña',
                          prefixIcon: const Icon(Icons.lock_outline_rounded),
                          suffixIcon: IconButton(
                            tooltip: _obscurePass
                                ? 'Mostrar contraseña'
                                : 'Ocultar contraseña',
                            icon: Icon(
                              _obscurePass
                                  ? Icons.visibility_off_outlined
                                  : Icons.visibility_outlined,
                              size: 20,
                            ),
                            onPressed: () =>
                                setState(() => _obscurePass = !_obscurePass),
                          ),
                        ),
                      ),
                      if (_password.text.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            for (var i = 1; i <= 3; i++) ...[
                              if (i > 1) const SizedBox(width: 5),
                              Expanded(
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 200),
                                  height: 4,
                                  decoration: BoxDecoration(
                                    color: i <= strength
                                        ? strengthColor
                                        : c.border,
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                ),
                              ),
                            ],
                            const SizedBox(width: 8),
                            Text(
                              strengthLabel,
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                                color: strengthColor,
                              ),
                            ),
                          ],
                        ),
                      ],
                      const SizedBox(height: 12),
                      TextField(
                        controller: _confirmPassword,
                        obscureText: _obscureConfirm,
                        textInputAction: TextInputAction.done,
                        autofillHints: const [AutofillHints.newPassword],
                        onChanged: (_) => setState(() {}),
                        onSubmitted: (_) => _busy ? null : _submit(),
                        decoration: InputDecoration(
                          labelText: 'Confirmar contraseña',
                          prefixIcon: const Icon(Icons.verified_user_outlined),
                          errorText: mismatch
                              ? 'Las contraseñas no coinciden'
                              : null,
                          suffixIcon: IconButton(
                            tooltip: _obscureConfirm
                                ? 'Mostrar contraseña'
                                : 'Ocultar contraseña',
                            icon: Icon(
                              _obscureConfirm
                                  ? Icons.visibility_off_outlined
                                  : Icons.visibility_outlined,
                              size: 20,
                            ),
                            onPressed: () => setState(
                              () => _obscureConfirm = !_obscureConfirm,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (_error case final error?) ...[
                const SizedBox(height: 12),
                Semantics(
                  liveRegion: true,
                  child: AppCard(
                    color: c.dangerFill,
                    borderColor: c.danger.withValues(alpha: 0.4),
                    padding: const EdgeInsets.all(12),
                    child: Text(error, style: TextStyle(color: c.danger)),
                  ),
                ),
              ],
              const SizedBox(height: 18),
              ActionPillButton(
                label: ctaLabel,
                busy: _busy,
                icon: Icons.check_rounded,
                onPressed: _busy ? null : _submit,
              ),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: (_busy || _cooldownSeconds > 0) ? null : _resend,
                icon: const Icon(Icons.refresh_rounded, size: 18),
                label: Text(
                  _cooldownSeconds > 0
                      ? 'Reenviar código en ${_cooldownSeconds}s'
                      : 'Reenviar código',
                ),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(46),
                  shape: const StadiumBorder(),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                _isRecovery
                    ? '¿No ves el correo? Revisa también tu carpeta de Spam o Promociones.'
                    : 'Si confirmaste desde el enlace en tu correo, vuelve aquí y Helpy iniciará tu sesión automáticamente.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 12.5,
                  color: c.inkSoft,
                  height: 1.45,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _OtpDigitBox extends StatelessWidget {
  const _OtpDigitBox({
    required this.digit,
    required this.active,
    required this.c,
  });

  final String digit;
  final bool active;
  final HelpyTokens c;

  @override
  Widget build(BuildContext context) {
    final filled = digit.isNotEmpty;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 140),
      height: 52,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: filled ? c.surface : c.tint,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: active ? c.accent : (filled ? c.inkSoft : c.border),
          width: active ? 2.0 : 1.0,
        ),
      ),
      child: Text(
        digit,
        style: TextStyle(
          fontSize: 22,
          fontWeight: FontWeight.w800,
          color: c.ink,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
    );
  }
}
