import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import 'common_widgets.dart';

final _emailPattern = RegExp(r'^[^\s@]+@(?:[^\s@.]+\.)+[^\s@.]{2,}$');

bool isValidEmail(String value) => _emailPattern.hasMatch(value.trim());

/// Página de acceso: botón de volver, título grande a la izquierda y el
/// formulario debajo. La comparten entrar, registrarse y el código de correo.
class AuthPage extends StatelessWidget {
  const AuthPage({
    super.key,
    required this.title,
    required this.subtitle,
    this.barTitle,
    required this.children,
  });

  final String title;
  final String subtitle;
  final String? barTitle;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Scaffold(
      body: SafeArea(
        child: ResponsiveBody(
          child: RevealGroup(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: HelpyTopBar(
                    leading: Navigator.canPop(context)
                        ? CircleIconButton(
                            icon: CupertinoIcons.chevron_back,
                            tooltip: 'Volver',
                            onPressed: () => Navigator.maybePop(context),
                          )
                        : null,
                    center: barTitle == null
                        ? null
                        : Text(
                            barTitle!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: text.titleMedium,
                          ),
                  ),
                ),
                Expanded(
                  child: SingleChildScrollView(
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,
                    padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Semantics(
                          header: true,
                          child: LetterReveal(title, style: text.headlineLarge),
                        ),
                        const SizedBox(height: 6),
                        Reveal(
                          order: 1,
                          child: Text(subtitle, style: text.bodyLarge),
                        ),
                        const SizedBox(height: 24),
                        for (final (i, child) in children.indexed)
                          Reveal(order: i + 2, child: child),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Campo sin relleno propio, pensado para ir dentro de [GroupedSurface].
class AuthField extends StatefulWidget {
  const AuthField({
    super.key,
    required this.controller,
    required this.label,
    this.password = false,
    this.keyboardType,
    this.action = TextInputAction.next,
    this.autofill,
    this.capitalization = TextCapitalization.none,
    this.helper,
    this.error,
    this.autofocus = false,
    this.onChanged,
    this.onSubmitted,
  });

  final TextEditingController controller;
  final String label;
  final bool password;
  final TextInputType? keyboardType;
  final TextInputAction action;
  final String? autofill;
  final TextCapitalization capitalization;
  final String? helper;
  final String? error;
  final bool autofocus;
  final ValueChanged<String>? onChanged;
  final VoidCallback? onSubmitted;

  @override
  State<AuthField> createState() => _AuthFieldState();
}

class _AuthFieldState extends State<AuthField> {
  bool _hidden = true;

  @override
  Widget build(BuildContext context) => TextField(
    controller: widget.controller,
    obscureText: widget.password && _hidden,
    autofocus: widget.autofocus,
    keyboardType: widget.keyboardType,
    textInputAction: widget.action,
    textCapitalization: widget.capitalization,
    autocorrect: false,
    enableSuggestions: !widget.password,
    autofillHints: widget.autofill == null ? null : [widget.autofill!],
    onChanged: widget.onChanged,
    onSubmitted: widget.onSubmitted == null
        ? null
        : (_) => widget.onSubmitted!(),
    decoration: InputDecoration(
      labelText: widget.label,
      helperText: widget.helper,
      errorText: widget.error,
      filled: false,
      border: InputBorder.none,
      enabledBorder: InputBorder.none,
      focusedBorder: InputBorder.none,
      errorBorder: InputBorder.none,
      focusedErrorBorder: InputBorder.none,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
      suffixIcon: widget.password
          ? IconButton(
              tooltip: _hidden ? 'Mostrar contraseña' : 'Ocultar contraseña',
              icon: Icon(
                _hidden ? CupertinoIcons.eye : CupertinoIcons.eye_slash,
                size: 21,
              ),
              onPressed: () => setState(() => _hidden = !_hidden),
            )
          : null,
    ),
  );
}

/// Aviso bajo el formulario, leído en voz alta al aparecer.
class AuthNotice extends StatelessWidget {
  const AuthNotice(this.message, {super.key, this.error = true, this.action});

  final String message;
  final bool error;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final c = HelpyTokens.of(context);
    return Semantics(
      liveRegion: true,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(4, 14, 4, 0),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              error
                  ? CupertinoIcons.exclamationmark_circle_fill
                  : CupertinoIcons.envelope_fill,
              size: 20,
              color: error ? c.danger : c.warning,
            ),
            const SizedBox(width: 9),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    message,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: error ? c.danger : c.ink,
                    ),
                  ),
                  ?action,
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Pide el correo en una hoja y lo devuelve solo si es válido.
Future<String?> showRecoveryEmailSheet(
  BuildContext context, {
  String initialEmail = '',
}) => showHelpySheet<String>(
  context,
  title: 'Recuperar contraseña',
  subtitle: 'Te enviaremos un código de 6 dígitos a tu correo',
  builder: (_) => _RecoveryEmailForm(initialEmail.trim()),
);

class _RecoveryEmailForm extends StatefulWidget {
  const _RecoveryEmailForm(this.initialEmail);

  final String initialEmail;

  @override
  State<_RecoveryEmailForm> createState() => _RecoveryEmailFormState();
}

class _RecoveryEmailFormState extends State<_RecoveryEmailForm> {
  late final _email = TextEditingController(text: widget.initialEmail);
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  void _submit() {
    if (!isValidEmail(_email.text)) {
      setState(() => _error = 'Escribe un correo válido.');
      return;
    }
    Navigator.pop(context, _email.text.trim());
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      TextField(
        controller: _email,
        autofocus: true,
        keyboardType: TextInputType.emailAddress,
        autocorrect: false,
        autofillHints: const [AutofillHints.email],
        decoration: InputDecoration(
          hintText: 'Correo electrónico',
          errorText: _error,
        ),
        onSubmitted: (_) => _submit(),
      ),
      const SizedBox(height: 16),
      FilledButton(onPressed: _submit, child: const Text('Enviar código')),
    ],
  );
}
