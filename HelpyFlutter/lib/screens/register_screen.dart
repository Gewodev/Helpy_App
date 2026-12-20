import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../theme/app_colors.dart';
import '../widgets/common_widgets.dart';
import 'email_code_screen.dart';
import 'login_screen.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  bool _obscure = true;
  bool _awaitingConfirmation = false;
  Timer? _resendTimer;
  int _resendCooldown = 0;
  String? _error;

  void _startResendCooldown() {
    _resendTimer?.cancel();
    setState(() => _resendCooldown = 60);
    _resendTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_resendCooldown <= 1) {
        timer.cancel();
        setState(() => _resendCooldown = 0);
      } else {
        setState(() => _resendCooldown -= 1);
      }
    });
  }

  @override
  void dispose() {
    _resendTimer?.cancel();
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    setState(() => _error = null);
    final auth = context.read<AuthProvider>();
    final email = _emailCtrl.text.trim();
    final password = _passCtrl.text;
    final error = await auth.register(_nameCtrl.text, email, password);
    if (!mounted) return;
    if (error != null) {
      setState(() => _error = error);
      return;
    }
    if (auth.needsEmailConfirmation && !auth.isLoggedIn) {
      setState(() => _awaitingConfirmation = true);
      _startResendCooldown();
      return;
    }
    Navigator.of(context).popUntil((r) => r.isFirst);
  }

  Future<void> _resendLink() async {
    if (_resendCooldown > 0) return;
    final error = await context.read<AuthProvider>().sendEmailCode(
      _emailCtrl.text.trim(),
      flow: AuthCodeFlow.signup,
    );
    if (!mounted) return;
    if (error != null) {
      showToast(context, error, error: true);
    } else {
      _startResendCooldown();
      showToast(context, 'Reenviamos el correo de verificación.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = HelpyTokens.of(context);
    final busy = context.select<AuthProvider, bool>((a) => a.isBusy);

    return Scaffold(
      appBar: AppBar(centerTitle: true),
      body: Stack(
        children: [
          Positioned.fill(
            child: IgnorePointer(
              child: CustomPaint(
                painter: _SubtleAuthBackdropPainter(
                  accent: c.accent,
                  carbs: c.carbs,
                ),
              ),
            ),
          ),
          SafeArea(
            top: false,
            child: ResponsiveBody(
              child: _awaitingConfirmation
                  ? _buildConfirmationView(context, c, busy)
                  : _buildFormView(context, c, busy),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildConfirmationView(
    BuildContext context,
    HelpyTokens c,
    bool busy,
  ) {
    final email = _emailCtrl.text.trim();
    return ListView(
      padding: const EdgeInsets.fromLTRB(24, 24, 24, 24),
      children: [
        const Center(child: LogoMark(size: 56)),
        const SizedBox(height: 24),
        BezelCard(
          padding: const EdgeInsets.all(22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 60,
                  height: 60,
                  decoration: BoxDecoration(
                    color: c.accent.withValues(alpha: 0.12),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.mark_email_read_outlined,
                    size: 30,
                    color: c.accent,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Revisa tu correo',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.4,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Enviamos un enlace de verificación y un código de 6 dígitos a $email. Confírmalo para activar tu cuenta.',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: c.inkSoft,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 22),
              ActionPillButton(
                label: 'Ingresar código de 6 dígitos',
                icon: Icons.pin_outlined,
                onPressed: busy
                    ? null
                    : () => Navigator.push(
                        context,
                        MaterialPageRoute<void>(
                          builder: (_) => EmailCodeScreen(
                            email: email,
                            flow: AuthCodeFlow.signup,
                            localPassword: _passCtrl.text,
                          ),
                        ),
                      ),
              ),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: busy
                    ? null
                    : () {
                        context.read<AuthProvider>().clearConfirmationPrompt();
                        Navigator.pushReplacement(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const LoginScreen(),
                          ),
                        );
                      },
                icon: const Icon(Icons.check_circle_outline_rounded, size: 18),
                label: const Text('Ya confirmé · Iniciar sesión'),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(48),
                  shape: const StadiumBorder(),
                ),
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: (busy || _resendCooldown > 0) ? null : _resendLink,
                icon: const Icon(Icons.refresh_rounded, size: 18),
                label: Text(
                  _resendCooldown > 0
                      ? 'Reenviar correo en ${_resendCooldown}s'
                      : 'Reenviar correo',
                ),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(46),
                  shape: const StadiumBorder(),
                ),
              ),
              const SizedBox(height: 6),
              TextButton.icon(
                onPressed: busy
                    ? null
                    : () {
                        _resendTimer?.cancel();
                        setState(() {
                          _awaitingConfirmation = false;
                          _resendCooldown = 0;
                        });
                      },
                icon: const Icon(Icons.edit_outlined, size: 16),
                label: const Text('Usar otro correo'),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildFormView(BuildContext context, HelpyTokens c, bool busy) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(24, 6, 24, 24),
      children: [
        const Center(child: LogoMark(size: 56)),
        const SizedBox(height: 10),
        Text(
          'Crea tu espacio personalizado en Helpy.',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
            color: c.inkSoft,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 24),
        Text(
          'Crear cuenta',
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.w800,
            letterSpacing: -0.5,
            color: c.ink,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Guarda tu plan, comidas y progreso en tu dispositivo y la nube.',
          style: Theme.of(
            context,
          ).textTheme.bodyMedium?.copyWith(color: c.inkSoft),
        ),
        const SizedBox(height: 14),
        BezelCard(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextField(
                controller: _nameCtrl,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.name],
                decoration: const InputDecoration(
                  labelText: 'Nombre',
                  prefixIcon: Icon(Icons.person_outline_rounded),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _emailCtrl,
                keyboardType: TextInputType.emailAddress,
                autocorrect: false,
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.email],
                decoration: const InputDecoration(
                  labelText: 'Correo electrónico',
                  prefixIcon: Icon(Icons.alternate_email_rounded),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _passCtrl,
                obscureText: _obscure,
                textInputAction: TextInputAction.done,
                autofillHints: const [AutofillHints.newPassword],
                onSubmitted: (_) => busy ? null : _submit(),
                decoration: InputDecoration(
                  labelText: 'Contraseña',
                  prefixIcon: const Icon(Icons.lock_outline_rounded),
                  helperText: 'Mínimo 6 caracteres',
                  suffixIcon: IconButton(
                    tooltip: _obscure
                        ? 'Mostrar contraseña'
                        : 'Ocultar contraseña',
                    icon: Icon(
                      _obscure
                          ? Icons.visibility_off_outlined
                          : Icons.visibility_outlined,
                      size: 20,
                    ),
                    onPressed: () => setState(() => _obscure = !_obscure),
                  ),
                ),
              ),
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
        const SizedBox(height: 22),
        ActionPillButton(
          label: 'Registrarme',
          icon: Icons.arrow_forward_rounded,
          busy: busy,
          onPressed: busy ? null : _submit,
        ),
        const SizedBox(height: 14),
        Center(
          child: TextButton(
            onPressed: () => Navigator.pushReplacement(
              context,
              MaterialPageRoute(builder: (_) => const LoginScreen()),
            ),
            child: const Text('¿Ya tienes cuenta? Inicia sesión'),
          ),
        ),
      ],
    );
  }
}

/// Decorative ultra-subtle rings & progression bars behind the form (~5% opacity).
class _SubtleAuthBackdropPainter extends CustomPainter {
  const _SubtleAuthBackdropPainter({required this.accent, required this.carbs});
  final Color accent;
  final Color carbs;

  @override
  void paint(Canvas canvas, Size size) {
    final ringPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 14
      ..strokeCap = StrokeCap.round
      ..color = accent.withValues(alpha: 0.055);
    canvas.drawArc(
      Rect.fromCircle(
        center: Offset(size.width * 0.92, size.height * 0.14),
        radius: 90,
      ),
      -math.pi / 2,
      math.pi * 1.45,
      false,
      ringPaint,
    );
    canvas.drawArc(
      Rect.fromCircle(
        center: Offset(size.width * 0.08, size.height * 0.88),
        radius: 108,
      ),
      math.pi * 0.2,
      math.pi * 1.2,
      false,
      ringPaint..color = carbs.withValues(alpha: 0.05),
    );
    final barPaint = Paint()..color = accent.withValues(alpha: 0.045);
    const heights = [28.0, 44.0, 36.0, 62.0, 52.0, 74.0];
    final startX = size.width - 132.0;
    final baseY = size.height - 22.0;
    for (var i = 0; i < heights.length; i++) {
      final r = RRect.fromRectAndRadius(
        Rect.fromLTWH(startX + i * 18.0, baseY - heights[i], 10, heights[i]),
        const Radius.circular(5),
      );
      canvas.drawRRect(r, barPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _SubtleAuthBackdropPainter oldDelegate) =>
      oldDelegate.accent != accent || oldDelegate.carbs != carbs;
}
