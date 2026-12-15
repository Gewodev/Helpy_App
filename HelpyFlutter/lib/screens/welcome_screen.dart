import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../theme/app_colors.dart';
import '../theme/theme_controller.dart';
import '../widgets/common_widgets.dart';
import 'login_screen.dart';
import 'register_screen.dart';

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final c = HelpyTokens.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final busy = context.select<AuthProvider, bool>((a) => a.isBusy);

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
            Positioned.fill(
              child: IgnorePointer(
                child: CustomPaint(
                  painter: _WelcomeBackdropPainter(tokens: c, isDark: isDark),
                ),
              ),
            ),
            SafeArea(
              child: ResponsiveBody(
                child: FillScroll(
                  padding: const EdgeInsets.fromLTRB(22, 12, 22, 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Align(
                        alignment: Alignment.centerRight,
                        child: IconButton.outlined(
                          tooltip: 'Cambiar tema',
                          onPressed: () => HelpyThemeController.instance
                              .toggleFrom(Theme.of(context).brightness),
                          icon: Icon(
                            isDark
                                ? Icons.light_mode_outlined
                                : Icons.dark_mode_outlined,
                          ),
                        ),
                      ),
                      const Spacer(),
                      const SizedBox(height: 20),
                      const Center(child: LogoMark(size: 74)),
                      const SizedBox(height: 18),
                      const Center(child: HelpyLogotype(height: 40)),
                      const SizedBox(height: 18),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        child: Text(
                          'Comidas, hábitos y entreno en un solo diario.',
                          textAlign: TextAlign.center,
                          style: Theme.of(
                            context,
                          ).textTheme.titleMedium?.copyWith(color: c.inkSoft),
                        ),
                      ),
                      const Spacer(),
                      const SizedBox(height: 24),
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
                      const SizedBox(height: 8),
                      TactileTap(
                        enabled: !busy,
                        child: OutlinedButton(
                          onPressed: busy
                              ? null
                              : () => Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => const LoginScreen(),
                                  ),
                                ),
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size.fromHeight(48),
                            shape: const StadiumBorder(),
                            backgroundColor: c.surface,
                            side: BorderSide(color: c.border),
                          ),
                          child: const Text('Iniciar sesión'),
                        ),
                      ),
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

class _WelcomeBackdropPainter extends CustomPainter {
  const _WelcomeBackdropPainter({required this.tokens, required this.isDark});

  final HelpyTokens tokens;
  final bool isDark;

  @override
  void paint(Canvas canvas, Size size) {
    final anchor = Offset(size.width * 0.88, size.height * 0.10);
    final ringPaint = Paint()
      ..color = tokens.border.withValues(alpha: isDark ? 0.45 : 0.65)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;
    canvas.drawCircle(anchor, size.width * 0.34, ringPaint);
    canvas.drawCircle(anchor, size.width * 0.56, ringPaint);
    canvas.drawCircle(anchor, size.width * 0.78, ringPaint);
  }

  @override
  bool shouldRepaint(covariant _WelcomeBackdropPainter oldDelegate) =>
      oldDelegate.tokens != tokens || oldDelegate.isDark != isDark;
}
