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

  Future<void> _emailCode({bool recovery = false, AuthCodeFlow? flow}) async {
    final effectiveFlow =
        flow ?? (recovery ? AuthCodeFlow.recovery : AuthCodeFlow.signup);
    var email = _emailCtrl.text.trim();
    if (effectiveFlow != AuthCodeFlow.signup &&
        !RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]{2,}$').hasMatch(email)) {
      final asked = effectiveFlow == AuthCodeFlow.recovery
          ? await showForgotPasswordEmailDialog(context, initialEmail: email)
          : await showAuthEmailDialog(
              context,
              title: 'Entrar con código',
              subtitle:
                  'Te enviaremos un código mágico de 6 dígitos para entrar sin contraseña.',
              ctaLabel: 'Enviar código',
              initialEmail: email,
            );
      if (!mounted || asked == null) return;
      email = asked;
      _emailCtrl.text = email;
    }
    final error = await context.read<AuthProvider>().sendEmailCode(
      email,
      flow: effectiveFlow,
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
          flow: effectiveFlow,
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
      body: SafeArea(
        top: false,
        child: ResponsiveBody(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(24, 6, 24, 24),
            children: [
              const Center(child: LogoMark(size: 56)),
              const SizedBox(height: 10),
              Text(
                'Tu progreso diario, siempre contigo.',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: c.inkSoft,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 24),
              Text(
                'Iniciar sesión',
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.5,
                  color: c.ink,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Usa el correo de tu cuenta Helpy.',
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
                      autofillHints: const [AutofillHints.password],
                      onSubmitted: (_) => busy ? null : _submit(),
                      decoration: InputDecoration(
                        labelText: 'Contraseña',
                        prefixIcon: const Icon(Icons.lock_outline_rounded),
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
                    if (cloud) ...[
                      const SizedBox(height: 8),
                      Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        spacing: 6,
                        runSpacing: 4,
                        children: [
                          TextButton.icon(
                            onPressed: busy
                                ? null
                                : () =>
                                      _emailCode(flow: AuthCodeFlow.magicLink),
                            icon: const Icon(Icons.pin_outlined, size: 15),
                            style: TextButton.styleFrom(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 4,
                              ),
                              minimumSize: Size.zero,
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                            label: const Text('Entrar con código'),
                          ),
                          TextButton(
                            onPressed: busy
                                ? null
                                : () => _emailCode(recovery: true),
                            style: TextButton.styleFrom(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 4,
                              ),
                              minimumSize: Size.zero,
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                            child: const Text('¿Olvidaste tu contraseña?'),
                          ),
                        ],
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
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        if (needsConfirm && cloud) ...[
                          const SizedBox(height: 6),
                          TextButton.icon(
                            onPressed: busy
                                ? null
                                : () => _emailCode(recovery: false),
                            icon: const Icon(
                              Icons.mark_email_read_outlined,
                              size: 16,
                            ),
                            label: const Text('Reenviar o ingresar código'),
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
                    MaterialPageRoute(builder: (_) => const RegisterScreen()),
                  ),
                  child: const Text('¿Nuevo en Helpy? Crear cuenta'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
