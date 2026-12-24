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

  // Método de submit SIN validación compleja - flujo simplificado
  void _submit() {
    FocusScope.of(context).unfocus();
    context.read<AuthProvider>().login(
      _emailCtrl.text,
      _passCtrl.text,
    ).then((error) {
      if (!mounted) return;
      if (error != null) {
        setState(() => _error = error);
      } else {
        // Root (AppEntry) ya cambió; remover rutas de auth de la pila.
        Navigator.of(context).popUntil((r) => r.isFirst);
      }
    });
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
            padding: const EdgeInsets.fromLTRB(24, 24, 24, 32),
            children: [
              // --- Título de sección mejorado ---
              PageTitle(
                'Iniciar sesión',
                subtitle: 'Usa el correo de tu cuenta Helpy.',
              ),
              const SizedBox(height: 24),

              // --- Tarjeta de campos mejorada visualmente ---
              BezelCard(
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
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
                        prefixIcon: Icon(Icons.alternate_email_rounded,
                            color: c.inkSoft),
                        hintText: 'ejemplo@helpy.com',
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

                    // Campo Contraseña
                    TextField(
                      controller: _passCtrl,
                      obscureText: _obscure,
                      textInputAction: TextInputAction.done,
                      autofillHints: const [AutofillHints.password],
                      onSubmitted: (_) => _submit(),
                      decoration: InputDecoration(
                        labelText: 'Contraseña',
                        labelStyle: TextStyle(
                          fontFamily: 'Manrope',
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                          color: c.inkSoft,
                        ),
                        prefixIcon: Icon(Icons.lock_outline_rounded,
                            color: c.inkSoft),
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

              // --- Botón Acción Principal - Entrar ---
              // Botón sólido mejorado con mejor fondo y forma
              ActionPillButton(
                label: 'Entrar',
                busy: busy,
                onPressed: busy ? null : _submit,
              ),
              const SizedBox(height: 14),

              // --- Opciones de recuperación (solo si hay cloud) ---
              if (cloud)...[
                const SizedBox(height: 8),
                TextButton(
                  onPressed: busy ? null : () => _emailCode(recovery: true),
                  child: const Text('Olvidé mi contraseña'),
                ),
                const SizedBox(height: 6),
                TextButton(
                  onPressed: busy ? null : () => _emailCode(recovery: false),
                  child: const Text('Reenviar código de confirmación'),
                ),
                const SizedBox(height: 6),
                TextButton(
                  onPressed: busy ? null : () => _submit(),
                  child: const Text('Abrir un perfil local'),
                ),
                const SizedBox(height: 18),
              ],

              // --- Link para registrarse ---
              TextButton(
                onPressed: busy
                    ? null
                    : () => Navigator.pushReplacement(
                        context,
                        MaterialPageRoute(builder: (_) => const RegisterScreen())),
                child: const Text(
                  '¿No tienes cuenta? Regístrate',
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