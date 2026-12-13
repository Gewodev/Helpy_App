import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../theme/app_colors.dart';
import 'login_screen.dart';
import 'register_screen.dart';

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  void _handleGoogleSignIn(BuildContext context) async {
    final auth = context.read<AuthProvider>();
    final error = await auth.signInWithGoogle();
    if (error != null && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error), backgroundColor: iosRed, behavior: SnackBarBehavior.floating),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: iosBgLight,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            children: [
              const Spacer(flex: 2),
              Container(
                width: 104, height: 104,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFFFF9500), Color(0xFFFF2D55)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(30),
                  boxShadow: [BoxShadow(color: const Color(0xFFFF2D55).withValues(alpha: 0.35), blurRadius: 28, offset: const Offset(0, 10))],
                ),
                child: const Icon(CupertinoIcons.heart_fill, color: pureWhite, size: 52),
              ),
              const SizedBox(height: 28),
              const Text(
                'Helpy',
                style: TextStyle(fontSize: 46, fontWeight: FontWeight.w900, color: darkText, letterSpacing: -1.8, height: 1),
              ),
              const SizedBox(height: 10),
              Text(
                'Tu ecosistema premium de salud\ny nutrición con IA',
                style: TextStyle(color: secondaryDarkText, fontSize: 17, fontWeight: FontWeight.w500, height: 1.35),
                textAlign: TextAlign.center,
              ),
              const Spacer(flex: 2),
              SizedBox(
                width: double.infinity,
                height: 56,
                child: ElevatedButton(
                  onPressed: () => Navigator.push(context, CupertinoPageRoute(builder: (_) => const RegisterScreen())),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: darkText, foregroundColor: pureWhite,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    elevation: 0,
                  ),
                  child: const Text('Crear una Cuenta', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600)),
                ),
              ),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                height: 56,
                child: Consumer<AuthProvider>(
                  builder: (context, auth, _) => ElevatedButton(
                    onPressed: auth.isLoading ? null : () => _handleGoogleSignIn(context),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: pureWhite, foregroundColor: darkText,
                      side: BorderSide(color: pureBlack.withValues(alpha: 0.08)),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      elevation: 0,
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          width: 24, height: 24,
                          decoration: const BoxDecoration(
                            shape: BoxShape.circle,
                            color: pureWhite,
                          ),
                          child: const Center(
                            child: Text('G', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: Color(0xFF4285F4), height: 1.1)),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Text(auth.isLoading ? 'Conectando...' : 'Continuar con Google', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 32),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text('¿Ya tienes cuenta?', style: TextStyle(color: secondaryDarkText, fontSize: 15)),
                  CupertinoButton(
                    padding: EdgeInsets.zero,
                    child: const Text('Inicia Sesión', style: TextStyle(color: iosBlue, fontWeight: FontWeight.w600, fontSize: 15)),
                    onPressed: () => Navigator.push(context, CupertinoPageRoute(builder: (_) => const LoginScreen())),
                  ),
                ],
              ),
              const Spacer(),
            ],
          ),
        ),
      ),
    );
  }
}
