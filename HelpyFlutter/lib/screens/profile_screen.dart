import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/app_provider.dart';
import '../providers/auth_provider.dart';
import '../services/gemini_service.dart';
import '../services/health_service.dart';
import '../theme/app_colors.dart';
import '../widgets/common_widgets.dart';
import 'onboarding_screen.dart';
import 'progress_screen.dart';

Future<void> showPhotoAiConfigDialog(BuildContext context) async {
  final gemini = GeminiService.instance;
  final controller = TextEditingController(
    text: gemini.hasCustomEndpoint ? gemini.effectiveEndpoint : '',
  );
  String? errorText;

  Future<void> submit(BuildContext dialogContext, StateSetter setState) async {
    final normalized = normalizePhotoEndpoint(controller.text);
    if (normalized == null) {
      setState(() {
        errorText =
            'Usa una URL HTTPS válida del Worker. No ingreses claves API.';
      });
      return;
    }
    try {
      await gemini.saveCustomEndpoint(normalized);
      if (dialogContext.mounted) Navigator.pop(dialogContext);
      if (context.mounted) {
        showToast(context, 'Estimación con IA configurada');
      }
    } catch (_) {
      if (dialogContext.mounted) {
        setState(() {
          errorText = 'No se pudo guardar la dirección en este dispositivo.';
        });
      }
    }
  }

  await showDialog<void>(
    context: context,
    builder: (dialog) => StatefulBuilder(
      builder: (dialogContext, setState) => AlertDialog(
        title: const Text('Estimación visual por foto'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Conecta el endpoint HTTPS de tu Worker de Helpy (photo-api). Tu clave de Gemini permanece segura en el servidor.',
                style: TextStyle(color: inkSoft, fontSize: 13),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: controller,
                keyboardType: TextInputType.url,
                textInputAction: TextInputAction.done,
                autocorrect: false,
                onChanged: (_) {
                  if (errorText != null) setState(() => errorText = null);
                },
                onSubmitted: (_) => submit(dialogContext, setState),
                decoration: InputDecoration(
                  labelText: 'URL del Worker HTTPS',
                  hintText: 'https://helpy-photo.workers.dev/estimate',
                  errorText: errorText,
                ),
              ),
            ],
          ),
        ),
        actions: [
          if (gemini.hasCustomEndpoint)
            TextButton(
              onPressed: () async {
                try {
                  await gemini.saveCustomEndpoint(null);
                  if (dialogContext.mounted) Navigator.pop(dialogContext);
                  if (context.mounted) {
                    showToast(context, 'Estimación con IA desactivada');
                  }
                } catch (_) {
                  if (dialogContext.mounted) {
                    setState(() {
                      errorText = 'No se pudo actualizar la configuración.';
                    });
                  }
                }
              },
              child: const Text('Desactivar'),
            ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => submit(dialogContext, setState),
            child: const Text('Guardar'),
          ),
        ],
      ),
    ),
  );
  controller.dispose();
}

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  Future<void> _rename(BuildContext context, AuthProvider auth) async {
    final controller = TextEditingController(text: auth.userName);
    final save = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: const Text('Editar nombre'),
        content: TextField(
          controller: controller,
          maxLength: 50,
          textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(labelText: 'Nombre'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog, false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialog, true),
            child: const Text('Guardar'),
          ),
        ],
      ),
    );
    final nextName = controller.text.trim();
    controller.dispose();
    if (save != true || nextName.length < 2 || !context.mounted) return;
    try {
      await auth.updateName(nextName);
    } catch (_) {
      if (context.mounted) {
        showToast(context, 'No se pudo actualizar el nombre.', error: true);
      }
    }
  }

  void _openLicenses(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (sheet) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(22, 6, 22, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Acerca de y licencias',
                      style: TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Cerrar',
                    onPressed: () => Navigator.pop(sheet),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              const Text(
                'Helpy guarda tu diario, hábitos, rutinas y miniaturas de comida en tu dispositivo de forma privada.',
                style: TextStyle(color: inkSoft),
              ),
              const SizedBox(height: 14),
              const _LicenseRow(
                'Catálogo nutricional base',
                'USDA FoodData Central (CC0 dominio público)',
              ),
              const _LicenseRow(
                'Búsqueda de productos y códigos',
                'Open Food Facts (ODbL 1.0)',
              ),
              const _LicenseRow(
                'Biblioteca de ejercicios',
                'Free Exercise DB (Unlicense dominio público)',
              ),
              const _LicenseRow(
                'Atlas anatómico muscular',
                'React Native Body Highlighter (Licencia MIT)',
              ),
              const _LicenseRow(
                'Tipografía',
                'Manrope (SIL Open Font License 1.1)',
              ),
            ],
          ),
        ),
      ),
    );
  }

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
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 32),
          children: [
            const PageTitle('Perfil'),
            const SizedBox(height: 18),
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
                  IconButton(
                    tooltip: 'Editar nombre',
                    onPressed: auth.userId == null
                        ? null
                        : () => _rename(context, auth),
                    icon: const Icon(Icons.edit_outlined, size: 19),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 22),
            Text('Progreso', style: text.headlineSmall),
            const SizedBox(height: 10),
            const ProgressChartsSection(),
            const SizedBox(height: 22),
            Text('Objetivo y medidas', style: text.headlineSmall),
            const SizedBox(height: 10),
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(profile.mainGoal, style: text.titleMedium),
                  const SizedBox(height: 6),
                  Text(
                    '${profile.weight.toStringAsFixed(1)} kg · ${profile.height.round()} cm · ${profile.age.round()} años · Meta ${profile.targetCalories} kcal',
                    style: const TextStyle(color: inkSoft),
                  ),
                  const SizedBox(height: 12),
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
            const SizedBox(height: 22),
            Text('Conexiones', style: text.headlineSmall),
            const SizedBox(height: 10),
            AppCard(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              child: Column(
                children: [
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(
                      Icons.directions_walk_rounded,
                      color: accent,
                    ),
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
                  const Divider(),
                  ValueListenableBuilder<int>(
                    valueListenable: GeminiService.instance.configRevision,
                    builder: (context, _, _) {
                      final gemini = GeminiService.instance;
                      return ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(
                          Icons.auto_awesome_outlined,
                          color: accent,
                        ),
                        title: const Text('Estimación visual por foto'),
                        subtitle: Text(
                          gemini.isConfigured
                              ? 'Activa · ${gemini.configuredHost} (consentimiento previo)'
                              : 'Modo local activo · Toca para conectar tu Worker HTTPS',
                        ),
                        trailing: const Icon(Icons.chevron_right_rounded),
                        onTap: () => showPhotoAiConfigDialog(context),
                      );
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            AppCard(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
              onTap: () => _openLicenses(context),
              child: const ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(Icons.info_outline_rounded, color: accent),
                title: Text('Acerca de y licencias'),
                trailing: Icon(Icons.chevron_right_rounded),
              ),
            ),
            const SizedBox(height: 18),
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

class _LicenseRow extends StatelessWidget {
  const _LicenseRow(this.title, this.detail);

  final String title;
  final String detail;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
        ),
        Text(detail, style: const TextStyle(color: inkSoft, fontSize: 12.5)),
      ],
    ),
  );
}
