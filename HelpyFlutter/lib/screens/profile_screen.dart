import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/app_provider.dart';
import '../providers/auth_provider.dart';
import '../services/health_service.dart';
import '../theme/app_colors.dart';
import '../widgets/common_widgets.dart';
import 'onboarding_screen.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  Future<void> _logout(BuildContext context) async {
    final auth = context.read<AuthProvider>();
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: const Text('¿Cerrar sesión?'),
        content: const Text('Tu diario quedará guardado en este dispositivo.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog, false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialog, true),
            child: const Text('Cerrar sesión'),
          ),
        ],
      ),
    );
    if (confirm != true) return;
    try {
      await auth.logout();
    } catch (_) {
      if (context.mounted) {
        showToast(context, 'No se pudo cerrar la sesión.', error: true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final app = context.watch<AppProvider>();
    final profile = app.profile;
    final text = Theme.of(context).textTheme;
    final healthName = Theme.of(context).platform == TargetPlatform.iOS
        ? 'Apple Salud'
        : 'Health Connect';

    return SafeArea(
      child: ResponsiveBody(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(22, 20, 22, 32),
          children: [
            const PageTitle('Perfil'),
            const SizedBox(height: 22),
            AppCard(
              color: fill,
              child: Row(
                children: [
                  const LogoMark(size: 48),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(auth.userName, style: text.titleMedium),
                        Text(auth.userEmail, style: text.bodyMedium),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            Text('Objetivo y medidas', style: text.headlineSmall),
            const SizedBox(height: 10),
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(profile.mainGoal, style: text.titleMedium),
                  const SizedBox(height: 6),
                  Text(
                    '${profile.weight.toStringAsFixed(1)} kg · ${profile.height.round()} cm · ${profile.age.round()} años',
                    style: const TextStyle(color: inkSoft),
                  ),
                  const SizedBox(height: 16),
                  TextButton.icon(
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const OnboardingScreen(editing: true),
                      ),
                    ),
                    icon: const Icon(Icons.edit_outlined, size: 18),
                    label: const Text('Editar objetivo y medidas'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            Text('Conexiones', style: text.headlineSmall),
            const SizedBox(height: 10),
            AppCard(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              child: ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.directions_walk_rounded),
                title: Text(healthName),
                subtitle: Text(switch (app.steps.status) {
                  StepsStatus.ok => 'Pasos disponibles en el diario',
                  StepsStatus.noData => 'Sin mediciones de hoy',
                  StepsStatus.unavailable =>
                    'No disponible en este dispositivo',
                  _ => 'Permiso de lectura pendiente',
                }),
                trailing: IconButton(
                  tooltip: 'Comprobar conexión de pasos',
                  onPressed: app.stepsLoading
                      ? null
                      : () => app.syncSteps(requestPermission: true),
                  icon: const Icon(Icons.link_rounded),
                ),
              ),
            ),
            const SizedBox(height: 22),
            OutlinedButton.icon(
              onPressed: () => _logout(context),
              icon: const Icon(Icons.logout_rounded, size: 20),
              label: const Text('Cerrar sesión'),
            ),
          ],
        ),
      ),
    );
  }
}
