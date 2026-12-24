import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../widgets/auth_widgets.dart';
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
    final busy = context.select<AuthProvider, bool>((a) => a.isBusy);
    // Desde Perfil se llega con la sesión local abierta: ahí solo se conecta
    // el correo, así que no se ofrece cambiar de cuenta.
    final linking = context.read<AuthProvider>().isLoggedIn;
    return AuthPage(
      title: linking ? 'Conecta tu correo' : 'Crea tu cuenta',
      subtitle: linking
          ? 'Así podrás guardar una copia de tu historial en la nube.'
          : 'Tu plan, tus comidas y tu progreso quedan guardados en tu teléfono.',
      children: [
        AutofillGroup(
          child: GroupedSurface(
            children: [
              AuthField(
                controller: _nameCtrl,
                label: 'Nombre',
                capitalization: TextCapitalization.words,
                autofill: AutofillHints.name,
              ),
              AuthField(
                controller: _emailCtrl,
                label: 'Correo electrónico',
                keyboardType: TextInputType.emailAddress,
                autofill: AutofillHints.email,
              ),
              AuthField(
                controller: _passCtrl,
                label: 'Contraseña',
                password: true,
                action: TextInputAction.done,
                autofill: AutofillHints.newPassword,
                onSubmitted: busy ? null : _submit,
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
          child: Text(
            'La contraseña necesita al menos 6 caracteres.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ),
        if (_error case final error?) AuthNotice(error),
        const SizedBox(height: 22),
        ActionPillButton(
          label: linking ? 'Conectar' : 'Crear cuenta',
          busy: busy,
          onPressed: busy ? null : _submit,
        ),
        if (!linking) ...[
          const SizedBox(height: 8),
          TextButton(
            onPressed: busy
                ? null
                : () => Navigator.pushReplacement(
                    context,
                    MaterialPageRoute<void>(
                      builder: (_) => const LoginScreen(),
                    ),
                  ),
            child: const Text('¿Ya tienes cuenta? Inicia sesión'),
          ),
        ],
      ],
    );
  }
}
