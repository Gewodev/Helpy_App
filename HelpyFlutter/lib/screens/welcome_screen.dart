import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../theme/app_colors.dart';
import '../theme/theme_controller.dart';
import '../widgets/common_widgets.dart';
import 'login_screen.dart';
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

/// Minimalist Cal AI-inspired Welcome Screen with illustrative Helpy scanner preview.
class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final c = HelpyTokens.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;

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
        backgroundColor: c.canvas,
        body: SafeArea(
          child: ResponsiveBody(
            child: FillScroll(
              padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      const LogoMark(size: 32),
                      const SizedBox(width: 8),
                      Text(
                        'Helpy',
                        style: TextStyle(
                          fontFamily: 'Manrope',
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.6,
                          color: c.ink,
                        ),
                      ),
                      const Spacer(),
                      IconButton.outlined(
                        tooltip: 'Cambiar tema',
                        onPressed: () => HelpyThemeController.instance
                            .toggleFrom(Theme.of(context).brightness),
                        style: IconButton.styleFrom(
                          minimumSize: const Size.square(40),
                          side: BorderSide(color: c.border),
                          backgroundColor: c.surface,
                        ),
                        icon: Icon(
                          isDark
                              ? Icons.light_mode_outlined
                              : Icons.dark_mode_outlined,
                          size: 19,
                          color: c.ink,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  const Expanded(
                    child: Center(child: _PhoneScannerPreviewCard()),
                  ),
                  const SizedBox(height: 22),
                  Text(
                    'Controlar tu\nnutrición, simple.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: 'Manrope',
                      fontSize: 31,
                      height: 1.12,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -1.1,
                      color: c.ink,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Registra comidas, hábitos y entrenamiento en segundos.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: 'Manrope',
                      fontSize: 14.5,
                      height: 1.38,
                      color: c.inkSoft,
                    ),
                  ),
                  const SizedBox(height: 24),
                  ActionPillButton(
                    label: 'Comenzar',
                    icon: Icons.arrow_forward_rounded,
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute<void>(
                        builder: (_) => const RegisterScreen(),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Center(
                    child: TextButton(
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute<void>(
                          builder: (_) => const LoginScreen(),
                        ),
                      ),
                      style: TextButton.styleFrom(
                        foregroundColor: c.inkSoft,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                      ),
                      child: Text.rich(
                        TextSpan(
                          text: '¿Ya tienes cuenta? ',
                          style: TextStyle(
                            fontFamily: 'Manrope',
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                            color: c.inkSoft,
                          ),
                          children: [
                            TextSpan(
                              text: 'Inicia sesión',
                              style: TextStyle(
                                fontFamily: 'Manrope',
                                fontWeight: FontWeight.w800,
                                color: c.ink,
                              ),
                            ),
                          ],
                        ),
                        textAlign: TextAlign.center,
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

class _PhoneScannerPreviewCard extends StatelessWidget {
  const _PhoneScannerPreviewCard();

  @override
  Widget build(BuildContext context) {
    final c = HelpyTokens.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 248),
      child: Container(
        decoration: BoxDecoration(
          color: const Color(0xFF121316),
          borderRadius: BorderRadius.circular(38),
          border: Border.all(
            color: isDark ? const Color(0xFF34363E) : const Color(0xFF27272A),
            width: 5,
          ),
          boxShadow: [
            if (!isDark)
              BoxShadow(
                color: const Color(0xFF18181B).withValues(alpha: 0.16),
                blurRadius: 28,
                offset: const Offset(0, 14),
              ),
          ],
        ),
        padding: const EdgeInsets.all(12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Dynamic Island pill
            Center(
              child: Container(
                width: 68,
                height: 18,
                decoration: BoxDecoration(
                  color: Colors.black,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            ),
            const SizedBox(height: 12),
            // Simulated viewfinder frame
            Container(
              height: 182,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(22),
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFF262A33), Color(0xFF191B21)],
                ),
              ),
              child: Stack(
                children: [
                  Positioned.fill(
                    child: CustomPaint(painter: _MockReticlePainter()),
                  ),
                  Center(
                    child: Container(
                      width: 82,
                      height: 82,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: const Color(0xFFFFFFFF).withValues(alpha: 0.08),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.24),
                          width: 1.5,
                        ),
                      ),
                      child: const Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          MacroFlameIcon(size: 24, color: Colors.white),
                          SizedBox(height: 2),
                          Text(
                            '480 kcal',
                            style: TextStyle(
                              fontFamily: 'Manrope',
                              fontSize: 12.5,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                              fontFeatures: [FontFeature.tabularFigures()],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Positioned(
                    left: 10,
                    right: 10,
                    bottom: 10,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 7,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceAround,
                          children: [
                            _MiniPreviewMacro(
                              icon: MacroDrumstickIcon(size: 13),
                              label: '34g',
                            ),
                            SizedBox(width: 12),
                            _MiniPreviewMacro(
                              icon: MacroWheatIcon(size: 13),
                              label: '42g',
                            ),
                            SizedBox(width: 12),
                            _MiniPreviewMacro(
                              icon: MacroAvocadoIcon(size: 13),
                              label: '16g',
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            // Bottom shutter pill preview
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Icon(
                  Icons.qr_code_scanner_rounded,
                  color: Colors.white.withValues(alpha: 0.72),
                  size: 18,
                ),
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white,
                    border: Border.all(color: c.border, width: 2.5),
                  ),
                ),
                Icon(
                  Icons.photo_library_outlined,
                  color: Colors.white.withValues(alpha: 0.72),
                  size: 18,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _MiniPreviewMacro extends StatelessWidget {
  const _MiniPreviewMacro({required this.icon, required this.label});
  final Widget icon;
  final String label;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      icon,
      const SizedBox(width: 4),
      Text(
        label,
        style: const TextStyle(
          fontFamily: 'Manrope',
          fontSize: 11.5,
          fontWeight: FontWeight.w800,
          color: Color(0xFF18181B),
          fontFeatures: [FontFeature.tabularFigures()],
        ),
      ),
    ],
  );
}

class _MockReticlePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = Colors.white.withValues(alpha: 0.65)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round;
    const pad = 22.0;
    const len = 18.0;
    final r = Rect.fromLTRB(pad, pad, size.width - pad, size.height - 46);
    // Top-left
    canvas.drawPath(
      Path()
        ..moveTo(r.left, r.top + len)
        ..lineTo(r.left, r.top)
        ..lineTo(r.left + len, r.top),
      p,
    );
    // Top-right
    canvas.drawPath(
      Path()
        ..moveTo(r.right - len, r.top)
        ..lineTo(r.right, r.top)
        ..lineTo(r.right, r.top + len),
      p,
    );
    // Bottom-left
    canvas.drawPath(
      Path()
        ..moveTo(r.left, r.bottom - len)
        ..lineTo(r.left, r.bottom)
        ..lineTo(r.left + len, r.bottom),
      p,
    );
    // Bottom-right
    canvas.drawPath(
      Path()
        ..moveTo(r.right - len, r.bottom)
        ..lineTo(r.right, r.bottom)
        ..lineTo(r.right, r.bottom - len),
      p,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
