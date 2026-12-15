import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../theme/app_colors.dart';
import '../widgets/common_widgets.dart';
import 'login_screen.dart';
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

  Future<void> _submit({bool localOnly = false}) async {
    FocusScope.of(context).unfocus();
    final auth = context.read<AuthProvider>();
    final email = _emailCtrl.text.trim();
    final password = _passCtrl.text;
    final error = await auth.register(
      _nameCtrl.text,
      email,
      password,
      localOnly: localOnly,
    );
    if (!mounted) return;
    if (error != null) {
      setState(() => _error = error);
    } else if (!localOnly &&
        auth.cloudEnabled &&
        auth.cloud?.auth.currentUser == null) {
      _passCtrl.clear();
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) =>
              EmailCodeScreen(email: email, localPassword: password),
        ),
      );
    } else {
      Navigator.of(context).popUntil((r) => r.isFirst);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = HelpyTokens.of(context);
    final busy = context.select<AuthProvider, bool>((a) => a.isBusy);
    final cloud = context.read<AuthProvider>().cloudEnabled;
    return Scaffold(
      appBar: AppBar(),
      body: SafeArea(
        top: false,
        child: ResponsiveBody(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(22, 8, 22, 24),
            children: [
              PageTitle(
                'Crear cuenta',
                subtitle: cloud
                    ? 'Confirma tu correo con un código para proteger el acceso.'
                    : 'Tus datos se guardan en este dispositivo.',
              ),
              const SizedBox(height: 20),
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
                busy: busy,
                onPressed: busy ? null : () => _submit(),
              ),
              if (cloud && !context.read<AuthProvider>().isLoggedIn)
                TextButton(
                  onPressed: busy ? null : () => _submit(localOnly: true),
                  child: const Text('Crear perfil local'),
                ),
              const SizedBox(height: 10),
              TextButton(
                onPressed: () => Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(builder: (_) => const LoginScreen()),
                ),
                child: const Text('¿Ya tienes cuenta? Inicia sesión'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
