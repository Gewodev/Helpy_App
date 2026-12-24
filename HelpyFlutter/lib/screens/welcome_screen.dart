import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../theme/app_colors.dart';
import '../theme/theme_controller.dart';
import '../widgets/common_widgets.dart';
import 'login_screen.dart';
import 'register_screen.dart';
import 'main_shell.dart';

class WelcomeScreen extends StatefulWidget {
  const WelcomeScreen({super.key});

  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen> {
  bool _listening = false;

  @override
  void initState() {
    super.initState();
    _startListening();
  }

  @override
  void didUpdateWidget(covariant WelcomeScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    _startListening();
  }

  void _startListening() {
    if (_listening) return;
    _listening = true;
    final auth = context.read<AuthProvider>();
    auth.addListener(_onAuthChanged);
  }

  void _onAuthChanged() {
    if (context.mounted && context.read<AuthProvider>().isLoggedIn) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const MainShell()),
      );
    }
  }

  @override
  void dispose() {
    context.read<AuthProvider>().removeListener(_onAuthChanged);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = HelpyTokens.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final auth = context.watch<AuthProvider>();
    final busy = auth.isBusy;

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
        body: Stack(
          children: [
            // --- Fondo limpio con un solo círculo decorativo ---
            Positioned.fill(
              child: CustomPaint(
                painter: _WelcomeBackgroundPainter(tokens: c, isDark: isDark),
              ),
            ),
            // --- Contenido principal centrado ---
            SafeArea(
              child: ResponsiveBody(
                child: FillScroll(
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      const Spacer(flex: 2),

                      // --- ISÓLOGO compacto ---
                      const Center(child: LogoMark(size: 64)),
                      const SizedBox(height: 20),

                      // --- Título fitness profesional ---
                      Text(
                        'HELPY',
                        style: TextStyle(
                          fontFamily: 'Manrope',
                          fontSize: 34,
                          fontWeight: FontWeight.w800,
                          color: c.ink,
                          letterSpacing: 6,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'TRAIN · EAT · TRACK',
                        style: TextStyle(
                          fontFamily: 'Manrope',
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: c.lime,
                          letterSpacing: 4,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 14),

                      // --- Subtítulo centrado ---
                      Text(
                        'Tu diario de comida, hábitos y entrenamiento.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontFamily: 'Manrope',
                          fontSize: 15,
                          fontWeight: FontWeight.w500,
                          color: c.inkSoft,
                          height: 1.5,
                        ),
                      ),
                      const Spacer(flex: 3),

                      // --- ACCIÓN PRINCIPAL: Crear cuenta ---
                      ActionPillButton(
                        label: 'Crear cuenta',
                        onPressed: busy
                            ? null
                            : () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => const RegisterScreen(),
                                ),
                              ),
                      ),
                      const SizedBox(height: 12),

                      // --- ACCIÓN SECUNDARIA: Iniciar sesión ---
                      TactileTap(
                        enabled: !busy,
                        child: Material(
                          color: c.surface,
                          shape: StadiumBorder(
                            side: BorderSide(color: c.border, width: 1.5),
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: InkWell(
                            onTap: busy
                                ? null
                                : () => Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => const LoginScreen(),
                                    ),
                                  ),
                            child: Container(
                              padding: const EdgeInsets.fromLTRB(22, 12, 22, 12),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    'Iniciar sesión',
                                    style: TextStyle(
                                      fontFamily: 'Manrope',
                                      fontSize: 15.5,
                                      fontWeight: FontWeight.w700,
                                      color: c.ink,
                                      letterSpacing: -0.3,
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  Icon(
                                    Icons.arrow_forward_ios_rounded,
                                    size: 14,
                                    color: c.inkSoft,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),

                      // --- CUENTA DE DEMOSTRACIÓN ---
                      TactileTap(
                        enabled: !busy,
                        child: Material(
                          color: c.tint,
                          shape: const StadiumBorder(),
                          clipBehavior: Clip.antiAlias,
                          child: InkWell(
                            onTap: busy
                                ? null
                                : () async {
                                    final error = await auth.createDemoAccount();
                                    if (error != null) {
                                      showToast(context, error, error: true);
                                      return;
                                    }
                                    // Navegar directamente al home tras login exitoso
                                    if (context.mounted) {
                                      Navigator.of(context).pushReplacement(
                                        MaterialPageRoute(
                                          builder: (_) => const MainShell(),
                                        ),
                                      );
                                    }
                                  },
                            child: Container(
                              padding: const EdgeInsets.fromLTRB(22, 12, 22, 12),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.person_add_rounded,
                                    size: 18,
                                    color: c.accent,
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    'Cuenta demo',
                                    style: TextStyle(
                                      fontFamily: 'Manrope',
                                      fontSize: 15.5,
                                      fontWeight: FontWeight.w700,
                                      color: c.accent,
                                      letterSpacing: -0.3,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),

                      const Spacer(flex: 2),

                      // --- Cambiar tema (discreto) ---
                      IconButton.outlined(
                        tooltip: 'Cambiar tema',
                        onPressed: () =>
                            HelpyThemeController.instance
                                .toggleFrom(Theme.of(context).brightness),
                        icon: Icon(
                          isDark
                              ? Icons.light_mode_outlined
                              : Icons.dark_mode_outlined,
                          size: 20,
                          color: c.inkSoft,
                        ),
                      ),
                      const SizedBox(height: 16),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// --- Painter de fondo con un solo círculo decorativo ---
class _WelcomeBackgroundPainter extends CustomPainter {
  const _WelcomeBackgroundPainter({
    required this.tokens,
    required this.isDark,
  });

  final HelpyTokens tokens;
  final bool isDark;

  @override
  void paint(Canvas canvas, Size size) {
    final bgColor = isDark ? tokens.canvas : Color(0xFFF8F9FA);

    // Fondo base
    final basePaint = Paint()..color = bgColor;
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, size.height), basePaint);

    // Un solo círculo decorativo sutil
    final ringPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = tokens.border.withValues(alpha: isDark ? 0.3 : 0.45);

    canvas.drawCircle(
      Offset(size.width * 0.82, size.height * 0.22),
      size.width * 0.22,
      ringPaint,
    );
  }

  @override
  bool shouldRepaint(_WelcomeBackgroundPainter oldDelegate) =>
      oldDelegate.tokens != tokens || oldDelegate.isDark != isDark;
}