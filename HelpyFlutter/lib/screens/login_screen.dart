import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../theme/app_colors.dart';
import '../widgets/common_widgets.dart';
import 'register_screen.dart';
import 'email_code_screen.dart';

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

  Future<void> _submit({bool localOnly = false}) async {
    FocusScope.of(context).unfocus();
    final error = await context.read<AuthProvider>().login(
      _emailCtrl.text,
      _passCtrl.text,
      localOnly: localOnly,
    );
    if (!mounted) return;
    if (error != null) {
      setState(() => _error = error);
    } else {
      // Root (AppEntry) already switched; remove auth routes from the stack.
      Navigator.of(context).popUntil((r) => r.isFirst);
    }
  }

  Future<void> _emailCode({required bool recovery}) async {
    final email = _emailCtrl.text.trim();
    final error = await context.read<AuthProvider>().sendEmailCode(
      email,
      recovery: recovery,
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
          recovery: recovery,
          localPassword: _passCtrl.text,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = HelpyTokens.of(context);
    final busy = context.select<AuthProvider, bool>((a) => a.isBusy);
    final cloud = context.read<AuthProvider>().cloudEnabled;
    return Scaffold(
      appBar: AppBar(centerTitle: true, title: const HelpyLogotype(height: 22)),
      body: SafeArea(
        top: false,
        child: ResponsiveBody(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(22, 8, 22, 24),
            children: [
              const PageTitle(
                'Iniciar sesión',
                subtitle: 'Usa el correo de tu cuenta Helpy.',
              ),
              const SizedBox(height: 20),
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
                label: 'Entrar',
                busy: busy,
                onPressed: busy ? null : () => _submit(),
              ),
              if (cloud) ...[
                TextButton(
                  onPressed: busy ? null : () => _emailCode(recovery: true),
                  child: const Text('Olvidé mi contraseña'),
                ),
                TextButton(
                  onPressed: busy ? null : () => _emailCode(recovery: false),
                  child: const Text('Reenviar código de confirmación'),
                ),
                TextButton(
                  onPressed: busy ? null : () => _submit(localOnly: true),
                  child: const Text('Abrir un perfil local'),
                ),
              ],
              const SizedBox(height: 10),
              TextButton(
                onPressed: () => Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(builder: (_) => const RegisterScreen()),
                ),
                child: const Text('¿No tienes cuenta? Regístrate'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
