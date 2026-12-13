import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../theme/app_colors.dart';
import '../widgets/common_widgets.dart';
import 'login_screen.dart';
import 'register_screen.dart';

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  Future<void> _google(BuildContext context) async {
    final error = await context.read<AuthProvider>().signInWithGoogle();
    if (error != null && context.mounted) {
      showToast(context, error, error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final busy = context.select<AuthProvider, bool>((a) => a.isBusy);
    final t = Theme.of(context).textTheme;

    return Scaffold(
      body: SafeArea(
        child: ResponsiveBody(
          child: FillScroll(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Spacer(),
                const Center(child: LogoMark(size: 76)),
                const SizedBox(height: 28),
                Text(
                  'Helpy',
                  textAlign: TextAlign.center,
                  style: t.headlineLarge?.copyWith(
                    fontSize: 40,
                    letterSpacing: -1.5,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Tu diario de nutrición.',
                  textAlign: TextAlign.center,
                  style: t.bodyLarge?.copyWith(color: inkSoft),
                ),
                const Spacer(),
                const SizedBox(height: 32),
                FilledButton(
                  onPressed: busy
                      ? null
                      : () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const RegisterScreen(),
                          ),
                        ),
                  child: const Text('Crear cuenta'),
                ),
                if (AuthProvider.googleClientId.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: busy ? null : () => _google(context),
                    icon: busy
                        ? const SizedBox.square(
                            dimension: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Text(
                            'G',
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                    label: Text(busy ? 'Conectando…' : 'Continuar con Google'),
                  ),
                ],
                const SizedBox(height: 16),
                TextButton(
                  onPressed: busy
                      ? null
                      : () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const LoginScreen(),
                          ),
                        ),
                  child: const Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(
                          text: '¿Ya tienes cuenta? ',
                          style: TextStyle(
                            color: inkSoft,
                            fontWeight: FontWeight.w400,
                          ),
                        ),
                        TextSpan(text: 'Inicia sesión'),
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
