import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../theme/app_colors.dart';
import '../theme/theme_controller.dart';
import '../widgets/common_widgets.dart';
import 'email_code_screen.dart';
import 'register_screen.dart';

Future<String?> showAuthEmailDialog(
  BuildContext context, {
  required String title,
  required String subtitle,
  required String ctaLabel,
  String initialEmail = '',
}) async {
  final ctrl = TextEditingController(text: initialEmail.trim());
  String? localError;
  final result = await showDialog<String>(
    context: context,
    builder: (dialog) => StatefulBuilder(
      builder: (ctx, setDialog) => AlertDialog(
        title: Text(title),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(subtitle),
            const SizedBox(height: 12),
            TextField(
              controller: ctrl,
              autofocus: true,
              keyboardType: TextInputType.emailAddress,
              autocorrect: false,
              decoration: InputDecoration(
                labelText: 'Correo electrónico',
                prefixIcon: const Icon(Icons.alternate_email_rounded),
                errorText: localError,
              ),
              onSubmitted: (_) {
                final v = ctrl.text.trim();
                if (!RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]{2,}$').hasMatch(v)) {
                  setDialog(() => localError = 'Ingresa un correo válido.');
                  return;
                }
                Navigator.pop(dialog, v);
              },
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () {
              final v = ctrl.text.trim();
              if (!RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]{2,}$').hasMatch(v)) {
                setDialog(() => localError = 'Ingresa un correo válido.');
                return;
              }
              Navigator.pop(dialog, v);
            },
            child: Text(ctaLabel),
          ),
        ],
      ),
    ),
  );
  ctrl.dispose();
  return result;
}

Future<String?> showForgotPasswordEmailDialog(
  BuildContext context, {
  String initialEmail = '',
}) => showAuthEmailDialog(
  context,
  title: 'Recuperar contraseña',
  subtitle:
      'Ingresa el correo de tu cuenta Helpy y te enviaremos un código de 6 dígitos.',
  ctaLabel: 'Enviar código',
  initialEmail: initialEmail,
);

