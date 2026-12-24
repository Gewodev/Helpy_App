import 'dart:async';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../providers/auth_provider.dart';
import '../theme/app_colors.dart';
import '../widgets/auth_widgets.dart';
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
      AuthCodeFlow.recovery => 'Crea una contraseña nueva',
    };
    final subtitle = switch (_flow) {
      AuthCodeFlow.signup || AuthCodeFlow.magicLink =>
        'Escribe el código de 6 dígitos que enviamos a ${widget.email}.',
      AuthCodeFlow.recovery =>
        'Escribe el código que enviamos a ${widget.email} y elige tu contraseña nueva.',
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

    return AuthPage(
      barTitle: badgeLabel,
      title: title,
      subtitle: subtitle,
      children: [
        GestureDetector(
          onTap: _codeFocus.requestFocus,
          child: Stack(
            alignment: Alignment.center,
            children: [
              // El campo real recibe el teclado y el autocompletado del SMS o
              // correo; las casillas solo lo representan.
              Opacity(
                opacity: 0.01,
                child: SizedBox(
                  height: 58,
                  child: TextField(
                    controller: _code,
                    focusNode: _codeFocus,
                    autofocus: true,
                    keyboardType: TextInputType.number,
                    textInputAction: _isRecovery
                        ? TextInputAction.next
                        : TextInputAction.done,
                    autofillHints: const [AutofillHints.oneTimeCode],
                    maxLength: 6,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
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
              ExcludeSemantics(
                child: IgnorePointer(
                  child: Row(
                    children: [
                      for (var i = 0; i < 6; i++) ...[
                        if (i > 0) const SizedBox(width: 8),
                        Expanded(
                          child: _OtpDigitBox(
                            digit: i < _code.text.length ? _code.text[i] : '',
                            active:
                                _codeFocus.hasFocus &&
                                (i == _code.text.length ||
                                    (i == 5 && _code.text.length == 6)),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            TextButton.icon(
              onPressed: _busy ? null : _pasteCode,
              icon: const Icon(CupertinoIcons.doc_on_clipboard, size: 17),
              label: const Text('Pegar código'),
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 4),
              ),
            ),
            Text('Vence en 10 minutos', style: text.bodySmall),
          ],
        ),
        if (_isRecovery) ...[
          const SizedBox(height: 10),
          GroupedSurface(
            children: [
              AuthField(
                controller: _password,
                label: 'Nueva contraseña',
                password: true,
                autofill: AutofillHints.newPassword,
                onChanged: (_) => setState(() {}),
              ),
              AuthField(
                controller: _confirmPassword,
                label: 'Confirmar contraseña',
                password: true,
                action: TextInputAction.done,
                autofill: AutofillHints.newPassword,
                error: mismatch ? 'Las contraseñas no coinciden' : null,
                onChanged: (_) => setState(() {}),
                onSubmitted: _busy ? null : _submit,
              ),
            ],
          ),
          if (_password.text.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 12, 4, 0),
              child: Row(
                children: [
                  for (var i = 1; i <= 3; i++) ...[
                    if (i > 1) const SizedBox(width: 5),
                    Expanded(
                      child: AnimatedContainer(
                        duration: HelpyMotion.of(context, HelpyMotion.quick),
                        height: 4,
                        decoration: BoxDecoration(
                          color: i <= strength ? strengthColor : c.border,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(width: 10),
                  Text(strengthLabel, style: text.labelMedium),
                ],
              ),
            ),
        ],
        if (_error case final error?) AuthNotice(error),
        const SizedBox(height: 20),
        ActionPillButton(
          label: ctaLabel,
          busy: _busy,
          onPressed: _busy ? null : _submit,
        ),
        const SizedBox(height: 10),
        OutlinedButton(
          onPressed: (_busy || _cooldownSeconds > 0) ? null : _resend,
          child: Text(
            _cooldownSeconds > 0
                ? 'Reenviar código en ${_cooldownSeconds}s'
                : 'Reenviar código',
          ),
        ),
        const SizedBox(height: 16),
        Text(
          _isRecovery
              ? 'Si no ves el correo, mira también en Spam o Promociones.'
              : 'Si confirmaste desde el enlace del correo, vuelve aquí y Helpy iniciará tu sesión.',
          textAlign: TextAlign.center,
          style: text.bodySmall,
        ),
      ],
    );
  }
}

class _OtpDigitBox extends StatelessWidget {
  const _OtpDigitBox({required this.digit, required this.active});

  final String digit;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final c = HelpyTokens.of(context);
    return AnimatedContainer(
      duration: HelpyMotion.of(context, HelpyMotion.press),
      height: 58,
      alignment: Alignment.center,
      decoration: ShapeDecoration(
        color: c.surface,
        shape: AppRadius.shape(
          14,
          side: BorderSide(
            color: active ? c.accent : c.accent.withValues(alpha: 0),
            width: 2,
          ),
        ),
      ),
      child: AnimatedScale(
        scale: digit.isEmpty ? 0.6 : 1,
        duration: HelpyMotion.of(context, HelpyMotion.quick),
        curve: HelpyMotion.easeOut,
        child: Text(
          digit,
          textScaler: TextScaler.noScaling,
          style: Theme.of(context).textTheme.headlineMedium?.copyWith(
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ),
    );
  }
}
