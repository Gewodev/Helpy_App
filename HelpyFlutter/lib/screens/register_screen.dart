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

  // Método de submit SIN validación compleja - solo flujo básico
  void _submit() {
    FocusScope.of(context).unfocus();
    final auth = context.read<AuthProvider>();
    final name = _nameCtrl.text.trim();
    final email = _emailCtrl.text.trim();
    final password = _passCtrl.text;
    // Flujo simplificado - sin validaciones extensas, solo llamado al provider
    if (name.isNotEmpty && email.isNotEmpty && password.isNotEmpty) {
      auth.register(name, email, password).then((error) {
        if (!mounted) return;
        if (error != null) {
          setState(() => _error = error);
        } else if (auth.cloudEnabled && auth.cloud?.auth.currentUser == null) {
          _passCtrl.clear();
          Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => EmailCodeScreen(email: email, localPassword: password),
            ),
          );
        } else {
          Navigator.of(context).popUntil((r) => r.isFirst);
        }
      });
    }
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
            padding: const EdgeInsets.fromLTRB(24, 24, 24, 32),
            children: [
              // --- Título de sección mejorado ---
              PageTitle(
                'Crear cuenta',
                subtitle: cloud
                    ? 'Confirma tu correo con un código para proteger el acceso.'
                    : 'Tus datos se guardan en este dispositivo.',
              ),
              const SizedBox(height: 24),

              // --- Tarjeta con campos - mejor diseño visual ---
              BezelCard(
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Campo Nombre
                    TextField(
                      controller: _nameCtrl,
                      textCapitalization: TextCapitalization.words,
                      textInputAction: TextInputAction.next,
                      autofillHints: const [AutofillHints.name],
                      decoration: InputDecoration(
                        labelText: 'Nombre',
                        labelStyle: TextStyle(
                          fontFamily: 'Manrope',
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                          color: Color(0xFF6E6E73),
                        ),
                        prefixIcon: const Icon(Icons.person_outline_rounded,
                            color: Color(0xFF6E6E73)),
                        hintText: 'Tu nombre completo',
                        hintStyle: TextStyle(
                          fontFamily: 'Manrope',
                          fontSize: 12,
                          color: c.inkFaint,
                        ),
                        filled: true,
                        fillColor: c.surface,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: BorderSide(color: c.border, width: 1),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: BorderSide(color: c.border, width: 1),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: BorderSide(color: c.lime, width: 1.8),
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 18,
                          vertical: 16,
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Campo Correo
                    TextField(
                      controller: _emailCtrl,
                      keyboardType: TextInputType.emailAddress,
                      autocorrect: false,
                      textInputAction: TextInputAction.next,
                      autofillHints: const [AutofillHints.email],
                      decoration: InputDecoration(
                        labelText: 'Correo electrónico',
                        labelStyle: TextStyle(
                          fontFamily: 'Manrope',
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                          color: c.inkSoft,
                        ),
                        prefixIcon: const Icon(Icons.alternate_email_rounded,
                            color: Color(0xFF6E6E73)),
                        hintText: 'ejemplo@helpy.com',
                        hintStyle: TextStyle(
                          fontFamily: 'Manrope',
                          fontSize: 12,
                          color: Color(0xFF8E8E93),
                        ),
                        filled: true,
                        fillColor: c.surface,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: BorderSide(color: c.border, width: 1),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: BorderSide(color: c.border, width: 1),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: BorderSide(color: c.lime, width: 1.8),
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 18,
                          vertical: 16,
                        ),
                      ),
                    ),
                      const SizedBox(height: 16),

                    // Campo Contraseña
                    TextField(
                      controller: _passCtrl,
                      obscureText: _obscure,
                      textInputAction: TextInputAction.done,
                      autofillHints: const [AutofillHints.newPassword],
                      onSubmitted: (_) => _submit(),
                      decoration: InputDecoration(
                        labelText: 'Contraseña',
                        labelStyle: TextStyle(
                          fontFamily: 'Manrope',
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                          color: c.inkSoft,
                        ),
                        prefixIcon: const Icon(Icons.lock_outline_rounded,
                            color: Color(0xFF6E6E73)),
                        suffixIcon: IconButton(
                          tooltip: _obscure
                              ? 'Mostrar contraseña'
                              : 'Ocultar contraseña',
                          icon: Icon(
                            _obscure
                                ? Icons.visibility_off_outlined
                                : Icons.visibility_outlined,
                            size: 20,
                            color: c.inkSoft,
                          ),
                          onPressed: () => setState(() => _obscure = !_obscure),
                        ),
                        filled: true,
                        fillColor: c.surface,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: BorderSide(color: c.border, width: 1),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: BorderSide(color: c.border, width: 1),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: BorderSide(color: c.lime, width: 1.8),
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 18,
                          vertical: 16,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // --- Mensaje de error (solo si existe) ---
              if (_error != null)...[
                const SizedBox(height: 12),
                Semantics(
                  liveRegion: true,
                  child: AppCard(
                    color: c.dangerFill,
                    borderColor: c.danger.withValues(alpha: 0.4),
                    padding: const EdgeInsets.all(12),
                    child: Text(
                      _error!,
                      style: TextStyle(color: c.danger),
                    ),
                  ),
                ),
              ],

              const SizedBox(height: 24),

              // --- Botón Acción Principal - Regístrarme ---
              // Botón píldora con mejor fondo y borde activo
              ActionPillButton(
                label: 'Registrarme',
                busy: busy,
                onPressed: busy ? null : _submit,
              ),
              const SizedBox(height: 14),

              // --- Texto de alternate action ---
              Row(
                children: [
                  Expanded(
                    child: Divider(
                      height: 1,
                      thickness: 1,
                      color: c.border.withValues(alpha: 0.5),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    child: Text(
                      'o continúa con',
                      style: TextStyle(
                        fontFamily: 'Manrope',
                        fontSize: 12,
                        color: c.inkSoft,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  Expanded(
                    child: Divider(
                      height: 1,
                      thickness: 1,
                      color: c.border.withValues(alpha: 0.5),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // --- Botones de alternate action (Google, Apple, etc) estilo minimalista ---
              Row(
                children: [
                  Expanded(
                    child: _SocialAuthButton(
                      icon: Icons.g_mobiledata_outlined,
                      label: 'Google',
                      color: Color(0xFF0071E3),
                      tokens: c,
                      onPressed: busy ? null : () {},
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _SocialAuthButton(
                      icon: Icons.account_box_outlined,
                      label: 'Apple',
                      color: Colors.black,
                      tokens: c,
                      onPressed: busy ? null : () {},
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),

              // --- Link para regresar al login ---
              TextButton(
                onPressed: busy
                    ? null
                    : () => Navigator.pushReplacement(
                        context,
                        MaterialPageRoute(builder: (_) => const LoginScreen())),
                child: const Text(
                  '¿Ya tienes cuenta? Inicia sesión',
                  style: TextStyle(
                    fontFamily: 'Manrope',
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF1D1D1F),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Botón de autenticación social estilo minimalista.
class _SocialAuthButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final HelpyTokens tokens;
  final VoidCallback? onPressed;

  const _SocialAuthButton({
    required this.icon,
    required this.label,
    required this.color,
    required this.tokens,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    final c = tokens;
    return Material(
      color: c.surface,
      borderRadius: BorderRadius.circular(16),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onPressed,
        child: Container(
          height: 48,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 20, color: color),
              const SizedBox(width: 8),
              Text(
                label,
                style: TextStyle(
                  fontFamily: 'Manrope',
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: c.ink,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}