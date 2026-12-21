import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../models/user_profile.dart';
import '../providers/app_provider.dart';
import '../services/gemini_service.dart';
import '../services/health_service.dart';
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
  static const _stepCount = 11;

  static const _monthNames = [
    'Enero',
    'Febrero',
    'Marzo',
    'Abril',
    'Mayo',
    'Junio',
    'Julio',
    'Agosto',
    'Septiembre',
    'Octubre',
    'Noviembre',
    'Diciembre',
  ];

  static const _dietOptions = [
    (type: DietType.variada, label: 'Clásica', icon: Icons.restaurant_rounded),
    (
      type: DietType.altaProteina,
      label: 'Alta en proteína',
      icon: Icons.bolt_rounded,
    ),
    (type: DietType.vegetariana, label: 'Vegetariana', icon: Icons.eco_rounded),
    (type: DietType.vegana, label: 'Vegana', icon: Icons.spa_outlined),
    (
      type: DietType.keto,
      label: 'Baja en carbos',
      icon: Icons.local_fire_department_outlined,
    ),
  ];

  static const _obstaclesList = [
    (label: 'Falta de tiempo', icon: Icons.schedule_rounded),
    (label: 'Antojos o ansiedad', icon: Icons.cookie_outlined),
    (label: 'Comidas fuera de casa', icon: Icons.restaurant_outlined),
    (label: 'Falta de constancia', icon: Icons.bar_chart_rounded),
    (label: 'Lesiones o fatiga', icon: Icons.healing_outlined),
    (label: 'Falta de ideas de comida', icon: Icons.lightbulb_outline_rounded),
  ];

  static const _secondaryGoals = [
    (label: 'Dormir mejor', icon: Icons.bedtime_outlined),
    (label: 'Más energía diaria', icon: Icons.wb_sunny_outlined),
    (label: 'Mejorar digestión', icon: Icons.spa_outlined),
    (label: 'Sostener hábitos', icon: Icons.track_changes_rounded),
    (label: 'Sentirme mejor conmigo', icon: Icons.favorite_border_rounded),
  ];

  static const _allergyChips = [
    'Lactosa',
    'Gluten',
    'Frutos secos',
    'Mariscos',
    'Huevo',
    'Soya',
  ];

  static const _processingItems = [
    'Calorías base y meta',
    'Carbohidratos',
    'Proteínas',
    'Grasas',
    'Estrategia diaria',
  ];

  static const _processingMessages = [
    'Analizando tu biometría y ritmo semanal…',
    'Calibrando tu gasto energético real…',
    'Balanceando proteínas, carbos y grasas…',
    'Adaptando tu plan a tus obstáculos…',
    'Preparando tu plan en Helpy…',
  ];

  final _scrollCtrl = ScrollController();
  late final ScrollController _rulerCtrl;
  final _targetEditCtrl = TextEditingController();
  bool _editingTargetInline = false;

  late FixedExtentScrollController _heightCmCtrl;
  late FixedExtentScrollController _weightKgCtrl;
  late FixedExtentScrollController _heightFtCtrl;
  late FixedExtentScrollController _heightInCtrl;
  late FixedExtentScrollController _weightLbCtrl;
  late FixedExtentScrollController _monthCtrl;
  late FixedExtentScrollController _dayCtrl;
  late FixedExtentScrollController _yearCtrl;

  _OnboardingPhase _phase = _OnboardingPhase.wizard;
  int _processingPct = 0;

  int _step = 0;
  String? _sex;
  int _workoutBand = 2; // 0: Sedentario, 1: Ligero, 2: Moderado, 3: Muy activo
  bool _imperial = false;
  int _heightCm = 170;
  int _weightKg = 70;
  late int _birthMonth;
  late int _birthDay;
  late int _birthYear;
  String _goal = 'Mantener Peso';
  double _targetWeight = 65.0;
  double _weeklyRate = 0.5;
  final _obstacles = <String>{};
  DietType _dietType = DietType.variada;
  final _selectedSecondaryGoals = <String>{};
  final _allergies = <String>{};
  bool _healthConnected = false;
  bool _includeBurned = true;
  bool _calorieRollover = false;

  int _planCalories = 2000;
  int _planProtein = 135;
  int _planCarbs = 215;
  int _planFat = 65;
  bool _planCustomized = false;
  PersonalizedPlanInsight? _planInsight;

  String? _stepError;
  bool _busy = false;

  static const _minWeightKg = 35;
  static const _maxWeightKg = 200;
  static const _rulerStepWidth = 10.0; // px per 0.1 kg -> 100 px per 1 kg

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    var birthDate = DateTime(now.year - 24, 6, 15);
    if (widget.editing) {
      final app = context.read<AppProvider>();
      final profile = app.profile;
      _sex = profile.sex;
      _heightCm = profile.height.round().clamp(120, 225);
      _weightKg = profile.weight.round().clamp(_minWeightKg, _maxWeightKg);
      if (profile.birthDate != null) {
        birthDate = profile.birthDate!;
      } else {
        birthDate = DateTime(
          now.year - profile.effectiveAge.round().clamp(13, 90),
          6,
          15,
        );
      }
      _goal = profile.mainGoal;
      _targetWeight = (profile.targetWeight ?? (_weightKg - 4)).clamp(
        _minWeightKg.toDouble(),
        _maxWeightKg.toDouble(),
      );
      _weeklyRate = profile.weeklyRate.clamp(0.1, 1.2);
      _dietType = app.dietType;
      _allergies.addAll(profile.allergies);
      _obstacles.addAll(profile.obstacles);
      _selectedSecondaryGoals.addAll(profile.secondaryGoals);
      _includeBurned = profile.includeBurnedCalories;
      _calorieRollover = profile.calorieRollover;
      _workoutBand = app.weeklyTrainingDays <= 1
          ? 0
          : (app.weeklyTrainingDays <= 3
                ? 1
                : (app.weeklyTrainingDays <= 5 ? 2 : 3));
      if (app.hasCustomNutritionPlan) {
        _planCustomized = true;
        _planCalories = app.targetCalories;
        _planProtein = app.proteinGoal;
        _planCarbs = app.carbsGoal;
        _planFat = app.fatGoal;
      }
    } else {
      _targetWeight = (_weightKg - 5).toDouble();
    }

    _birthYear = birthDate.year.clamp(now.year - 90, now.year - 13);
    _birthMonth = birthDate.month.clamp(1, 12);
    _birthDay = birthDate.day.clamp(1, _daysInMonth(_birthYear, _birthMonth));

    _heightCmCtrl = FixedExtentScrollController(initialItem: _heightCm - 120);
    _weightKgCtrl = FixedExtentScrollController(
      initialItem: _weightKg - _minWeightKg,
    );
    final totalInches = (_heightCm / 2.54).round().clamp(48, 88);
    _heightFtCtrl = FixedExtentScrollController(
      initialItem: (totalInches ~/ 12) - 4,
    );
    _heightInCtrl = FixedExtentScrollController(initialItem: totalInches % 12);
    _weightLbCtrl = FixedExtentScrollController(
      initialItem: ((_weightKg * 2.20462).round().clamp(77, 440)) - 77,
    );
    _monthCtrl = FixedExtentScrollController(initialItem: _birthMonth - 1);
    _dayCtrl = FixedExtentScrollController(initialItem: _birthDay - 1);
    _yearCtrl = FixedExtentScrollController(
      initialItem: _birthYear - (now.year - 90),
    );
    _rulerCtrl = ScrollController(
      initialScrollOffset: (_targetWeight - _minWeightKg) * _rulerStepWidth,
    );
  }

  @override
  void dispose() {
    _scrollCtrl.dispose();
    _rulerCtrl.dispose();
    _targetEditCtrl.dispose();
    _heightCmCtrl.dispose();
    _weightKgCtrl.dispose();
    _heightFtCtrl.dispose();
    _heightInCtrl.dispose();
    _weightLbCtrl.dispose();
    _monthCtrl.dispose();
    _dayCtrl.dispose();
    _yearCtrl.dispose();
    super.dispose();
  }

  int _daysInMonth(int year, int month) => DateTime(year, month + 1, 0).day;

  DateTime get _birthDate => DateTime(
    _birthYear,
    _birthMonth,
    _birthDay.clamp(1, _daysInMonth(_birthYear, _birthMonth)),
  );

  int get _calculatedAge {
    final now = DateTime.now();
    final dob = _birthDate;
    var years = now.year - dob.year;
    if (now.isBefore(DateTime(now.year, dob.month, dob.day))) years--;
    return years.clamp(13, 95);
  }

  bool get _isTeen => _calculatedAge < 18;

  bool get _isLoseGoal => _goal == 'Bajar Grasa';
  bool get _isGainGoal => _goal == 'Aumentar Masa Muscular';
  bool get _needsTargetAndPace => !_isTeen && (_isLoseGoal || _isGainGoal);

  int get _weeklyDays => switch (_workoutBand) {
    0 => 1,
    1 => 2,
    2 => 4,
    _ => 6,
  };

  String get _activityLevel => switch (_workoutBand) {
    0 => 'Sedentario',
    1 => 'Ligeramente Activo',
    2 => 'Moderadamente Activo',
    _ => 'Muy Activo',
  };

  int get _suggestedStepGoal => switch (_workoutBand) {
    0 => 6500,
    1 => 7500,
    2 => 9500,
    _ => 11500,
  };

  UserProfile get _previewProfile {
    final effectiveGoal = _isTeen && _isLoseGoal ? UserProfile.teenGoal : _goal;
    final coherentTarget = _needsTargetAndPace
        ? (_isLoseGoal
              ? _targetWeight.clamp(
                  _minWeightKg.toDouble(),
                  math.max(_minWeightKg.toDouble(), _weightKg - 1.0),
                )
              : _targetWeight.clamp(
                  math.min(_maxWeightKg.toDouble(), _weightKg + 1.0),
                  _maxWeightKg.toDouble(),
                ))
        : null;
    final effectiveSex = _sex == 'F' ? 'F' : 'M';
    return UserProfile(
      age: _calculatedAge.toDouble(),
      weight: _weightKg.toDouble(),
      height: _heightCm.toDouble(),
      sex: effectiveSex,
      mainGoal: effectiveGoal,
      activityLevel: _activityLevel,
      targetWeight: coherentTarget?.toDouble(),
      weeklyRate: _needsTargetAndPace ? _weeklyRate : 0.0,
      birthDate: _birthDate,
      stepGoal: _suggestedStepGoal,
      mealsPerDay: 3,
      sleepHours: 7,
      allergies: List<String>.unmodifiable(_allergies),
      includeBurnedCalories: _includeBurned,
      calorieRollover: _calorieRollover,
      obstacles: List<String>.unmodifiable(_obstacles),
      secondaryGoals: List<String>.unmodifiable(_selectedSecondaryGoals),
      aiPlanSummary: _planInsight?.summary,
      showHeightTracking: widget.editing
          ? context.read<AppProvider>().profile.showHeightTracking
          : (effectiveSex == 'F' ? _calculatedAge <= 18 : _calculatedAge <= 21),
    );
  }

  void _syncCalculatedPlan() {
    final calc = _previewProfile.macrosForDiet(_dietType);
    _planCalories = math.max(1200, calc.calories);
    _planProtein = math.max(50, calc.protein);
    _planCarbs = math.max(30, calc.carbs);
    _planFat = math.max(25, calc.fat);
    _planCustomized = false;
  }

  String _formatGoalDate() {
    final weeks = _previewProfile.estimatedWeeksToGoal;
    final delta = (_targetWeight - _weightKg).abs();
    if (!_needsTargetAndPace || weeks == null || delta < 0.3) {
      return 'Plan de equilibrio diario';
    }
    final targetDate = DateTime.now().add(Duration(days: weeks * 7));
    final verb = _isLoseGoal ? 'Bajar' : 'Subir';
    final dStr = delta == delta.roundToDouble()
        ? '${delta.round()}'
        : delta.toStringAsFixed(1);
    final month = kSpanishMonths[targetDate.month - 1];
    return '$verb $dStr kg para el ${targetDate.day} de $month';
  }

  Future<void> _connectHealth() async {
    try {
      final reading = await HealthService.instance.getStepsToday(
        requestPermission: true,
      );
      if (!mounted) return;
      final ok =
          reading.status == StepsStatus.ok ||
          reading.status == StepsStatus.noData;
      setState(() => _healthConnected = ok);
      if (!ok) {
        showToast(
          context,
          'Puedes conectar Health Connect más tarde desde Perfil.',
        );
      }
    } catch (_) {
      if (mounted) {
        showToast(
          context,
          'Puedes activar Health Connect después en tu perfil.',
        );
      }
    }
  }

  void _jumpRulerTo(double kg) {
    final clamped = kg.clamp(_minWeightKg.toDouble(), _maxWeightKg.toDouble());
    setState(() => _targetWeight = clamped);
    if (_rulerCtrl.hasClients) {
      _rulerCtrl.animateTo(
        (clamped - _minWeightKg) * _rulerStepWidth,
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOutCubic,
      );
    }
  }

  Future<void> _next() async {
    HapticFeedback.selectionClick();
    if (_step == 0 && _sex == null) {
      setState(() => _stepError = 'Selecciona una opción para continuar.');
      return;
    }
    if (_step == 4 && _isLoseGoal) {
      final desired = (_weightKg - 5).clamp(_minWeightKg, _weightKg - 1);
      _targetWeight = desired.toDouble();
    } else if (_step == 4 && _isGainGoal) {
      final desired = (_weightKg + 4).clamp(_weightKg + 1, _maxWeightKg);
      _targetWeight = desired.toDouble();
    }

    var nextStep = _step + 1;
    // Skip target-weight and pace screens if maintaining / recomposing / teen-safe.
    if (!_needsTargetAndPace && (nextStep == 5 || nextStep == 6)) {
      nextStep = 7;
    }

    if (nextStep < _stepCount) {
      if (_scrollCtrl.hasClients) _scrollCtrl.jumpTo(0);
      setState(() {
        _step = nextStep;
        _stepError = null;
        _editingTargetInline = false;
      });
      if (_step == 5) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && _rulerCtrl.hasClients) {
            _rulerCtrl.jumpTo((_targetWeight - _minWeightKg) * _rulerStepWidth);
          }
        });
      }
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
      var prevStep = _step - 1;
      if (!_needsTargetAndPace && (prevStep == 5 || prevStep == 6)) {
        prevStep = 4;
      }
      if (_scrollCtrl.hasClients) _scrollCtrl.jumpTo(0);
      setState(() {
        _step = prevStep;
        _stepError = null;
        _editingTargetInline = false;
      });
    } else if (widget.editing) {
      Navigator.pop(context);
    }
  }

  Future<void> _runProcessingAndShowPlan() async {
    if (!_planCustomized) _syncCalculatedPlan();
    final snapshot = _previewProfile;
    final baseCalories = _planCalories;
    final baseProtein = _planProtein;
    final baseCarbs = _planCarbs;
    final baseFat = _planFat;
    setState(() {
      _phase = _OnboardingPhase.processing;
      _processingPct = 8;
      _stepError = null;
    });

    final insightFuture = GeminiService.instance.generatePersonalizedPlan(
      snapshot,
      dietType: _dietType,
      weeklyDays: _weeklyDays,
      baseCalories: baseCalories,
      baseProtein: baseProtein,
      baseCarbs: baseCarbs,
      baseFat: baseFat,
      obstacles: _obstacles.toList(),
      secondaryGoals: _selectedSecondaryGoals.toList(),
    );

    const milestones = [18, 34, 52, 70, 86, 94];
    for (final pct in milestones) {
      await Future<void>.delayed(const Duration(milliseconds: 520));
      if (!mounted) return;
      setState(() => _processingPct = pct);
    }

    final insight = await insightFuture;
    if (!mounted) return;
    setState(() {
      _processingPct = 100;
      _planInsight = insight;
      if (!_planCustomized) {
        _planCalories = math.max(1200, insight.calories);
        _planProtein = math.max(50, insight.proteinG);
        _planCarbs = math.max(30, insight.carbsG);
        _planFat = math.max(25, insight.fatG);
      }
    });
    await Future<void>.delayed(const Duration(milliseconds: 220));
    if (!mounted) return;
    setState(() => _phase = _OnboardingPhase.results);
    if (_scrollCtrl.hasClients) _scrollCtrl.jumpTo(0);
  }

  Future<void> _submitFinalPlan() async {
    if (_busy) return;
    final provider = context.read<AppProvider>();
    final data = _previewProfile;
    setState(() => _busy = true);
    try {
      await provider.saveTrainingSetup(
        sports: const ['Fuerza y fitness'],
        weeklyDays: _weeklyDays,
        equipment: const {'bodyweight'},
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
                    final parsed = int.tryParse(ctrl.text.trim());
                    if (parsed == null || parsed < min || parsed > max) return;
                    Navigator.pop(dialog, parsed);
                  },
                  child: const Text('Guardar'),
                ),
              ),
            ],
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
    final progress = (_step + 1) / _stepCount;

    return Scaffold(
      backgroundColor: c.canvas,
      appBar: _phase == _OnboardingPhase.processing
          ? null
          : AppBar(
              backgroundColor: c.canvas,
              leadingWidth: 58,
              leading:
                  (_step > 0 ||
                      widget.editing ||
                      _phase == _OnboardingPhase.results)
                  ? Padding(
                      padding: const EdgeInsets.only(left: 14),
                      child: Center(
                        child: Material(
                          color: c.tint,
                          shape: const CircleBorder(),
                          child: IconButton(
                            tooltip: 'Atrás',
                            constraints: const BoxConstraints.tightFor(
                              width: 38,
                              height: 38,
                            ),
                            padding: EdgeInsets.zero,
                            icon: Icon(
                              Icons.arrow_back_rounded,
                              size: 19,
                              color: c.ink,
                            ),
                            onPressed: _busy ? null : _back,
                          ),
                        ),
                      ),
                    )
                  : null,
              title: _phase == _OnboardingPhase.wizard
                  ? Padding(
                      padding: const EdgeInsets.only(right: 14),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(999),
                        child: LinearProgressIndicator(
                          value: progress,
                          minHeight: 4.5,
                          backgroundColor: c.border,
                          color: c.accent,
                        ),
                      ),
                    )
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
                    padding: const EdgeInsets.fromLTRB(22, 10, 22, 20),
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
                  padding: const EdgeInsets.fromLTRB(22, 6, 22, 18),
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
                      _buildBottomActions(c),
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

  Widget _buildBottomActions(HelpyTokens c) {
    if (_step == 9) {
      // Health Connect step: clean Continue + Not now
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ActionPillButton(
            label: _healthConnected ? 'Conectado · Continuar' : 'Conectar',
            icon: _healthConnected
                ? Icons.check_rounded
                : Icons.arrow_forward_rounded,
            onPressed: _busy
                ? null
                : () async {
                    if (!_healthConnected) await _connectHealth();
                    if (mounted) await _next();
                  },
          ),
          const SizedBox(height: 6),
          TextButton(
            onPressed: _busy ? null : _next,
            style: TextButton.styleFrom(foregroundColor: c.inkSoft),
            child: const Text('Ahora no'),
          ),
        ],
      );
    }

    final disabled = _step == 0 && _sex == null;
    return ActionPillButton(
      label: _step == _stepCount - 1 ? 'Crear mi plan' : 'Continuar',
      icon: _step == _stepCount - 1
          ? Icons.check_rounded
          : Icons.arrow_forward_rounded,
      busy: _busy,
      onPressed: (_busy || disabled) ? null : _next,
    );
  }

  Widget _buildStepContent(HelpyTokens c, TextTheme text) => switch (_step) {
    0 => _buildGenderStep(c),
    1 => _buildWorkoutsStep(c),
    2 => _buildHeightWeightStep(c),
    3 => _buildBirthDateStep(c),
    4 => _buildGoalStep(c),
    5 => _buildDesiredWeightStep(c),
    6 => _buildWeeklyPaceStep(c),
    7 => _buildObstaclesStep(c),
    8 => _buildDietStep(c),
    9 => _buildHealthConnectStep(c),
    _ => _buildRulesStep(c),
  };

  Widget _stepHeader(HelpyTokens c, String title, [String? subtitle]) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: TextStyle(
            fontFamily: 'Inter',
            fontSize: 28,
            height: 1.12,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.9,
            color: c.ink,
          ),
        ),
        if (subtitle != null && subtitle.isNotEmpty) ...[
          const SizedBox(height: 8),
          Text(
            subtitle,
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 14.5,
              height: 1.4,
              color: c.inkSoft,
            ),
          ),
        ],
      ],
    );
  }

  // Step 0 — Image #2: Clean Gender selection
  Widget _buildGenderStep(HelpyTokens c) {
    const items = [
      (key: 'M', label: 'Masculino'),
      (key: 'F', label: 'Femenino'),
      (key: 'O', label: 'Otro'),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _stepHeader(
          c,
          'Elige tu género',
          'Lo usamos para calibrar tu plan diario.',
        ),
        const SizedBox(height: 44),
        for (final item in items) ...[
          _CenteredChoiceCard(
            label: item.label,
            selected: _sex == item.key,
            c: c,
            onTap: () {
              HapticFeedback.selectionClick();
              setState(() {
                _sex = item.key;
                _stepError = null;
              });
            },
          ),
          const SizedBox(height: 12),
        ],
      ],
    );
  }

  // Step 1: Activity level with 1/2/4/6 dots
  Widget _buildWorkoutsStep(HelpyTokens c) {
    const bands = [
      (idx: 0, title: 'Sedentario', sub: '0–1 entrenos por semana', dots: 1),
      (idx: 1, title: 'Activo ligero', sub: '2–3 entrenos por semana', dots: 2),
      (
        idx: 2,
        title: 'Activo moderado',
        sub: '3–5 entrenos por semana',
        dots: 4,
      ),
      (idx: 3, title: 'Muy activo', sub: '6+ entrenos por semana', dots: 6),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _stepHeader(
          c,
          '¿Qué tan activo te consideras?',
          'Calibramos tu gasto energético diario y metas de pasos.',
        ),
        const SizedBox(height: 28),
        for (final b in bands) ...[
          Builder(
            builder: (_) {
              final selected = _workoutBand == b.idx;
              final fg = selected ? c.onAccent : c.ink;
              final subColor = selected
                  ? c.onAccent.withValues(alpha: 0.78)
                  : c.inkSoft;
              return TactileTap(
                child: Material(
                  color: selected ? c.accent : c.surface,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                    side: BorderSide(
                      color: selected ? c.accent : c.border,
                      width: selected ? 1.5 : 1,
                    ),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: () {
                      HapticFeedback.selectionClick();
                      setState(() => _workoutBand = b.idx);
                    },
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 18,
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              color: selected
                                  ? c.onAccent.withValues(alpha: 0.14)
                                  : c.tint,
                              shape: BoxShape.circle,
                            ),
                            child: Center(
                              child: _DotsCluster(count: b.dots, color: fg),
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  b.title,
                                  style: TextStyle(
                                    fontFamily: 'Inter',
                                    fontSize: 17,
                                    fontWeight: FontWeight.w800,
                                    color: fg,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  b.sub,
                                  style: TextStyle(
                                    fontFamily: 'Inter',
                                    fontSize: 13,
                                    color: subColor,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 12),
        ],
      ],
    );
  }

  // Step 2: Height & Weight dual CupertinoPicker + Metric/Imperial switch
  Widget _buildHeightWeightStep(HelpyTokens c) {
    final ft = (_heightCm / 2.54).round() ~/ 12;
    final inch = (_heightCm / 2.54).round() % 12;
    final lb = (_weightKg * 2.20462).round();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _stepHeader(
          c,
          'Estatura y peso',
          'Ajusta las ruedas con tus medidas actuales.',
        ),
        const SizedBox(height: 24),
        Center(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Imperial',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: _imperial ? c.ink : c.inkFaint,
                  ),
                ),
                const SizedBox(width: 10),
                CupertinoSwitch(
                  value: !_imperial,
                  activeTrackColor: c.accent,
                  inactiveTrackColor: c.border,
                  onChanged: (isMetric) {
                    setState(() => _imperial = !isMetric);
                  },
                ),
                const SizedBox(width: 10),
                Text(
                  'Métrico',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: !_imperial ? c.ink : c.inkFaint,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 20),
        Row(
          children: [
            Expanded(
              child: Text(
                'Estatura',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: c.ink,
                ),
              ),
            ),
            Expanded(
              child: Text(
                'Peso',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: c.ink,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: 220,
          child: Row(
            children: [
              if (!_imperial)
                Expanded(
                  child: CupertinoPicker(
                    scrollController: _heightCmCtrl,
                    itemExtent: 40,
                    onSelectedItemChanged: (idx) {
                      setState(() => _heightCm = 120 + idx);
                    },
                    children: [
                      for (var cm = 120; cm <= 225; cm++)
                        Center(
                          child: Text(
                            '$cm cm',
                            style: TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              color: c.ink,
                            ),
                          ),
                        ),
                    ],
                  ),
                )
              else ...[
                Expanded(
                  child: CupertinoPicker(
                    scrollController: _heightFtCtrl,
                    itemExtent: 40,
                    onSelectedItemChanged: (idx) {
                      final total = (4 + idx) * 12 + inch;
                      setState(
                        () =>
                            _heightCm = (total * 2.54).round().clamp(120, 225),
                      );
                    },
                    children: [
                      for (var f = 4; f <= 7; f++)
                        Center(
                          child: Text(
                            '$f ft',
                            style: TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 17,
                              fontWeight: FontWeight.w700,
                              color: c.ink,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                Expanded(
                  child: CupertinoPicker(
                    scrollController: _heightInCtrl,
                    itemExtent: 40,
                    onSelectedItemChanged: (idx) {
                      final total = ft * 12 + idx;
                      setState(
                        () =>
                            _heightCm = (total * 2.54).round().clamp(120, 225),
                      );
                    },
                    children: [
                      for (var i = 0; i < 12; i++)
                        Center(
                          child: Text(
                            '$i in',
                            style: TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 17,
                              fontWeight: FontWeight.w700,
                              color: c.ink,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
              if (!_imperial)
                Expanded(
                  child: CupertinoPicker(
                    scrollController: _weightKgCtrl,
                    itemExtent: 40,
                    onSelectedItemChanged: (idx) {
                      setState(() => _weightKg = _minWeightKg + idx);
                    },
                    children: [
                      for (var kg = _minWeightKg; kg <= _maxWeightKg; kg++)
                        Center(
                          child: Text(
                            '$kg kg',
                            style: TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              color: c.ink,
                            ),
                          ),
                        ),
                    ],
                  ),
                )
              else
                Expanded(
                  child: CupertinoPicker(
                    scrollController: _weightLbCtrl,
                    itemExtent: 40,
                    onSelectedItemChanged: (idx) {
                      final kg = ((77 + idx) / 2.20462).round();
                      setState(
                        () => _weightKg = kg.clamp(_minWeightKg, _maxWeightKg),
                      );
                    },
                    children: [
                      for (var l = 77; l <= 440; l++)
                        Center(
                          child: Text(
                            '$l lb',
                            style: TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              color: c.ink,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        Center(
          child: PillBadge(
            label: _imperial
                ? '$ft\'$inch" · $lb lb ($_heightCm cm · $_weightKg kg)'
                : '$_heightCm cm · $_weightKg kg',
            background: c.tint,
            foreground: c.inkSoft,
          ),
        ),
      ],
    );
  }

  // Step 4 — Image #4c: 3-column Birth Date picker with live age calculation
  Widget _buildBirthDateStep(HelpyTokens c) {
    final now = DateTime.now();
    final minYear = now.year - 90;
    final maxYear = now.year - 13;
    final maxDays = _daysInMonth(_birthYear, _birthMonth);
    final age = _calculatedAge;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _stepHeader(
          c,
          '¿Cuándo naciste?',
          'Calculamos tu edad automáticamente.',
        ),
        const SizedBox(height: 18),
        Center(
          child: PillBadge(
            icon: Icons.cake_outlined,
            label: '$age años${age < 18 ? ' · Modo joven saludable' : ''}',
            background: c.accent.withValues(alpha: 0.10),
            foreground: c.ink,
            borderColor: c.border,
          ),
        ),
        const SizedBox(height: 24),
        SizedBox(
          height: 220,
          child: Row(
            children: [
              Expanded(
                flex: 4,
                child: CupertinoPicker(
                  scrollController: _monthCtrl,
                  itemExtent: 40,
                  onSelectedItemChanged: (idx) {
                    setState(() {
                      _birthMonth = idx + 1;
                      final days = _daysInMonth(_birthYear, _birthMonth);
                      if (_birthDay > days) _birthDay = days;
                    });
                  },
                  children: [
                    for (final m in _monthNames)
                      Center(
                        child: Text(
                          m,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: c.ink,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              Expanded(
                flex: 2,
                child: CupertinoPicker(
                  scrollController: _dayCtrl,
                  itemExtent: 40,
                  onSelectedItemChanged: (idx) {
                    setState(() => _birthDay = (idx + 1).clamp(1, maxDays));
                  },
                  children: [
                    for (var d = 1; d <= maxDays; d++)
                      Center(
                        child: Text(
                          '$d',
                          style: TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                            color: c.ink,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              Expanded(
                flex: 3,
                child: CupertinoPicker(
                  scrollController: _yearCtrl,
                  itemExtent: 40,
                  onSelectedItemChanged: (idx) {
                    setState(() {
                      _birthYear = minYear + idx;
                      final days = _daysInMonth(_birthYear, _birthMonth);
                      if (_birthDay > days) _birthDay = days;
                    });
                  },
                  children: [
                    for (var y = minYear; y <= maxYear; y++)
                      Center(
                        child: Text(
                          '$y',
                          style: TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                            color: c.ink,
                          ),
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

  // Step 4: Goal selection (deduplicated & actionable)
  Widget _buildGoalStep(HelpyTokens c) {
    final goals = _isTeen
        ? const [
            (key: UserProfile.teenGoal, label: 'Crecer con energía y fuerza'),
            (key: 'Mantener Peso', label: 'Mantenerme activo'),
            (key: 'Aumentar Masa Muscular', label: 'Ganar músculo sano'),
            (key: 'Rendimiento y fuerza', label: 'Rendimiento deportivo'),
          ]
        : const [
            (key: 'Bajar Grasa', label: 'Bajar grasa corporal'),
            (key: 'Aumentar Masa Muscular', label: 'Ganar masa muscular'),
            (key: 'Recomposición corporal', label: 'Recomposición corporal'),
            (key: 'Mantener Peso', label: 'Mantener peso y energía'),
            (key: 'Rendimiento y fuerza', label: 'Rendimiento y fuerza'),
          ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _stepHeader(
          c,
          '¿Cuál es tu meta principal?',
          'Define tus calorías, macros y enfoque semanal.',
        ),
        const SizedBox(height: 28),
        for (final g in goals) ...[
          _CenteredChoiceCard(
            label: g.label,
            selected: _goal == g.key,
            c: c,
            onTap: () {
              HapticFeedback.selectionClick();
              setState(() => _goal = g.key);
            },
          ),
          const SizedBox(height: 12),
        ],
      ],
    );
  }

  // Step 6 — Image #4e: Horizontal draggable desired-weight ruler + inline edit
  Widget _buildDesiredWeightStep(HelpyTokens c) {
    final displayValue = _imperial
        ? '${(_targetWeight * 2.20462).toStringAsFixed(1)} lb'
        : '${_targetWeight.toStringAsFixed(1)} kg';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _stepHeader(
          c,
          '¿Cuál es tu peso deseado?',
          'Desliza la regla o toca el número para editarlo.',
        ),
        const SizedBox(height: 48),
        Center(
          child: Text(
            _isLoseGoal ? 'Perder peso' : 'Ganar músculo',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: c.inkSoft,
            ),
          ),
        ),
        const SizedBox(height: 10),
        Center(
          child: _editingTargetInline
              ? SizedBox(
                  width: 160,
                  child: TextField(
                    controller: _targetEditCtrl,
                    autofocus: true,
                    textAlign: TextAlign.center,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    style: TextStyle(
                      fontFamily: 'Inter',
                      fontSize: 32,
                      fontWeight: FontWeight.w800,
                      color: c.ink,
                    ),
                    decoration: InputDecoration(
                      suffixText: _imperial ? 'lb' : 'kg',
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                    ),
                    onSubmitted: (val) {
                      final parsed = double.tryParse(
                        val.trim().replaceAll(',', '.'),
                      );
                      if (parsed != null && parsed.isFinite) {
                        final kg = _imperial ? parsed / 2.20462 : parsed;
                        _jumpRulerTo(kg);
                      }
                      setState(() => _editingTargetInline = false);
                    },
                  ),
                )
              : InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: () {
                    _targetEditCtrl.text = _imperial
                        ? (_targetWeight * 2.20462).toStringAsFixed(1)
                        : _targetWeight.toStringAsFixed(1);
                    setState(() => _editingTargetInline = true);
                  },
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 4,
                    ),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            displayValue,
                            style: TextStyle(
                              fontFamily: 'Inter',
                              fontSize: 38,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -1.2,
                              color: c.ink,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Icon(
                            Icons.edit_outlined,
                            size: 19,
                            color: c.inkFaint,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
        ),
        const SizedBox(height: 22),
        SizedBox(
          height: 86,
          child: LayoutBuilder(
            builder: (context, box) {
              final half = box.maxWidth / 2;
              final tickCount = (_maxWeightKg - _minWeightKg) * 10 + 1;
              return Stack(
                alignment: Alignment.center,
                children: [
                  NotificationListener<ScrollNotification>(
                    onNotification: (notif) {
                      if (notif is ScrollUpdateNotification &&
                          _rulerCtrl.hasClients) {
                        final next =
                            _minWeightKg +
                            (_rulerCtrl.offset / _rulerStepWidth);
                        final rounded = (next * 10).round() / 10.0;
                        final clamped = rounded.clamp(
                          _minWeightKg.toDouble(),
                          _maxWeightKg.toDouble(),
                        );
                        if ((clamped - _targetWeight).abs() >= 0.05) {
                          setState(() => _targetWeight = clamped);
                        }
                      }
                      return false;
                    },
                    child: ListView.builder(
                      controller: _rulerCtrl,
                      scrollDirection: Axis.horizontal,
                      physics: const ClampingScrollPhysics(),
                      padding: EdgeInsets.symmetric(horizontal: half),
                      itemCount: tickCount,
                      itemExtent: _rulerStepWidth,
                      itemBuilder: (_, idx) {
                        final isMajor = idx % 10 == 0;
                        final isMid = idx % 5 == 0;
                        return Align(
                          alignment: Alignment.center,
                          child: Container(
                            width: isMajor ? 2.2 : 1.2,
                            height: isMajor ? 46 : (isMid ? 30 : 18),
                            decoration: BoxDecoration(
                              color: isMajor
                                  ? c.ink
                                  : c.inkFaint.withValues(alpha: 0.45),
                              borderRadius: BorderRadius.circular(2),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  IgnorePointer(
                    child: Container(
                      width: 3,
                      height: 62,
                      decoration: BoxDecoration(
                        color: c.accent,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
        const SizedBox(height: 12),
        Center(
          child: Text(
            'Actual: $_weightKg kg',
            style: TextStyle(fontSize: 13, color: c.inkSoft),
          ),
        ),
      ],
    );
  }

  // Step 7 — Image #5-13: Weekly pace slider
  Widget _buildWeeklyPaceStep(HelpyTokens c) {
    final recommended = _weeklyRate >= 0.4 && _weeklyRate <= 0.75;
    final paceLabel = _imperial
        ? '${(_weeklyRate * 2.20462).toStringAsFixed(1)} lb'
        : '${_weeklyRate.toStringAsFixed(1)} kg';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _stepHeader(c, '¿Qué tan rápido quieres lograrlo?'),
        const SizedBox(height: 44),
        Center(
          child: Text(
            _isLoseGoal
                ? 'Ritmo semanal para bajar'
                : 'Ritmo semanal para subir',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: c.inkSoft,
            ),
          ),
        ),
        const SizedBox(height: 8),
        Center(
          child: Text(
            paceLabel,
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 38,
              fontWeight: FontWeight.w800,
              color: c.ink,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
        const SizedBox(height: 28),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Icon(Icons.directions_walk_rounded, size: 22, color: c.inkSoft),
            Icon(
              Icons.directions_run_rounded,
              size: 24,
              color: recommended ? c.carbs : c.inkSoft,
            ),
            Icon(Icons.bolt_rounded, size: 24, color: c.ink),
          ],
        ),
        SliderTheme(
          data: SliderTheme.of(context).copyWith(
            activeTrackColor: c.accent,
            inactiveTrackColor: c.border,
            thumbColor: c.accent,
            overlayColor: c.accent.withValues(alpha: 0.14),
          ),
          child: Slider(
            value: _weeklyRate,
            min: 0.1,
            max: 1.2,
            divisions: 11,
            onChanged: (v) {
              setState(() => _weeklyRate = (v * 10).round() / 10.0);
            },
          ),
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Flexible(
              child: Text(
                '0.1 kg',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 12, color: c.inkSoft),
              ),
            ),
            Flexible(
              child: Text(
                '0.6 kg',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 12, color: c.inkSoft),
              ),
            ),
            Flexible(
              child: Text(
                '1.2 kg',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 12, color: c.inkSoft),
              ),
            ),
          ],
        ),
        const SizedBox(height: 22),
        Center(
          child: PillBadge(
            label: recommended
                ? 'Recomendado'
                : (_weeklyRate < 0.4 ? 'Muy gradual' : 'Ritmo exigente'),
            background: recommended ? c.tint : c.warningFill,
            foreground: recommended ? c.ink : c.warning,
            borderColor: recommended
                ? c.border
                : c.warning.withValues(alpha: 0.35),
          ),
        ),
      ],
    );
  }

  // Step 8 — Image #5-14 & #15: Obstacles & motivation
  Widget _buildObstaclesStep(HelpyTokens c) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _stepHeader(
          c,
          '¿Qué te suele frenar?',
          'Elige una o más opciones para ayudarte mejor.',
        ),
        const SizedBox(height: 26),
        for (final item in _obstaclesList) ...[
          Builder(
            builder: (_) {
              final selected = _obstacles.contains(item.label);
              final fg = selected ? c.onAccent : c.ink;
              return TactileTap(
                child: Material(
                  color: selected ? c.accent : c.surface,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18),
                    side: BorderSide(color: selected ? c.accent : c.border),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: () {
                      HapticFeedback.selectionClick();
                      setState(() {
                        if (selected) {
                          _obstacles.remove(item.label);
                        } else {
                          _obstacles.add(item.label);
                        }
                      });
                    },
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 16,
                      ),
                      child: Row(
                        children: [
                          Icon(item.icon, size: 22, color: fg),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Text(
                              item.label,
                              style: TextStyle(
                                fontFamily: 'Inter',
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: fg,
                              ),
                            ),
                          ),
                          if (selected)
                            Icon(Icons.check_rounded, size: 20, color: fg),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 10),
        ],
        const SizedBox(height: 14),
        Text(
          '¿Qué más te gustaría lograr?',
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w800,
            color: c.ink,
          ),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final sg in _secondaryGoals)
              FilterChip(
                avatar: Icon(
                  sg.icon,
                  size: 16,
                  color: _selectedSecondaryGoals.contains(sg.label)
                      ? c.onAccent
                      : c.inkSoft,
                ),
                label: Text(sg.label),
                selected: _selectedSecondaryGoals.contains(sg.label),
                onSelected: (on) => setState(() {
                  if (on) {
                    _selectedSecondaryGoals.add(sg.label);
                  } else {
                    _selectedSecondaryGoals.remove(sg.label);
                  }
                }),
              ),
          ],
        ),
      ],
    );
  }

  // Step 9 — Image #5-16: Diet type & exclusions
  Widget _buildDietStep(HelpyTokens c) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _stepHeader(
          c,
          '¿Sigues alguna dieta específica?',
          'Ajustamos tus proporciones de proteína, carbos y grasas.',
        ),
        const SizedBox(height: 24),
        for (final opt in _dietOptions) ...[
          Builder(
            builder: (_) {
              final selected = _dietType == opt.type;
              final fg = selected ? c.onAccent : c.ink;
              return TactileTap(
                child: Material(
                  color: selected ? c.accent : c.surface,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18),
                    side: BorderSide(color: selected ? c.accent : c.border),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: () {
                      HapticFeedback.selectionClick();
                      setState(() {
                        _dietType = opt.type;
                        _planCustomized = false;
                      });
                    },
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 15,
                      ),
                      child: Row(
                        children: [
                          Icon(opt.icon, size: 21, color: fg),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Text(
                              opt.label,
                              style: TextStyle(
                                fontFamily: 'Inter',
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: fg,
                              ),
                            ),
                          ),
                          if (selected)
                            Icon(Icons.check_rounded, size: 20, color: fg),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 10),
        ],
        const SizedBox(height: 14),
        Text(
          'Alergias o exclusiones (opcional)',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w800,
            color: c.ink,
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final chip in _allergyChips)
              FilterChip(
                label: Text(chip),
                selected: _allergies.contains(chip),
                onSelected: (on) {
                  setState(() {
                    if (on) {
                      _allergies.add(chip);
                    } else {
                      _allergies.remove(chip);
                    }
                  });
                },
              ),
          ],
        ),
      ],
    );
  }

  // Step 10 — Image #6-19 & #20: Privacy + Health Connect pre-prompt
  Widget _buildHealthConnectStep(HelpyTokens c) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 16),
        Center(
          child: Container(
            width: 112,
            height: 112,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: c.surface,
              border: Border.all(
                color: _healthConnected ? c.success : c.border,
                width: _healthConnected ? 2 : 1,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.06),
                  blurRadius: 16,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: const Center(child: HealthConnectMark(size: 56)),
          ),
        ),
        const SizedBox(height: 28),
        Text(
          'Conecta con Health Connect',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontFamily: 'Inter',
            fontSize: 26,
            height: 1.15,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.8,
            color: c.ink,
          ),
        ),
        const SizedBox(height: 10),
        Text(
          'Sincroniza pasos, calorías activas e hidratación desde Honor Salud, Samsung Health, Garmin o Wear OS.',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 14.5, height: 1.45, color: c.inkSoft),
        ),
        const SizedBox(height: 24),
        AppCard(
          color: c.tint,
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Icon(Icons.lock_outline_rounded, size: 20, color: c.ink),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Tus datos se mantienen privados y cifrados. Puedes desconectarlo cuando quieras.',
                  style: TextStyle(fontSize: 12.5, color: c.inkSoft),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // Step 11 — Image #6-21 & #22: Burned calories & Rollover rules
  Widget _buildRulesStep(HelpyTokens c) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _stepHeader(
          c,
          'Reglas de tu presupuesto',
          'Personaliza cómo se actualiza tu meta cada día.',
        ),
        const SizedBox(height: 24),
        AppCard(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: c.tint,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      Icons.directions_run_rounded,
                      color: c.ink,
                      size: 21,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Sumar calorías quemadas',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: c.ink,
                          ),
                        ),
                        Text(
                          'Añade la energía de tus entrenos a tu meta del día.',
                          style: TextStyle(fontSize: 12.5, color: c.inkSoft),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: _BinaryChoicePill(
                      label: 'No',
                      selected: !_includeBurned,
                      c: c,
                      onTap: () => setState(() => _includeBurned = false),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _BinaryChoicePill(
                      label: 'Sí',
                      selected: _includeBurned,
                      c: c,
                      onTap: () => setState(() => _includeBurned = true),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        AppCard(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: c.tint,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      Icons.swap_horiz_rounded,
                      color: c.ink,
                      size: 21,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Acumular calorías (Rollover)',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: c.ink,
                          ),
                        ),
                        Text(
                          'Pasa hasta 200 kcal libres de ayer al día de hoy.',
                          style: TextStyle(fontSize: 12.5, color: c.inkSoft),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: c.tint,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: c.border),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Ayer',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: c.inkSoft,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '1850 / 2000',
                            style: TextStyle(
                              fontSize: 13,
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
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    child: Icon(
                      Icons.arrow_forward_rounded,
                      size: 16,
                      color: c.inkSoft,
                    ),
                  ),
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: c.tint,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: c.border),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Hoy',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: c.inkSoft,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '2000 + 150',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                              color: c.fat,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: _BinaryChoicePill(
                      label: 'No',
                      selected: !_calorieRollover,
                      c: c,
                      onTap: () => setState(() => _calorieRollover = false),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _BinaryChoicePill(
                      label: 'Sí',
                      selected: _calorieRollover,
                      c: c,
                      onTap: () => setState(() => _calorieRollover = true),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  // Image #7-27: 0% → 100% setup loader
  Widget _buildProcessing(HelpyTokens c, TextTheme text) {
    final msgIdx = ((_processingPct / 100) * _processingMessages.length)
        .floor()
        .clamp(0, _processingMessages.length - 1);
    final checkedCount = ((_processingPct / 100) * _processingItems.length)
        .floor();
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(child: const LogoMark(size: 52)),
            const SizedBox(height: 18),
            Text(
              '$_processingPct%',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 48,
                height: 1.05,
                fontWeight: FontWeight.w800,
                letterSpacing: -1.5,
                color: c.ink,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Personalizando tu plan Helpy',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 22,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.5,
                color: c.ink,
              ),
            ),
            const SizedBox(height: 22),
            ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: LinearProgressIndicator(
                value: _processingPct / 100,
                minHeight: 8,
                backgroundColor: c.border,
                color: c.accent,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              _processingMessages[msgIdx],
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13.5, color: c.inkSoft),
            ),
            const SizedBox(height: 26),
            AppCard(
              color: c.surface,
              borderRadius: 22,
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Recomendación diaria para',
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w800,
                      color: c.ink,
                    ),
                  ),
                  const SizedBox(height: 12),
                  for (var i = 0; i < _processingItems.length; i++) ...[
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 5),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              '• ${_processingItems[i]}',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: c.ink,
                              ),
                            ),
                          ),
                          AnimatedSwitcher(
                            duration: const Duration(milliseconds: 180),
                            child: i < checkedCount
                                ? Icon(
                                    Icons.check_circle_rounded,
                                    key: const ValueKey('done'),
                                    size: 20,
                                    color: c.accent,
                                  )
                                : SizedBox(
                                    key: const ValueKey('wait'),
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: c.border,
                                    ),
                                  ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Final plan reveal with Current vs Goal comparison + 2x2 rings + Helpy strategy
  Widget _buildResults(HelpyTokens c, TextTheme text) {
    final totalMacroKcal = (_planProtein * 4 + _planCarbs * 4 + _planFat * 9)
        .clamp(1, 10000);
    final tdee = _previewProfile.tdee.round();
    final diff = _planCalories - tdee;
    final maxBar = math.max(tdee, _planCalories).clamp(1, 10000);
    final insight = _planInsight;

    return ListView(
      controller: _scrollCtrl,
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 28),
      children: [
        Center(
          child: Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(color: c.accent, shape: BoxShape.circle),
            child: Icon(Icons.check_rounded, color: c.onAccent, size: 24),
          ),
        ),
        const SizedBox(height: 14),
        Text(
          '¡Tu plan personalizado\nestá listo!',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontFamily: 'Inter',
            fontSize: 25,
            height: 1.15,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.7,
            color: c.ink,
          ),
        ),
        const SizedBox(height: 12),
        Center(
          child: PillBadge(
            label: _formatGoalDate(),
            background: c.surface,
            foreground: c.ink,
            borderColor: c.border,
          ),
        ),
        const SizedBox(height: 18),
        // Current (maintenance) vs Target calories comparison
        AppCard(
          color: c.surface,
          borderRadius: 22,
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Calorías actuales vs meta',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: c.ink,
                      ),
                    ),
                  ),
                  PillBadge(
                    label: diff.abs() < 40
                        ? 'Equilibrio'
                        : '${diff > 0 ? '+' : '−'}${diff.abs()} kcal/día',
                    background: diff < -40
                        ? c.protein.withValues(alpha: 0.14)
                        : (diff > 40 ? c.fat.withValues(alpha: 0.16) : c.tint),
                    foreground: diff < -40
                        ? c.protein
                        : (diff > 40 ? c.fat : c.ink),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  SizedBox(
                    width: 84,
                    child: Text(
                      'Actuales',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: c.inkSoft,
                      ),
                    ),
                  ),
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(999),
                      child: LinearProgressIndicator(
                        value: (tdee / maxBar).clamp(0.1, 1.0),
                        minHeight: 8,
                        backgroundColor: c.tint,
                        color: c.inkFaint,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    '$tdee kcal',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: c.inkSoft,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  SizedBox(
                    width: 84,
                    child: Text(
                      'Objetivo',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: c.ink,
                      ),
                    ),
                  ),
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(999),
                      child: LinearProgressIndicator(
                        value: (_planCalories / maxBar).clamp(0.1, 1.0),
                        minHeight: 10,
                        backgroundColor: c.tint,
                        color: c.accent,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    '$_planCalories kcal',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: c.ink,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
              if (insight != null && insight.rhythmNote.isNotEmpty) ...[
                const SizedBox(height: 12),
                Text(
                  insight.rhythmNote,
                  style: TextStyle(
                    fontSize: 12.5,
                    height: 1.38,
                    color: c.inkSoft,
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 14),
        AppCard(
          color: c.surface,
          borderRadius: 24,
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Recomendación diaria',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: c.ink,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                'Toca cualquier tarjeta para ajustarla.',
                style: TextStyle(fontSize: 12.5, color: c.inkSoft),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: _PlanRingTile(
                      label: 'Calorías',
                      valueText: '$_planCalories',
                      progress: (_planCalories / maxBar).clamp(0.15, 1.0),
                      color: c.ink,
                      icon: MacroFlameIcon(size: 16, color: c.ink),
                      onTap: () => _openMacroEditorDialog(
                        title: 'calorías',
                        unit: 'kcal',
                        initialValue: _planCalories,
                        min: 1200,
                        max: 5500,
                        onSaved: (v) => _planCalories = v,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _PlanRingTile(
                      label: 'Carbos',
                      valueText: '${_planCarbs}g',
                      progress: ((_planCarbs * 4) / totalMacroKcal).clamp(
                        0.08,
                        1.0,
                      ),
                      color: c.carbs,
                      icon: MacroWheatIcon(size: 16, color: c.carbs),
                      onTap: () => _openMacroEditorDialog(
                        title: 'carbohidratos',
                        unit: 'g',
                        initialValue: _planCarbs,
                        min: 20,
                        max: 650,
                        onSaved: (v) => _planCarbs = v,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: _PlanRingTile(
                      label: 'Proteína',
                      valueText: '${_planProtein}g',
                      progress: ((_planProtein * 4) / totalMacroKcal).clamp(
                        0.08,
                        1.0,
                      ),
                      color: c.protein,
                      icon: MacroDrumstickIcon(size: 16, color: c.protein),
                      onTap: () => _openMacroEditorDialog(
                        title: 'proteína',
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
                    child: _PlanRingTile(
                      label: 'Grasas',
                      valueText: '${_planFat}g',
                      progress: ((_planFat * 9) / totalMacroKcal).clamp(
                        0.08,
                        1.0,
                      ),
                      color: c.fat,
                      icon: MacroAvocadoIcon(size: 16, color: c.fat),
                      onTap: () => _openMacroEditorDialog(
                        title: 'grasas',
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
            ],
          ),
        ),
        if (insight != null) ...[
          const SizedBox(height: 14),
          AppCard(
            color: c.surface,
            borderRadius: 22,
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    const LogoMark(size: 22),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Estrategia de Helpy',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: c.ink,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  insight.summary,
                  style: TextStyle(
                    fontSize: 13.5,
                    height: 1.42,
                    color: c.inkSoft,
                  ),
                ),
                if (insight.keyTips.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  for (final tip in insight.keyTips)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 7),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Padding(
                            padding: const EdgeInsets.only(top: 5),
                            child: Container(
                              width: 5.5,
                              height: 5.5,
                              decoration: BoxDecoration(
                                color: c.accent,
                                shape: BoxShape.circle,
                              ),
                            ),
                          ),
                          const SizedBox(width: 9),
                          Expanded(
                            child: Text(
                              tip,
                              style: TextStyle(
                                fontSize: 12.8,
                                height: 1.38,
                                color: c.ink,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ],
            ),
          ),
        ],
        const SizedBox(height: 22),
        ActionPillButton(
          label: widget.editing ? 'Guardar cambios' : 'Comenzar mi plan',
          icon: Icons.arrow_forward_rounded,
          busy: _busy,
          onPressed: _busy ? null : _submitFinalPlan,
        ),
      ],
    );
  }
}

class _CenteredChoiceCard extends StatelessWidget {
  const _CenteredChoiceCard({
    required this.label,
    required this.selected,
    required this.c,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final HelpyTokens c;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return TactileTap(
      child: Material(
        color: selected ? c.accent : c.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(
            color: selected ? c.accent : c.border,
            width: selected ? 1.5 : 1,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 20),
            child: Text(
              label,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'Inter',
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: selected ? c.onAccent : c.ink,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _BinaryChoicePill extends StatelessWidget {
  const _BinaryChoicePill({
    required this.label,
    required this.selected,
    required this.c,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final HelpyTokens c;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? c.accent : c.tint,
      shape: const StadiumBorder(),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: selected ? c.onAccent : c.ink,
            ),
          ),
        ),
      ),
    );
  }
}

class _DotsCluster extends StatelessWidget {
  const _DotsCluster({required this.count, required this.color});
  final int count;
  final Color color;

  @override
  Widget build(BuildContext context) {
    if (count == 1) {
      return Container(
        width: 9,
        height: 9,
        decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      );
    }
    if (count == 2) {
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [_dot(7), const SizedBox(width: 4), _dot(7)],
      );
    }
    if (count == 4) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [_dot(6), const SizedBox(width: 4), _dot(6)],
          ),
          const SizedBox(height: 4),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [_dot(6), const SizedBox(width: 4), _dot(6)],
          ),
        ],
      );
    }
    if (count == 3) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _dot(),
          const SizedBox(height: 3),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [_dot(), const SizedBox(width: 4), _dot()],
          ),
        ],
      );
    }
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var r = 0; r < 3; r++) ...[
          if (r > 0) const SizedBox(height: 3),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [_dot(4.5), const SizedBox(width: 4), _dot(4.5)],
          ),
        ],
      ],
    );
  }

  Widget _dot([double size = 6]) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(color: color, shape: BoxShape.circle),
  );
}

class _PlanRingTile extends StatelessWidget {
  const _PlanRingTile({
    required this.label,
    required this.valueText,
    required this.progress,
    required this.color,
    required this.icon,
    required this.onTap,
  });

  final String label;
  final String valueText;
  final double progress;
  final Color color;
  final Widget icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = HelpyTokens.of(context);
    return Material(
      color: c.tint.withValues(alpha: 0.65),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: c.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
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
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: c.ink,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              SizedBox(
                height: 76,
                child: Stack(
                  children: [
                    Center(
                      child: CircularProgressRing(
                        progress: progress,
                        size: 72,
                        strokeWidth: 6.0,
                        color: color,
                        trackColor: c.border,
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Padding(
                            padding: const EdgeInsets.all(10),
                            child: Text(
                              valueText,
                              style: TextStyle(
                                fontFamily: 'Inter',
                                fontSize: 14.5,
                                fontWeight: FontWeight.w800,
                                color: c.ink,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      right: 2,
                      bottom: 2,
                      child: Container(
                        width: 20,
                        height: 20,
                        decoration: BoxDecoration(
                          color: c.surface,
                          shape: BoxShape.circle,
                          border: Border.all(color: c.border),
                        ),
                        child: Icon(
                          Icons.edit_outlined,
                          size: 11,
                          color: c.inkSoft,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
