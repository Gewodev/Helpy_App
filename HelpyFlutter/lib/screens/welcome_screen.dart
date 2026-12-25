import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../theme/app_colors.dart';
import '../theme/theme_controller.dart';
import '../widgets/common_widgets.dart';
import 'login_screen.dart';
import 'register_screen.dart';

/// Primera pantalla: qué hace Helpy en tres líneas y cómo empezar.
class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final c = HelpyTokens.of(context);
    final text = Theme.of(context).textTheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    void open(Widget screen) => Navigator.push(
      context,
      MaterialPageRoute<void>(builder: (_) => screen),
    );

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
            child: RevealGroup(
              child: FillScroll(
                padding: const EdgeInsets.fromLTRB(24, 6, 24, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Align(
                      alignment: Alignment.centerRight,
                      child: CircleIconButton(
                        icon: isDark
                            ? CupertinoIcons.sun_max
                            : CupertinoIcons.moon,
                        tooltip: 'Cambiar tema',
                        onPressed: () => HelpyThemeController.instance
                            .toggleFrom(Theme.of(context).brightness),
                      ),
                    ),
                    const Spacer(),
                    const SizedBox(height: 12),
                    const Reveal(
                      order: 0,
                      child: Center(child: LogoMark(size: 84)),
                    ),
                    const SizedBox(height: 22),
                    LetterReveal(
                      'Te damos la bienvenida a Helpy',
                      textAlign: TextAlign.center,
                      style: text.headlineLarge?.copyWith(fontSize: 32),
                      delay: const Duration(milliseconds: 120),
                    ),
                    const SizedBox(height: 36),
                    Reveal(
                      order: 4,
                      child: _Feature(
                        icon: Icons.restaurant_rounded,
                        color: c.carbs,
                        title: 'Come con claridad',
                        detail:
                            'Busca, escanea o fotografía tu comida y mira sus calorías y macros.',
                      ),
                    ),
                    Reveal(
                      order: 5,
                      child: _Feature(
                        icon: Icons.fitness_center_rounded,
                        color: c.protein,
                        title: 'Entrena con guía',
                        detail:
                            'Rutinas, series y descansos, con el mapa de los músculos que trabajas.',
                      ),
                    ),
                    Reveal(
                      order: 6,
                      child: _Feature(
                        icon: CupertinoIcons.checkmark_circle_fill,
                        color: c.steps,
                        title: 'Sostén tus hábitos',
                        detail:
                            'Agua, pasos y rutinas diarias en un solo lugar.',
                      ),
                    ),
                    const Spacer(flex: 2),
                    const SizedBox(height: 12),
                    ActionPillButton(
                      label: 'Comenzar',
                      onPressed: () => open(const RegisterScreen()),
                    ),
                    const SizedBox(height: 6),
                    TextButton(
                      onPressed: () => open(const LoginScreen()),
                      style: TextButton.styleFrom(
                        minimumSize: const Size.fromHeight(48),
                      ),
                      child: Text.rich(
                        TextSpan(
                          text: '¿Ya tienes cuenta? ',
                          style: TextStyle(
                            color: c.inkSoft,
                            fontWeight: FontWeight.w400,
                          ),
                          children: [
                            TextSpan(
                              text: 'Inicia sesión',
                              style: TextStyle(
                                color: c.ink,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Feature extends StatelessWidget {
  const _Feature({
    required this.icon,
    required this.color,
    required this.title,
    required this.detail,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String detail;

  @override
  Widget build(BuildContext context) {
    final c = HelpyTokens.of(context);
    final text = Theme.of(context).textTheme;
    return MergeSemantics(
      child: Padding(
        padding: const EdgeInsets.only(bottom: 22),
        child: Row(
          children: [
            SizedBox(width: 48, child: Icon(icon, size: 32, color: color)),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: text.titleMedium),
                  const SizedBox(height: 1),
                  Text(
                    detail,
                    style: text.bodyMedium?.copyWith(color: c.inkSoft),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
