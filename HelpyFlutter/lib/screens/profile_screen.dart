import 'dart:async';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../database/database_helper.dart';
import '../models/user_profile.dart';
import '../providers/app_provider.dart';
import '../providers/auth_provider.dart';
import '../services/health_service.dart';
import '../theme/app_colors.dart';
import '../theme/theme_controller.dart';
import '../widgets/common_widgets.dart';
import 'progress_screen.dart';
import 'register_screen.dart';

/// Colores de los símbolos de lista, los mismos que usa Ajustes de iOS.
abstract final class _Tone {
  static const blue = Color(0xFF007AFF);
  static const green = Color(0xFF34C759);
  static const orange = Color(0xFFFF9500);
  static const red = Color(0xFFFF3B30);
  static const purple = Color(0xFFAF52DE);
  static const teal = Color(0xFF30B0C7);
  static const gray = Color(0xFF8E8E93);
}

const _activities = [
  'Sedentario',
  'Ligeramente Activo',
  'Moderadamente Activo',
  'Muy Activo',
];

const _goals = [
  'Bajar Grasa',
  'Aumentar Masa Muscular',
  'Recomposición corporal',
  'Mantener Peso',
  'Rendimiento y fuerza',
];

/// Los valores guardados llevan mayúsculas internas; en pantalla se leen como
/// una frase.
String _sentence(String value) => value.isEmpty
    ? value
    : '${value[0].toUpperCase()}${value.substring(1).toLowerCase()}';

