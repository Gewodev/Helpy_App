import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../models/user_profile.dart';
import '../providers/app_provider.dart';
import '../theme/app_colors.dart';
import '../widgets/common_widgets.dart';

enum _OnboardingPhase { wizard, processing, results }

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key, this.editing = false});

  final bool editing;

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  static const _stepCount = 8;

  static const _adultGoals = [
    (
      value: 'Bajar Grasa',
      short: 'Bajar grasa',
      subtitle: 'Déficit sostenible cuidando tu músculo.',
      icon: Icons.trending_down_rounded,
    ),
    (
      value: 'Recomposición Corporal',
      short: 'Recomposición',
      subtitle: 'Pierde grasa y gana músculo estable.',
      icon: Icons.tune_rounded,
    ),
    (
      value: 'Mantener Peso',
      short: 'Mantener peso',
      subtitle: 'Energía equilibrada y rendimiento.',
      icon: Icons.balance_rounded,
    ),
    (
      value: 'Aumentar Masa Muscular',
      short: 'Ganar músculo',
      subtitle: 'Superávit limpio para fuerza y volumen.',
      icon: Icons.fitness_center_rounded,
    ),
  ];

  static const _dietOptions = [
    (
      type: DietType.variada,
      short: 'Balanceada',
      icon: Icons.restaurant_rounded,
    ),
    (
      type: DietType.altaProteina,
      short: 'Alta proteína',
      icon: Icons.bolt_rounded,
    ),
    (type: DietType.flexible, short: 'Flexible', icon: Icons.tune_rounded),
    (
      type: DietType.mediterranea,
      short: 'Mediterránea',
      icon: Icons.eco_rounded,
    ),
    (
      type: DietType.vegetariana,
      short: 'Vegetariana',
      icon: Icons.grass_rounded,
    ),
    (type: DietType.vegana, short: 'Vegana', icon: Icons.spa_outlined),
    (
      type: DietType.keto,
      short: 'Baja en carbos',
      icon: Icons.local_fire_department_outlined,
    ),
  ];

  static const _allergyChips = [
    'Lactosa',
    'Gluten',
    'Frutos secos',
    'Mariscos',
    'Huevo',
    'Soya',
  ];

  static const _activities = [
    (
      value: 'Sedentario',
      subtitle: 'Oficina o poco movimiento diario',
      steps: '3 000 – 5 000 pasos',
      icon: Icons.chair_outlined,
    ),
    (
      value: 'Ligeramente Activo',
      subtitle: 'Caminatas frecuentes o trabajo de pie',
      steps: '6 000 – 8 000 pasos',
      icon: Icons.directions_walk_rounded,
    ),
    (
      value: 'Moderadamente Activo',
      subtitle: 'Activo casi todo el día / 3–4 días',
      steps: '8 000 – 10 000 pasos',
      icon: Icons.directions_run_rounded,
    ),
    (
      value: 'Muy Activo',
      subtitle: 'Entreno intenso 5–6 días/semana',
      steps: '10 000 – 12 000 pasos',
      icon: Icons.bolt_rounded,
    ),
    (
      value: 'Extremadamente Activo',
      subtitle: 'Deporte diario o labor física alta',
      steps: '12 000+ pasos',
      icon: Icons.local_fire_department_outlined,
    ),
  ];

  static const _equipmentBlocks = [
    (
      key: 'bodyweight',
      label: 'Peso corporal',
      icon: Icons.accessibility_new_rounded,
    ),
    (key: 'dumbbells', label: 'Mancuernas', icon: Icons.fitness_center_rounded),
    (key: 'barbell', label: 'Barra y discos', icon: Icons.line_weight_rounded),
    (key: 'kettlebell', label: 'Kettlebell', icon: Icons.sports_mma_outlined),
    (key: 'bands', label: 'Bandas / Ligas', icon: Icons.all_inclusive_rounded),
    (
      key: 'pullupBar',
      label: 'Barra fija',
      icon: Icons.horizontal_rule_rounded,
    ),
    (key: 'chair', label: 'Silla / Banco', icon: Icons.chair_alt_rounded),
    (key: 'jump_rope', label: 'Salta soga', icon: Icons.loop_rounded),
    (key: 'backpack', label: 'Mochila peso', icon: Icons.backpack_outlined),
    (key: 'mat', label: 'Colchoneta', icon: Icons.layers_outlined),
    (key: 'gym', label: 'Gimnasio', icon: Icons.sports_gymnastics_rounded),
  ];

  static const _processingSteps = [
    'Helpy está analizando tus datos…',
    'Ajustando calorías y macros a tu ritmo…',
    'Armando tu rutina semanal personalizada…',
    'Preparando tu plan en Helpy…',
  ];

  final _weightCtrl = TextEditingController();
  final _heightCtrl = TextEditingController();
  final _scrollCtrl = ScrollController();
  late FixedExtentScrollController _ageWheelCtrl;

  _OnboardingPhase _phase = _OnboardingPhase.wizard;
  int _processingIndex = 0;

  int _step = 0;
  String? _sex;
  int _age = 24;
  DateTime? _birthDate;
  double _weight = 70.0;
  double _height = 170.0;
  bool _hasBodyFat = false;
  double _bodyFatPct = 20.0;
  String _goal = 'Mantener Peso';
  double? _targetWeight;
  double _weeklyRate = 0.0;
  DietType _dietType = DietType.variada;
  final _allergies = <String>{};
  String _activity = 'Moderadamente Activo';
  int _weeklyDays = 4;
  final _equipment = <String>{'bodyweight'};
  int _mealsPerDay = 3;
  int _sleepHours = 7;
  bool _includeBurned = true;
  bool _calorieRollover = false;

  int _planCalories = 2000;
  int _planProtein = 135;
  int _planCarbs = 215;
  int _planFat = 65;
  bool _planCustomized = false;

  String? _stepError;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    if (widget.editing) {
      final app = context.read<AppProvider>();
      final profile = app.profile;
      _sex = profile.sex;
      _birthDate = profile.birthDate;
      _age = profile.effectiveAge.round().clamp(13, 90);
      _weight = profile.weight.clamp(30.0, 220.0);
      _height = profile.height.clamp(120.0, 230.0);
      _hasBodyFat = profile.usesKatchMcArdle;
      if (_hasBodyFat) {
        _bodyFatPct = profile.bodyFatPct!.clamp(6.0, 50.0);
      }
      _goal = _adultGoals.any((g) => g.value == profile.mainGoal)
          ? profile.mainGoal
          : 'Mantener Peso';
      _targetWeight = profile.targetWeight;
      _weeklyRate = _isZeroRateGoal(_goal) ? 0.0 : profile.weeklyRate;
      _activity = _activities.any((a) => a.value == profile.activityLevel)
          ? profile.activityLevel
          : 'Moderadamente Activo';
      _equipment
        ..clear()
        ..addAll(
          app.trainingEquipment.isEmpty
              ? const {'bodyweight'}
              : app.trainingEquipment,
        );
      _weeklyDays = app.weeklyTrainingDays.clamp(1, 7);
      _dietType = app.dietType;
      _allergies.addAll(profile.allergies);
      _mealsPerDay = profile.mealsPerDay.clamp(2, 6);
      _sleepHours = profile.sleepHours.clamp(4, 12);
      _includeBurned = profile.includeBurnedCalories;
      _calorieRollover = profile.calorieRollover;
      if (app.hasCustomNutritionPlan) {
        _planCustomized = true;
        _planCalories = app.targetCalories;
        _planProtein = app.proteinGoal;
        _planCarbs = app.carbsGoal;
        _planFat = app.fatGoal;
      }
    }
    _ageWheelCtrl = FixedExtentScrollController(initialItem: _age - 13);
    _weightCtrl.text = _formatNum(_weight);
    _heightCtrl.text = _formatNum(_height);
  }

  @override
  void dispose() {
    _weightCtrl.dispose();
    _heightCtrl.dispose();
    _scrollCtrl.dispose();
    _ageWheelCtrl.dispose();
    super.dispose();
  }

  bool _isZeroRateGoal(String goal) =>
      goal == 'Mantener Peso' ||
      goal == 'Recomposición Corporal' ||
      goal == UserProfile.teenGoal;

  bool get _isLoseGoal => _goal == 'Bajar Grasa';
  bool get _isGainGoal => _goal == 'Aumentar Masa Muscular';
  bool get _isTeen => _age < 18;

  String _formatNum(double v) =>
      v == v.roundToDouble() ? v.round().toString() : v.toStringAsFixed(1);

  double? _parseNum(String s) => double.tryParse(s.trim().replaceAll(',', '.'));

  double get _bmi {
    final hMeters = (_height / 100.0).clamp(1.2, 2.3);
    return _weight / (hMeters * hMeters);
  }

  ({String label, Color color, double marker}) _bmiInfo(double bmi) {
    final marker = ((bmi - 14.0) / 26.0).clamp(0.0, 1.0);
    if (bmi < 18.5) {
      return (
        label: 'Bajo peso',
        color: const Color(0xFF3B82F6),
        marker: marker,
      );
    }
    if (bmi < 25.0) {
      return (
        label: 'Saludable',
        color: const Color(0xFF16A34A),
        marker: marker,
      );
    }
    if (bmi < 30.0) {
      return (
        label: 'Sobrepeso',
        color: const Color(0xFFD97706),
        marker: marker,
      );
    }
    return (label: 'Obesidad', color: const Color(0xFFDC2626), marker: marker);
  }

  int _suggestedStepGoal() => switch (_activity) {
    'Sedentario' => 6000,
    'Ligeramente Activo' => 8000,
    'Moderadamente Activo' => 9000,
    'Muy Activo' => 10000,
    _ => 12000,
  };

  void _selectGoal(String goal) {
    HapticFeedback.selectionClick();
    setState(() {
      _goal = goal;
      if (_isZeroRateGoal(goal) || _isTeen) {
        _targetWeight = null;
        _weeklyRate = 0.0;
      } else if (goal == 'Bajar Grasa') {
        _targetWeight = (_weight - 5).clamp(35.0, math.max(35.0, _weight - 1));
        _weeklyRate = 0.5;
      } else {
        _targetWeight = (_weight + 4).clamp(
          math.min(220.0, _weight + 1),
          220.0,
        );
        _weeklyRate = 0.25;
      }
      _stepError = null;
    });
  }

  UserProfile get _previewProfile {
    final effectiveGoal = _isTeen && _goal == 'Bajar Grasa'
        ? UserProfile.teenGoal
        : _goal;
    final zero = _isZeroRateGoal(effectiveGoal) || _isTeen;
    final double? coherentTarget = zero
        ? null
        : _isLoseGoal
        ? (_targetWeight ?? (_weight - 5))
              .clamp(35.0, math.max(35.0, _weight - 1))
              .toDouble()
        : (_targetWeight ?? (_weight + 4))
              .clamp(math.min(220.0, _weight + 1), 220.0)
              .toDouble();
    return UserProfile(
      age: _age.toDouble(),
      weight: _weight,
      height: _height,
      sex: _sex ?? 'M',
      mainGoal: effectiveGoal,
      activityLevel: _activity,
      targetWeight: coherentTarget,
      weeklyRate: zero ? 0.0 : _weeklyRate,
      birthDate: _birthDate,
      bodyFatPct: _hasBodyFat ? _bodyFatPct : null,
      stepGoal: _suggestedStepGoal(),
      mealsPerDay: _mealsPerDay,
      sleepHours: _sleepHours,
      allergies: List<String>.unmodifiable(_allergies),
      includeBurnedCalories: _includeBurned,
      calorieRollover: _calorieRollover,
    );
  }

  void _syncCalculatedPlan() {
    final calc = _previewProfile.macrosForDiet(_dietType);
    _planCalories = math.max(1200, calc.calories);
    _planProtein = math.max(50, calc.protein);
    _planCarbs = math.max(30, calc.carbs);
    _planFat = math.max(30, calc.fat);
    _planCustomized = false;
  }

  Future<void> _pickBirthDate() async {
    final now = DateTime.now();
    final initial = _birthDate ?? DateTime(now.year - _age, now.month, now.day);
    final picked = await showDatePicker(
      context: context,
      initialDate: initial.isAfter(DateTime(now.year - 13, now.month, now.day))
          ? DateTime(now.year - 18, now.month, now.day)
          : initial,
      firstDate: DateTime(now.year - 95),
      lastDate: DateTime(now.year - 13, now.month, now.day),
    );
    if (picked == null || !mounted) return;
    var years = now.year - picked.year;
    if (now.isBefore(DateTime(now.year, picked.month, picked.day))) years--;
    final clamped = years.clamp(13, 90);
    setState(() {
      _birthDate = picked;
      _age = clamped;
      if (_ageWheelCtrl.hasClients) {
        _ageWheelCtrl.jumpToItem(clamped - 13);
      }
    });
  }

  Future<void> _next() async {
    HapticFeedback.selectionClick();
    if (_step == 0 && _sex == null) {
      setState(
        () => _stepError =
            'Selecciona tu sexo biológico para estimar tu gasto basal.',
      );
      return;
    }
    if (_step == 2) {
      final w = _parseNum(_weightCtrl.text);
      final h = _parseNum(_heightCtrl.text);
      if (w == null || !w.isFinite || w < 30 || w > 220) {
        setState(
          () => _stepError = 'Ingresa un peso realista entre 30 y 220 kg.',
        );
        return;
      }
      if (h == null || !h.isFinite || h < 120 || h > 230) {
        setState(() => _stepError = 'Ingresa una estatura entre 120 y 230 cm.');
        return;
      }
      _weight = w;
      _height = h;
      if (_isLoseGoal) {
        _targetWeight = (_targetWeight ?? (_weight - 5)).clamp(
          35.0,
          math.max(35.0, _weight - 1),
        );
      } else if (_isGainGoal) {
        _targetWeight = (_targetWeight ?? (_weight + 4)).clamp(
          math.min(220.0, _weight + 1),
          220.0,
        );
      }
    }
    if (_step < _stepCount - 1) {
      if (_scrollCtrl.hasClients) _scrollCtrl.jumpTo(0);
      setState(() {
        _step++;
        _stepError = null;
      });
      return;
    }
    await _runProcessingAndShowPlan();
  }

  void _back() {
    if (_phase == _OnboardingPhase.results) {
      setState(() {
        _phase = _OnboardingPhase.wizard;
        _step = _stepCount - 1;
      });
      return;
    }
    if (_step > 0) {
      if (_scrollCtrl.hasClients) _scrollCtrl.jumpTo(0);
      setState(() {
        _step--;
        _stepError = null;
      });
    } else if (widget.editing) {
      Navigator.pop(context);
    }
  }

  Future<void> _runProcessingAndShowPlan() async {
    if (!_planCustomized) _syncCalculatedPlan();
    setState(() {
      _phase = _OnboardingPhase.processing;
      _processingIndex = 0;
      _stepError = null;
    });
    for (var i = 0; i < _processingSteps.length; i++) {
      if (!mounted) return;
      setState(() => _processingIndex = i);
      await Future<void>.delayed(const Duration(milliseconds: 280));
    }
    if (!mounted) return;
    setState(() => _phase = _OnboardingPhase.results);
    if (_scrollCtrl.hasClients) _scrollCtrl.jumpTo(0);
  }

  Future<void> _submitFinalPlan() async {
    if (_busy || _sex == null) return;
    final provider = context.read<AppProvider>();
    final data = _previewProfile;
    setState(() => _busy = true);
    try {
      await provider.saveTrainingSetup(
        sports: const ['Fuerza y fitness'],
        weeklyDays: _weeklyDays,
        equipment: Set<String>.of(_equipment),
      );
      await provider.saveProfile(data);
      await provider.saveNutritionPlan(
        dietType: _dietType,
        customCalories: _planCalories > 0 ? _planCalories : null,
        customProtein: _planProtein > 0 ? _planProtein : null,
        customCarbs: _planCarbs > 0 ? _planCarbs : null,
        customFat: _planFat > 0 ? _planFat : null,
      );
      if (mounted && widget.editing) Navigator.pop(context);
    } catch (_) {
      if (mounted) {
        showToast(
          context,
          'No se pudo guardar tu plan. Inténtalo de nuevo.',
          error: true,
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _openMacroEditorDialog({
    required String title,
    required String unit,
    required int initialValue,
    required int min,
    required int max,
    required ValueChanged<int> onSaved,
  }) async {
    final ctrl = TextEditingController(text: initialValue.toString());
    final result = await showDialog<int>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: Text('Editar $title'),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          decoration: InputDecoration(labelText: 'Valor ($unit)'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () {
              final parsed = int.tryParse(ctrl.text.trim());
              if (parsed == null || parsed < min || parsed > max) return;
              Navigator.pop(dialog, parsed);
            },
            child: const Text('Guardar'),
          ),
        ],
      ),
    );
    ctrl.dispose();
    if (result != null && mounted) {
      setState(() {
        onSaved(result);
        _planCustomized = true;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = HelpyTokens.of(context);
    final text = Theme.of(context).textTheme;
    return Scaffold(
      appBar: _phase == _OnboardingPhase.processing
          ? null
          : AppBar(
              leading:
                  (_step > 0 ||
                      widget.editing ||
                      _phase == _OnboardingPhase.results)
                  ? IconButton(
                      tooltip: 'Atrás',
                      icon: const Icon(Icons.arrow_back_rounded),
                      onPressed: _busy ? null : _back,
                    )
                  : null,
              centerTitle: true,
              title: _phase == _OnboardingPhase.wizard
                  ? _ProgressDots(current: _step, total: _stepCount, c: c)
                  : const Text('Tu plan'),
            ),
      body: SafeArea(
        top: _phase == _OnboardingPhase.processing,
        child: ResponsiveBody(
          child: switch (_phase) {
            _OnboardingPhase.processing => _buildProcessing(c, text),
            _OnboardingPhase.results => _buildResults(c, text),
            _OnboardingPhase.wizard => Column(
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    controller: _scrollCtrl,
                    padding: const EdgeInsets.fromLTRB(22, 12, 22, 20),
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 220),
                      child: KeyedSubtree(
                        key: ValueKey(_step),
                        child: _buildStepContent(c, text),
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(22, 8, 22, 18),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (_stepError case final err?) ...[
                        Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: Text(
                            err,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: c.danger,
                              fontWeight: FontWeight.w600,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      ],
                      _OnboardingCtaButton(
                        label: _step == _stepCount - 1
                            ? 'Crear mi plan'
                            : 'Continuar',
                        icon: _step == _stepCount - 1
                            ? Icons.check_circle_outline_rounded
                            : Icons.arrow_forward_rounded,
                        busy: _busy,
                        onPressed: _busy ? null : _next,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          },
        ),
      ),
    );
  }

  Widget _buildStepContent(HelpyTokens c, TextTheme text) => switch (_step) {
    0 => _buildSexStep(c, text),
    1 => _buildAgeStep(c, text),
    2 => _buildBodyMetricsStep(c, text),
    3 => _buildGoalStep(c, text),
    4 => _buildDietStep(c, text),
    5 => _buildActivityStep(c, text),
    6 => _buildEquipmentStep(c, text),
    _ => _buildRoutineStep(c, text),
  };

  Widget _stepHeader(TextTheme text, HelpyTokens c, String title, String sub) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: text.headlineMedium?.copyWith(
            fontWeight: FontWeight.w800,
            letterSpacing: -0.7,
            height: 1.15,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          sub,
          style: text.bodyMedium?.copyWith(color: c.inkSoft, height: 1.4),
        ),
      ],
    );
  }

  Widget _buildSexStep(HelpyTokens c, TextTheme text) {
    const maleColor = Color(0xFF2563EB);
    const femaleColor = Color(0xFFDB2777);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _stepHeader(
          text,
          c,
          '¿Cuál es tu sexo biológico?',
          'Lo usamos para afinar tu tasa metabólica basal y los pisos seguros de energía y proteína.',
        ),
        const SizedBox(height: 24),
        Row(
          children: [
            Expanded(
              child: _SexBlockCard(
                label: 'Masculino',
                hint: 'Fórmula +5 kcal',
                icon: Icons.male_rounded,
                accent: maleColor,
                selected: _sex == 'M',
                onTap: () => setState(() {
                  _sex = 'M';
                  _stepError = null;
                }),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _SexBlockCard(
                label: 'Femenino',
                hint: 'Fórmula −161 kcal',
                icon: Icons.female_rounded,
                accent: femaleColor,
                selected: _sex == 'F',
                onTap: () => setState(() {
                  _sex = 'F';
                  _stepError = null;
                }),
              ),
            ),
          ],
        ),
        const SizedBox(height: 22),
        AppCard(
          color: c.tint,
          padding: const EdgeInsets.all(16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.science_outlined, size: 20, color: c.accent),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Cálculo determinista verificado',
                      style: text.titleSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Helpy parte de Mifflin-St Jeor (o Katch-McArdle si añades tu % de grasa) y recalibra cada semana con tu evolución real.',
                      style: text.bodySmall?.copyWith(
                        color: c.inkSoft,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildAgeStep(HelpyTokens c, TextTheme text) {
    final stage = _previewProfile.lifeStageLabel;
    final dobText = _birthDate == null
        ? 'Opcional · detecta tu cumpleaños'
        : '${_birthDate!.day}/${_birthDate!.month}/${_birthDate!.year}';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _stepHeader(
          text,
          c,
          '¿Cuántos años tienes?',
          'Desliza la rueda o elige tu fecha de nacimiento para que el plan evolucione contigo cada año.',
        ),
        const SizedBox(height: 20),
        BezelCard(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: SizedBox(
            height: 200,
            child: Stack(
              alignment: Alignment.center,
              children: [
                Container(
                  height: 54,
                  margin: const EdgeInsets.symmetric(horizontal: 24),
                  decoration: BoxDecoration(
                    color: c.accent.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: c.accent.withValues(alpha: 0.35)),
                  ),
                ),
                ListWheelScrollView.useDelegate(
                  controller: _ageWheelCtrl,
                  itemExtent: 52,
                  perspective: 0.004,
                  diameterRatio: 1.4,
                  physics: const FixedExtentScrollPhysics(),
                  onSelectedItemChanged: (idx) {
                    HapticFeedback.selectionClick();
                    setState(() {
                      _age = idx + 13;
                      _birthDate = null;
                    });
                  },
                  childDelegate: ListWheelChildBuilderDelegate(
                    childCount: 78, // 13..90
                    builder: (_, idx) {
                      final val = idx + 13;
                      final selected = val == _age;
                      return Center(
                        child: Text(
                          '$val años',
                          style: TextStyle(
                            fontSize: selected ? 26 : 19,
                            fontWeight: selected
                                ? FontWeight.w900
                                : FontWeight.w600,
                            color: selected ? c.ink : c.inkFaint,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        AppCard(
          onTap: _pickBirthDate,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
              Icon(Icons.cake_outlined, color: c.accent, size: 22),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Fecha de nacimiento',
                      style: text.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      dobText,
                      style: text.bodySmall?.copyWith(color: c.inkSoft),
                    ),
                  ],
                ),
              ),
              Icon(Icons.calendar_today_outlined, size: 18, color: c.inkSoft),
            ],
          ),
        ),
        const SizedBox(height: 12),
        AppCard(
          color: c.tint,
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Icon(
                _isTeen ? Icons.spa_outlined : Icons.verified_user_outlined,
                color: c.accent,
                size: 20,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  stage,
                  style: text.bodyMedium?.copyWith(fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildBodyMetricsStep(HelpyTokens c, TextTheme text) {
    final bmi = _bmi;
    final info = _bmiInfo(bmi);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _stepHeader(
          text,
          c,
          'Tu peso y estatura',
          'Ajusta las medidas para ver tu índice de masa corporal en vivo.',
        ),
        const SizedBox(height: 18),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _weightCtrl,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: const InputDecoration(
                  labelText: 'Peso (kg)',
                  prefixIcon: Icon(Icons.scale_rounded, size: 20),
                ),
                onChanged: (v) {
                  final parsed = _parseNum(v);
                  if (parsed != null && parsed >= 30 && parsed <= 220) {
                    setState(() => _weight = parsed);
                  }
                },
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: TextField(
                controller: _heightCtrl,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: const InputDecoration(
                  labelText: 'Estatura (cm)',
                  prefixIcon: Icon(Icons.height_rounded, size: 20),
                ),
                onChanged: (v) {
                  final parsed = _parseNum(v);
                  if (parsed != null && parsed >= 120 && parsed <= 230) {
                    setState(() => _height = parsed);
                  }
                },
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Slider(
          value: _weight.clamp(35.0, 180.0),
          min: 35,
          max: 180,
          activeColor: info.color,
          onChanged: (v) {
            final rounded = (v * 2).round() / 2.0;
            setState(() {
              _weight = rounded;
              _weightCtrl.text = _formatNum(rounded);
            });
          },
        ),
        BezelCard(
          padding: const EdgeInsets.all(16),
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
                    'IMC ${bmi.toStringAsFixed(1)}',
                    style: text.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w900,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                  PillBadge(
                    label: info.label,
                    background: info.color.withValues(alpha: 0.14),
                    foreground: info.color,
                  ),
                ],
              ),
              const SizedBox(height: 12),
              LayoutBuilder(
                builder: (_, box) => Stack(
                  clipBehavior: Clip.none,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(999),
                      child: const SizedBox(
                        height: 12,
                        width: double.infinity,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                Color(0xFF3B82F6),
                                Color(0xFF16A34A),
                                Color(0xFFD97706),
                                Color(0xFFDC2626),
                              ],
                              stops: [0.0, 0.35, 0.65, 1.0],
                            ),
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      left: (box.maxWidth * info.marker - 8).clamp(
                        0.0,
                        math.max(0.0, box.maxWidth - 16),
                      ),
                      top: -3,
                      child: Container(
                        width: 16,
                        height: 18,
                        decoration: BoxDecoration(
                          color: c.surface,
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(color: info.color, width: 2.5),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        AppCard(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                title: const Text(
                  'Conozco mi % de grasa (opcional)',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                ),
                subtitle: Text(
                  'Activa la fórmula Katch-McArdle sobre masa magra.',
                  style: TextStyle(fontSize: 12, color: c.inkSoft),
                ),
                value: _hasBodyFat,
                onChanged: (v) => setState(() => _hasBodyFat = v),
              ),
              if (_hasBodyFat) ...[
                Row(
                  children: [
                    Text(
                      '${_bodyFatPct.round()}% grasa',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        color: c.accent,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      'Masa magra: ${(_weight * (1 - _bodyFatPct / 100)).toStringAsFixed(1)} kg',
                      style: TextStyle(fontSize: 12, color: c.inkSoft),
                    ),
                  ],
                ),
                Slider(
                  value: _bodyFatPct.clamp(6.0, 50.0),
                  min: 6,
                  max: 50,
                  divisions: 44,
                  onChanged: (v) => setState(() => _bodyFatPct = v),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildGoalStep(HelpyTokens c, TextTheme text) {
    final intensity = _previewProfile.evaluateGoalIntensity();
    final levelColor = switch (intensity.level) {
      GoalIntensityLevel.gentle => const Color(0xFF2563EB),
      GoalIntensityLevel.optimal => const Color(0xFF16A34A),
      GoalIntensityLevel.demanding => const Color(0xFFD97706),
      GoalIntensityLevel.aggressive => const Color(0xFFDC2626),
    };
    final showInlineTarget = !_isTeen && (_isLoseGoal || _isGainGoal);
    final minTarget = _isLoseGoal ? 35.0 : math.min(219.0, _weight + 1.0);
    final maxTarget = _isLoseGoal ? math.max(36.0, _weight - 1.0) : 220.0;
    final currentTarget =
        (_targetWeight ?? (_isLoseGoal ? _weight - 5 : _weight + 4)).clamp(
          minTarget,
          maxTarget,
        );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _stepHeader(
          text,
          c,
          '¿Cuál es tu meta principal?',
          _isTeen
              ? 'Como estás en etapa de crecimiento ($_age años), protegemos tu desarrollo sin déficits agresivos.'
              : 'Elige tu enfoque y personaliza el ritmo en esta misma pantalla.',
        ),
        if (_isTeen) ...[
          const SizedBox(height: 12),
          AppCard(
            color: c.accent.withValues(alpha: 0.1),
            borderColor: c.accent.withValues(alpha: 0.35),
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Icon(Icons.spa_outlined, color: c.accent, size: 20),
                const SizedBox(width: 10),
                const Expanded(
                  child: Text(
                    'Protección juvenil activa: energía segura, técnica y fuerza.',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                  ),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 18),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          childAspectRatio: (1.18 / MediaQuery.textScalerOf(context).scale(1.0))
              .clamp(0.72, 1.18),
          children: [
            for (final g in _adultGoals)
              _GridOptionTile(
                title: g.short,
                subtitle: g.subtitle,
                icon: g.icon,
                selected: _goal == g.value,
                onTap: () => _selectGoal(g.value),
              ),
          ],
        ),
        AnimatedSize(
          duration: const Duration(milliseconds: 240),
          curve: Curves.easeOutCubic,
          child: showInlineTarget
              ? Padding(
                  padding: const EdgeInsets.only(top: 16),
                  child: BezelCard(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                'Peso objetivo',
                                style: text.titleSmall?.copyWith(
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                            Text(
                              '${_formatNum(currentTarget)} kg',
                              style: text.titleMedium?.copyWith(
                                fontWeight: FontWeight.w900,
                                color: c.accent,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                          ],
                        ),
                        Slider(
                          value: currentTarget,
                          min: minTarget,
                          max: maxTarget,
                          activeColor: c.accent,
                          onChanged: (v) => setState(
                            () => _targetWeight = (v * 2).round() / 2.0,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                'Ritmo semanal',
                                style: text.titleSmall?.copyWith(
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                            Text(
                              '${_weeklyRate.toStringAsFixed(2)} kg/sem',
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                color: levelColor,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                          ],
                        ),
                        Slider(
                          value: _weeklyRate.clamp(0.15, 1.0),
                          min: 0.15,
                          max: 1.0,
                          divisions: 17,
                          activeColor: levelColor,
                          onChanged: (v) => setState(() => _weeklyRate = v),
                        ),
                        DecoratedBox(
                          decoration: BoxDecoration(
                            color: levelColor.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(10),
                            child: Row(
                              children: [
                                Icon(
                                  Icons.speed_rounded,
                                  color: levelColor,
                                  size: 18,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    '${intensity.label}: ${intensity.detail}',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: c.ink,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              : const SizedBox.shrink(),
        ),
      ],
    );
  }

  Widget _buildDietStep(HelpyTokens c, TextTheme text) {
    final alerts = UserProfile.dietMicronutrientAlerts(
      _dietType,
      _allergies.toList(),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _stepHeader(
          text,
          c,
          '¿Qué estilo de alimentación prefieres?',
          'Define el reparto de macros y exclusiones de tu plan.',
        ),
        const SizedBox(height: 18),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          childAspectRatio: (1.65 / MediaQuery.textScalerOf(context).scale(1.0))
              .clamp(0.95, 1.65),
          children: [
            for (final d in _dietOptions)
              _GridOptionTile(
                title: d.short,
                subtitle:
                    'P ${(d.type.proteinShare * 100).round()}% · G ${(d.type.fatShare * 100).round()}%',
                icon: d.icon,
                selected: _dietType == d.type,
                onTap: () => setState(() {
                  _dietType = d.type;
                  _planCustomized = false;
                }),
              ),
          ],
        ),
        const SizedBox(height: 18),
        Text(
          'Exclusiones o alergias (opcional)',
          style: text.titleSmall?.copyWith(fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final item in _allergyChips)
              FilterChip(
                label: Text(item),
                selected: _allergies.contains(item),
                onSelected: (sel) => setState(() {
                  if (sel) {
                    _allergies.add(item);
                  } else {
                    _allergies.remove(item);
                  }
                }),
              ),
          ],
        ),
        if (alerts.isNotEmpty) ...[
          const SizedBox(height: 14),
          AppCard(
            color: c.tint,
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final alert in alerts)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Text(
                      '• $alert',
                      style: TextStyle(fontSize: 12.5, color: c.ink),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildActivityStep(HelpyTokens c, TextTheme text) {
    final split = UserProfile.recommendedSplit(_weeklyDays);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _stepHeader(
          text,
          c,
          'Tu actividad y días de entreno',
          'Evitamos sobrecontar tus sesiones separando tu movimiento diario (NEAT) del gimnasio.',
        ),
        const SizedBox(height: 14),
        for (final act in _activities) ...[
          _SelectableListTile(
            title: act.value,
            subtitle: '${act.subtitle} · ${act.steps}',
            icon: act.icon,
            selected: _activity == act.value,
            onTap: () => setState(() => _activity = act.value),
          ),
          const SizedBox(height: 8),
        ],
        const SizedBox(height: 14),
        BezelCard(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Días de entreno por semana',
                      style: text.titleSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  Text(
                    '$_weeklyDays d',
                    style: text.titleMedium?.copyWith(
                      fontWeight: FontWeight.w900,
                      color: c.accent,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  for (var d = 1; d <= 7; d++)
                    Expanded(
                      child: Padding(
                        padding: EdgeInsets.only(right: d < 7 ? 5 : 0),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(10),
                          onTap: () {
                            HapticFeedback.selectionClick();
                            setState(() => _weeklyDays = d);
                          },
                          child: Container(
                            height: 40,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: _weeklyDays == d ? c.accent : c.tint,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: _weeklyDays == d ? c.accent : c.border,
                              ),
                            ),
                            child: Text(
                              '$d',
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                color: _weeklyDays == d ? Colors.white : c.ink,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                'Split recomendado: ${split.title}',
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 13,
                  color: c.accent,
                ),
              ),
              Text(
                split.detail,
                style: TextStyle(fontSize: 12, color: c.inkSoft),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildEquipmentStep(HelpyTokens c, TextTheme text) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _stepHeader(
          text,
          c,
          '¿Con qué materiales entrenas?',
          'Puedes combinar peso corporal con todo el equipo que tengas en casa o gimnasio.',
        ),
        const SizedBox(height: 18),
        GridView.count(
          crossAxisCount: 3,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          childAspectRatio: (0.96 / MediaQuery.textScalerOf(context).scale(1.0))
              .clamp(0.62, 0.96),
          children: [
            for (final eq in _equipmentBlocks)
              InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: () {
                  HapticFeedback.selectionClick();
                  setState(() {
                    if (_equipment.contains(eq.key)) {
                      if (_equipment.length > 1) _equipment.remove(eq.key);
                    } else {
                      _equipment.add(eq.key);
                    }
                  });
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: _equipment.contains(eq.key)
                        ? c.accent.withValues(alpha: 0.14)
                        : c.surface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: _equipment.contains(eq.key) ? c.accent : c.border,
                      width: _equipment.contains(eq.key) ? 1.8 : 1,
                    ),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        eq.icon,
                        size: 26,
                        color: _equipment.contains(eq.key)
                            ? c.accent
                            : c.inkSoft,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        eq.label,
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: _equipment.contains(eq.key)
                              ? c.ink
                              : c.inkSoft,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }

  Widget _buildRoutineStep(HelpyTokens c, TextTheme text) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _stepHeader(
          text,
          c,
          'Comidas al día y reglas de balance',
          'Helpy reparte tu presupuesto en tu rutina real y respeta tu descanso.',
        ),
        const SizedBox(height: 18),
        BezelCard(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Comidas al día: $_mealsPerDay',
                style: text.titleSmall?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  for (var m = 2; m <= 6; m++)
                    Expanded(
                      child: Padding(
                        padding: EdgeInsets.only(right: m < 6 ? 6 : 0),
                        child: ChoiceChip(
                          label: Text('$m'),
                          selected: _mealsPerDay == m,
                          showCheckmark: false,
                          onSelected: (_) => setState(() => _mealsPerDay = m),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              Text(
                'Horas de sueño promedio: $_sleepHours h',
                style: text.titleSmall?.copyWith(fontWeight: FontWeight.w800),
              ),
              Slider(
                value: _sleepHours.toDouble(),
                min: 4,
                max: 11,
                divisions: 7,
                activeColor: c.accent,
                onChanged: (v) => setState(() => _sleepHours = v.round()),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        AppCard(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          child: Column(
            children: [
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                title: const Text(
                  'Sumar calorías de actividad',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                ),
                subtitle: Text(
                  'Reinvierte el gasto de pasos y entrenos en tu meta del día.',
                  style: TextStyle(fontSize: 12, color: c.inkSoft),
                ),
                value: _includeBurned,
                onChanged: (v) => setState(() => _includeBurned = v),
              ),
              Divider(height: 1, color: c.border),
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                title: const Text(
                  'Calorías acumulables (rollover)',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                ),
                subtitle: Text(
                  'Compensa hasta ±250 kcal del día anterior para mayor flexibilidad.',
                  style: TextStyle(fontSize: 12, color: c.inkSoft),
                ),
                value: _calorieRollover,
                onChanged: (v) => setState(() => _calorieRollover = v),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildProcessing(HelpyTokens c, TextTheme text) {
    final progress = (_processingIndex + 1) / _processingSteps.length;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 88,
              height: 88,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  SizedBox.square(
                    dimension: 88,
                    child: CircularProgressIndicator(
                      value: progress,
                      strokeWidth: 4.5,
                      color: c.accent,
                      backgroundColor: c.border,
                    ),
                  ),
                  const LogoMark(size: 56),
                ],
              ),
            ),
            const SizedBox(height: 24),
            Text(
              'Preparando tu plan',
              style: text.headlineSmall?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 10),
            Text(
              _processingSteps[_processingIndex],
              textAlign: TextAlign.center,
              style: text.bodyMedium?.copyWith(color: c.inkSoft),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildResults(HelpyTokens c, TextTheme text) {
    final p = _previewProfile;
    final split = UserProfile.recommendedSplit(_weeklyDays);
    final periodized = p.periodizedDayTargets(
      _weeklyDays,
      baseCalories: _planCalories,
    );
    final weeks = p.estimatedWeeksToGoal;
    final alerts = UserProfile.dietMicronutrientAlerts(
      _dietType,
      _allergies.toList(),
    );
    final formulaName = p.usesKatchMcArdle
        ? 'Katch-McArdle (${_bodyFatPct.round()}% grasa)'
        : 'Mifflin-St Jeor';

    return ListView(
      controller: _scrollCtrl,
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 28),
      children: [
        Text(
          'Tu plan diario está listo',
          style: text.headlineMedium?.copyWith(
            fontWeight: FontWeight.w800,
            letterSpacing: -0.7,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          '$formulaName · ${p.mainGoal} · ${_dietType.label}. Toca cualquier cifra para ajustarla.',
          style: text.bodyMedium?.copyWith(color: c.inkSoft),
        ),
        const SizedBox(height: 16),
        BezelCard(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              InkWell(
                onTap: () => _openMacroEditorDialog(
                  title: 'calorías diarias',
                  unit: 'kcal',
                  initialValue: _planCalories,
                  min: 1200,
                  max: 5500,
                  onSaved: (v) => _planCalories = v,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Meta diaria promedio',
                            style: text.labelLarge?.copyWith(color: c.inkSoft),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '$_planCalories kcal',
                            style: text.displaySmall?.copyWith(
                              fontWeight: FontWeight.w900,
                              letterSpacing: -1.2,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    Icon(Icons.edit_outlined, size: 19, color: c.inkFaint),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: PillBadge(
                      label: 'Entreno: ${periodized.trainingKcal} kcal',
                      background: c.accent.withValues(alpha: 0.12),
                      foreground: c.accent,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: PillBadge(
                      label: 'Descanso: ${periodized.restKcal} kcal',
                      background: c.tint,
                      foreground: c.ink,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _ResultMacroCard(
                label: 'Proteína',
                grams: _planProtein,
                icon: ProteinMeatIcon(size: 18, color: c.protein),
                color: c.protein,
                onTap: () => _openMacroEditorDialog(
                  title: 'proteína diaria',
                  unit: 'g',
                  initialValue: _planProtein,
                  min: 40,
                  max: 350,
                  onSaved: (v) => _planProtein = v,
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _ResultMacroCard(
                label: 'Carbos',
                grams: _planCarbs,
                icon: Icon(Icons.grain_rounded, size: 18, color: c.carbs),
                color: c.carbs,
                onTap: () => _openMacroEditorDialog(
                  title: 'carbohidratos diarios',
                  unit: 'g',
                  initialValue: _planCarbs,
                  min: 20,
                  max: 650,
                  onSaved: (v) => _planCarbs = v,
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _ResultMacroCard(
                label: 'Grasas',
                grams: _planFat,
                icon: Icon(Icons.water_drop_outlined, size: 18, color: c.fat),
                color: c.fat,
                onTap: () => _openMacroEditorDialog(
                  title: 'grasas diarias',
                  unit: 'g',
                  initialValue: _planFat,
                  min: 25,
                  max: 250,
                  onSaved: (v) => _planFat = v,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        AppCard(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Proyección estimada',
                      style: text.titleSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  Text(
                    weeks == null
                        ? 'Estable'
                        : '~$weeks ${weeks == 1 ? 'semana' : 'semanas'}',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      color: c.accent,
                      fontSize: 12.5,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              SizedBox(
                height: 92,
                child: RepaintBoundary(
                  child: CustomPaint(
                    painter: _WeightProjectionPainter(
                      startWeight: _weight,
                      endWeight: p.targetWeight ?? _weight,
                      accent: c.accent,
                      gridColor: c.border,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                '${_formatNum(_weight)} kg → ${_formatNum(p.targetWeight ?? _weight)} kg · $_mealsPerDay comidas/día · $_sleepHours h sueño · ${p.stepGoal} pasos/día',
                style: TextStyle(fontSize: 12, color: c.inkSoft),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        AppCard(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.fitness_center_rounded, color: c.accent, size: 19),
                  const SizedBox(width: 8),
                  Text(
                    split.title,
                    style: text.titleSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                split.detail,
                style: TextStyle(fontSize: 12.5, color: c.inkSoft),
              ),
              if (_sleepHours < 7) ...[
                const SizedBox(height: 8),
                Text(
                  'Nota: dormir menos de 7 h eleva el apetito y frena la recuperación muscular.',
                  style: TextStyle(
                    fontSize: 12,
                    color: c.warning,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
              for (final a in alerts) ...[
                const SizedBox(height: 6),
                Text('• $a', style: TextStyle(fontSize: 12, color: c.ink)),
              ],
            ],
          ),
        ),
        const SizedBox(height: 20),
        _OnboardingCtaButton(
          label: widget.editing ? 'Guardar cambios' : 'Empezar a usar Helpy',
          icon: Icons.check_rounded,
          busy: _busy,
          onPressed: _busy ? null : _submitFinalPlan,
        ),
      ],
    );
  }
}

class _ProgressDots extends StatelessWidget {
  const _ProgressDots({
    required this.current,
    required this.total,
    required this.c,
  });

  final int current;
  final int total;
  final HelpyTokens c;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < total; i++)
          AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            margin: const EdgeInsets.symmetric(horizontal: 2.5),
            width: i == current ? 20 : 6,
            height: 6,
            decoration: BoxDecoration(
              color: i <= current ? c.accent : c.border,
              borderRadius: BorderRadius.circular(999),
            ),
          ),
      ],
    );
  }
}

class _OnboardingCtaButton extends StatelessWidget {
  const _OnboardingCtaButton({
    required this.label,
    required this.icon,
    required this.busy,
    required this.onPressed,
  });

  final String label;
  final IconData icon;
  final bool busy;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final c = HelpyTokens.of(context);
    return TactileTap(
      enabled: !busy && onPressed != null,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(999),
          boxShadow: [
            if (!busy && onPressed != null)
              BoxShadow(
                color: c.accent.withValues(alpha: 0.14),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
          ],
        ),
        child: FilledButton(
          onPressed: onPressed,
          style: FilledButton.styleFrom(
            minimumSize: const Size.fromHeight(54),
            backgroundColor: c.accent,
            foregroundColor: Colors.white,
            shape: const StadiumBorder(),
            elevation: 0,
            textStyle: const TextStyle(
              fontSize: 15.5,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.2,
            ),
          ),
          child: busy
              ? const SizedBox.square(
                  dimension: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.2,
                    color: Colors.white,
                  ),
                )
              : Row(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Flexible(
                      child: Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Icon(icon, size: 19),
                  ],
                ),
        ),
      ),
    );
  }
}

class _SexBlockCard extends StatelessWidget {
  const _SexBlockCard({
    required this.label,
    required this.hint,
    required this.icon,
    required this.accent,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final String hint;
  final IconData icon;
  final Color accent;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = HelpyTokens.of(context);
    return InkWell(
      borderRadius: BorderRadius.circular(22),
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 12),
        decoration: BoxDecoration(
          color: selected ? accent.withValues(alpha: 0.14) : c.surface,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(
            color: selected ? accent : c.border,
            width: selected ? 2.2 : 1.1,
          ),
        ),
        child: Column(
          children: [
            Container(
              width: 60,
              height: 60,
              decoration: BoxDecoration(
                color: selected ? accent : accent.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: Icon(
                icon,
                size: 32,
                color: selected ? Colors.white : accent,
              ),
            ),
            const SizedBox(height: 14),
            Text(
              label,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: c.ink,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              hint,
              style: TextStyle(
                fontSize: 12,
                color: c.inkSoft,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _GridOptionTile extends StatelessWidget {
  const _GridOptionTile({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = HelpyTokens.of(context);
    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: selected ? c.accent.withValues(alpha: 0.12) : c.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: selected ? c.accent : c.border,
            width: selected ? 2 : 1,
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 22, color: selected ? c.accent : c.inkSoft),
            const SizedBox(height: 8),
            Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w800,
                color: c.ink,
              ),
            ),
            const SizedBox(height: 2),
            Flexible(
              child: Text(
                subtitle,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 11, color: c.inkSoft, height: 1.25),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SelectableListTile extends StatelessWidget {
  const _SelectableListTile({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = HelpyTokens.of(context);
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: selected ? c.accent.withValues(alpha: 0.12) : c.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: selected ? c.accent : c.border,
            width: selected ? 1.8 : 1,
          ),
        ),
        child: Row(
          children: [
            Icon(icon, size: 22, color: selected ? c.accent : c.inkSoft),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: c.ink,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: TextStyle(fontSize: 11.5, color: c.inkSoft),
                  ),
                ],
              ),
            ),
            if (selected)
              Icon(Icons.check_circle_rounded, color: c.accent, size: 20),
          ],
        ),
      ),
    );
  }
}

class _ResultMacroCard extends StatelessWidget {
  const _ResultMacroCard({
    required this.label,
    required this.grams,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  final String label;
  final int grams;
  final Widget icon;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = HelpyTokens.of(context);
    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              icon,
              const SizedBox(width: 5),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: c.inkSoft,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            '${grams}g',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w900,
              color: c.ink,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: 6),
          Container(
            height: 4,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(999),
            ),
          ),
        ],
      ),
    );
  }
}

class _WeightProjectionPainter extends CustomPainter {
  const _WeightProjectionPainter({
    required this.startWeight,
    required this.endWeight,
    required this.accent,
    required this.gridColor,
  });

  final double startWeight;
  final double endWeight;
  final Color accent;
  final Color gridColor;

  @override
  void paint(Canvas canvas, Size size) {
    final gridPaint = Paint()
      ..color = gridColor.withValues(alpha: 0.6)
      ..strokeWidth = 1;
    for (var i = 0; i <= 2; i++) {
      final y = 10 + (size.height - 20) * (i / 2);
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    final diff = endWeight - startWeight;
    final path = Path();
    const steps = 20;
    for (var i = 0; i <= steps; i++) {
      final t = i / steps;
      // Smooth slight exponential curve representing metabolic adaptation.
      final curved = 1 - math.pow(1 - t, 1.35).toDouble();
      final x = 8 + (size.width - 16) * t;
      final baseY = size.height / 2;
      final y = diff.abs() < 0.2
          ? baseY
          : (diff < 0
                ? 18 + (size.height - 36) * curved
                : size.height - 18 - (size.height - 36) * curved);
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }

    final linePaint = Paint()
      ..color = accent
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(path, linePaint);

    final startY = diff.abs() < 0.2
        ? size.height / 2
        : (diff < 0 ? 18.0 : size.height - 18.0);
    final endY = diff.abs() < 0.2
        ? size.height / 2
        : (diff < 0 ? size.height - 18.0 : 18.0);
    final dotPaint = Paint()..color = accent;
    canvas.drawCircle(Offset(8, startY), 5, dotPaint);
    canvas.drawCircle(Offset(size.width - 8, endY), 5, dotPaint);
  }

  @override
  bool shouldRepaint(covariant _WeightProjectionPainter old) =>
      old.startWeight != startWeight ||
      old.endWeight != endWeight ||
      old.accent != accent;
}