class WelcomeScreen extends StatefulWidget {
  const WelcomeScreen({super.key});

  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen> {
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
    }
  }

  Future<void> _resendConfirmation() async {
    final auth = context.read<AuthProvider>();
    final email = _emailCtrl.text.trim().isNotEmpty
        ? _emailCtrl.text.trim()
        : (auth.pendingConfirmationEmail ?? '');
    if (email.isEmpty) return;
    final error = await auth.sendEmailCode(email, recovery: false);
    if (!mounted) return;
    if (error != null) {
      setState(() => _error = error);
      return;
    }
    showToast(context, 'Reenviamos el correo de verificación a $email.');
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
      recovery: true,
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

  Future<void> _magicCodeLogin() async {
    var email = _emailCtrl.text.trim();
    if (!RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]{2,}$').hasMatch(email)) {
      final asked = await showAuthEmailDialog(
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
      flow: AuthCodeFlow.magicLink,
    );
    if (!mounted) return;
    if (error != null) {
      setState(() => _error = error);
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) =>
            EmailCodeScreen(email: email, flow: AuthCodeFlow.magicLink),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = HelpyTokens.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final busy = context.select<AuthProvider, bool>((a) => a.isBusy);
    final needsConfirm = context.select<AuthProvider, bool>(
      (a) => a.needsEmailConfirmation,
    );
    final cloud = context.read<AuthProvider>().cloudEnabled;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: (isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark)
          .copyWith(
            statusBarColor: Colors.transparent,
            systemNavigationBarColor: Colors.transparent,
            systemNavigationBarIconBrightness: isDark
                ? Brightness.light
                : Brightness.dark,
          ),
      child: Scaffold(
        body: SafeArea(
          child: ResponsiveBody(
            child: FillScroll(
              padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Align(
                    alignment: Alignment.centerRight,
                    child: IconButton.outlined(
                      tooltip: 'Cambiar tema',
                      onPressed: () => HelpyThemeController.instance.toggleFrom(
                        Theme.of(context).brightness,
                      ),
                      icon: Icon(
                        isDark
                            ? Icons.light_mode_outlined
                            : Icons.dark_mode_outlined,
                        size: 20,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Center(child: LogoMark(size: 68)),
                  const SizedBox(height: 12),
                  Text(
                    'Nutrición precisa, hábitos y entreno diario.',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: c.inkSoft,
                      fontWeight: FontWeight.w600,
                      letterSpacing: -0.1,
                    ),
                  ),
                  const SizedBox(height: 30),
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
                    'Accede con tu correo para retomar tu plan.',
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
                              onPressed: () =>
                                  setState(() => _obscure = !_obscure),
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
                                onPressed: busy ? null : _magicCodeLogin,
                                icon: const Icon(Icons.pin_outlined, size: 15),
                                style: TextButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 4,
                                  ),
                                  minimumSize: Size.zero,
                                  tapTargetSize:
                                      MaterialTapTargetSize.shrinkWrap,
                                ),
                                label: const Text('Entrar con código'),
                              ),
                              TextButton(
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
                              const SizedBox(height: 8),
                              Wrap(
                                spacing: 8,
                                runSpacing: 6,
                                children: [
                                  TextButton.icon(
                                    onPressed: busy
                                        ? null
                                        : _resendConfirmation,
                                    icon: const Icon(
                                      Icons.mark_email_read_outlined,
                                      size: 16,
                                    ),
                                    label: const Text('Reenviar correo'),
                                  ),
                                  TextButton.icon(
                                    onPressed: busy
                                        ? null
                                        : () {
                                            final email = _emailCtrl.text
                                                .trim();
                                            if (email.isEmpty) return;
                                            Navigator.of(context).push(
                                              MaterialPageRoute<void>(
                                                builder: (_) => EmailCodeScreen(
                                                  email: email,
                                                  recovery: false,
                                                  localPassword: _passCtrl.text,
                                                ),
                                              ),
                                            );
                                          },
                                    icon: const Icon(
                                      Icons.pin_outlined,
                                      size: 16,
                                    ),
                                    label: const Text('Ingresar código'),
                                  ),
                                ],
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 20),
                  _ElevatedAuthButton(
                    label: 'Iniciar sesión',
                    busy: busy,
                    onPressed: busy ? null : _submit,
                  ),
                  const Spacer(),
                  const SizedBox(height: 22),
                  Row(
                    children: [
                      Expanded(child: Divider(color: c.border)),
                      Flexible(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                          child: Text(
                            '¿Nuevo en Helpy?',
                            textAlign: TextAlign.center,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: c.inkSoft,
                            ),
                          ),
                        ),
                      ),
                      Expanded(child: Divider(color: c.border)),
                    ],
                  ),
                  const SizedBox(height: 14),
                  TactileTap(
                    enabled: !busy,
                    child: OutlinedButton.icon(
                      onPressed: busy
                          ? null
                          : () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const RegisterScreen(),
                              ),
                            ),
                      icon: const Icon(
                        Icons.person_add_alt_1_rounded,
                        size: 18,
                      ),
                      label: const Text('Crear cuenta'),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(52),
                        shape: const StadiumBorder(),
                        backgroundColor: c.surface,
                        foregroundColor: c.ink,
                        textStyle: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                        side: BorderSide(color: c.border, width: 1.2),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ElevatedAuthButton extends StatelessWidget {
  const _ElevatedAuthButton({
    required this.label,
    required this.busy,
    required this.onPressed,
  });

  final String label;
  final bool busy;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final c = HelpyTokens.of(context);
    return TactileTap(
      enabled: !busy && onPressed != null,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(999),
          boxShadow: [
            if (!busy && onPressed != null)
              BoxShadow(
                color: c.accent.withValues(alpha: 0.14),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
          ],
        ),
        child: FilledButton(
          onPressed: onPressed,
          style: FilledButton.styleFrom(
            minimumSize: const Size.fromHeight(54),
            backgroundColor: c.accent,
            foregroundColor: Colors.white,
            shape: const StadiumBorder(),
            elevation: 0,
            textStyle: const TextStyle(
              fontSize: 15.5,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.2,
            ),
          ),
          child: busy
              ? const SizedBox.square(
                  dimension: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.3,
                    color: Colors.white,
                  ),
                )
              : Row(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Flexible(
                      child: Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 8),
                    const Icon(Icons.arrow_forward_rounded, size: 19),
                  ],
                ),
        ),
      ),
    );
  }
}
