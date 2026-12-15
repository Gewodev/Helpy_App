import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../providers/auth_provider.dart';
import '../widgets/common_widgets.dart';
import 'login_screen.dart';

class EmailCodeScreen extends StatefulWidget {
  const EmailCodeScreen({
    super.key,
    required this.email,
    this.recovery = false,
    this.localPassword,
  });

  final String email;
  final bool recovery;
  final String? localPassword;

  @override
  State<EmailCodeScreen> createState() => _EmailCodeScreenState();
}

class _EmailCodeScreenState extends State<EmailCodeScreen> {
  final _code = TextEditingController();
  final _password = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _code.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    FocusScope.of(context).unfocus();
    final error = await context.read<AuthProvider>().verifyEmailCode(
      email: widget.email,
      code: _code.text,
      recovery: widget.recovery,
      password: widget.recovery ? _password.text : widget.localPassword,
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
    if (widget.recovery) {
      navigator.push(
        MaterialPageRoute<void>(builder: (_) => const LoginScreen()),
      );
      showToast(navigator.context, 'Contraseña actualizada. Inicia sesión.');
    }
  }

  Future<void> _resend() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    final error = await context.read<AuthProvider>().sendEmailCode(
      widget.email,
      recovery: widget.recovery,
    );
    if (!mounted) return;
    setState(() {
      _busy = false;
      _error = error;
    });
    if (error == null) {
      showToast(context, 'Si el correo está registrado, recibirás un código.');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(),
      body: SafeArea(
        top: false,
        child: ResponsiveBody(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(22, 8, 22, 24),
            children: [
              PageTitle(
                widget.recovery ? 'Recuperar acceso' : 'Verifica tu correo',
                subtitle:
                    'Escribe el código de seis dígitos enviado a ${widget.email}.',
              ),
              const SizedBox(height: 20),
              TextField(
                controller: _code,
                keyboardType: TextInputType.number,
                autofillHints: const [AutofillHints.oneTimeCode],
                maxLength: 6,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: const InputDecoration(
                  labelText: 'Código de correo',
                ),
              ),
              if (widget.recovery) ...[
                const SizedBox(height: 10),
                TextField(
                  controller: _password,
                  obscureText: true,
                  autofillHints: const [AutofillHints.newPassword],
                  decoration: const InputDecoration(
                    labelText: 'Nueva contraseña',
                  ),
                ),
              ],
              if (_error != null) ...[
                const SizedBox(height: 8),
                Text(
                  _error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ],
              const SizedBox(height: 16),
              ActionPillButton(
                label: widget.recovery
                    ? 'Cambiar contraseña'
                    : 'Confirmar correo',
                onPressed: _busy ? null : _submit,
              ),
              TextButton(
                onPressed: _busy ? null : _resend,
                child: const Text('Reenviar código'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