String _kg(double value) =>
    '${value.toStringAsFixed(1).replaceAll('.', ',')} kg';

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
    final approved = await showHelpyConfirmDialog(
      context,
      title: 'Guardar copia privada',
      message:
          'Tu cuenta guardará una copia de tus registros y medidas, sin fotos. Esta copia reemplaza la anterior.',
      confirmLabel: 'Guardar',
      icon: Icons.cloud_upload_outlined,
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
    final choice = await showHelpySheet<({ImageSource? source, bool remove})>(
      context,
      title: 'Foto de perfil',
      builder: (sheet) {
        final c = HelpyTokens.of(sheet);
        return GroupedSurface(
          color: c.tint,
          dividerIndent: 54,
          children: [
            HelpyRow(
              leading: const Icon(CupertinoIcons.camera, size: 22),
              title: 'Tomar foto',
              chevron: false,
              onTap: () => Navigator.pop(sheet, (
                source: ImageSource.camera,
                remove: false,
              )),
            ),
            HelpyRow(
              leading: const Icon(CupertinoIcons.photo, size: 22),
              title: 'Elegir de la galería',
              chevron: false,
              onTap: () => Navigator.pop(sheet, (
                source: ImageSource.gallery,
                remove: false,
              )),
            ),
            if (app.profilePhoto != null)
              HelpyRow(
                leading: Icon(CupertinoIcons.trash, size: 22, color: c.danger),
                title: 'Quitar foto',
                titleColor: c.danger,
                chevron: false,
                onTap: () => Navigator.pop(sheet, (source: null, remove: true)),
              ),
          ],
        );
      },
    );
    if (choice == null || !context.mounted) return;
    try {
      if (choice.remove) {
        await app.saveProfilePhoto(null);
        return;
      }
      final src = choice.source;
      if (src == null) return;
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

  Future<void> _openNutritionGoalsModal(
    BuildContext context,
    AppProvider app,
  ) async {
    final profile = app.profile;
    var diet = app.dietType;
    var calories = app.targetCalories;
    var protein = app.proteinGoal;
    var carbs = app.carbsGoal;
    var fat = app.fatGoal;
    var includeBurned = profile.includeBurnedCalories;
    var rollover = profile.calorieRollover;
    var autoBalanceCarbs = true;
    var saving = false;

    final safeMin = profile.safeMinCalories;
    final maxKcal = (profile.tdee + 1000).round().clamp(2600, 6000);
    int preset(double factor) =>
        (profile.tdee * factor).round().clamp(safeMin, 6000);
    final presets = <int, String>{
      preset(0.80): 'Déficit moderado (−20%)',
      preset(0.85): 'Déficit suave (−15%)',
      preset(1): 'Mantener peso',
      preset(1.10): 'Subida gradual (+10%)',
    };

    await showHelpySheet<void>(
      context,
      title: 'Cambiar calorías y macros',
      builder: (sheet) => StatefulBuilder(
        builder: (sheetContext, setModal) {
          final c = HelpyTokens.of(sheetContext);
          final text = Theme.of(sheetContext).textTheme;

          void setCalories(int next) {
            final clamped = next.clamp(safeMin, 6000);
            final macros = profile.macrosForDiet(
              diet,
              caloriesOverride: clamped,
            );
            setModal(() {
              calories = clamped;
              protein = macros.protein;
              carbs = macros.carbs;
              fat = macros.fat;
            });
          }

          void rebalanceCarbs() {
            if (!autoBalanceCarbs) return;
            carbs = ((calories - protein * 4 - fat * 9) / 4).round().clamp(
              0,
              700,
            );
          }

          final eval = profile.evaluateMacroEdit(
            diet: diet,
            calories: calories,
            protein: protein,
            carbs: carbs,
            fat: fat,
          );
          final statusColor = switch (eval.status) {
            MacroEditStatus.optimal => c.success,
            MacroEditStatus.caution => c.warning,
            MacroEditStatus.risk => c.danger,
          };
          final paceKgWeek = ((calories - profile.tdee) * 7) / 7700;
          final pace = paceKgWeek.abs() < 0.05
              ? 'mantienes tu peso'
              : '${paceKgWeek > 0 ? 'subes' : 'bajas'} cerca de ${paceKgWeek.abs().toStringAsFixed(2).replaceAll('.', ',')} kg por semana';
          final targetWeight = profile.targetWeight;
          int? weeks;
          if (targetWeight != null && paceKgWeek.abs() >= 0.05) {
            final gap = targetWeight - profile.weight;
            if (gap != 0 && gap.sign == paceKgWeek.sign) {
              weeks = (gap.abs() / paceKgWeek.abs()).ceil();
            }
          }
          String? presetLabel;
          for (final MapEntry(:key, :value) in presets.entries) {
            if ((calories - key).abs() <= 20) {
              presetLabel = value;
              break;
            }
          }
          final kcalFromMacros = (protein * 4 + carbs * 4 + fat * 9).clamp(
            1,
            20000,
          );
          String share(int kcal) => '${(kcal / kcalFromMacros * 100).round()}%';
          String perKg(int grams) => profile.weight <= 0
              ? ''
              : ' · ${(grams / profile.weight).toStringAsFixed(1).replaceAll('.', ',')} g/kg';
          final periodized =
              app.weeklyTrainingDays >= 1 && app.weeklyTrainingDays <= 6
              ? profile.periodizedDayTargets(
                  app.weeklyTrainingDays,
                  baseCalories: calories,
                )
              : null;

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        children: [
                          Text(
                            '$calories',
                            style: text.displayMedium?.copyWith(
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                          Text(
                            ' kcal al día',
                            style: text.bodyLarge?.copyWith(color: c.inkSoft),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  HelpyStepper(
                    minusTooltip: 'Bajar 25 kcal',
                    plusTooltip: 'Subir 25 kcal',
                    onMinus: calories <= safeMin
                        ? null
                        : () => setCalories(calories - 25),
                    onPlus: calories >= 6000
                        ? null
                        : () => setCalories(calories + 25),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Slider(
                padding: const EdgeInsets.symmetric(vertical: 14),
                value: calories.toDouble().clamp(
                  safeMin.toDouble(),
                  maxKcal.toDouble(),
                ),
                min: safeMin.toDouble(),
                max: maxKcal.toDouble(),
                semanticFormatterCallback: (v) => '${v.round()} kcal',
                onChanged: (v) => setCalories((v / 25).round() * 25),
              ),
              Text(
                'Gastas unas ${profile.tdee.round()} kcal al día. Con esta meta $pace${weeks == null ? '' : ' y llegarías a tu peso en unas $weeks semanas'}.',
                style: text.bodyMedium,
              ),
              if (periodized != null) ...[
                const SizedBox(height: 4),
                Text(
                  'Días de entreno ${periodized.trainingKcal} kcal, días de descanso ${periodized.restKcal} kcal.',
                  style: text.bodyMedium,
                ),
              ],
              const SizedBox(height: 18),
              GroupedSurface(
                color: c.tint,
                children: [
                  HelpyRow(
                    title: 'Ritmo calórico',
                    value: presetLabel ?? 'Personalizado',
                    onTap: () async {
                      final next = await showHelpyOptions<int>(
                        sheetContext,
                        title: 'Ritmo calórico',
                        options: presets,
                        details: {
                          for (final kcal in presets.keys)
                            kcal: '$kcal kcal al día',
                        },
                        selected: calories,
                      );
                      if (next != null) setCalories(next);
                    },
                  ),
                  HelpyRow(
                    title: 'Estilo de alimentación',
                    value: diet.label,
                    onTap: () async {
                      final next = await showHelpyOptions<DietType>(
                        sheetContext,
                        title: 'Estilo de alimentación',
                        options: {
                          for (final item in DietType.values) item: item.label,
                        },
                        details: {
                          for (final item in DietType.values)
                            item: item.description,
                        },
                        selected: diet,
                      );
                      if (next == null) return;
                      diet = next;
                      setCalories(calories);
                    },
                  ),
                  if (calories != profile.targetCalories)
                    HelpyRow(
                      title: 'Volver a lo recomendado',
                      value: '${profile.targetCalories} kcal',
                      onTap: () => setCalories(profile.targetCalories),
                    ),
                ],
              ),
              const SizedBox(height: 24),
              const SectionHeader('Macros'),
              const SizedBox(height: 10),
              _MacroSplitBar(protein: protein, carbs: carbs, fat: fat),
              const SizedBox(height: 10),
              GroupedSurface(
                color: c.tint,
                children: [
                  _MacroStepperRow(
                    label: 'Proteína',
                    grams: protein,
                    detail: '${share(protein * 4)}${perKg(protein)}',
                    color: c.protein,
                    min: 30,
                    max: 360,
                    onChanged: (v) => setModal(() {
                      protein = v;
                      rebalanceCarbs();
                    }),
                  ),
                  _MacroStepperRow(
                    label: 'Carbos',
                    grams: carbs,
                    detail: share(carbs * 4),
                    color: c.carbs,
                    min: 0,
                    max: 700,
                    onChanged: (v) => setModal(() {
                      autoBalanceCarbs = false;
                      carbs = v;
                    }),
                  ),
                  _MacroStepperRow(
                    label: 'Grasas',
                    grams: fat,
                    detail: '${share(fat * 9)}${perKg(fat)}',
                    color: c.fat,
                    min: 20,
                    max: 220,
                    onChanged: (v) => setModal(() {
                      fat = v;
                      rebalanceCarbs();
                    }),
                  ),
                  HelpySwitchRow(
                    title: 'Ajustar carbos solos',
                    subtitle: 'Para que los macros sumen tu meta',
                    value: autoBalanceCarbs,
                    onChanged: (v) => setModal(() {
                      autoBalanceCarbs = v;
                      rebalanceCarbs();
                    }),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    eval.status == MacroEditStatus.optimal
                        ? CupertinoIcons.checkmark_circle_fill
                        : CupertinoIcons.exclamationmark_circle_fill,
                    size: 21,
                    color: statusColor,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(eval.title, style: text.titleSmall),
                        const SizedBox(height: 1),
                        Text(eval.message, style: text.bodySmall),
                        if (eval.status != MacroEditStatus.optimal)
                          TextButton(
                            onPressed: () => setModal(() {
                              protein = eval.suggestedProtein;
                              carbs = eval.suggestedCarbs;
                              fat = eval.suggestedFat;
                              calories = protein * 4 + carbs * 4 + fat * 9;
                            }),
                            style: TextButton.styleFrom(
                              padding: EdgeInsets.zero,
                            ),
                            child: const Text('Aplicar sugerencia'),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              GroupedSurface(
                color: c.tint,
                children: [
                  HelpySwitchRow(
                    title: 'Sumar calorías quemadas',
                    subtitle: 'La actividad del día amplía tu meta',
                    value: includeBurned,
                    onChanged: (v) => setModal(() => includeBurned = v),
                  ),
                  HelpySwitchRow(
                    title: 'Pasar calorías al día siguiente',
                    subtitle: 'Suma o resta hasta 250 kcal de ayer',
                    value: rollover,
                    onChanged: (v) => setModal(() => rollover = v),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Text(
                  'Se aplica desde hoy. Los días anteriores conservan su meta.',
                  style: text.bodySmall,
                ),
              ),
              const SizedBox(height: 18),
              ActionPillButton(
                label: saving ? 'Guardando…' : 'Guardar desde hoy',
                busy: saving,
                onPressed: saving
                    ? null
                    : () async {
                        setModal(() => saving = true);
                        try {
                          if (includeBurned != profile.includeBurnedCalories ||
                              rollover != profile.calorieRollover) {
                            await app.saveProfile(
                              profile.copyWith(
                                includeBurnedCalories: includeBurned,
                                calorieRollover: rollover,
                              ),
                            );
                          }
                          await app.saveNutritionPlan(
                            dietType: diet,
                            customCalories: calories,
                            customProtein: protein,
                            customCarbs: carbs,
                            customFat: fat,
                            effectiveFrom: DateTime.now(),
                          );
                          if (sheetContext.mounted) Navigator.pop(sheet);
                        } catch (_) {
                          if (sheetContext.mounted) {
                            setModal(() => saving = false);
                            showToast(
                              sheetContext,
                              'No se pudo guardar la meta.',
                              error: true,
                            );
                          }
                        }
                      },
              ),
            ],
          );
        },
      ),
    );
  }

  static String _relativeDateLabel(DateTime date) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final target = DateTime(date.year, date.month, date.day);
    final diff = today.difference(target).inDays;
    if (diff == 0) return 'Hoy';
    if (diff == 1) return 'Ayer';
    return '${date.day}/${date.month}';
  }

  Future<void> _openBodyMetricsModal(
    BuildContext context,
    AppProvider app,
  ) async {
    final showHeight = app.profile.shouldShowHeightTracking;
    final last = app.weightHistory.isNotEmpty ? app.weightHistory.last : null;
    var weight = app.profile.weight;
    var height = app.profile.height;
    var bodyFat = app.profile.bodyFatPct;
    var pickedDate = DateTime.now();
    var saving = false;

    await showHelpySheet<void>(
      context,
      title: showHeight ? 'Registrar peso y estatura' : 'Registrar peso',
      subtitle: last == null
          ? null
          : 'Último: ${_kg(last.weight)} · ${_relativeDateLabel(last.date)}',
      builder: (sheet) => StatefulBuilder(
        builder: (sheetContext, setModal) {
          final c = HelpyTokens.of(sheetContext);
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              HelpyNumberWheel(
                value: weight,
                min: 30,
                max: 250,
                decimal: true,
                unit: 'kg',
                height: showHeight ? 150 : 190,
                onChanged: (v) => weight = v,
              ),
              if (showHeight) ...[
                const SizedBox(height: 8),
                HelpyNumberWheel(
                  value: height,
                  min: 100,
                  max: 240,
                  unit: 'cm',
                  height: 150,
                  onChanged: (v) => height = v,
                ),
              ],
              const SizedBox(height: 12),
              GroupedSurface(
                color: c.tint,
                children: [
                  HelpyRow(
                    title: 'Fecha',
                    value: _relativeDateLabel(pickedDate),
                    onTap: () async {
                      final now = DateTime.now();
                      final next = await showHelpyDatePicker(
                        sheetContext,
                        title: 'Fecha del registro',
                        initialDate: pickedDate,
                        firstDate: DateTime(now.year - 2),
                        lastDate: now,
                      );
                      if (next == null || !sheetContext.mounted) return;
                      setModal(
                        () => pickedDate = DateTime(
                          next.year,
                          next.month,
                          next.day,
                          12,
                        ),
                      );
                    },
                  ),
                  if (!app.profile.isTeenPlan)
                    HelpyRow(
                      title: 'Grasa corporal',
                      subtitle: 'Opcional. Afina el cálculo de tu gasto',
                      value: bodyFat == null
                          ? 'Sin dato'
                          : '${bodyFat!.round()}%',
                      onTap: () async {
                        final next = await _pickBodyFat(sheetContext, bodyFat);
                        if (next == null || !sheetContext.mounted) return;
                        setModal(() => bodyFat = next.value);
                      },
                    ),
                ],
              ),
              const SizedBox(height: 18),
              ActionPillButton(
                label: saving ? 'Guardando…' : 'Guardar registro',
                busy: saving,
                onPressed: saving
                    ? null
                    : () async {
                        setModal(() => saving = true);
                        try {
                          if (bodyFat != app.profile.bodyFatPct) {
                            await app.saveProfile(
                              app.profile.copyWith(
                                weight: weight,
                                height: height,
                                bodyFatPct: bodyFat,
                              ),
                              weightDate: pickedDate,
                            );
                          } else {
                            await app.logBodyMetrics(
                              weight: weight,
                              height: height,
                              date: pickedDate,
                            );
                          }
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
          );
        },
      ),
    );
  }

  /// Devuelve nulo si se cierra sin elegir, o un valor que puede ser nulo
  /// cuando la persona quita el dato.
  Future<({double? value})?> _pickBodyFat(
    BuildContext context,
    double? current,
  ) {
    var picked = (current ?? 20).clamp(4, 60).toDouble();
    return showHelpySheet<({double? value})>(
      context,
      title: 'Grasa corporal',
      builder: (sheet) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          HelpyNumberWheel(
            value: picked,
            min: 4,
            max: 60,
            unit: '%',
            onChanged: (v) => picked = v,
          ),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: () => Navigator.pop(sheet, (value: picked)),
            child: const Text('Usar este valor'),
          ),
          if (current != null) ...[
            const SizedBox(height: 8),
            OutlinedButton(
              onPressed: () => Navigator.pop(sheet, (value: null)),
              child: const Text('Quitar el dato'),
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _rename(BuildContext context, AuthProvider auth) async {
    final controller = TextEditingController(text: auth.userName);
    String? next;
    try {
      next = await showHelpySheet<String>(
        context,
        title: 'Tu nombre',
        builder: (sheet) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: controller,
              autofocus: true,
              maxLength: 50,
              textInputAction: TextInputAction.done,
              textCapitalization: TextCapitalization.words,
              autofillHints: const [AutofillHints.name],
              decoration: const InputDecoration(
                hintText: 'Nombre',
                counterText: '',
              ),
              onSubmitted: (v) => Navigator.pop(sheet, v),
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: () => Navigator.pop(sheet, controller.text),
              child: const Text('Guardar'),
            ),
          ],
        ),
      );
    } finally {
      // La hoja sigue pintando el campo mientras se cierra.
      Future<void>.delayed(const Duration(seconds: 1), controller.dispose);
    }
    final name = next?.trim();
    if (name == null || !context.mounted) return;
    if (name.length < 2) {
      showToast(context, 'Escribe al menos dos letras.', error: true);
      return;
    }
    try {
      await auth.updateName(name);
    } catch (_) {
      if (context.mounted) {
        showToast(context, 'No se pudo actualizar el nombre.', error: true);
      }
    }
  }

  void _openLicenses(BuildContext context) {
    const sections = <({String title, List<({String title, String detail})> rows})>[
      (
        title: 'Cómo calculamos',
        rows: [
          (
            title: 'Gasto energético basal',
            detail:
                'Mifflin-St Jeor (1990), o Katch-McArdle si registras tu grasa corporal.',
          ),
          (
            title: 'Proteína y macronutrientes',
            detail:
                'Recomendaciones ISSN: 1,2 a 2,2 g/kg según objetivo y volumen semanal.',
          ),
          (
            title: 'Gasto del ejercicio',
            detail:
                'Ainsworth Compendium of Physical Activities, edición 2024, METs corregidos.',
          ),
          (
            title: 'Seguimiento de estatura',
            detail:
                'Sugerido hasta los 18 años en mujeres y los 21 en hombres.',
          ),
        ],
      ),
      (
        title: 'Privacidad y aviso legal',
        rows: [
          (
            title: 'Aviso médico',
            detail:
                'Helpy orienta y hace seguimiento. No diagnostica, no receta y no reemplaza la atención médica o nutricional.',
          ),
          (
            title: 'Tus datos',
            detail:
                'No vendemos datos personales. Las fotos de comida se procesan para estimar la porción y no se guardan en servidores.',
          ),
          (
            title: 'Tú decides',
            detail:
                'Controlas tus copias de respaldo, los permisos de salud y la eliminación de tu cuenta.',
          ),
        ],
      ),
      (
        title: 'Datos y licencias abiertas',
        rows: [
          (
            title: 'Alimentos',
            detail:
                'INS / CENAN (TPCA Perú), USDA FoodData Central (CC0) y Open Food Facts (ODbL 1.0).',
          ),
          (
            title: 'Ejercicios',
            detail: 'Free Exercise DB (Unlicense, dominio público).',
          ),
          (
            title: 'Animaciones anatómicas',
            detail: 'bryllim/workout-guide (MIT) y Everkinetic (CC BY-SA 4.0).',
          ),
          (
            title: 'Atlas anatómico y letra',
            detail:
                'React Native Body Highlighter (MIT) · Inter (SIL OFL 1.1).',
          ),
          (
            title: 'Logotipo de Health Connect',
            detail: 'Android Open Source Project (Apache 2.0).',
          ),
        ],
      ),
    ];
    showHelpySheet<void>(
      context,
      title: 'Acerca de Helpy',
      builder: (sheet) {
        final c = HelpyTokens.of(sheet);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Tu diario privado de nutrición, hábitos y entrenamiento. Todo se guarda primero en tu teléfono, con respaldo opcional en tu cuenta.',
              style: Theme.of(
                sheet,
              ).textTheme.bodyLarge?.copyWith(color: c.inkSoft),
            ),
            for (final section in sections) ...[
              const SizedBox(height: 24),
              SectionHeader(section.title),
              const SizedBox(height: 10),
              GroupedSurface(
                color: c.tint,
                children: [
                  for (final row in section.rows)
                    HelpyRow(title: row.title, subtitle: row.detail),
                ],
              ),
            ],
          ],
        );
      },
    );
  }

  void _openHealthSheet(BuildContext context, AppProvider app) {
    final isIos = Theme.of(context).platform == TargetPlatform.iOS;
    showHelpySheet<void>(
      context,
      title: isIos ? 'Apple Salud' : 'Health Connect',
      builder: (_) => _HealthSheet(app: app, isIos: isIos),
    );
  }

  Future<void> _handleGenderChange(
    BuildContext context,
    AppProvider app,
  ) async {
    final profile = app.profile;
    if (!profile.canChangeGender) {
      await showHelpySheet<void>(
        context,
        title: 'Todavía no se puede cambiar',
        builder: (sheet) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'El sexo biológico ajusta tus metas y tu mapa muscular. Podrás cambiarlo en ${profile.daysUntilNextGenderChange} ${profile.daysUntilNextGenderChange == 1 ? 'día' : 'días'}.',
              style: Theme.of(sheet).textTheme.bodyLarge,
            ),
            const SizedBox(height: 20),
            FilledButton(
              onPressed: () => Navigator.pop(sheet),
              child: const Text('Entendido'),
            ),
          ],
        ),
      );
      return;
    }
    final currentLabel = profile.sex == 'F' ? 'Femenino' : 'Masculino';
    final nextSex = profile.sex == 'F' ? 'M' : 'F';
    final nextLabel = nextSex == 'F' ? 'Femenino' : 'Masculino';
    final confirm = await showHelpyConfirmDialog(
      context,
      title: 'Cambiar sexo biológico',
      message:
          'Pasar de $currentLabel a $nextLabel actualiza tus metas diarias y tu mapa muscular. Luego deberás esperar 30 días para cambiarlo nuevamente.',
      confirmLabel: 'Cambiar a $nextLabel',
    );
    if (confirm != true || !context.mounted) return;
    final updated = profile.copyWith(
      sex: nextSex,
      lastGenderChangeIso: DateTime.now().toIso8601String(),
    );
    await app.saveProfile(updated);
    if (!context.mounted) return;
    final reformulate = await showHelpyConfirmDialog(
      context,
      title: '¿Reformular tu plan nutricional?',
      message:
          'Helpy puede recalcular tus calorías y macros desde hoy con el nuevo ajuste.',
      confirmLabel: 'Reformular plan',
      cancelLabel: 'Ahora no',
    );
    if (reformulate == true && context.mounted) {
      final macros = updated.macrosForDiet(app.dietType);
      await app.saveNutritionPlan(
        dietType: app.dietType,
        customCalories: macros.calories,
        customProtein: macros.protein,
        customCarbs: macros.carbs,
        customFat: macros.fat,
      );
      if (context.mounted) {
        showToast(context, 'Plan nutricional actualizado.');
      }
    }
  }

  Future<void> _saveProfile(
    BuildContext context,
    AppProvider app,
    UserProfile next,
  ) async {
    try {
      await app.saveProfile(next);
    } catch (_) {
      if (context.mounted) {
        showToast(context, 'No se pudo guardar el cambio.', error: true);
      }
    }
  }

  Future<void> _editBirthDate(BuildContext context, AppProvider app) async {
    final now = DateTime.now();
    final profile = app.profile;
    final first = DateTime(now.year - 95, now.month, now.day);
    final last = DateTime(now.year - 13, now.month, now.day);
    var initial =
        profile.birthDate ??
        DateTime(now.year - profile.age.round(), now.month, now.day);
    if (initial.isAfter(last)) initial = last;
    if (initial.isBefore(first)) initial = first;
    final picked = await showHelpyDateWheel(
      context,
      title: 'Fecha de nacimiento',
      subtitle: 'Tu plan se ajusta solo en cada cumpleaños',
      initialDate: initial,
      firstDate: first,
      lastDate: last,
    );
    if (picked == null || !context.mounted) return;
    final dated = profile.copyWith(birthDate: picked);
    await _saveProfile(context, app, dated.copyWith(age: dated.effectiveAge));
  }

  Future<void> _editHeight(BuildContext context, AppProvider app) async {
    final next = await showHelpyNumberPicker(
      context,
      title: 'Estatura',
      value: app.profile.height,
      min: 120,
      max: 235,
      unit: 'cm',
    );
    if (next == null || !context.mounted) return;
    await _saveProfile(context, app, app.profile.copyWith(height: next));
  }

  Future<void> _editStepGoal(BuildContext context, AppProvider app) async {
    final next = await showHelpyNumberPicker(
      context,
      title: 'Meta de pasos',
      value: app.profile.stepGoal.toDouble(),
      min: 2000,
      max: 30000,
      step: 500,
      unit: 'pasos',
    );
    if (next == null || !context.mounted) return;
    await _saveProfile(
      context,
      app,
      app.profile.copyWith(stepGoal: next.round()),
    );
  }

  Future<void> _editOption(
    BuildContext context,
    AppProvider app, {
    required String title,
    required List<String> options,
    required String current,
    required UserProfile Function(String) apply,
  }) async {
    final next = await showHelpyOptions<String>(
      context,
      title: title,
      options: {for (final item in options) item: _sentence(item)},
      selected: current,
    );
    if (next == null || next == current || !context.mounted) return;
    await _saveProfile(context, app, apply(next));
  }

  Future<void> _logout(BuildContext context) async {
    final auth = context.read<AuthProvider>();
    final confirm = await showHelpyConfirmDialog(
      context,
      title: '¿Cerrar sesión?',
      message:
          'Tu diario quedará guardado de forma segura en este dispositivo.',
      confirmLabel: 'Cerrar sesión',
      destructive: true,
      icon: Icons.logout_rounded,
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
    return HelpyScrollPage(
      title: 'Perfil',
      children: [
        HelpySegmented<int>(
          options: const {0: 'Mi cuenta', 1: 'Progreso'},
          value: _section,
          onChanged: (v) => setState(() => _section = v),
        ),
        const SizedBox(height: 20),
        if (_section == 1)
          const ProgressScreen(embedded: true)
        else
          ..._account(context, auth, app),
      ],
    );
  }

  List<Widget> _account(
    BuildContext context,
    AuthProvider auth,
    AppProvider app,
  ) {
    final c = HelpyTokens.of(context);
    final text = Theme.of(context).textTheme;
    final profile = app.profile;
    final isIos = Theme.of(context).platform == TargetPlatform.iOS;
    final female = profile.sex == 'F';
    const gap = SizedBox(height: 10);
    const section = SizedBox(height: AppSpacing.section);

    return [
      Reveal(
        order: 0,
        child: _Identity(
          name: auth.userName,
          email: auth.userEmail,
          photo: app.profilePhoto,
          onPhoto: () => _pickAvatarPhoto(context, app),
          onRename: auth.userId == null ? null : () => _rename(context, auth),
        ),
      ),
      const SizedBox(height: 20),
      Reveal(
        order: 1,
        child: _WeightCard(
          profile: profile,
          lastDate: app.weightHistory.isEmpty
              ? null
              : app.weightHistory.last.date,
          onLog: () => _openBodyMetricsModal(context, app),
        ),
      ),
      section,
      Reveal(
        order: 2,
        child: SectionHeader(
          'Plan nutricional',
          action: TextButton(
            onPressed: () => _openNutritionGoalsModal(context, app),
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              minimumSize: const Size(44, 36),
            ),
            child: const Text('Editar'),
          ),
        ),
      ),
      gap,
      Reveal(order: 3, child: _PlanCard(app: app)),
      section,
      const SectionHeader('Datos personales'),
      gap,
      GroupedSurface(
        dividerIndent: 60,
        children: [
          HelpyRow(
            leading: const SettingsIcon(
              CupertinoIcons.gift_fill,
              color: _Tone.orange,
            ),
            title: 'Edad',
            value: '${profile.effectiveAge.round()} años',
            onTap: () => _editBirthDate(context, app),
          ),
          HelpyRow(
            leading: const SettingsIcon(
              Icons.straighten_rounded,
              color: _Tone.blue,
            ),
            title: 'Estatura',
            value: '${profile.height.round()} cm',
            onTap: () => _editHeight(context, app),
          ),
          HelpyRow(
            leading: SettingsIcon(
              female ? Icons.female_rounded : Icons.male_rounded,
              color: _Tone.purple,
            ),
            title: 'Sexo biológico',
            subtitle: profile.canChangeGender
                ? null
                : 'Podrás cambiarlo en ${profile.daysUntilNextGenderChange} ${profile.daysUntilNextGenderChange == 1 ? 'día' : 'días'}',
            value: female ? 'Femenino' : 'Masculino',
            trailing: profile.canChangeGender
                ? null
                : Icon(CupertinoIcons.lock_fill, size: 15, color: c.inkFaint),
            onTap: () => _handleGenderChange(context, app),
          ),
          HelpyRow(
            leading: const SettingsIcon(
              Icons.directions_run_rounded,
              color: _Tone.green,
            ),
            title: 'Actividad',
            value: _sentence(profile.activityLevel),
            onTap: () => _editOption(
              context,
              app,
              title: 'Actividad diaria',
              options: _activities,
              current: profile.activityLevel,
              apply: (v) => app.profile.copyWith(activityLevel: v),
            ),
          ),
          HelpyRow(
            leading: const SettingsIcon(CupertinoIcons.scope, color: _Tone.red),
            title: 'Objetivo principal',
            value: _sentence(profile.mainGoal),
            onTap: () => _editOption(
              context,
              app,
              title: 'Objetivo principal',
              options: _goals,
              current: profile.mainGoal,
              apply: (v) => app.profile.copyWith(mainGoal: v),
            ),
          ),
          if (!profile.isInBiologicalGrowthAge)
            HelpySwitchRow(
              leading: const SettingsIcon(
                Icons.height_rounded,
                color: _Tone.gray,
              ),
              title: 'Seguir mi estatura',
              value: profile.showHeightTracking,
              onChanged: (v) => _saveProfile(
                context,
                app,
                profile.copyWith(showHeightTracking: v),
              ),
            ),
        ],
      ),
      section,
      const SectionHeader('Salud y movimiento'),
      gap,
      GroupedSurface(
        dividerIndent: 60,
        children: [
          HelpyRow(
            leading: HealthSourceMark(isIos: isIos),
            title: isIos ? 'Apple Salud' : 'Health Connect',
            subtitle: switch (app.steps.status) {
              StepsStatus.ok =>
                '${app.steps.steps} pasos hoy · ${app.burnedCaloriesForDay(DateTime.now())} kcal',
              StepsStatus.noData => 'Conectado, sin datos de hoy',
              StepsStatus.unavailable => 'No disponible en este teléfono',
              _ => 'Conecta tu reloj o teléfono',
            },
            onTap: () => _openHealthSheet(context, app),
          ),
          HelpyRow(
            leading: const SettingsIcon(
              Icons.directions_walk_rounded,
              color: _Tone.green,
            ),
            title: 'Meta de pasos',
            value: '${profile.stepGoal}',
            onTap: () => _editStepGoal(context, app),
          ),
          HelpySwitchRow(
            leading: const SettingsIcon(
              CupertinoIcons.drop_fill,
              color: _Tone.teal,
            ),
            title: 'Sincronizar agua',
            subtitle: profile.syncWaterWithHealth
                ? null
                : 'La registras a mano en Diario',
            value: profile.syncWaterWithHealth,
            onChanged: (v) async {
              await _saveProfile(
                context,
                app,
                profile.copyWith(syncWaterWithHealth: v),
              );
              if (v) unawaited(app.syncSteps());
            },
          ),
        ],
      ),
      section,
      const SectionHeader('Apariencia'),
      gap,
      ListenableBuilder(
        listenable: HelpyThemeController.instance,
        builder: (context, _) => HelpySegmented<ThemeMode>(
          options: const {
            ThemeMode.system: 'Sistema',
            ThemeMode.light: 'Claro',
            ThemeMode.dark: 'Oscuro',
          },
          value: HelpyThemeController.instance.mode,
          onChanged: HelpyThemeController.instance.setMode,
        ),
      ),
      section,
      const SectionHeader('Cuenta'),
      gap,
      GroupedSurface(
        dividerIndent: 60,
        children: [
          if (auth.cloudEnabled)
            HelpyRow(
              leading: const SettingsIcon(
                CupertinoIcons.cloud_fill,
                color: _Tone.blue,
              ),
              title: auth.cloudUserId == null
                  ? 'Conectar tu correo'
                  : 'Copia en la nube',
              subtitle: auth.cloudUserId == null
                  ? 'Respalda tu historial y tus metas'
                  : (_savingBackup
                        ? 'Guardando la copia…'
                        : 'Toca para guardar una copia ahora'),
              trailing: _savingBackup
                  ? const CupertinoActivityIndicator()
                  : null,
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
          HelpyRow(
            leading: const SettingsIcon(CupertinoIcons.info, color: _Tone.gray),
            title: 'Acerca de Helpy',
            onTap: () => _openLicenses(context),
          ),
        ],
      ),
      const SizedBox(height: 16),
      AppCard(
        padding: EdgeInsets.zero,
        onTap: () => _logout(context),
        child: SizedBox(
          height: 52,
          child: Center(
            child: Text(
              'Cerrar sesión',
              style: text.bodyLarge?.copyWith(color: c.danger),
            ),
          ),
        ),
      ),
    ];
  }
}

class _Identity extends StatelessWidget {
  const _Identity({
    required this.name,
    required this.email,
    required this.photo,
    required this.onPhoto,
    required this.onRename,
  });

  final String name;
  final String email;
  final Uint8List? photo;
  final VoidCallback onPhoto;
  final VoidCallback? onRename;

  @override
  Widget build(BuildContext context) {
    final c = HelpyTokens.of(context);
    final text = Theme.of(context).textTheme;
    return Column(
      children: [
        Semantics(
          button: true,
          label: 'Cambiar foto de perfil',
          excludeSemantics: true,
          child: TactileTap(
            child: GestureDetector(
              onTap: onPhoto,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  ClipOval(
                    child: ColoredBox(
                      color: c.surface,
                      child: SizedBox.square(
                        dimension: 92,
                        child: photo == null
                            ? const Center(child: LogoMark(size: 50))
                            : Image.memory(
                                photo!,
                                fit: BoxFit.cover,
                                gaplessPlayback: true,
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
                        border: Border.all(color: c.canvas, width: 3),
                      ),
                      child: SizedBox.square(
                        dimension: 32,
                        child: Icon(
                          CupertinoIcons.camera_fill,
                          size: 14,
                          color: c.onAccent,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 10),
        Tooltip(
          message: 'Cambiar nombre',
          child: InkWell(
            onTap: onRename,
            borderRadius: BorderRadius.circular(AppRadius.sm),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (onRename != null) const SizedBox(width: 20),
                  Flexible(
                    child: Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: text.headlineSmall?.copyWith(fontSize: 22),
                    ),
                  ),
                  if (onRename != null) ...[
                    const SizedBox(width: 6),
                    Icon(CupertinoIcons.pencil, size: 14, color: c.inkFaint),
                  ],
                ],
              ),
            ),
          ),
        ),
        Text(
          email,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
          style: text.bodyMedium,
        ),
      ],
    );
  }
}

class _WeightCard extends StatelessWidget {
  const _WeightCard({
    required this.profile,
    required this.lastDate,
    required this.onLog,
  });

  final UserProfile profile;
  final DateTime? lastDate;
  final VoidCallback onLog;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final height = profile.shouldShowHeightTracking;
    return AppCard(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: _Fact(
                  label: 'Peso actual',
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      height
                          ? '${_kg(profile.weight)} · ${profile.height.round()} cm'
                          : _kg(profile.weight),
                      style: text.headlineMedium?.copyWith(
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Flexible(
                child: _Fact(
                  label: 'Último registro',
                  end: true,
                  child: Text(
                    lastDate == null
                        ? 'Sin registros'
                        : _ProfileScreenState._relativeDateLabel(lastDate!),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: text.titleMedium,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: onLog,
            style: FilledButton.styleFrom(minimumSize: const Size(0, 48)),
            child: Text(
              height ? 'Registrar peso y estatura' : 'Registrar peso',
            ),
          ),
        ],
      ),
    );
  }
}

class _Fact extends StatelessWidget {
  const _Fact({required this.label, required this.child, this.end = false});

  final String label;
  final Widget child;
  final bool end;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: end ? CrossAxisAlignment.end : CrossAxisAlignment.start,
    children: [
      Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: Theme.of(context).textTheme.labelMedium,
      ),
      const SizedBox(height: 3),
      child,
    ],
  );
}

class _PlanCard extends StatelessWidget {
  const _PlanCard({required this.app});

  final AppProvider app;

  @override
  Widget build(BuildContext context) {
    final c = HelpyTokens.of(context);
    final text = Theme.of(context).textTheme;
    final profile = app.profile;
    final eval = profile.evaluateMacroEdit(
      diet: app.dietType,
      calories: app.targetCalories,
      protein: app.proteinGoal,
      carbs: app.carbsGoal,
      fat: app.fatGoal,
    );
    final delta = app.targetCalories - profile.tdee.round();
    final status = switch (delta) {
      <= -550 => 'Déficit exigente',
      <= -120 => 'Déficit moderado',
      >= 450 => 'Superávit alto',
      >= 120 => 'Superávit suave',
      _ => 'En equilibrio con tu gasto',
    };
    final tone = switch (eval.status) {
      MacroEditStatus.optimal => c.success,
      MacroEditStatus.caution => c.warning,
      MacroEditStatus.risk => c.danger,
    };

    return AppCard(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            profile.isTeenPlan ? 'Plan joven saludable' : 'Meta diaria',
            style: text.labelMedium,
          ),
          const SizedBox(height: 3),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                CountUp(app.targetCalories, style: text.displaySmall),
                Text(
                  ' kcal',
                  style: text.titleLarge?.copyWith(color: c.inkSoft),
                ),
              ],
            ),
          ),
          const SizedBox(height: 4),
          Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: status,
                  style: TextStyle(color: tone, fontWeight: FontWeight.w600),
                ),
                if (delta.abs() >= 120)
                  TextSpan(
                    text:
                        ' · ${delta.abs()} kcal ${delta < 0 ? 'bajo' : 'sobre'} tu gasto',
                  ),
              ],
            ),
            style: text.bodyMedium,
          ),
          const SizedBox(height: 18),
          _MacroSplitBar(
            protein: app.proteinGoal,
            carbs: app.carbsGoal,
            fat: app.fatGoal,
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              for (final (i, macro) in [
                ('Proteína', app.proteinGoal),
                ('Carbos', app.carbsGoal),
                ('Grasas', app.fatGoal),
              ].indexed) ...[
                if (i > 0) const SizedBox(width: 12),
                Expanded(
                  child: _Fact(
                    label: macro.$1,
                    child: Text(
                      '${macro.$2} g',
                      maxLines: 1,
                      style: text.titleLarge?.copyWith(
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

/// Reparto de calorías entre proteína, carbos y grasas.
class _MacroSplitBar extends StatelessWidget {
  const _MacroSplitBar({
    required this.protein,
    required this.carbs,
    required this.fat,
  });

  final int protein;
  final int carbs;
  final int fat;

  @override
  Widget build(BuildContext context) {
    final c = HelpyTokens.of(context);
    final parts = [
      (kcal: protein * 4, color: c.protein),
      (kcal: carbs * 4, color: c.carbs),
      (kcal: fat * 9, color: c.fat),
    ].where((p) => p.kcal > 0).toList();
    return SizedBox(
      height: 10,
      child: Row(
        children: [
          for (final (i, part) in parts.indexed) ...[
            if (i > 0) const SizedBox(width: 3),
            Expanded(
              flex: part.kcal,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: part.color,
                  borderRadius: BorderRadius.circular(5),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _MacroStepperRow extends StatelessWidget {
  const _MacroStepperRow({
    required this.label,
    required this.grams,
    required this.detail,
    required this.color,
    required this.min,
    required this.max,
    required this.onChanged,
  });

  static const _step = 5;

  final String label;
  final int grams;
  final String detail;
  final Color color;
  final int min;
  final int max;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = HelpyTokens.of(context);
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 12, 10),
      child: Row(
        children: [
          SizedBox(
            width: 4,
            height: 30,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$label · $grams g',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: text.titleMedium?.copyWith(
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                Text(detail, style: text.bodySmall),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Theme(
            // Sobre la lista gris, la cápsula necesita ser blanca.
            data: Theme.of(
              context,
            ).copyWith(extensions: [c.copyWith(tint: c.surface)]),
            child: HelpyStepper(
              minusTooltip: 'Bajar $label',
              plusTooltip: 'Subir $label',
              onMinus: grams <= min
                  ? null
                  : () => onChanged((grams - _step).clamp(min, max)),
              onPlus: grams >= max
                  ? null
                  : () => onChanged((grams + _step).clamp(min, max)),
            ),
          ),
        ],
      ),
    );
  }
}

/// Estado de la conexión de salud y sus acciones.
class _HealthSheet extends StatefulWidget {
  const _HealthSheet({required this.app, required this.isIos});

  final AppProvider app;
  final bool isIos;

  @override
  State<_HealthSheet> createState() => _HealthSheetState();
}

class _HealthSheetState extends State<_HealthSheet> {
  late Future<HealthDiagnostics> _diagnostics = HealthService.instance
      .getDiagnostics();
  bool _connecting = false;

  Future<void> _connect() async {
    setState(() => _connecting = true);
    try {
      await widget.app.syncSteps(requestPermission: true);
    } finally {
      if (mounted) {
        setState(() {
          _connecting = false;
          _diagnostics = HealthService.instance.getDiagnostics();
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = HelpyTokens.of(context);
    final text = Theme.of(context).textTheme;
    final name = widget.isIos ? 'Apple Salud' : 'Health Connect';
    return FutureBuilder<HealthDiagnostics>(
      future: _diagnostics,
      builder: (context, snapshot) {
        final d = snapshot.data;
        final connected =
            d != null &&
            (d.stepsGranted || d.caloriesGranted || d.waterGranted);
        Widget permission(String label, bool granted) => HelpyRow(
          title: label,
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                granted ? 'Permitido' : 'Sin permiso',
                style: text.bodyMedium,
              ),
              const SizedBox(width: 8),
              Icon(
                granted
                    ? CupertinoIcons.checkmark_circle_fill
                    : CupertinoIcons.circle,
                size: 20,
                color: granted ? c.steps : c.inkFaint,
              ),
            ],
          ),
        );

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 4),
            Center(child: HealthSourceMark(size: 76, isIos: widget.isIos)),
            const SizedBox(height: 14),
            Text(
              connected ? 'Conectado con Helpy' : 'Trae tu actividad a Helpy',
              textAlign: TextAlign.center,
              style: text.titleLarge,
            ),
            const SizedBox(height: 4),
            Text(
              'Helpy lee tus pasos, calorías activas y agua desde tu teléfono o reloj, y guarda allí el agua que registras.',
              textAlign: TextAlign.center,
              style: text.bodyMedium,
            ),
            const SizedBox(height: 20),
            if (d != null && d.supported && d.sdkAvailable) ...[
              GroupedSurface(
                color: c.tint,
                children: [
                  permission('Pasos', d.stepsGranted),
                  permission('Calorías activas', d.caloriesGranted),
                  permission('Agua', d.waterGranted),
                ],
              ),
              const SizedBox(height: 16),
            ],
            if (d != null && d.vendorApps.isNotEmpty) ...[
              Text(
                'Detectamos ${d.vendorApps.join(', ')} en este teléfono.',
                textAlign: TextAlign.center,
                style: text.bodySmall,
              ),
              const SizedBox(height: 16),
            ],
            ActionPillButton(
              label: _connecting
                  ? 'Conectando…'
                  : (connected ? 'Sincronizar ahora' : 'Conectar $name'),
              busy: _connecting,
              onPressed: _connecting ? null : _connect,
            ),
            if (!widget.isIos) ...[
              const SizedBox(height: 8),
              OutlinedButton(
                onPressed: () async {
                  final ok = await HealthService.instance
                      .openHealthConnectPermissions();
                  if (!ok && context.mounted) {
                    showToast(
                      context,
                      'No se pudo abrir Health Connect en este teléfono.',
                      error: true,
                    );
                  }
                },
                child: const Text('Abrir permisos'),
              ),
              const SizedBox(height: 24),
              const SectionHeader('Si usas un reloj'),
              const SizedBox(height: 10),
              GroupedSurface(
                color: c.tint,
                children: [
                  const HelpyRow(
                    title: 'Activa Health Connect en la app del reloj',
                    subtitle:
                        'En Honor Salud: Yo, Gestión de privacidad, Compartir datos. En las demás suele estar en Ajustes o Privacidad.',
                  ),
                  HelpyRow(
                    title: 'Abrir la app de mi reloj',
                    onTap: () async {
                      final ok = await HealthService.instance
                          .openVendorHealthApp();
                      if (!ok && context.mounted) {
                        showToast(
                          context,
                          'No encontramos Honor Salud, Huawei Salud ni Samsung Health.',
                          error: true,
                        );
                      }
                    },
                  ),
                ],
              ),
            ],
          ],
        );
      },
    );
  }
}
