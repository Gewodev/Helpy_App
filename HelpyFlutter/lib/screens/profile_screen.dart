import 'dart:async';
import 'dart:typed_data';
import 'package:flutter/material.dart';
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

    final presets = <({String id, String label, int kcal})>[
      (
        id: 'soft_cut',
        label: 'Déficit suave (−15%)',
        kcal: (profile.tdee * 0.85).round().clamp(safeMin, 6000),
      ),
      (
        id: 'opt_cut',
        label: 'Déficit moderado (−20%)',
        kcal: (profile.tdee * 0.80).round().clamp(safeMin, 6000),
      ),
      (
        id: 'maintain',
        label: 'Mantener peso',
        kcal: profile.tdee.round().clamp(safeMin, 6000),
      ),
      (
        id: 'lean_bulk',
        label: 'Subida gradual (+10%)',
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
          final deltaPct = profile.tdee > 0
              ? ((calories - profile.tdee) / profile.tdee) * 100
              : 0.0;
          final estPaceKgWeek = ((calories - profile.tdee) * 7) / 7700;
          final paceText = estPaceKgWeek.abs() < 0.05
              ? 'Mantenimiento'
              : '${estPaceKgWeek > 0 ? '+' : ''}${estPaceKgWeek.toStringAsFixed(2).replaceAll('.', ',')} kg/sem';
          String? selectedPresetId;
          for (final preset in presets) {
            if ((calories - preset.kcal).abs() <= 20) {
              selectedPresetId = preset.id;
              break;
            }
          }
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
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          'Tu gasto diario estimado: ${profile.tdee.round()} kcal',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: c.ink,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: [
                            PillBadge(
                              label: deltaPct.abs() < 2
                                  ? 'En equilibrio'
                                  : '${deltaPct >= 0 ? '+' : ''}${deltaPct.toStringAsFixed(0)}% vs tu gasto',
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
                        const SizedBox(height: 10),
                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton.icon(
                            onPressed: () => applyRecommended(setModal),
                            style: OutlinedButton.styleFrom(
                              minimumSize: const Size(0, 44),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 10,
                              ),
                              backgroundColor: c.surface,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            icon: const Icon(
                              Icons.restart_alt_rounded,
                              size: 18,
                            ),
                            label: Text(
                              'Restaurar recomendado (${profile.targetCalories} kcal)',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  DropdownButtonFormField<String>(
                    initialValue: selectedPresetId,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Ritmo calórico',
                      hintText: 'Personalizado',
                    ),
                    items: [
                      for (final preset in presets)
                        DropdownMenuItem<String>(
                          value: preset.id,
                          child: Text(
                            '${preset.label} · ${preset.kcal} kcal',
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                    ],
                    onChanged: (id) {
                      if (id == null) return;
                      final match = presets.firstWhere((p) => p.id == id);
                      setCaloriesAndMacros(setModal, match.kcal);
                    },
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
                  const SizedBox(height: 14),
                  DropdownButtonFormField<DietType>(
                    initialValue: diet,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Estilo de alimentación',
                    ),
                    items: [
                      for (final item in DietType.values)
                        DropdownMenuItem<DietType>(
                          value: item,
                          child: Text(
                            item.label,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                    ],
                    onChanged: (item) {
                      if (item == null) return;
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
                  const SizedBox(height: 12),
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
    var pickedDate = DateTime.now();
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
                      Expanded(
                        child: Text(
                          app.profile.shouldShowHeightTracking
                              ? 'Registrar peso y estatura'
                              : 'Registrar peso',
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
                      final showHeight = app.profile.shouldShowHeightTracking;
                      final tight = box.maxWidth < 290;
                      final wTile = _MetricStepperTile(
                        label: 'Peso',
                        value: '${weight.toStringAsFixed(1)} kg',
                        c: c,
                        onMinus: weight <= 30 ? null : () => nudgeWeight(-0.5),
                        onPlus: weight >= 250 ? null : () => nudgeWeight(0.5),
                      );
                      if (!showHeight) return wTile;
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
                                      : 'Grasa corporal: ${bodyFat!.toStringAsFixed(0)}% (estimación precisa)',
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
                              'Actívalo si conoces tu % de grasa para afinar tu cálculo diario.',
                              style: TextStyle(
                                fontSize: 11.5,
                                color: c.inkSoft,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 10),
                  AppCard(
                    color: c.tint,
                    padding: EdgeInsets.zero,
                    child: ListTile(
                      dense: true,
                      leading: Icon(
                        Icons.calendar_today_outlined,
                        size: 18,
                        color: c.accent,
                      ),
                      title: Text(
                        'Fecha del registro',
                        style: TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: c.ink,
                        ),
                      ),
                      trailing: PillBadge(
                        label: isSameDay(pickedDate, DateTime.now())
                            ? 'Hoy'
                            : '${pickedDate.day.toString().padLeft(2, '0')}/${pickedDate.month.toString().padLeft(2, '0')}/${pickedDate.year}',
                        background: c.surface,
                        foreground: c.ink,
                        borderColor: c.border,
                      ),
                      onTap: () async {
                        final now = DateTime.now();
                        final next = await showDatePicker(
                          context: sheetContext,
                          initialDate: pickedDate,
                          firstDate: DateTime(now.year - 2),
                          lastDate: now,
                        );
                        if (next != null) {
                          setModal(
                            () => pickedDate = DateTime(
                              next.year,
                              next.month,
                              next.day,
                              12,
                            ),
                          );
                        }
                      },
                    ),
                  ),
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
        actionsPadding: const EdgeInsets.fromLTRB(20, 0, 20, 18),
        actions: [
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => Navigator.pop(dialog, false),
                  child: const Text('Cancelar'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton(
                  onPressed: () => Navigator.pop(dialog, true),
                  child: const Text('Guardar'),
                ),
              ),
            ],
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
                  const LogoMark(size: 24),
                  const SizedBox(width: 9),
                  const Expanded(
                    child: Text(
                      'Acerca de Helpy',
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
                'Helpy es tu diario privado de nutrición, hábitos y entrenamiento. Todos tus registros se almacenan primero en tu dispositivo con respaldo cifrado opcional en tu cuenta.',
                style: TextStyle(color: c.inkSoft, height: 1.4),
              ),
              const SizedBox(height: 14),
              Text(
                'Fundamentos científicos',
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w800,
                  color: c.ink,
                ),
              ),
              const SizedBox(height: 6),
              const _LicenseRow(
                'Gasto energético basal',
                'Mifflin-St Jeor (1990) y Katch-McArdle cuando se registra % de grasa corporal.',
              ),
              const _LicenseRow(
                'Macronutrientes y proteína',
                'Recomendaciones ISSN (1,2–2,2 g/kg según objetivo y volumen semanal).',
              ),
              const _LicenseRow(
                'Gasto calórico de ejercicio',
                'Ainsworth Compendium of Physical Activities (edición 2024, METs corregidos).',
              ),
              const _LicenseRow(
                'Criterio de desarrollo',
                'Cierre epifisario de referencia: seguimiento de estatura sugerido hasta 18 años (F) / 21 años (M).',
              ),
              const SizedBox(height: 14),
              Text(
                'Privacidad y marco legal',
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w800,
                  color: c.ink,
                ),
              ),
              const SizedBox(height: 6),
              const _LicenseRow(
                'Aviso médico',
                'Helpy ofrece orientación educativa y de seguimiento. No constituye diagnóstico, prescripción ni reemplaza atención médica o nutricional profesional.',
              ),
              const _LicenseRow(
                'Política de privacidad',
                'Sin venta de datos personales. Las imágenes de alimentos se procesan de forma temporal para estimar porciones y no se almacenan en servidores externos.',
              ),
              const _LicenseRow(
                'Términos de uso',
                'El usuario mantiene control total sobre sus copias de respaldo, permisos de Health Connect y eliminación de cuenta.',
              ),
              const SizedBox(height: 14),
              Text(
                'Datos y licencias abiertas',
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w800,
                  color: c.ink,
                ),
              ),
              const SizedBox(height: 6),
              const _LicenseRow(
                'Catálogo nutricional',
                'INS / CENAN (TPCA Perú), USDA FoodData Central (CC0) y Open Food Facts (ODbL 1.0).',
              ),
              const _LicenseRow(
                'Biblioteca de ejercicios',
                'Free Exercise DB (Unlicense dominio público).',
              ),
              const _LicenseRow(
                'Animaciones anatómicas',
                'bryllim/workout-guide (MIT) y Everkinetic (CC BY-SA 4.0).',
              ),
              const _LicenseRow(
                'Atlas anatómico y tipografía',
                'React Native Body Highlighter (MIT) · Inter (SIL OFL 1.1).',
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
              const SizedBox(height: 8),
              TextButton.icon(
                onPressed: () async {
                  final ok = await HealthService.instance.openVendorHealthApp();
                  if (!ok && sheet.mounted) {
                    showToast(
                      sheet,
                      'No detectamos Honor Salud, Huawei Salud ni Samsung Health instalados.',
                      error: true,
                    );
                  }
                },
                icon: const Icon(Icons.watch_outlined, size: 18),
                label: const Text('Abrir app de tu reloj'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _handleGenderChange(
    BuildContext context,
    AppProvider app,
  ) async {
    final profile = app.profile;
    if (!profile.canChangeGender) {
      await showDialog<void>(
        context: context,
        builder: (dialog) => AlertDialog(
          title: const Text('Cambio temporalmente bloqueado'),
          content: Text(
            'El sexo biológico calibra tus ecuaciones metabólicas y tu atlas anatómico. Podrás modificarlo nuevamente en ${profile.daysUntilNextGenderChange} ${profile.daysUntilNextGenderChange == 1 ? 'día' : 'días'}.',
          ),
          actions: [
            FilledButton(
              onPressed: () => Navigator.pop(dialog),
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

  Future<void> _openPersonalDataModal(
    BuildContext context,
    AppProvider app,
  ) async {
    final profile = app.profile;
    final ageCtrl = TextEditingController(text: profile.age.round().toString());
    final heightCtrl = TextEditingController(
      text: profile.height.round().toString(),
    );
    const activities = [
      'Sedentario',
      'Ligeramente Activo',
      'Moderadamente Activo',
      'Muy Activo',
    ];
    const goals = [
      'Bajar Grasa',
      'Aumentar Masa Muscular',
      'Recomposición corporal',
      'Mantener Peso',
      'Rendimiento y fuerza',
    ];
    var activity = activities.contains(profile.activityLevel)
        ? profile.activityLevel
        : activities[1];
    var goal = goals.contains(profile.mainGoal) ? profile.mainGoal : goals[0];
    var saving = false;

    try {
      await showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        builder: (sheet) => StatefulBuilder(
          builder: (sheetCtx, setModal) {
            final c = HelpyTokens.of(sheetCtx);
            return SafeArea(
              child: SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(
                  20,
                  10,
                  20,
                  24 + MediaQuery.viewInsetsOf(sheetCtx).bottom,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Datos personales',
                            style: TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 19,
                              fontWeight: FontWeight.w800,
                              color: c.ink,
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
                          child: TextField(
                            controller: ageCtrl,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                              labelText: 'Edad (años)',
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: TextField(
                            controller: heightCtrl,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                              labelText: 'Estatura (cm)',
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    DropdownButtonFormField<String>(
                      initialValue: activity,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'Actividad diaria',
                      ),
                      items: [
                        for (final item in activities)
                          DropdownMenuItem<String>(
                            value: item,
                            child: Text(item, overflow: TextOverflow.ellipsis),
                          ),
                      ],
                      onChanged: (v) {
                        if (v != null) setModal(() => activity = v);
                      },
                    ),
                    const SizedBox(height: 14),
                    DropdownButtonFormField<String>(
                      initialValue: goal,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'Objetivo principal',
                      ),
                      items: [
                        for (final item in goals)
                          DropdownMenuItem<String>(
                            value: item,
                            child: Text(item, overflow: TextOverflow.ellipsis),
                          ),
                      ],
                      onChanged: (v) {
                        if (v != null) setModal(() => goal = v);
                      },
                    ),
                    const SizedBox(height: 20),
                    FilledButton(
                      onPressed: saving
                          ? null
                          : () async {
                              final parsedAge =
                                  double.tryParse(ageCtrl.text.trim()) ??
                                  profile.age;
                              final parsedHeight =
                                  double.tryParse(heightCtrl.text.trim()) ??
                                  profile.height;
                              if (parsedAge < 12 ||
                                  parsedAge > 100 ||
                                  parsedHeight < 120 ||
                                  parsedHeight > 235) {
                                showToast(
                                  sheetCtx,
                                  'Revisa tu edad (12–100) y estatura (120–235 cm).',
                                  error: true,
                                );
                                return;
                              }
                              setModal(() => saving = true);
                              final updated = profile.copyWith(
                                age: parsedAge,
                                height: parsedHeight,
                                activityLevel: activity,
                                mainGoal: goal,
                              );
                              await app.saveProfile(updated);
                              if (!sheet.mounted) return;
                              Navigator.pop(sheet);
                              if (context.mounted) {
                                showToast(
                                  context,
                                  'Datos personales actualizados.',
                                );
                              }
                            },
                      style: FilledButton.styleFrom(
                        minimumSize: const Size(0, 48),
                      ),
                      child: saving
                          ? const SizedBox.square(
                              dimension: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Text('Guardar datos'),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      );
    } finally {
      ageCtrl.dispose();
      heightCtrl.dispose();
    }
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
    final c = HelpyTokens.of(context);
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
              // 1. Identidad y peso actual (sintetizado)
              AppCard(
                borderRadius: 20,
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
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
                                    dimension: 72,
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
                                              child: LogoMark(size: 44),
                                            ),
                                          ),
                                  ),
                                ),
                                Positioned(
                                  right: -1,
                                  bottom: -1,
                                  child: DecoratedBox(
                                    decoration: BoxDecoration(
                                      color: c.accent,
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: c.surface,
                                        width: 2,
                                      ),
                                    ),
                                    child: Padding(
                                      padding: const EdgeInsets.all(5),
                                      child: Icon(
                                        Icons.photo_camera_outlined,
                                        size: 13,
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
                              Text(
                                auth.userName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: text.titleMedium,
                              ),
                              Text(
                                auth.userEmail,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: text.bodyMedium,
                              ),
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
                    const SizedBox(height: 14),
                    Divider(height: 1, color: c.border),
                    const SizedBox(height: 12),
                    Builder(
                      builder: (_) {
                        final latest = app.weightHistory.isNotEmpty
                            ? app.weightHistory.last
                            : null;
                        final lastLabel = latest == null
                            ? 'Sin registros'
                            : _relativeDateLabel(latest.date);
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Peso actual',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w500,
                                          color: c.inkSoft,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        '${profile.weight.toStringAsFixed(1)} kg'
                                        '${profile.shouldShowHeightTracking ? ' · ${profile.height.round()} cm' : ''}',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontFamily: 'Inter',
                                          fontSize: 19,
                                          fontWeight: FontWeight.w700,
                                          color: c.ink,
                                          fontFeatures: const [
                                            FontFeature.tabularFigures(),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.end,
                                    children: [
                                      Text(
                                        'Último registro',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w500,
                                          color: c.inkSoft,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        lastLabel,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontFamily: 'Inter',
                                          fontSize: 14,
                                          fontWeight: FontWeight.w600,
                                          color: c.ink,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            SizedBox(
                              width: double.infinity,
                              child: FilledButton.tonalIcon(
                                onPressed: () =>
                                    _openBodyMetricsModal(context, app),
                                style: FilledButton.styleFrom(
                                  minimumSize: const Size(0, 44),
                                ),
                                icon: const Icon(
                                  Icons.monitor_weight_outlined,
                                  size: 18,
                                ),
                                label: Text(
                                  profile.shouldShowHeightTracking
                                      ? 'Registrar peso y estatura'
                                      : 'Registrar peso',
                                ),
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              // 2. Plan nutricional al estilo Diario (kcal + llama + 3 tarjetas macro)
              const SectionHeader('Plan nutricional'),
              const SizedBox(height: 10),
              Builder(
                builder: (_) {
                  final eval = profile.evaluateMacroEdit(
                    diet: app.dietType,
                    calories: app.targetCalories,
                    protein: app.proteinGoal,
                    carbs: app.carbsGoal,
                    fat: app.fatGoal,
                  );
                  final delta = app.targetCalories - profile.tdee.round();
                  final statusLabel = delta <= -550
                      ? 'Déficit exigente'
                      : (delta <= -120
                            ? 'Déficit moderado'
                            : (delta >= 450
                                  ? 'Superávit alto'
                                  : (delta >= 120
                                        ? 'Superávit limpio'
                                        : 'En equilibrio')));
                  final statusColor = switch (eval.status) {
                    MacroEditStatus.optimal => c.success,
                    MacroEditStatus.caution => c.warning,
                    MacroEditStatus.risk => c.danger,
                  };
                  final deltaText = delta.abs() < 40
                      ? 'Equilibrio'
                      : '${delta > 0 ? '+' : '−'}${delta.abs()} kcal';
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      AppCard(
                        borderRadius: 20,
                        padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Wrap(
                              spacing: 8,
                              runSpacing: 6,
                              alignment: WrapAlignment.spaceBetween,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                Text(
                                  profile.isTeenPlan
                                      ? 'Plan joven saludable'
                                      : 'Meta diaria',
                                  style: TextStyle(
                                    fontFamily: 'Inter',
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w700,
                                    color: c.inkSoft,
                                  ),
                                ),
                                PillBadge(
                                  label: app.dietType.label,
                                  background: c.tint,
                                  foreground: c.inkSoft,
                                  borderColor: c.border,
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      FittedBox(
                                        fit: BoxFit.scaleDown,
                                        alignment: Alignment.centerLeft,
                                        child: Text(
                                          '${app.targetCalories}',
                                          style: TextStyle(
                                            fontFamily: 'Inter',
                                            fontSize: 38,
                                            height: 1.0,
                                            fontWeight: FontWeight.w800,
                                            letterSpacing: -1.1,
                                            color: c.ink,
                                            fontFeatures: const [
                                              FontFeature.tabularFigures(),
                                            ],
                                          ),
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        'Calorías objetivo por día',
                                        style: TextStyle(
                                          fontFamily: 'Inter',
                                          fontSize: 13,
                                          fontWeight: FontWeight.w500,
                                          color: c.inkSoft,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 12),
                                CircularProgressRing(
                                  progress:
                                      (app.targetCalories /
                                              (profile.tdee > 0
                                                  ? profile.tdee * 1.15
                                                  : 2400))
                                          .clamp(0.18, 1.0),
                                  size: 74,
                                  strokeWidth: 7,
                                  color: c.accent,
                                  trackColor: c.tint,
                                  semanticsLabel: 'Calorías diarias',
                                  child: MacroFlameIcon(
                                    size: 26,
                                    color: c.accent,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 14),
                            LayoutBuilder(
                              builder: (_, box) {
                                final compact =
                                    box.maxWidth < 290 ||
                                    MediaQuery.textScalerOf(context).scale(14) >
                                        17;
                                final editBtn = OutlinedButton.icon(
                                  onPressed: () =>
                                      _openNutritionGoalsModal(context, app),
                                  style: OutlinedButton.styleFrom(
                                    minimumSize: const Size(0, 44),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 16,
                                      vertical: 10,
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                  ),
                                  icon: const Icon(
                                    Icons.edit_outlined,
                                    size: 17,
                                  ),
                                  label: const Text('Editar'),
                                );
                                final statusCard = Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 10,
                                  ),
                                  decoration: BoxDecoration(
                                    color: statusColor.withValues(alpha: 0.12),
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: statusColor.withValues(
                                        alpha: 0.35,
                                      ),
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      Container(
                                        width: 8,
                                        height: 8,
                                        decoration: BoxDecoration(
                                          color: statusColor,
                                          shape: BoxShape.circle,
                                        ),
                                      ),
                                      const SizedBox(width: 7),
                                      Expanded(
                                        child: Text(
                                          statusLabel,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 12.5,
                                            fontWeight: FontWeight.w800,
                                            color: statusColor,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 6),
                                      Flexible(
                                        child: FittedBox(
                                          fit: BoxFit.scaleDown,
                                          child: Text(
                                            deltaText,
                                            style: TextStyle(
                                              fontSize: 11.5,
                                              fontWeight: FontWeight.w700,
                                              color: statusColor,
                                              fontFeatures: const [
                                                FontFeature.tabularFigures(),
                                              ],
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                                if (compact) {
                                  return Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      statusCard,
                                      const SizedBox(height: 8),
                                      editBtn,
                                    ],
                                  );
                                }
                                return Row(
                                  children: [
                                    editBtn,
                                    const SizedBox(width: 10),
                                    Expanded(child: statusCard),
                                  ],
                                );
                              },
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: _ProfileMacroMiniCard(
                              label: 'Proteína',
                              grams: app.proteinGoal,
                              color: c.protein,
                              icon: MacroDrumstickIcon(
                                size: 15,
                                color: c.protein,
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: _ProfileMacroMiniCard(
                              label: 'Carbos',
                              grams: app.carbsGoal,
                              color: c.carbs,
                              icon: MacroWheatIcon(size: 15, color: c.carbs),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: _ProfileMacroMiniCard(
                              label: 'Grasas',
                              grams: app.fatGoal,
                              color: c.fat,
                              icon: MacroAvocadoIcon(size: 15, color: c.fat),
                            ),
                          ),
                        ],
                      ),
                    ],
                  );
                },
              ),
              const SizedBox(height: 16),
              // Datos personales independientes del plan nutricional
              const SectionHeader('Datos personales'),
              const SizedBox(height: 10),
              GroupedSurface(
                children: [
                  ListTile(
                    leading: Icon(Icons.cake_outlined, color: c.accent),
                    title: const Text('Edad'),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '${profile.effectiveAge.round()} años',
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            color: c.inkSoft,
                          ),
                        ),
                        const SizedBox(width: 4),
                        const Icon(Icons.chevron_right_rounded),
                      ],
                    ),
                    onTap: () => _openPersonalDataModal(context, app),
                  ),
                  ListTile(
                    leading: Icon(Icons.straighten_rounded, color: c.accent),
                    title: const Text('Estatura'),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '${profile.height.round()} cm',
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            color: c.inkSoft,
                          ),
                        ),
                        const SizedBox(width: 4),
                        const Icon(Icons.chevron_right_rounded),
                      ],
                    ),
                    onTap: () => _openPersonalDataModal(context, app),
                  ),
                  ListTile(
                    leading: Icon(
                      Icons.directions_run_rounded,
                      color: c.accent,
                    ),
                    title: const Text('Actividad diaria'),
                    subtitle: Text(profile.activityLevel),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => _openPersonalDataModal(context, app),
                  ),
                  ListTile(
                    leading: Icon(Icons.track_changes_rounded, color: c.accent),
                    title: const Text('Objetivo principal'),
                    subtitle: Text(profile.mainGoal),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => _openPersonalDataModal(context, app),
                  ),
                  ListTile(
                    leading: Icon(
                      profile.sex == 'F'
                          ? Icons.female_rounded
                          : Icons.male_rounded,
                      color: c.accent,
                    ),
                    title: const Text('Sexo biológico'),
                    subtitle: Text(
                      profile.canChangeGender
                          ? '${profile.sex == 'F' ? 'Femenino' : 'Masculino'} · disponible para actualizar'
                          : '${profile.sex == 'F' ? 'Femenino' : 'Masculino'} · disponible en ${profile.daysUntilNextGenderChange} d',
                    ),
                    trailing: profile.canChangeGender
                        ? const Icon(Icons.chevron_right_rounded)
                        : Icon(
                            Icons.lock_outline_rounded,
                            size: 18,
                            color: c.inkFaint,
                          ),
                    onTap: () => _handleGenderChange(context, app),
                  ),
                  if (!profile.isInBiologicalGrowthAge)
                    SwitchListTile.adaptive(
                      secondary: Icon(Icons.height_rounded, color: c.accent),
                      title: const Text('Mostrar seguimiento de estatura'),
                      subtitle: const Text(
                        'Opcional en etapa adulta para registrar cambios',
                      ),
                      value: profile.showHeightTracking,
                      onChanged: (v) => app.saveProfile(
                        profile.copyWith(showHeightTracking: v),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              // 3. Dispositivos y apariencia
              const SectionHeader('Conexiones'),
              const SizedBox(height: 10),
              GroupedSurface(
                children: [
                  ListTile(
                    leading: const HealthConnectMark(size: 26),
                    title: Text('$healthName y relojes'),
                    subtitle: Text(switch (app.steps.status) {
                      StepsStatus.ok =>
                        '${app.steps.steps} pasos hoy · ${app.burnedCaloriesForDay(DateTime.now())} kcal activas',
                      StepsStatus.noData =>
                        'Conectado · sin lecturas registradas hoy',
                      StepsStatus.unavailable =>
                        'Instala o activa $healthName para conectar tu reloj',
                      _ => 'Conecta Honor Salud, Huawei, Samsung o Garmin',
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
                  SwitchListTile.adaptive(
                    title: const Text('Sincronizar agua con Health Connect'),
                    subtitle: Text(
                      profile.syncWaterWithHealth
                          ? 'El agua de hoy se lee y guarda automáticamente'
                          : 'Modo manual: usa los botones − / + en Diario',
                    ),
                    value: profile.syncWaterWithHealth,
                    onChanged: (v) async {
                      await app.saveProfile(
                        profile.copyWith(syncWaterWithHealth: v),
                      );
                      if (v) unawaited(app.syncSteps());
                    },
                  ),
                  ListenableBuilder(
                    listenable: HelpyThemeController.instance,
                    builder: (context, _) => Padding(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            'Apariencia',
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w600,
                              color: c.ink,
                            ),
                          ),
                          const SizedBox(height: 8),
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
                ],
              ),
              const SizedBox(height: 16),
              // 4. Cuenta y respaldo
              const SectionHeader('Cuenta y respaldo'),
              const SizedBox(height: 10),
              GroupedSurface(
                children: [
                  if (auth.cloudEnabled)
                    ListTile(
                      leading: Container(
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                          color: c.accent.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Icon(
                          auth.cloudUserId == null
                              ? Icons.cloud_queue_rounded
                              : Icons.cloud_done_outlined,
                          size: 19,
                          color: c.accent,
                        ),
                      ),
                      title: Text(
                        auth.cloudUserId == null
                            ? 'Conectar tu cuenta por correo'
                            : 'Copia privada en la nube',
                      ),
                      subtitle: Text(
                        auth.cloudUserId == null
                            ? 'Respalda tu historial y metas de forma cifrada'
                            : (_savingBackup
                                  ? 'Guardando respaldo cifrado…'
                                  : 'Respaldo privado · toca para actualizar ahora'),
                      ),
                      trailing: _savingBackup
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.chevron_right_rounded),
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
                icon: const Icon(Icons.logout_rounded, size: 19),
                label: const Text('Cerrar sesión'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ProfileMacroMiniCard extends StatelessWidget {
  const _ProfileMacroMiniCard({
    required this.label,
    required this.grams,
    required this.color,
    required this.icon,
  });

  final String label;
  final int grams;
  final Color color;
  final Widget icon;

  @override
  Widget build(BuildContext context) {
    final c = HelpyTokens.of(context);
    return AppCard(
      color: c.surface,
      borderRadius: 18,
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Container(
                width: 26,
                height: 26,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: Center(child: icon),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: 'Inter',
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: c.inkSoft,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              '${grams}g',
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 19,
                height: 1.05,
                fontWeight: FontWeight.w800,
                color: c.ink,
                letterSpacing: -0.4,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ],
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
