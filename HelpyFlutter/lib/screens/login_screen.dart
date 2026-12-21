import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../theme/app_colors.dart';
import '../widgets/common_widgets.dart';
import 'email_code_screen.dart';
import 'register_screen.dart';
import 'welcome_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  bool _obscure = true;
  String? _error;

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    setState(() => _error = null);
    final error = await context.read<AuthProvider>().login(
      _emailCtrl.text,
      _passCtrl.text,
    );
    if (!mounted) return;
    if (error != null) {
      setState(() => _error = error);
    } else {
      Navigator.of(context).popUntil((r) => r.isFirst);
    }
  }

  Future<void> _recoverPassword() async {
    var email = _emailCtrl.text.trim();
    if (!RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]{2,}$').hasMatch(email)) {
      final asked = await showForgotPasswordEmailDialog(
        context,
        initialEmail: email,
      );
      if (!mounted || asked == null) return;
      email = asked;
      _emailCtrl.text = email;
    }
    final error = await context.read<AuthProvider>().sendEmailCode(
      email,
      flow: AuthCodeFlow.recovery,
    );
    if (!mounted) return;
    if (error != null) {
      setState(() => _error = error);
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => EmailCodeScreen(
          email: email,
          flow: AuthCodeFlow.recovery,
          localPassword: _passCtrl.text,
        ),
      ),
    );
  }

  Future<void> _resendConfirmation() async {
    final email = _emailCtrl.text.trim();
    if (email.isEmpty) return;
    final error = await context.read<AuthProvider>().sendEmailCode(
      email,
      flow: AuthCodeFlow.signup,
    );
    if (!mounted) return;
    if (error != null) {
      setState(() => _error = error);
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => EmailCodeScreen(
          email: email,
          flow: AuthCodeFlow.signup,
          localPassword: _passCtrl.text,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = HelpyTokens.of(context);
    final busy = context.select<AuthProvider, bool>((a) => a.isBusy);
    final needsConfirm = context.select<AuthProvider, bool>(
      (a) => a.needsEmailConfirmation,
    );
    final cloud = context.read<AuthProvider>().cloudEnabled;
    return Scaffold(
      appBar: AppBar(centerTitle: true),
      body: Stack(
        children: [
          const Positioned.fill(child: HelpySubtleAuthBackdrop()),
          SafeArea(
            top: false,
            child: ResponsiveBody(
              child: LayoutBuilder(
                builder: (context, constraints) => SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: (constraints.maxHeight - 36).clamp(
                        0.0,
                        2000.0,
                      ),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Center(child: LogoMark(size: 52)),
                        const SizedBox(height: 10),
                        Text(
                          'Tu progreso diario, siempre contigo.',
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.bodyMedium
                              ?.copyWith(
                                color: c.inkSoft,
                                fontWeight: FontWeight.w500,
                              ),
                        ),
                        const SizedBox(height: 28),
                        Text(
                          'Iniciar sesión',
                          style: Theme.of(
                            context,
                          ).textTheme.headlineLarge?.copyWith(color: c.ink),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Usa el correo de tu cuenta Helpy.',
                          style: Theme.of(
                            context,
                          ).textTheme.bodyMedium?.copyWith(color: c.inkSoft),
                        ),
                        const SizedBox(height: 16),
                        BezelCard(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              TextField(
                                controller: _emailCtrl,
                                keyboardType: TextInputType.emailAddress,
                                autocorrect: false,
                                textInputAction: TextInputAction.next,
                                autofillHints: const [AutofillHints.email],
                                decoration: const InputDecoration(
                                  labelText: 'Correo electrónico',
                                  prefixIcon: Icon(
                                    Icons.alternate_email_rounded,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 12),
                              TextField(
                                controller: _passCtrl,
                                obscureText: _obscure,
                                textInputAction: TextInputAction.done,
                                autofillHints: const [AutofillHints.password],
                                onSubmitted: (_) => busy ? null : _submit(),
                                decoration: InputDecoration(
                                  labelText: 'Contraseña',
                                  prefixIcon: const Icon(
                                    Icons.lock_outline_rounded,
                                  ),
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
                                    onPressed: () =>
                                        setState(() => _obscure = !_obscure),
                                  ),
                                ),
                              ),
                              if (cloud) ...[
                                const SizedBox(height: 8),
                                Align(
                                  alignment: Alignment.centerRight,
                                  child: TextButton(
                                    onPressed: busy ? null : _recoverPassword,
                                    style: TextButton.styleFrom(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 6,
                                        vertical: 4,
                                      ),
                                      minimumSize: Size.zero,
                                      tapTargetSize:
                                          MaterialTapTargetSize.shrinkWrap,
                                    ),
                                    child: const Text(
                                      '¿Olvidaste tu contraseña?',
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
                              color: needsConfirm ? c.tint : c.dangerFill,
                              borderColor: (needsConfirm ? c.warning : c.danger)
                                  .withValues(alpha: 0.4),
                              padding: const EdgeInsets.all(12),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Text(
                                    error,
                                    style: TextStyle(
                                      color: needsConfirm ? c.ink : c.danger,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                  if (needsConfirm && cloud) ...[
                                    const SizedBox(height: 6),
                                    TextButton.icon(
                                      onPressed: busy
                                          ? null
                                          : _resendConfirmation,
                                      icon: const Icon(
                                        Icons.mark_email_read_outlined,
                                        size: 16,
                                      ),
                                      label: const Text(
                                        'Reenviar o ingresar código',
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ),
                        ],
                        const SizedBox(height: 22),
                        ActionPillButton(
                          label: 'Iniciar sesión',
                          icon: Icons.arrow_forward_rounded,
                          busy: busy,
                          onPressed: busy ? null : () => _submit(),
                        ),
                        const SizedBox(height: 14),
                        Center(
                          child: TextButton(
                            onPressed: () => Navigator.pushReplacement(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const RegisterScreen(),
                              ),
                            ),
                            child: const Text('¿Nuevo en Helpy? Crear cuenta'),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
