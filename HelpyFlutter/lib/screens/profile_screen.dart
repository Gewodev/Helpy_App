import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../database/database_helper.dart';
import '../providers/app_provider.dart';
import '../providers/auth_provider.dart';
import '../services/gemini_service.dart';
import '../services/health_service.dart';
import '../theme/app_colors.dart';
import '../theme/theme_controller.dart';
import '../widgets/common_widgets.dart';
import 'onboarding_screen.dart';
import 'progress_screen.dart';
import 'register_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  int _section = 0;
  bool _savingBackup = false;

  Future<void> _saveBackup() async {
    final backup = context.read<AuthProvider>().backup;
    if (backup == null || _savingBackup) return;
    final approved = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: const Text('Guardar copia privada'),
        content: const Text(
          'Tu cuenta guardará una copia de tus registros y medidas, sin fotos. Esta copia reemplaza la anterior.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialog, true),
            child: const Text('Guardar'),
          ),
        ],
      ),
    );
    if (!mounted || approved != true || _savingBackup) return;
    setState(() => _savingBackup = true);
    try {
      await backup.save();
      if (mounted) showToast(context, 'Copia privada guardada.');
    } catch (_) {
      if (mounted) {
        showToast(
          context,
          'No se pudo guardar la copia. Vuelve a iniciar sesión o inténtalo más tarde.',
          error: true,
        );
      }
    } finally {
      if (mounted) setState(() => _savingBackup = false);
    }
  }

  Future<void> _pickAvatarPhoto(BuildContext context, AppProvider app) async {
    final choice =
        await showModalBottomSheet<({ImageSource? source, bool remove})>(
          context: context,
          builder: (sheet) => SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'Foto de perfil',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 10),
                  ListTile(
                    leading: const Icon(Icons.photo_camera_outlined),
                    title: const Text('Tomar foto'),
                    onTap: () => Navigator.pop(sheet, (
                      source: ImageSource.camera,
                      remove: false,
                    )),
                  ),
                  ListTile(
                    leading: const Icon(Icons.photo_library_outlined),
                    title: const Text('Elegir de la galería'),
                    onTap: () => Navigator.pop(sheet, (
                      source: ImageSource.gallery,
                      remove: false,
                    )),
                  ),
                  if (app.profilePhoto != null)
                    ListTile(
                      leading: Icon(
                        Icons.delete_outline_rounded,
                        color: HelpyTokens.of(sheet).danger,
                      ),
                      title: Text(
                        'Quitar foto',
                        style: TextStyle(color: HelpyTokens.of(sheet).danger),
                      ),
                      onTap: () =>
                          Navigator.pop(sheet, (source: null, remove: true)),
                    ),
                ],
              ),
            ),
          ),
        );
    if (choice == null || !context.mounted) return;
    if (choice.remove) {
      await app.saveProfilePhoto(null);
      return;
    }
    final src = choice.source;
    if (src == null) return;
    try {
      final picked = await ImagePicker().pickImage(
        source: src,
        maxWidth: 320,
        maxHeight: 320,
        imageQuality: 78,
        requestFullMetadata: false,
      );
      if (picked == null || !context.mounted) return;
      final bytes = await picked.readAsBytes();
      if (bytes.length > DatabaseHelper.maxAvatarBytes) {
        if (context.mounted) {
          showToast(context, 'Elige una imagen más ligera.', error: true);
        }
        return;
      }
      await app.saveProfilePhoto(Uint8List.fromList(bytes));
    } catch (_) {
      if (context.mounted) {
        showToast(
          context,
          'No se pudo guardar la foto de perfil.',
          error: true,
        );
      }
    }
  }

  Future<void> _openBodyMetricsModal(
    BuildContext context,
    AppProvider app,
  ) async {
    var weight = app.profile.weight;
    var height = app.profile.height;
    var saving = false;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (sheet) => StatefulBuilder(
        builder: (sheetContext, setModal) {
          final c = HelpyTokens.of(sheetContext);
          return SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(22, 8, 22, 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Registrar medidas',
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
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: _MetricStepperTile(
                          label: 'Peso',
                          value: '${weight.toStringAsFixed(1)} kg',
                          c: c,
                          onMinus: weight <= 30
                              ? null
                              : () => setModal(
                                  () => weight = double.parse(
                                    (weight - 0.5)
                                        .clamp(30, 250)
                                        .toStringAsFixed(1),
                                  ),
                                ),
                          onPlus: weight >= 250
                              ? null
                              : () => setModal(
                                  () => weight = double.parse(
                                    (weight + 0.5)
                                        .clamp(30, 250)
                                        .toStringAsFixed(1),
                                  ),
                                ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _MetricStepperTile(
                          label: 'Estatura',
                          value: '${height.round()} cm',
                          c: c,
                          onMinus: height <= 100
                              ? null
                              : () => setModal(
                                  () => height = (height - 1).clamp(100, 240),
                                ),
                          onPlus: height >= 240
                              ? null
                              : () => setModal(
                                  () => height = (height + 1).clamp(100, 240),
                                ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  ActionPillButton(
                    label: saving ? 'Guardando…' : 'Guardar medidas',
                    busy: saving,
                    icon: Icons.check_rounded,
                    onPressed: saving
                        ? null
                        : () async {
                            setModal(() => saving = true);
                            try {
                              await app.logBodyMetrics(
                                weight: weight,
                                height: height,
                              );
                              if (sheetContext.mounted) Navigator.pop(sheet);
                            } catch (_) {
                              if (sheetContext.mounted) {
                                setModal(() => saving = false);
                                showToast(
                                  sheetContext,
                                  'No se pudieron guardar las medidas.',
                                  error: true,
                                );
                              }
                            }
                          },
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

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
    final c = HelpyTokens.of(context);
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
              Text(
                'Helpy guarda tu diario, hábitos, rutinas y miniaturas de comida en tu dispositivo de forma privada.',
                style: TextStyle(color: c.inkSoft),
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
                'Animaciones anatómicas de ejercicios',
                'bryllim/workout-guide (MIT · commit aac59922) y Everkinetic (CC BY-SA 4.0)',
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

  void _openHealthConnectSheet(
    BuildContext context,
    AppProvider app,
    String healthName,
  ) {
    final c = HelpyTokens.of(context);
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
                  Expanded(
                    child: Text(
                      '$healthName y relojes',
                      style: const TextStyle(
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
              Text(
                'Helpy se conecta de forma oficial mediante $healthName para leer pasos, calorías activas e hidratación desde tu reloj (Honor Health, Huawei Health, Samsung Health, Garmin, Xiaomi/Zepp o Wear OS) y sincronizar los vasos de agua que registres.',
                style: TextStyle(color: c.inkSoft, height: 1.4),
              ),
              const SizedBox(height: 14),
              AppCard(
                color: c.tint,
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Cómo vincular tu reloj Honor / Android',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        color: c.ink,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '1. Abre Honor Health (o tu app de reloj) → Yo → Ajustes / Compartir datos → Health Connect y activa Pasos, Calorías y Agua.\n'
                      '2. Toca «Conectar y sincronizar» abajo para conceder permisos a Helpy en Health Connect.',
                      style: TextStyle(
                        color: c.inkSoft,
                        fontSize: 13,
                        height: 1.45,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: app.stepsLoading
                    ? null
                    : () async {
                        Navigator.pop(sheet);
                        await app.syncSteps(requestPermission: true);
                      },
                icon: const Icon(Icons.sync_rounded),
                label: const Text('Conectar y sincronizar ahora'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _openPhotoAiInfo(BuildContext context, String? host) {
    final c = HelpyTokens.of(context);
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
                      'Estimación visual por foto',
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
              Text(
                host != null
                    ? 'Servicio conectado en compilación: $host.'
                    : 'Modo local activo: esta compilación no envía imágenes a ningún servidor externo.',
                style: TextStyle(fontWeight: FontWeight.w700, color: c.ink),
              ),
              const SizedBox(height: 10),
              Text(
                'Cuando el servicio está habilitado, Helpy solicita tu consentimiento explícito mostrando el dominio de destino antes de cada envío, reduce el tamaño de la foto y calcula las calorías usando únicamente el catálogo nutricional verificado.',
                style: TextStyle(color: c.inkSoft),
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
    final c = HelpyTokens.of(context);
    final auth = context.watch<AuthProvider>();
    final app = context.watch<AppProvider>();
    final profile = app.profile;
    final text = Theme.of(context).textTheme;
    final healthName = Theme.of(context).platform == TargetPlatform.iOS
        ? 'Apple Salud'
        : 'Health Connect';
    final photoHost = GeminiService.instance.configuredHost;

    return SafeArea(
      child: ResponsiveBody(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 32),
          children: [
            PageTitle(
              _section == 0 ? 'Perfil' : 'Progreso',
              subtitle: _section == 0
                  ? 'Cuenta, metas y preferencias'
                  : 'Tendencias de calorías, peso e hidratación',
            ),
            const SizedBox(height: 14),
            SegmentedButton<int>(
              showSelectedIcon: false,
              segments: const [
                ButtonSegment(
                  value: 0,
                  icon: Icon(Icons.person_outline_rounded, size: 18),
                  label: Text('Mi cuenta'),
                ),
                ButtonSegment(
                  value: 1,
                  icon: Icon(Icons.bar_chart_rounded, size: 18),
                  label: Text('Progreso'),
                ),
              ],
              selected: {_section},
              onSelectionChanged: (v) => setState(() => _section = v.single),
            ),
            const SizedBox(height: 18),
            if (_section == 1)
              const ProgressScreen(embedded: true)
            else ...[
              BezelCard(
                outerColor: c.bezelOuter,
                outerBorderColor: c.border,
                color: c.surface,
                innerBorderColor: c.border,
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    GestureDetector(
                      onTap: () => _pickAvatarPhoto(context, app),
                      child: Semantics(
                        button: true,
                        label: 'Cambiar foto de perfil',
                        child: Stack(
                          clipBehavior: Clip.none,
                          children: [
                            ClipOval(
                              child: SizedBox.square(
                                dimension: 54,
                                child: app.profilePhoto != null
                                    ? Image.memory(
                                        app.profilePhoto!,
                                        fit: BoxFit.cover,
                                        gaplessPlayback: true,
                                      )
                                    : DecoratedBox(
                                        decoration: BoxDecoration(
                                          color: c.tint,
                                          shape: BoxShape.circle,
                                        ),
                                        child: const Center(
                                          child: LogoMark(size: 36),
                                        ),
                                      ),
                              ),
                            ),
                            Positioned(
                              right: -2,
                              bottom: -2,
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  color: c.accent,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: c.surface,
                                    width: 1.5,
                                  ),
                                ),
                                child: Padding(
                                  padding: const EdgeInsets.all(4),
                                  child: Icon(
                                    Icons.photo_camera_outlined,
                                    size: 11,
                                    color: c.onAccent,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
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
              const SizedBox(height: 16),
              const SectionHeader('Constancia y racha'),
              const SizedBox(height: 10),
              _StreakSummaryCard(app: app),
              const SizedBox(height: 18),
              const SectionHeader('Objetivo y medidas'),
              const SizedBox(height: 10),
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(profile.mainGoal, style: text.titleMedium),
                    const SizedBox(height: 6),
                    Text(
                      '${profile.weight.toStringAsFixed(1)} kg · ${profile.height.round()} cm · ${profile.age.round()} años'
                      '${profile.isTeenPlan ? '' : ' · Meta ${profile.targetCalories} kcal'}',
                      style: TextStyle(color: c.inkSoft),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${app.sportDiscipline} · ${app.weeklyTrainingDays} días/sem',
                      style: TextStyle(fontSize: 12.5, color: c.inkSoft),
                    ),
                    if (!profile.isTeenPlan &&
                        profile.targetWeight != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        'Objetivo: ${profile.targetWeight!.toStringAsFixed(1)} kg (${profile.weeklyRate.toStringAsFixed(2).replaceAll('.', ',')} kg/sem${profile.estimatedWeeksToGoal != null ? ' · ~${profile.estimatedWeeksToGoal} sem' : ''})',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: c.lime,
                        ),
                      ),
                    ],
                    if (!profile.isTeenPlan) ...[
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          PillBadge(
                            label: 'Dieta: ${app.dietType.label}',
                            background: c.info.withValues(alpha: 0.12),
                            foreground: c.info,
                            borderColor: c.info.withValues(alpha: 0.3),
                          ),
                          PillBadge(label: 'Prot. ${app.proteinGoal} g'),
                          PillBadge(label: 'Carb. ${app.carbsGoal} g'),
                          PillBadge(label: 'Grasas ${app.fatGoal} g'),
                        ],
                      ),
                    ],
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      children: [
                        OutlinedButton.icon(
                          onPressed: () => _openBodyMetricsModal(context, app),
                          icon: const Icon(
                            Icons.monitor_weight_outlined,
                            size: 17,
                          ),
                          label: const Text('Peso y talla'),
                        ),
                        TextButton.icon(
                          onPressed: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) =>
                                  const OnboardingScreen(editing: true),
                            ),
                          ),
                          icon: const Icon(Icons.edit_outlined, size: 17),
                          label: const Text('Reconfigurar plan y metas'),
                        ),
                      ],
                    ),
                    if (app.weightHistory.isNotEmpty ||
                        app.heightHistory.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      ExpansionTile(
                        tilePadding: EdgeInsets.zero,
                        childrenPadding: const EdgeInsets.only(bottom: 4),
                        title: Text(
                          'Historial de peso y talla',
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            color: c.ink,
                          ),
                        ),
                        children: [
                          for (final entry in app.weightHistory.reversed.take(
                            4,
                          ))
                            ListTile(
                              dense: true,
                              contentPadding: EdgeInsets.zero,
                              leading: Icon(
                                Icons.monitor_weight_outlined,
                                size: 18,
                                color: c.accent,
                              ),
                              title: Text(
                                '${entry.weight.toStringAsFixed(1)} kg',
                              ),
                              trailing: Text(
                                '${entry.date.day}/${entry.date.month}',
                                style: TextStyle(
                                  color: c.inkSoft,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                          for (final entry in app.heightHistory.reversed.take(
                            4,
                          ))
                            ListTile(
                              dense: true,
                              contentPadding: EdgeInsets.zero,
                              leading: Icon(
                                Icons.height_rounded,
                                size: 18,
                                color: c.lime,
                              ),
                              title: Text('${entry.height.round()} cm'),
                              trailing: Text(
                                '${entry.date.day}/${entry.date.month}',
                                style: TextStyle(
                                  color: c.inkSoft,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 22),
              const SectionHeader('Apariencia'),
              const SizedBox(height: 10),
              ListenableBuilder(
                listenable: HelpyThemeController.instance,
                builder: (context, _) => AppCard(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'Elige tema claro, oscuro o automático del sistema.',
                        style: text.bodyMedium,
                      ),
                      const SizedBox(height: 12),
                      SegmentedButton<ThemeMode>(
                        showSelectedIcon: false,
                        segments: const [
                          ButtonSegment(
                            value: ThemeMode.system,
                            label: Text('Sistema'),
                          ),
                          ButtonSegment(
                            value: ThemeMode.light,
                            label: Text('Claro'),
                          ),
                          ButtonSegment(
                            value: ThemeMode.dark,
                            label: Text('Oscuro'),
                          ),
                        ],
                        selected: {HelpyThemeController.instance.mode},
                        onSelectionChanged: (values) => HelpyThemeController
                            .instance
                            .setMode(values.single),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 22),
              const SectionHeader('Conexiones'),
              const SizedBox(height: 10),
              GroupedSurface(
                children: [
                  ListTile(
                    leading: Icon(Icons.watch_outlined, color: c.accent),
                    title: Text('$healthName y relojes'),
                    subtitle: Text(switch (app.steps.status) {
                      StepsStatus.ok =>
                        '${app.steps.steps} pasos · ${app.burnedCaloriesForDay(DateTime.now())} kcal activas · ${app.waterForDay(DateTime.now()) * 250} ml de agua',
                      StepsStatus.noData =>
                        'Sin mediciones hoy (Honor Health, Huawei, Samsung, Garmin, Apple Watch)',
                      StepsStatus.unavailable =>
                        'Instala o activa $healthName para conectar tu reloj',
                      _ =>
                        'Conecta Honor Health, Huawei, Samsung, Garmin o Apple Watch vía $healthName',
                    }),
                    onTap: () =>
                        _openHealthConnectSheet(context, app, healthName),
                    trailing: IconButton(
                      tooltip: 'Sincronizar salud',
                      onPressed: app.stepsLoading
                          ? null
                          : () => app.syncSteps(requestPermission: true),
                      icon: const Icon(Icons.sync_rounded),
                    ),
                  ),
                  ListTile(
                    leading: Icon(
                      Icons.center_focus_strong_outlined,
                      color: c.accent,
                    ),
                    title: const Text('Reconocimiento visual de platos'),
                    subtitle: Text(
                      photoHost != null
                          ? 'Activo · las fotos no se almacenan en tu dispositivo'
                          : 'Modo catálogo local activo',
                    ),
                    trailing: const Icon(Icons.info_outline_rounded, size: 20),
                    onTap: () => _openPhotoAiInfo(context, photoHost),
                  ),
                ],
              ),
              const SizedBox(height: 22),
              const SectionHeader('Información'),
              const SizedBox(height: 10),
              GroupedSurface(
                children: [
                  if (auth.cloudEnabled)
                    ListTile(
                      leading: Icon(Icons.cloud_outlined, color: c.accent),
                      title: Text(
                        auth.cloudUserId == null
                            ? 'Conectar tu cuenta por correo'
                            : 'Copia privada',
                      ),
                      subtitle: Text(
                        auth.cloudUserId == null
                            ? 'Conserva el historial de este perfil'
                            : 'Guarda tus registros para restaurarlos en otro dispositivo',
                      ),
                      onTap: _savingBackup
                          ? null
                          : auth.cloudUserId == null
                          ? () => Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => const RegisterScreen(),
                              ),
                            )
                          : _saveBackup,
                    ),
                  ListTile(
                    leading: Icon(Icons.lock_outline_rounded, color: c.accent),
                    title: const Text('Privacidad y almacenamiento'),
                    subtitle: const Text(
                      'Tus registros se guardan de forma privada en tu dispositivo',
                    ),
                  ),
                  ListTile(
                    onTap: () => _openLicenses(context),
                    leading: Icon(Icons.info_outline_rounded, color: c.accent),
                    title: const Text('Acerca de Helpy'),
                    trailing: const Icon(Icons.chevron_right_rounded),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              OutlinedButton.icon(
                onPressed: () => _logout(context),
                icon: const Icon(Icons.logout_rounded, size: 20),
                label: const Text('Cerrar sesión'),
              ),
            ],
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
  Widget build(BuildContext context) {
    final c = HelpyTokens.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 13.5,
              color: c.ink,
            ),
          ),
          Text(detail, style: TextStyle(color: c.inkSoft, fontSize: 12.5)),
        ],
      ),
    );
  }
}

class _StreakSummaryCard extends StatelessWidget {
  const _StreakSummaryCard({required this.app});

  final AppProvider app;

  static const _dayLetters = ['L', 'M', 'X', 'J', 'V', 'S', 'D'];

  bool _isActiveDay(DateTime day) {
    if (app.logsForDay(day).isNotEmpty ||
        app.waterForDay(day) > 0 ||
        app.focusMinutesForDay(day) > 0) {
      return true;
    }
    if (app.training.any((s) => isSameDay(s.date, day))) return true;
    for (final h in app.habits) {
      if (h.id != null && app.isHabitDoneOn(h.id!, day)) return true;
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final c = HelpyTokens.of(context);
    final today = DateTime.now();
    final streak = app.activityStreakDays(today);
    final days = [
      for (var i = 6; i >= 0; i--)
        DateTime(today.year, today.month, today.day - i),
    ];
    final sessionsCount = app.training
        .map((s) => s.sessionId ?? s.date.millisecondsSinceEpoch ~/ 60000)
        .toSet()
        .length;
    final focusMin = app.focusSessions.fold<int>(
      0,
      (sum, s) => sum + s.durationMinutes,
    );

    final activeDaysCount = days.where(_isActiveDay).length;

    return AppCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              DecoratedBox(
                decoration: BoxDecoration(
                  color: c.warningFill,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(9),
                  child: Icon(
                    Icons.local_fire_department_rounded,
                    size: 20,
                    color: c.warning,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '$streak ${streak == 1 ? 'día de racha' : 'días de racha'}',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    Text(
                      'Actividad semanal (últimos 7 días)',
                      style: TextStyle(fontSize: 12, color: c.inkSoft),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              PillBadge(
                label: '$activeDaysCount/7 días',
                background: c.tint,
                foreground: c.accent,
                borderColor: c.border,
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              for (final d in days)
                Builder(
                  builder: (context) {
                    final active = _isActiveDay(d);
                    final isToday = isSameDay(d, today);
                    return Column(
                      children: [
                        DecoratedBox(
                          decoration: BoxDecoration(
                            color: active ? c.lime : c.tint,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: isToday
                                  ? c.accent
                                  : (active ? c.lime : c.border),
                              width: isToday ? 1.8 : 1.0,
                            ),
                          ),
                          child: SizedBox.square(
                            dimension: 28,
                            child: Center(
                              child: active
                                  ? const Icon(
                                      Icons.check_rounded,
                                      size: 15,
                                      color: Colors.white,
                                    )
                                  : Text(
                                      '${d.day}',
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                        color: c.inkFaint,
                                        fontFeatures: const [
                                          FontFeature.tabularFigures(),
                                        ],
                                      ),
                                    ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          _dayLetters[(d.weekday - 1) % 7],
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: isToday
                                ? FontWeight.w800
                                : FontWeight.w600,
                            color: isToday ? c.ink : c.inkFaint,
                          ),
                        ),
                      ],
                    );
                  },
                ),
            ],
          ),
          const SizedBox(height: 14),
          Divider(color: c.border, height: 1),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _StatMiniCol(
                  label: 'Comidas',
                  value: '${app.recentFoods.length}',
                  c: c,
                ),
              ),
              Expanded(
                child: _StatMiniCol(
                  label: 'Sesiones',
                  value: '$sessionsCount',
                  c: c,
                ),
              ),
              Expanded(
                child: _StatMiniCol(
                  label: 'Enfoque',
                  value: '$focusMin m',
                  c: c,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _StatMiniCol extends StatelessWidget {
  const _StatMiniCol({
    required this.label,
    required this.value,
    required this.c,
  });

  final String label;
  final String value;
  final HelpyTokens c;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Text(
        value,
        style: TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w800,
          color: c.ink,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
      Text(label, style: TextStyle(fontSize: 11.5, color: c.inkSoft)),
    ],
  );
}

class _MetricStepperTile extends StatelessWidget {
  const _MetricStepperTile({
    required this.label,
    required this.value,
    required this.c,
    required this.onMinus,
    required this.onPlus,
  });

  final String label;
  final String value;
  final HelpyTokens c;
  final VoidCallback? onMinus;
  final VoidCallback? onPlus;

  @override
  Widget build(BuildContext context) => AppCard(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
    child: Column(
      children: [
        Text(label, style: TextStyle(fontSize: 12, color: c.inkSoft)),
        const SizedBox(height: 4),
        Text(
          value,
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w800,
            color: c.ink,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            IconButton.outlined(
              onPressed: onMinus,
              icon: const Icon(Icons.remove_rounded, size: 17),
              style: IconButton.styleFrom(
                minimumSize: const Size.square(34),
                padding: EdgeInsets.zero,
              ),
            ),
            const SizedBox(width: 8),
            IconButton.outlined(
              onPressed: onPlus,
              icon: const Icon(Icons.add_rounded, size: 17),
              style: IconButton.styleFrom(
                minimumSize: const Size.square(34),
                padding: EdgeInsets.zero,
              ),
            ),
          ],
        ),
      ],
    ),
  );
}
