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

  Future<void> _google(BuildContext context) async {
    final error = await context.read<AuthProvider>().signInWithGoogle();
    if (error != null && context.mounted) {
      showToast(context, error, error: true);
    }
  }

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
                      Row(
                        children: [
                          const HelpyLogotype(height: 26),
                          const Spacer(),
                          DecoratedBox(
                            decoration: BoxDecoration(
                              color: c.surface,
                              shape: BoxShape.circle,
                              border: Border.all(color: c.border),
                            ),
                            child: IconButton(
                              tooltip: 'Cambiar tema',
                              constraints: const BoxConstraints.tightFor(
                                width: 42,
                                height: 42,
                              ),
                              padding: EdgeInsets.zero,
                              onPressed: () => HelpyThemeController.instance
                                  .toggleFrom(Theme.of(context).brightness),
                              icon: Icon(
                                isDark
                                    ? Icons.light_mode_outlined
                                    : Icons.dark_mode_outlined,
                                size: 19,
                                color: c.ink,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const Spacer(),
                      const SizedBox(height: 12),
                      Text(
                        'BIENESTAR DIARIO · EN TU DISPOSITIVO',
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1.05,
                          color: c.inkFaint,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Tu nutrición y fuerza, con precisión Apple.',
                        style: TextStyle(
                          fontSize: 27,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -1.0,
                          height: 1.07,
                          color: c.ink,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Registra comidas, hidratación y sesiones en segundos, con control total de tus datos.',
                        style: TextStyle(
                          fontSize: 13.5,
                          height: 1.35,
                          color: c.inkSoft,
                        ),
                      ),
                      const SizedBox(height: 14),
                      BezelCard(
                        outerColor: c.bezelOuter,
                        outerBorderColor: c.border,
                        color: c.surface,
                        innerBorderColor: c.border,
                        padding: EdgeInsets.zero,
                        child: Column(
                          children: [
                            _WelcomeShowcaseRow(
                              index: '01',
                              title: 'Diario calórico y escáner',
                              subtitle:
                                  'Macros, código de barras y captura editable',
                              c: c,
                            ),
                            Divider(
                              height: 1,
                              indent: 16,
                              endIndent: 16,
                              color: c.border,
                            ),
                            _WelcomeShowcaseRow(
                              index: '02',
                              title: 'Entreno y mapa muscular',
                              subtitle:
                                  'Series, carga inteligente y fatiga por zona',
                              c: c,
                            ),
                            Divider(
                              height: 1,
                              indent: 16,
                              endIndent: 16,
                              color: c.border,
                            ),
                            _WelcomeShowcaseRow(
                              index: '03',
                              title: 'Privacidad local en SQLite',
                              subtitle:
                                  'Tus fotos y registros viven en tu dispositivo',
                              c: c,
                            ),
                          ],
                        ),
                      ),
                      const Spacer(),
                      const SizedBox(height: 18),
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
                      if (AuthProvider.googleClientId.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        OutlinedButton.icon(
                          onPressed: busy ? null : () => _google(context),
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size.fromHeight(48),
                            shape: const StadiumBorder(),
                          ),
                          icon: busy
                              ? const SizedBox.square(
                                  dimension: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Text(
                                  'G',
                                  style: TextStyle(
                                    fontSize: 17,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                          label: Text(
                            busy ? 'Conectando…' : 'Continuar con Google',
                          ),
                        ),
                      ],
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

class _WelcomeShowcaseRow extends StatelessWidget {
  const _WelcomeShowcaseRow({
    required this.index,
    required this.title,
    required this.subtitle,
    required this.c,
  });

  final String index;
  final String title;
  final String subtitle;
  final HelpyTokens c;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 2),
          child: Text(
            index,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.6,
              color: c.lime,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: c.ink,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: TextStyle(
                  fontSize: 12.5,
                  color: c.inkSoft,
                  height: 1.32,
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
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
