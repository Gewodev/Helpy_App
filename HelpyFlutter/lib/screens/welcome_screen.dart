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
        actionsPadding: const EdgeInsets.fromLTRB(20, 0, 20, 18),
        actions: [
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => Navigator.pop(dialog),
                  child: const Text('Cancelar'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton(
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
              ),
            ],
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

/// Minimalist editorial Welcome Screen with balanced typography and value card.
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
        body: Stack(
          children: [
            const Positioned.fill(child: HelpySubtleAuthBackdrop()),
            SafeArea(
              child: ResponsiveBody(
                child: FillScroll(
                  padding: const EdgeInsets.fromLTRB(24, 14, 24, 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          const LogoMark(size: 32),
                          const SizedBox(width: 9),
                          Text(
                            'Helpy',
                            style: TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 19,
                              fontWeight: FontWeight.w700,
                              letterSpacing: -0.4,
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
                      const Spacer(),
                      const _EditorialSummaryCard(),
                      const SizedBox(height: 28),
                      Text(
                        'Controla tu nutrición,\nhábitos y entreno.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 27,
                          height: 1.18,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.7,
                          color: c.ink,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'Un espacio claro y preciso para tus comidas, progreso y rutinas diarias.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 14.5,
                          height: 1.45,
                          color: c.inkSoft,
                        ),
                      ),
                      const Spacer(),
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
                      const SizedBox(height: 12),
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
                                fontFamily: 'Inter',
                                fontSize: 14,
                                fontWeight: FontWeight.w400,
                                color: c.inkSoft,
                              ),
                              children: [
                                TextSpan(
                                  text: 'Inicia sesión',
                                  style: TextStyle(
                                    fontFamily: 'Inter',
                                    fontWeight: FontWeight.w600,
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
          ],
        ),
      ),
    );
  }
}

class _EditorialSummaryCard extends StatelessWidget {
  const _EditorialSummaryCard();

  @override
  Widget build(BuildContext context) {
    final c = HelpyTokens.of(context);
    return BezelCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Resumen diario',
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: c.inkSoft,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '1,840 kcal',
                      style: TextStyle(
                        fontFamily: 'Inter',
                        fontSize: 28,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.8,
                        color: c.ink,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
              ),
              CircularProgressRing(
                progress: 0.74,
                size: 64,
                strokeWidth: 6,
                color: c.accent,
                trackColor: c.border,
                child: MacroFlameIcon(size: 22, color: c.ink),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Divider(height: 1, color: c.border),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _WelcomeMacroMetric(
                  icon: MacroDrumstickIcon(size: 16, color: c.protein),
                  label: 'Proteína',
                  value: '132g',
                  progress: 0.80,
                  color: c.protein,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _WelcomeMacroMetric(
                  icon: MacroWheatIcon(size: 16, color: c.carbs),
                  label: 'Carbos',
                  value: '196g',
                  progress: 0.68,
                  color: c.carbs,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _WelcomeMacroMetric(
                  icon: MacroAvocadoIcon(size: 16, color: c.fat),
                  label: 'Grasas',
                  value: '58g',
                  progress: 0.72,
                  color: c.fat,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
            decoration: BoxDecoration(
              color: c.tint,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: c.border),
            ),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.bolt_rounded, size: 17, color: c.ink),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        'Racha constante · 4 entrenos',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 12.5,
                          fontWeight: FontWeight.w500,
                          color: c.inkSoft,
                        ),
                      ),
                    ),
                  ],
                ),
                const HelpyStreakHeaderPill(
                  days: 12,
                  activeDays: [true, true, true, true, true, false, true],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _WelcomeMacroMetric extends StatelessWidget {
  const _WelcomeMacroMetric({
    required this.icon,
    required this.label,
    required this.value,
    required this.progress,
    required this.color,
  });

  final Widget icon;
  final String label;
  final String value;
  final double progress;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final c = HelpyTokens.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: c.border),
      ),
      child: Column(
        children: [
          CircularProgressRing(
            progress: progress,
            size: 42,
            strokeWidth: 4,
            color: color,
            trackColor: c.border,
            child: icon,
          ),
          const SizedBox(height: 8),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: c.ink,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
          const SizedBox(height: 2),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              label,
              maxLines: 1,
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 11.5,
                fontWeight: FontWeight.w500,
                color: c.inkSoft,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
