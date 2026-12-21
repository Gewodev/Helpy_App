import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../theme/app_colors.dart';
import '../widgets/common_widgets.dart';
import 'email_code_screen.dart';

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
  String? _error;

  @override
  void dispose() {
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
      Navigator.push(
        context,
        MaterialPageRoute<void>(
          builder: (_) => EmailCodeScreen(
            email: email,
            flow: AuthCodeFlow.signup,
            localPassword: password,
          ),
        ),
      );
      return;
    }
    Navigator.of(context).popUntil((r) => r.isFirst);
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
            child: ResponsiveBody(child: _buildFormView(context, c, busy)),
          ),
        ],
      ),
    );
  }

  Widget _buildFormView(BuildContext context, HelpyTokens c, bool busy) {
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            minHeight: (constraints.maxHeight - 36).clamp(0.0, 2000.0),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Center(child: LogoMark(size: 52)),
              const SizedBox(height: 10),
              Text(
                'Crea tu espacio personalizado en Helpy.',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: c.inkSoft,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 24),
              Text(
                'Crear cuenta',
                style: Theme.of(
                  context,
                ).textTheme.headlineLarge?.copyWith(color: c.ink),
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
                  onPressed: () => Navigator.pop(context),
                  child: const Text('¿Ya tienes cuenta? Inicia sesión'),
                ),
              ),
            ],
          ),
        ),
      ),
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
