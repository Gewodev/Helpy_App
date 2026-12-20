import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../database/database_helper.dart';
import '../models/user_profile.dart';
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
    final sliderMax = (profile.tdee + 1000).round().clamp(2600, 6000);
    final maxKcal = sliderMax > 6000 ? 6000 : sliderMax;

    void setCaloriesAndMacros(
      void Function(void Function()) setModal,
      int nextKcal,
    ) {
      final clamped = nextKcal.clamp(safeMin, 6000);
      final next = profile.macrosForDiet(diet, caloriesOverride: clamped);
      setModal(() {
        calories = clamped;
        protein = next.protein;
        carbs = next.carbs;
        fat = next.fat;
      });
    }

    void applyRecommended(void Function(void Function()) setModal) {
      setCaloriesAndMacros(setModal, profile.targetCalories);
    }

    final presets = <({String label, int kcal})>[
      (
        label: 'Corte suave (−15%)',
        kcal: (profile.tdee * 0.85).round().clamp(safeMin, 6000),
      ),
      (
        label: 'Corte óptimo (−20%)',
        kcal: (profile.tdee * 0.80).round().clamp(safeMin, 6000),
      ),
      (
        label: 'Mantener (TDEE)',
        kcal: profile.tdee.round().clamp(safeMin, 6000),
      ),
      (
        label: 'Volumen (+10%)',
        kcal: (profile.tdee * 1.10).round().clamp(safeMin, 6000),
      ),
    ];

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (sheet) => StatefulBuilder(
        builder: (sheetContext, setModal) {
          final c = HelpyTokens.of(sheetContext);
          final eval = profile.evaluateMacroEdit(
            diet: diet,
            calories: calories,
            protein: protein,
            carbs: carbs,
            fat: fat,
          );
          final statusColor = switch (eval.status) {
            MacroEditStatus.optimal => c.lime,
            MacroEditStatus.caution => c.warning,
            MacroEditStatus.risk => c.danger,
          };
          final bmrMethod = profile.usesKatchMcArdle
              ? 'Katch-McArdle'
              : 'Mifflin-St Jeor (1990)';
          final deltaPct = profile.tdee > 0
              ? ((calories - profile.tdee) / profile.tdee) * 100
              : 0.0;
          final estPaceKgWeek = ((calories - profile.tdee) * 7) / 7700;
          final paceText = estPaceKgWeek.abs() < 0.05
              ? 'Mantenimiento'
              : '${estPaceKgWeek > 0 ? '+' : ''}${estPaceKgWeek.toStringAsFixed(2).replaceAll('.', ',')} kg/sem';
          final targetW = profile.targetWeight;
          int? projectedWeeks;
          if (targetW != null && estPaceKgWeek.abs() >= 0.05) {
            final gap = targetW - profile.weight;
            if ((gap > 0 && estPaceKgWeek > 0) ||
                (gap < 0 && estPaceKgWeek < 0)) {
              projectedWeeks = (gap.abs() / estPaceKgWeek.abs()).ceil();
            }
          }
          final macroKcalTotal = (protein * 4 + carbs * 4 + fat * 9).clamp(
            1,
            20000,
          );
          final pShare = (protein * 4) / macroKcalTotal;
          final cShare = (carbs * 4) / macroKcalTotal;
          final fShare = (fat * 9) / macroKcalTotal;
          final pPerKg = profile.weight > 0 ? protein / profile.weight : 0.0;
          final fPerKg = profile.weight > 0 ? fat / profile.weight : 0.0;
          final periodized =
              app.weeklyTrainingDays >= 1 && app.weeklyTrainingDays <= 6
              ? profile.periodizedDayTargets(
                  app.weeklyTrainingDays,
                  baseCalories: calories,
                )
              : null;

          return SafeArea(
            child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(
                20,
                8,
                20,
                24 + MediaQuery.viewInsetsOf(sheetContext).bottom,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Cambiar calorías y macros',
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
                  AppCard(
                    color: c.tint,
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '$bmrMethod · BMR ${profile.bmr.round()} · TDEE ${profile.tdee.round()} kcal',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: c.ink,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                        const SizedBox(height: 4),
                        Wrap(
                          spacing: 6,
                          runSpacing: 4,
                          children: [
                            PillBadge(
                              label:
                                  '${deltaPct >= 0 ? '+' : ''}${deltaPct.toStringAsFixed(0)}% vs TDEE',
                              background: c.surface,
                              foreground: c.ink,
                              borderColor: c.border,
                            ),
                            PillBadge(
                              label: paceText,
                              background: c.surface,
                              foreground: c.accent,
                              borderColor: c.border,
                            ),
                            if (projectedWeeks != null)
                              PillBadge(
                                label: '~$projectedWeeks sem a meta',
                                background: c.surface,
                                foreground: c.inkSoft,
                                borderColor: c.border,
                              ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Piso proteico ISSN: 1,2–2,2 g/kg · Grasa esencial ≥ 0,7 g/kg',
                          style: TextStyle(fontSize: 11.5, color: c.inkSoft),
                        ),
                        const SizedBox(height: 4),
                        TextButton.icon(
                          onPressed: () => applyRecommended(setModal),
                          icon: const Icon(Icons.restart_alt_rounded, size: 16),
                          label: Text(
                            'Restaurar recomendado (${profile.targetCalories} kcal)',
                          ),
                          style: TextButton.styleFrom(
                            padding: EdgeInsets.zero,
                            minimumSize: Size.zero,
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Atajos científicos',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: c.inkSoft,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (final preset in presets)
                        ChoiceChip(
                          label: Text(preset.label),
                          selected: (calories - preset.kcal).abs() <= 20,
                          onSelected: (_) =>
                              setCaloriesAndMacros(setModal, preset.kcal),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  AppCard(
                    padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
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
                                    'Meta diaria',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: c.inkSoft,
                                    ),
                                  ),
                                  Text(
                                    '$calories kcal',
                                    style: TextStyle(
                                      fontSize: 22,
                                      fontWeight: FontWeight.w800,
                                      color: c.ink,
                                      fontFeatures: const [
                                        FontFeature.tabularFigures(),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            IconButton.outlined(
                              tooltip: 'Bajar 25 kcal',
                              onPressed: calories <= safeMin
                                  ? null
                                  : () => setCaloriesAndMacros(
                                      setModal,
                                      calories - 25,
                                    ),
                              icon: const Icon(Icons.remove_rounded, size: 18),
                              style: IconButton.styleFrom(
                                minimumSize: const Size.square(36),
                                padding: EdgeInsets.zero,
                              ),
                            ),
                            const SizedBox(width: 6),
                            IconButton.outlined(
                              tooltip: 'Subir 25 kcal',
                              onPressed: calories >= 6000
                                  ? null
                                  : () => setCaloriesAndMacros(
                                      setModal,
                                      calories + 25,
                                    ),
                              icon: const Icon(Icons.add_rounded, size: 18),
                              style: IconButton.styleFrom(
                                minimumSize: const Size.square(36),
                                padding: EdgeInsets.zero,
                              ),
                            ),
                          ],
                        ),
                        Slider(
                          value: calories.toDouble().clamp(
                            safeMin.toDouble(),
                            maxKcal.toDouble(),
                          ),
                          min: safeMin.toDouble(),
                          max: maxKcal.toDouble(),
                          divisions: ((maxKcal - safeMin) / 25).round().clamp(
                            1,
                            200,
                          ),
                          label: '$calories kcal',
                          onChanged: (v) => setCaloriesAndMacros(
                            setModal,
                            (v / 25).round() * 25,
                          ),
                        ),
                        if (periodized != null)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 4),
                            child: Text(
                              'Periodización (${app.weeklyTrainingDays}d): Entreno ${periodized.trainingKcal} kcal · Descanso ${periodized.restKcal} kcal (±${periodized.carbDeltaG} g carbs)',
                              style: TextStyle(
                                fontSize: 11.5,
                                color: c.inkSoft,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (final item in DietType.values)
                        ChoiceChip(
                          label: Text(item.label.split(' ').first),
                          selected: diet == item,
                          onSelected: (_) {
                            final next = profile.macrosForDiet(
                              item,
                              caloriesOverride: calories,
                            );
                            setModal(() {
                              diet = item;
                              protein = next.protein;
                              carbs = next.carbs;
                              fat = next.fat;
                            });
                          },
                        ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(999),
                    child: SizedBox(
                      height: 8,
                      child: Row(
                        children: [
                          Expanded(
                            flex: (pShare * 1000).round().clamp(1, 1000),
                            child: ColoredBox(color: c.protein),
                          ),
                          Expanded(
                            flex: (cShare * 1000).round().clamp(1, 1000),
                            child: ColoredBox(color: c.carbs),
                          ),
                          Expanded(
                            flex: (fShare * 1000).round().clamp(1, 1000),
                            child: ColoredBox(color: c.fat),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 10,
                    runSpacing: 4,
                    children: [
                      Text(
                        'P ${(pShare * 100).round()}% (${pPerKg.toStringAsFixed(1)} g/kg)',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: c.protein,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                      Text(
                        'C ${(cShare * 100).round()}%',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: c.carbs,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                      Text(
                        'G ${(fShare * 100).round()}% (${fPerKg.toStringAsFixed(1)} g/kg)',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: c.fat,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  SwitchListTile.adaptive(
                    contentPadding: EdgeInsets.zero,
                    dense: true,
                    title: const Text('Autoajustar carbohidratos'),
                    subtitle: const Text(
                      'Mantiene 4P + 4C + 9G alineado a tu meta',
                    ),
                    value: autoBalanceCarbs,
                    onChanged: (v) => setModal(() {
                      autoBalanceCarbs = v;
                      if (v) {
                        carbs = ((calories - protein * 4 - fat * 9) / 4)
                            .round()
                            .clamp(0, 700);
                      }
                    }),
                  ),
                  const SizedBox(height: 6),
                  LayoutBuilder(
                    builder: (context, box) {
                      final tight = box.maxWidth < 300;
                      final pTile = _MetricStepperTile(
                        label: 'Prot. (g)',
                        value: '$protein',
                        c: c,
                        onMinus: protein <= 30
                            ? null
                            : () => setModal(() {
                                protein = (protein - 5).clamp(30, 360);
                                if (autoBalanceCarbs) {
                                  carbs =
                                      ((calories - protein * 4 - fat * 9) / 4)
                                          .round()
                                          .clamp(0, 700);
                                }
                              }),
                        onPlus: protein >= 360
                            ? null
                            : () => setModal(() {
                                protein = (protein + 5).clamp(30, 360);
                                if (autoBalanceCarbs) {
                                  carbs =
                                      ((calories - protein * 4 - fat * 9) / 4)
                                          .round()
                                          .clamp(0, 700);
                                }
                              }),
                      );
                      final cTile = _MetricStepperTile(
                        label: 'Carbs (g)',
                        value: '$carbs',
                        c: c,
                        onMinus: carbs <= 0
                            ? null
                            : () => setModal(() {
                                autoBalanceCarbs = false;
                                carbs = (carbs - 5).clamp(0, 700);
                              }),
                        onPlus: carbs >= 700
                            ? null
                            : () => setModal(() {
                                autoBalanceCarbs = false;
                                carbs = (carbs + 5).clamp(0, 700);
                              }),
                      );
                      final fTile = _MetricStepperTile(
                        label: 'Grasa (g)',
                        value: '$fat',
                        c: c,
                        onMinus: fat <= 20
                            ? null
                            : () => setModal(() {
                                fat = (fat - 5).clamp(20, 220);
                                if (autoBalanceCarbs) {
                                  carbs =
                                      ((calories - protein * 4 - fat * 9) / 4)
                                          .round()
                                          .clamp(0, 700);
                                }
                              }),
                        onPlus: fat >= 220
                            ? null
                            : () => setModal(() {
                                fat = (fat + 5).clamp(20, 220);
                                if (autoBalanceCarbs) {
                                  carbs =
                                      ((calories - protein * 4 - fat * 9) / 4)
                                          .round()
                                          .clamp(0, 700);
                                }
                              }),
                      );
                      if (tight) {
                        return Column(
                          children: [
                            pTile,
                            const SizedBox(height: 8),
                            cTile,
                            const SizedBox(height: 8),
                            fTile,
                          ],
                        );
                      }
                      return Row(
                        children: [
                          Expanded(child: pTile),
                          const SizedBox(width: 8),
                          Expanded(child: cTile),
                          const SizedBox(width: 8),
                          Expanded(child: fTile),
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: 12),
                  AppCard(
                    color: statusColor.withValues(alpha: 0.1),
                    borderColor: statusColor.withValues(alpha: 0.35),
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          eval.title,
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 13,
                            color: statusColor,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          eval.message,
                          style: TextStyle(fontSize: 12, color: c.ink),
                        ),
                        if (eval.status != MacroEditStatus.optimal) ...[
                          const SizedBox(height: 6),
                          TextButton(
                            onPressed: () => setModal(() {
                              protein = eval.suggestedProtein;
                              carbs = eval.suggestedCarbs;
                              fat = eval.suggestedFat;
                              calories = protein * 4 + carbs * 4 + fat * 9;
                            }),
                            style: TextButton.styleFrom(
                              padding: EdgeInsets.zero,
                              minimumSize: Size.zero,
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                            child: const Text('Aplicar sugerencia'),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  SwitchListTile.adaptive(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Sumar calorías quemadas'),
                    value: includeBurned,
                    onChanged: (v) => setModal(() => includeBurned = v),
                  ),
                  SwitchListTile.adaptive(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Calorías acumulables (rollover)'),
                    value: rollover,
                    onChanged: (v) => setModal(() => rollover = v),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Text(
                      'Estos cambios se aplican desde hoy en adelante. Los días anteriores conservan su meta original.',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: c.inkSoft,
                      ),
                    ),
                  ),
                  ActionPillButton(
                    label: saving ? 'Guardando…' : 'Guardar desde hoy',
                    busy: saving,
                    icon: Icons.check_rounded,
                    onPressed: saving
                        ? null
                        : () async {
                            setModal(() => saving = true);
                            try {
                              if (includeBurned !=
                                      profile.includeBurnedCalories ||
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
                              setModal(() => saving = false);
                              if (sheetContext.mounted) {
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
              ),
            ),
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
    var weight = app.profile.weight;
    var height = app.profile.height;
    var bodyFat = app.profile.bodyFatPct;
    var saving = false;
    final lastEntry = app.weightHistory.isNotEmpty
        ? app.weightHistory.last
        : null;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (sheet) => StatefulBuilder(
        builder: (sheetContext, setModal) {
          final c = HelpyTokens.of(sheetContext);
          void nudgeWeight(double delta) {
            setModal(() {
              weight = double.parse(
                (weight + delta).clamp(30, 250).toStringAsFixed(1),
              );
            });
          }

          return SafeArea(
            child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(
                20,
                8,
                20,
                24 + MediaQuery.viewInsetsOf(sheetContext).bottom,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Registrar peso y medidas',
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
                  if (lastEntry != null) ...[
                    AppCard(
                      color: c.tint,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 9,
                      ),
                      child: Text(
                        'Último registro: ${lastEntry.weight.toStringAsFixed(1)} kg · ${_relativeDateLabel(lastEntry.date)}',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: c.inkSoft,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                  ],
                  LayoutBuilder(
                    builder: (context, box) {
                      final tight = box.maxWidth < 290;
                      final wTile = _MetricStepperTile(
                        label: 'Peso',
                        value: '${weight.toStringAsFixed(1)} kg',
                        c: c,
                        onMinus: weight <= 30 ? null : () => nudgeWeight(-0.5),
                        onPlus: weight >= 250 ? null : () => nudgeWeight(0.5),
                      );
                      final hTile = _MetricStepperTile(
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
                      );
                      if (tight) {
                        return Column(
                          children: [wTile, const SizedBox(height: 8), hTile],
                        );
                      }
                      return Row(
                        children: [
                          Expanded(child: wTile),
                          const SizedBox(width: 10),
                          Expanded(child: hTile),
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (final d in const [-0.5, -0.1, 0.1, 0.5])
                        ActionChip(
                          label: Text(
                            '${d > 0 ? '+' : ''}${d.toStringAsFixed(1)} kg',
                            style: const TextStyle(
                              fontFeatures: [FontFeature.tabularFigures()],
                            ),
                          ),
                          onPressed: () => nudgeWeight(d),
                        ),
                    ],
                  ),
                  if (!app.profile.isTeenPlan) ...[
                    const SizedBox(height: 10),
                    AppCard(
                      color: c.tint,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  bodyFat == null
                                      ? '% grasa corporal (opcional)'
                                      : 'Grasa corporal: ${bodyFat!.toStringAsFixed(0)}% (Katch-McArdle)',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                    color: c.ink,
                                  ),
                                ),
                              ),
                              Switch.adaptive(
                                value: bodyFat != null,
                                onChanged: (enabled) => setModal(
                                  () => bodyFat = enabled
                                      ? (app.profile.bodyFatPct ?? 20.0)
                                      : null,
                                ),
                              ),
                            ],
                          ),
                          if (bodyFat != null) ...[
                            Slider(
                              value: bodyFat!.clamp(4.0, 60.0),
                              min: 4,
                              max: 60,
                              divisions: 56,
                              label: '${bodyFat!.round()}%',
                              onChanged: (v) =>
                                  setModal(() => bodyFat = v.roundToDouble()),
                            ),
                          ] else
                            Text(
                              'Actívalo si conoces tu % de grasa para calcular tu BMR con Katch-McArdle.',
                              style: TextStyle(
                                fontSize: 11.5,
                                color: c.inkSoft,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 14),
                  ActionPillButton(
                    label: saving ? 'Guardando…' : 'Guardar registro',
                    busy: saving,
                    icon: Icons.check_rounded,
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
                                );
                              } else {
                                await app.logBodyMetrics(
                                  weight: weight,
                                  height: height,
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
              FutureBuilder<HealthDiagnostics>(
                future: HealthService.instance.getDiagnostics(),
                builder: (_, snap) {
                  final diag = snap.data;
                  if (diag == null || !diag.supported) {
                    return const SizedBox.shrink();
                  }
                  Widget statusDot(String label, bool ok) => Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: (ok ? c.success : c.inkFaint).withValues(
                        alpha: 0.14,
                      ),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      '${ok ? '✓' : '·'} $label',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: ok ? c.success : c.inkSoft,
                      ),
                    ),
                  );
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: [
                            statusDot('Pasos', diag.stepsGranted),
                            statusDot('Calorías', diag.caloriesGranted),
                            statusDot('Agua', diag.waterGranted),
                          ],
                        ),
                        if (diag.vendorApps.isNotEmpty) ...[
                          const SizedBox(height: 8),
                          Text(
                            'Detectado: ${diag.vendorApps.join(', ')}',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: c.ink,
                            ),
                          ),
                        ],
                      ],
                    ),
                  );
                },
              ),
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
                      '1. Abre Honor Salud → Yo → Gestión de privacidad / Compartir datos → activa Health Connect.\n'
                      '2. Toca «Conectar Health Connect» abajo y concede permisos a Helpy.',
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
              ActionPillButton(
                label: 'Conectar Health Connect',
                icon: Icons.sync_rounded,
                onPressed: app.stepsLoading
                    ? null
                    : () async {
                        Navigator.pop(sheet);
                        await app.syncSteps(requestPermission: true);
                      },
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: () =>
                    HealthService.instance.openHealthConnectPermissions(),
                icon: const Icon(Icons.admin_panel_settings_outlined, size: 18),
                label: const Text('Abrir permisos de Helpy'),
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
                    ? 'Helpy Visión está activo para estimar ingredientes y porciones.'
                    : 'Modo local activo: esta versión no envía imágenes a servidores externos.',
                style: TextStyle(fontWeight: FontWeight.w700, color: c.ink),
              ),
              const SizedBox(height: 10),
              Text(
                'Helpy analiza una copia reducida de tu foto para estimar ingredientes y porciones sin guardarla en servidores externos, y calcula los valores con el catálogo nutricional verificado.',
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
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            profile.mainGoal,
                            style: text.titleMedium,
                          ),
                        ),
                        if (!profile.isTeenPlan)
                          PillBadge(
                            label: '${app.targetCalories} kcal',
                            background: c.tint,
                            foreground: c.accent,
                            borderColor: c.border,
                          ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${app.sportDiscipline} · ${app.weeklyTrainingDays} días/sem · ${profile.age.round()} años',
                      style: TextStyle(fontSize: 12.5, color: c.inkSoft),
                    ),
                    const SizedBox(height: 12),
                    Builder(
                      builder: (context) {
                        final latest = app.weightHistory.isNotEmpty
                            ? app.weightHistory.last
                            : null;
                        final prev = app.weightHistory.length >= 2
                            ? app.weightHistory[app.weightHistory.length - 2]
                            : null;
                        final deltaKg = latest != null && prev != null
                            ? latest.weight - prev.weight
                            : null;
                        final lastTitle = latest == null
                            ? 'Sin registros'
                            : _relativeDateLabel(latest.date);
                        final lastSub = latest == null
                            ? 'Registra tu primer pesaje'
                            : (deltaKg == null
                                  ? '${latest.weight.toStringAsFixed(1)} kg'
                                  : '${deltaKg > 0 ? '+' : ''}${deltaKg.toStringAsFixed(1).replaceAll('.', ',')} kg vs anterior');
                        final targetW = profile.targetWeight;
                        final hasTarget =
                            !profile.isTeenPlan && targetW != null;
                        final thirdLabel = hasTarget ? 'Meta' : 'Avances';
                        final thirdValue = hasTarget
                            ? '${targetW.toStringAsFixed(1)} kg'
                            : '${app.weightHistory.length}';
                        final thirdSub = hasTarget
                            ? (profile.estimatedWeeksToGoal != null
                                  ? '~${profile.estimatedWeeksToGoal} sem estimadas'
                                  : '${(targetW - profile.weight).abs().toStringAsFixed(1)} kg de brecha')
                            : (app.weightHistory.length == 1
                                  ? '1 pesaje'
                                  : 'pesajes guardados');
                        double? progressRatio;
                        if (hasTarget) {
                          final startW = app.weightHistory.isNotEmpty
                              ? app.weightHistory.first.weight
                              : profile.weight;
                          final totalGap = (targetW - startW).abs();
                          if (totalGap >= 0.25) {
                            final remaining = (targetW - profile.weight).abs();
                            progressRatio = (1 - remaining / totalGap).clamp(
                              0.0,
                              1.0,
                            );
                          }
                        }

                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            LayoutBuilder(
                              builder: (context, box) {
                                final cols = box.maxWidth >= 340
                                    ? 3
                                    : (box.maxWidth >= 210 ? 2 : 1);
                                const gap = 8.0;
                                final tileW =
                                    (box.maxWidth - gap * (cols - 1)) / cols;
                                return Wrap(
                                  spacing: gap,
                                  runSpacing: gap,
                                  children: [
                                    SizedBox(
                                      width: tileW,
                                      child: _BodyMetricTile(
                                        label: 'Peso actual',
                                        value:
                                            '${profile.weight.toStringAsFixed(1)} kg',
                                        subtitle: profile.isTeenPlan
                                            ? '${profile.height.round()} cm'
                                            : profile.bmiCategory,
                                        c: c,
                                      ),
                                    ),
                                    SizedBox(
                                      width: tileW,
                                      child: _BodyMetricTile(
                                        label: 'Último registro',
                                        value: lastTitle,
                                        subtitle: lastSub,
                                        c: c,
                                      ),
                                    ),
                                    SizedBox(
                                      width: cols == 2 ? box.maxWidth : tileW,
                                      child: _BodyMetricTile(
                                        label: thirdLabel,
                                        value: thirdValue,
                                        subtitle: thirdSub,
                                        c: c,
                                      ),
                                    ),
                                  ],
                                );
                              },
                            ),
                            if (progressRatio != null && targetW != null) ...[
                              const SizedBox(height: 10),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(999),
                                child: LinearProgressIndicator(
                                  value: progressRatio,
                                  minHeight: 6,
                                  backgroundColor: c.tint,
                                  color: c.accent,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Avance hacia tu meta: ${(progressRatio * 100).round()}% (${(targetW - profile.weight).abs().toStringAsFixed(1)} kg restantes)',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  color: c.inkSoft,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                              ),
                            ],
                          ],
                        );
                      },
                    ),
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
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        FilledButton.tonalIcon(
                          onPressed: () => _openBodyMetricsModal(context, app),
                          icon: const Icon(
                            Icons.monitor_weight_outlined,
                            size: 17,
                          ),
                          label: const Text('Registrar peso'),
                        ),
                        OutlinedButton.icon(
                          onPressed: () => setState(() => _section = 1),
                          icon: const Icon(Icons.trending_up_rounded, size: 17),
                          label: const Text('Ver avances'),
                        ),
                        if (!profile.isTeenPlan)
                          OutlinedButton.icon(
                            onPressed: () =>
                                _openNutritionGoalsModal(context, app),
                            icon: const Icon(Icons.tune_rounded, size: 17),
                            label: const Text('Cambiar calorías'),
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
                                  ? Icon(
                                      Icons.check_rounded,
                                      size: 15,
                                      color: c.onAccent,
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

class _BodyMetricTile extends StatelessWidget {
  const _BodyMetricTile({
    required this.label,
    required this.value,
    required this.subtitle,
    required this.c,
  });

  final String label;
  final String value;
  final String subtitle;
  final HelpyTokens c;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
    decoration: BoxDecoration(
      color: c.tint,
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: c.border),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(fontSize: 11, color: c.inkSoft),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w800,
            color: c.ink,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
        const SizedBox(height: 1),
        Text(
          subtitle,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(fontSize: 11, color: c.inkFaint),
        ),
      ],
    ),
  );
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
