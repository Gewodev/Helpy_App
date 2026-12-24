import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../widgets/auth_widgets.dart';
import '../widgets/common_widgets.dart';
import 'email_code_screen.dart';
import 'register_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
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
    if (!isValidEmail(email)) {
      final asked = await showRecoveryEmailSheet(context, initialEmail: email);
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
    final busy = context.select<AuthProvider, bool>((a) => a.isBusy);
    final needsConfirm = context.select<AuthProvider, bool>(
      (a) => a.needsEmailConfirmation,
    );
    final cloud = context.read<AuthProvider>().cloudEnabled;
    return AuthPage(
      title: 'Iniciar sesión',
      subtitle: 'Usa el correo de tu cuenta Helpy.',
      children: [
        AutofillGroup(
          child: GroupedSurface(
            children: [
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
                autofill: AutofillHints.password,
                onSubmitted: busy ? null : _submit,
              ),
            ],
          ),
        ),
        if (cloud)
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: busy ? null : _recoverPassword,
              child: const Text('¿Olvidaste tu contraseña?'),
            ),
          ),
        if (_error case final error?)
          AuthNotice(
            error,
            error: !needsConfirm,
            action: needsConfirm && cloud
                ? TextButton(
                    onPressed: busy ? null : _resendConfirmation,
                    style: TextButton.styleFrom(padding: EdgeInsets.zero),
                    child: const Text('Recibir un código nuevo'),
                  )
                : null,
          ),
        const SizedBox(height: 18),
        ActionPillButton(
          label: 'Iniciar sesión',
          busy: busy,
          onPressed: busy ? null : _submit,
        ),
        const SizedBox(height: 8),
        TextButton(
          onPressed: busy
              ? null
              : () => Navigator.pushReplacement(
                  context,
                  MaterialPageRoute<void>(
                    builder: (_) => const RegisterScreen(),
                  ),
                ),
          child: const Text('¿Nuevo en Helpy? Crea tu cuenta'),
        ),
      ],
    );
  }
}
