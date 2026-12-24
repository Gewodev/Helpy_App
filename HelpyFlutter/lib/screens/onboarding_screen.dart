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
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  static const _stepCount = 11;

  static const _dietOptions = [
    (type: DietType.variada, label: 'De todo', icon: Icons.restaurant_rounded),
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
    'Tu gasto diario',
    'Tu meta de calorías',
    'Proteína, carbos y grasas',
    'Consejos para tu ritmo',
  ];

  final _scrollCtrl = ScrollController();
  late final ScrollController _rulerCtrl;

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
  static const _rulerTick = 8.0; // un trazo cada 0,1 kg
  static const _rulerKilogram = _rulerTick * 10;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    final birthDate = DateTime(now.year - 24, 6, 15);
    _targetWeight = (_weightKg - 5).toDouble();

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
      initialScrollOffset: (_targetWeight - _minWeightKg) * _rulerKilogram,
    );
  }

  @override
  void dispose() {
    _scrollCtrl.dispose();
    _rulerCtrl.dispose();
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
      showHeightTracking: effectiveSex == 'F'
          ? _calculatedAge <= 18
          : _calculatedAge <= 21,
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
      return 'Hecho para sostener tu ritmo de cada día.';
    }
    final targetDate = DateTime.now().add(Duration(days: weeks * 7));
    final month = kSpanishMonths[targetDate.month - 1];
    return 'Llegarás a ${_weightLabel(_targetWeight)} hacia el ${targetDate.day} de $month.';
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
        showToast(context, 'Puedes conectarlo más tarde desde Perfil.');
      }
    } catch (_) {
      if (mounted) {
        showToast(context, 'Puedes conectarlo más tarde desde Perfil.');
      }
    }
  }

  String _weightLabel(double kg) => _imperial
      ? '${(kg * 2.20462).toStringAsFixed(1).replaceAll('.', ',')} lb'
      : '${kg.toStringAsFixed(1).replaceAll('.', ',')} kg';

  void _jumpRulerTo(double kg) {
    final clamped = kg.clamp(_minWeightKg.toDouble(), _maxWeightKg.toDouble());
    setState(() => _targetWeight = clamped);
    if (_rulerCtrl.hasClients) {
      _rulerCtrl.animateTo(
        (clamped - _minWeightKg) * _rulerKilogram,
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
      });
      if (_step == 5) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && _rulerCtrl.hasClients) {
            _rulerCtrl.jumpTo((_targetWeight - _minWeightKg) * _rulerKilogram);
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
      });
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
      await Future<void>.delayed(const Duration(milliseconds: 320));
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

  Future<void> _editPlanValue({
    required String title,
    required String unit,
    required int value,
    required int min,
    required int max,
    int step = 1,
    required ValueChanged<int> onSaved,
  }) async {
    final next = await showHelpyNumberPicker(
      context,
      title: title,
      value: value.toDouble(),
      min: min,
      max: max,
      step: step,
      unit: unit,
    );
    if (next == null || !mounted) return;
    setState(() {
      onSaved(next.round());
      _planCustomized = true;
    });
  }

  Future<void> _typeTargetWeight() async {
    final next = await showHelpyNumberPicker(
      context,
      title: 'Peso deseado',
      value: _targetWeight,
      min: _minWeightKg,
      max: _maxWeightKg,
      decimal: true,
      unit: 'kg',
      confirmLabel: 'Usar este peso',
    );
    if (next != null && mounted) _jumpRulerTo(next);
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: _phase == _OnboardingPhase.wizard && _step == 0,
    onPopInvokedWithResult: (didPop, _) {
      if (!didPop && !_busy && _phase != _OnboardingPhase.processing) _back();
    },
    child: Scaffold(
      body: SafeArea(
        child: ResponsiveBody(
          child: switch (_phase) {
            _OnboardingPhase.processing => _buildProcessing(),
            _OnboardingPhase.results => Column(
              children: [
                _header(title: 'Tu plan'),
                Expanded(
                  child: RevealGroup(
                    key: const ValueKey('plan'),
                    child: _buildResults(),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 14),
                  child: ActionPillButton(
                    label: 'Comenzar mi plan',
                    busy: _busy,
                    onPressed: _busy ? null : _submitFinalPlan,
                  ),
                ),
              ],
            ),
            _OnboardingPhase.wizard => Column(
              children: [
                _header(progress: (_step + 1) / _stepCount),
                Expanded(
                  child: SingleChildScrollView(
                    controller: _scrollCtrl,
                    padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
                    // Cada paso entra con su propia animación.
                    child: RevealGroup(
                      key: ValueKey(_step),
                      child: _buildStepContent(),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 14),
                  child: _buildBottomActions(),
                ),
              ],
            ),
          },
        ),
      ),
    ),
  );

  Widget _header({double? progress, String? title}) {
    final c = HelpyTokens.of(context);
    final showBack = _step > 0 || _phase == _OnboardingPhase.results;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: SizedBox(
        height: HelpyTopBar.height,
        child: Row(
          children: [
            SizedBox.square(
              dimension: 38,
              child: showBack
                  ? CircleIconButton(
                      icon: CupertinoIcons.chevron_back,
                      tooltip: 'Atrás',
                      onPressed: _busy ? null : _back,
                    )
                  : null,
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 22),
                child: progress == null
                    ? Text(
                        title ?? '',
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.titleMedium,
                      )
                    : Semantics(
                        label: 'Paso ${_step + 1} de $_stepCount',
                        child: TweenAnimationBuilder<double>(
                          tween: Tween(end: progress),
                          duration: HelpyMotion.of(
                            context,
                            const Duration(milliseconds: 420),
                          ),
                          curve: HelpyMotion.easeOut,
                          builder: (_, value, _) => LinearProgressIndicator(
                            value: value,
                            minHeight: 6,
                            borderRadius: BorderRadius.circular(3),
                            backgroundColor: c.border,
                            color: c.accent,
                          ),
                        ),
                      ),
              ),
            ),
            const SizedBox(width: 38),
          ],
        ),
      ),
    );
  }

  Widget _buildBottomActions() {
    final c = HelpyTokens.of(context);
    if (_step == 9) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ActionPillButton(
            label: _healthConnected ? 'Continuar' : 'Conectar',
            onPressed: _busy
                ? null
                : () async {
                    if (!_healthConnected) await _connectHealth();
                    if (mounted) await _next();
                  },
          ),
          if (!_healthConnected)
            TextButton(
              onPressed: _busy ? null : _next,
              style: TextButton.styleFrom(
                foregroundColor: c.inkSoft,
                minimumSize: const Size.fromHeight(46),
              ),
              child: const Text('Ahora no'),
            ),
        ],
      );
    }
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_stepError case final error?)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Text(
              error,
              textAlign: TextAlign.center,
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(color: c.danger),
            ),
          ),
        ActionPillButton(
          label: _step == _stepCount - 1 ? 'Crear mi plan' : 'Continuar',
          busy: _busy,
          onPressed: _busy || (_step == 0 && _sex == null) ? null : _next,
        ),
      ],
    );
  }

  Widget _buildStepContent() => switch (_step) {
    0 => _buildGenderStep(),
    1 => _buildWorkoutsStep(),
    2 => _buildHeightWeightStep(),
    3 => _buildBirthDateStep(),
    4 => _buildGoalStep(),
    5 => _buildDesiredWeightStep(),
    6 => _buildWeeklyPaceStep(),
    7 => _buildObstaclesStep(),
    8 => _buildDietStep(),
    9 => _buildHealthConnectStep(),
    _ => _buildRulesStep(),
  };

  /// Título, explicación y contenido de un paso, con entrada escalonada.
  Widget _page(String title, String? subtitle, List<Widget> children) {
    final c = HelpyTokens.of(context);
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: LetterReveal(title, style: text.headlineLarge),
        ),
        if (subtitle != null) ...[
          const SizedBox(height: 6),
          Reveal(
            order: 1,
            child: Text(
              subtitle,
              style: text.bodyLarge?.copyWith(color: c.inkSoft),
            ),
          ),
        ],
        const SizedBox(height: 28),
        for (final (i, child) in children.indexed)
          Reveal(order: i + 2, child: child),
      ],
    );
  }

  Widget _buildGenderStep() => _page(
    '¿Cuál es tu sexo biológico?',
    'Cambia el cálculo de tu gasto diario y tu mapa muscular.',
    [
      for (final item in const [
        (key: 'M', label: 'Masculino', icon: Icons.male_rounded),
        (key: 'F', label: 'Femenino', icon: Icons.female_rounded),
        (key: 'O', label: 'Otro', icon: CupertinoIcons.person),
      ])
        _ChoiceCard(
          icon: item.icon,
          title: item.label,
          subtitle: item.key == 'O' && _sex == 'O'
              ? 'Usaremos el cálculo masculino. Puedes cambiarlo en Perfil.'
              : null,
          selected: _sex == item.key,
          onTap: () => setState(() {
            _sex = item.key;
            _stepError = null;
          }),
        ),
    ],
  );

  Widget _buildWorkoutsStep() => _page(
    '¿Cuánto te mueves?',
    'Así calculamos tu gasto y tu meta de pasos.',
    [
      for (final (i, band) in const [
        (title: 'Poco', detail: 'Ningún entreno o uno por semana'),
        (title: 'Algo', detail: '2 o 3 entrenos por semana'),
        (title: 'Bastante', detail: '4 o 5 entrenos por semana'),
        (title: 'Mucho', detail: '6 o más entrenos por semana'),
      ].indexed)
        _ChoiceCard(
          leading: _LevelBars(level: i),
          title: band.title,
          subtitle: band.detail,
          selected: _workoutBand == i,
          onTap: () => setState(() => _workoutBand = i),
        ),
    ],
  );

  Widget _buildHeightWeightStep() {
    final inches = (_heightCm / 2.54).round();
    final feet = inches ~/ 12;
    final rest = inches % 12;
    void setInches(int total) =>
        setState(() => _heightCm = (total * 2.54).round().clamp(120, 225));

    return _page('Tu estatura y tu peso', 'Desliza las ruedas.', [
      HelpySegmented<bool>(
        options: const {false: 'Métrico', true: 'Imperial'},
        value: _imperial,
        onChanged: (value) {
          setState(() => _imperial = value);
          // Las ruedas de la otra unidad siguen el valor ya elegido.
          final total = (_heightCm / 2.54).round().clamp(48, 88);
          final pounds = (_weightKg * 2.20462).round().clamp(77, 440);
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (!mounted) return;
            for (final (wheel, item) in [
              (_heightCmCtrl, _heightCm - 120),
              (_weightKgCtrl, _weightKg - _minWeightKg),
              (_heightFtCtrl, total ~/ 12 - 4),
              (_heightInCtrl, total % 12),
              (_weightLbCtrl, pounds - 77),
            ]) {
              if (wheel.hasClients) wheel.jumpToItem(item);
            }
          });
        },
      ),
      const SizedBox(height: 20),
      _WheelCard(
        labels: _imperial
            ? const ['Pies', 'Pulgadas', 'Peso']
            : const ['Estatura', 'Peso'],
        wheels: _imperial
            ? [
                _Wheel(
                  key: const ValueKey('ft'),
                  controller: _heightFtCtrl,
                  count: 4,
                  label: (i) => '${4 + i} ft',
                  onChanged: (i) => setInches((4 + i) * 12 + rest),
                ),
                _Wheel(
                  key: const ValueKey('in'),
                  controller: _heightInCtrl,
                  count: 12,
                  label: (i) => '$i in',
                  onChanged: (i) => setInches(feet * 12 + i),
                ),
                _Wheel(
                  key: const ValueKey('lb'),
                  controller: _weightLbCtrl,
                  count: 440 - 77 + 1,
                  label: (i) => '${77 + i} lb',
                  onChanged: (i) => setState(
                    () => _weightKg = ((77 + i) / 2.20462).round().clamp(
                      _minWeightKg,
                      _maxWeightKg,
                    ),
                  ),
                ),
              ]
            : [
                _Wheel(
                  key: const ValueKey('cm'),
                  controller: _heightCmCtrl,
                  count: 225 - 120 + 1,
                  label: (i) => '${120 + i} cm',
                  onChanged: (i) => setState(() => _heightCm = 120 + i),
                ),
                _Wheel(
                  key: const ValueKey('kg'),
                  controller: _weightKgCtrl,
                  count: _maxWeightKg - _minWeightKg + 1,
                  label: (i) => '${_minWeightKg + i} kg',
                  onChanged: (i) =>
                      setState(() => _weightKg = _minWeightKg + i),
                ),
              ],
      ),
    ]);
  }

  Widget _buildBirthDateStep() {
    final text = Theme.of(context).textTheme;
    final minYear = DateTime.now().year - 90;
    final maxYear = DateTime.now().year - 13;
    final days = _daysInMonth(_birthYear, _birthMonth);
    void fitDay() {
      final last = _daysInMonth(_birthYear, _birthMonth);
      if (_birthDay > last) _birthDay = last;
    }

    return _page('¿Cuándo naciste?', 'Tu plan se ajusta en cada cumpleaños.', [
      _WheelCard(
        labels: const ['Día', 'Mes', 'Año'],
        flex: const [2, 4, 3],
        wheels: [
          _Wheel(
            controller: _dayCtrl,
            count: days,
            label: (i) => '${i + 1}',
            onChanged: (i) =>
                setState(() => _birthDay = (i + 1).clamp(1, days)),
          ),
          _Wheel(
            controller: _monthCtrl,
            count: 12,
            label: (i) => kSpanishMonths[i],
            onChanged: (i) => setState(() {
              _birthMonth = i + 1;
              fitDay();
            }),
          ),
          _Wheel(
            controller: _yearCtrl,
            count: maxYear - minYear + 1,
            label: (i) => '${minYear + i}',
            onChanged: (i) => setState(() {
              _birthYear = minYear + i;
              fitDay();
            }),
          ),
        ],
      ),
      const SizedBox(height: 18),
      Text(
        '$_calculatedAge años',
        textAlign: TextAlign.center,
        style: text.headlineSmall,
      ),
      if (_isTeen) ...[
        const SizedBox(height: 4),
        Text(
          'Tu plan cuidará tu crecimiento, sin déficits.',
          textAlign: TextAlign.center,
          style: text.bodyMedium,
        ),
      ],
    ]);
  }

  Widget _buildGoalStep() {
    final goals = _isTeen
        ? const [
            (
              key: UserProfile.teenGoal,
              label: 'Crecer con energía y fuerza',
              icon: Icons.wb_sunny_rounded,
            ),
            (
              key: 'Mantener Peso',
              label: 'Mantenerme activo',
              icon: Icons.directions_walk_rounded,
            ),
            (
              key: 'Aumentar Masa Muscular',
              label: 'Ganar músculo sano',
              icon: Icons.fitness_center_rounded,
            ),
            (
              key: 'Rendimiento y fuerza',
              label: 'Rendimiento deportivo',
              icon: Icons.bolt_rounded,
            ),
          ]
        : const [
            (
              key: 'Bajar Grasa',
              label: 'Bajar grasa corporal',
              icon: Icons.trending_down_rounded,
            ),
            (
              key: 'Aumentar Masa Muscular',
              label: 'Ganar masa muscular',
              icon: Icons.fitness_center_rounded,
            ),
            (
              key: 'Recomposición corporal',
              label: 'Recomposición corporal',
              icon: Icons.sync_rounded,
            ),
            (
              key: 'Mantener Peso',
              label: 'Mantener peso y energía',
              icon: Icons.balance_rounded,
            ),
            (
              key: 'Rendimiento y fuerza',
              label: 'Rendimiento y fuerza',
              icon: Icons.bolt_rounded,
            ),
          ];
    return _page(
      '¿Qué quieres lograr?',
      'Tu objetivo define tus calorías y macros.',
      [
        for (final goal in goals)
          _ChoiceCard(
            icon: goal.icon,
            title: goal.label,
            selected: _goal == goal.key,
            onTap: () => setState(() => _goal = goal.key),
          ),
      ],
    );
  }

  Widget _buildDesiredWeightStep() {
    final c = HelpyTokens.of(context);
    final text = Theme.of(context).textTheme;
    final delta = _targetWeight - _weightKg;
    return _page(
      '¿A qué peso quieres llegar?',
      'Desliza la regla o toca el número.',
      [
        const SizedBox(height: 16),
        Center(
          child: Tooltip(
            message: 'Elegir el peso exacto',
            child: InkWell(
              borderRadius: BorderRadius.circular(AppRadius.md),
              onTap: _typeTargetWeight,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    _weightLabel(_targetWeight),
                    style: text.displayMedium?.copyWith(
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          delta.abs() < 0.05
              ? 'Es tu peso actual'
              : '${_weightLabel(delta.abs())} ${delta < 0 ? 'menos' : 'más'} que hoy',
          textAlign: TextAlign.center,
          style: text.bodyMedium,
        ),
        const SizedBox(height: 26),
        SizedBox(
          height: 92,
          child: LayoutBuilder(
            builder: (context, box) => Stack(
              alignment: Alignment.topCenter,
              children: [
                NotificationListener<ScrollNotification>(
                  onNotification: (n) {
                    if (n is! ScrollUpdateNotification ||
                        !_rulerCtrl.hasClients) {
                      return false;
                    }
                    final next =
                        ((_minWeightKg + _rulerCtrl.offset / _rulerKilogram) *
                                10)
                            .round() /
                        10;
                    final clamped = next.clamp(
                      _minWeightKg.toDouble(),
                      _maxWeightKg.toDouble(),
                    );
                    if ((clamped - _targetWeight).abs() >= 0.05) {
                      if (clamped.floor() != _targetWeight.floor()) {
                        HapticFeedback.selectionClick();
                      }
                      setState(() => _targetWeight = clamped);
                    }
                    return false;
                  },
                  child: ListView.builder(
                    controller: _rulerCtrl,
                    scrollDirection: Axis.horizontal,
                    physics: const ClampingScrollPhysics(),
                    clipBehavior: Clip.none,
                    // Medio paso menos: la marca central apunta al trazo.
                    padding: EdgeInsets.symmetric(
                      horizontal: (box.maxWidth - _rulerTick) / 2,
                    ),
                    itemCount: (_maxWeightKg - _minWeightKg) * 10 + 1,
                    itemExtent: _rulerTick,
                    itemBuilder: (_, i) =>
                        _RulerTick(index: i, kilograms: _minWeightKg + i ~/ 10),
                  ),
                ),
                IgnorePointer(
                  child: Container(
                    width: 4,
                    height: 58,
                    decoration: BoxDecoration(
                      color: c.accent,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildWeeklyPaceStep() {
    final text = Theme.of(context).textTheme;
    final c = HelpyTokens.of(context);
    final advice = _weeklyRate < 0.4
        ? 'Suave y fácil de sostener'
        : _weeklyRate <= 0.75
        ? 'Ritmo recomendado'
        : 'Exigente: cuesta más sostenerlo';
    return _page('¿A qué ritmo?', 'Un ritmo suave se sostiene mejor.', [
      const SizedBox(height: 16),
      FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          _weightLabel(_weeklyRate),
          style: text.displayMedium?.copyWith(
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ),
      Text(
        'por semana',
        textAlign: TextAlign.center,
        style: text.bodyLarge?.copyWith(color: c.inkSoft),
      ),
      const SizedBox(height: 24),
      Slider(
        value: _weeklyRate,
        min: 0.1,
        max: 1.2,
        divisions: 11,
        semanticFormatterCallback: (v) => '${_weightLabel(v)} por semana',
        onChanged: (v) {
          final next = (v * 10).round() / 10;
          if (next == _weeklyRate) return;
          HapticFeedback.selectionClick();
          setState(() => _weeklyRate = next);
        },
      ),
      const SizedBox(height: 22),
      AppCard(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              advice,
              style: text.titleMedium?.copyWith(
                color: _weeklyRate > 0.75 ? c.warning : c.ink,
              ),
            ),
            const SizedBox(height: 2),
            Text(_formatGoalDate(), style: text.bodyMedium),
          ],
        ),
      ),
    ]);
  }

  Widget _buildObstaclesStep() => _page(
    '¿Qué te suele frenar?',
    'Elige las que quieras y adaptamos tus consejos.',
    [
      for (final item in _obstaclesList)
        _ChoiceCard(
          icon: item.icon,
          title: item.label,
          multiple: true,
          selected: _obstacles.contains(item.label),
          onTap: () => setState(
            () => _obstacles.contains(item.label)
                ? _obstacles.remove(item.label)
                : _obstacles.add(item.label),
          ),
        ),
      const SizedBox(height: 18),
      const SectionHeader('¿Qué más te gustaría?'),
      const SizedBox(height: 12),
      _chips([
        for (final goal in _secondaryGoals) goal.label,
      ], _selectedSecondaryGoals),
    ],
  );

  Widget _buildDietStep() =>
      _page('¿Cómo comes?', 'Así repartimos tu proteína, carbos y grasas.', [
        for (final option in _dietOptions)
          _ChoiceCard(
            icon: option.icon,
            title: option.label,
            selected: _dietType == option.type,
            onTap: () => setState(() {
              _dietType = option.type;
              _planCustomized = false;
            }),
          ),
        const SizedBox(height: 18),
        const SectionHeader('Alergias o alimentos que evitas'),
        const SizedBox(height: 12),
        _chips(_allergyChips, _allergies),
      ]);

  Widget _chips(List<String> labels, Set<String> chosen) => Wrap(
    spacing: 8,
    runSpacing: 8,
    children: [
      for (final label in labels)
        FilterChip(
          label: Text(label),
          selected: chosen.contains(label),
          onSelected: (on) {
            HapticFeedback.selectionClick();
            setState(() => on ? chosen.add(label) : chosen.remove(label));
          },
        ),
    ],
  );

  Widget _buildHealthConnectStep() {
    final c = HelpyTokens.of(context);
    final text = Theme.of(context).textTheme;
    final isIos = Theme.of(context).platform == TargetPlatform.iOS;
    final name = isIos ? 'Apple Salud' : 'Health Connect';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 20),
        Reveal(
          order: 0,
          child: Center(child: HealthSourceMark(size: 104, isIos: isIos)),
        ),
        const SizedBox(height: 24),
        LetterReveal(
          _healthConnected ? '$name está conectado' : 'Conecta $name',
          key: ValueKey(_healthConnected),
          textAlign: TextAlign.center,
          style: text.headlineLarge,
        ),
        const SizedBox(height: 8),
        Reveal(
          order: 2,
          child: Text(
            'Helpy leerá tu actividad del teléfono o del reloj para que no tengas que escribirla.',
            textAlign: TextAlign.center,
            style: text.bodyLarge?.copyWith(color: c.inkSoft),
          ),
        ),
        const SizedBox(height: 26),
        Reveal(
          order: 3,
          child: GroupedSurface(
            dividerIndent: 60,
            children: [
              for (final item in [
                (Icons.directions_walk_rounded, c.steps, 'Pasos'),
                (
                  Icons.local_fire_department_rounded,
                  c.carbs,
                  'Calorías activas',
                ),
                (CupertinoIcons.drop_fill, c.water, 'Agua'),
              ])
                HelpyRow(
                  leading: SizedBox(
                    width: 30,
                    child: Icon(item.$1, size: 25, color: item.$2),
                  ),
                  title: item.$3,
                  trailing: _healthConnected
                      ? Icon(
                          CupertinoIcons.checkmark_circle_fill,
                          size: 21,
                          color: c.steps,
                        )
                      : null,
                ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Reveal(
          order: 4,
          child: Text(
            'Puedes desconectarlo cuando quieras desde Perfil.',
            textAlign: TextAlign.center,
            style: text.bodySmall,
          ),
        ),
      ],
    );
  }

  Widget _buildRulesStep() => _page(
    'Tu meta de cada día',
    'Decide si se mueve con lo que haces. Puedes cambiarlo después.',
    [
      GroupedSurface(
        children: [
          HelpySwitchRow(
            title: 'Sumar calorías quemadas',
            subtitle: 'Si te mueves más, tu meta del día sube',
            value: _includeBurned,
            onChanged: (v) => setState(() => _includeBurned = v),
          ),
          HelpySwitchRow(
            title: 'Pasar calorías al día siguiente',
            subtitle: 'Suma o resta hasta 250 kcal de ayer',
            value: _calorieRollover,
            onChanged: (v) => setState(() => _calorieRollover = v),
          ),
        ],
      ),
      const SizedBox(height: 10),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Text(
          'Por ejemplo, si ayer te sobraron 150 kcal, hoy tu meta pasa de 2000 a 2150.',
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ),
    ],
  );

  Widget _buildProcessing() {
    final c = HelpyTokens.of(context);
    final text = Theme.of(context).textTheme;
    final done = (_processingPct / 100 * _processingItems.length).floor();
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: SizedBox.square(
                dimension: 148,
                child: TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0, end: _processingPct / 100),
                  duration: HelpyMotion.of(context, HelpyMotion.standard),
                  builder: (_, value, child) => Stack(
                    fit: StackFit.expand,
                    alignment: Alignment.center,
                    children: [
                      CircularProgressIndicator(
                        value: value,
                        strokeWidth: 9,
                        strokeCap: StrokeCap.round,
                        color: c.accent,
                        backgroundColor: c.border,
                      ),
                      child!,
                    ],
                  ),
                  child: const Center(child: LogoMark(size: 62)),
                ),
              ),
            ),
            const SizedBox(height: 28),
            LetterReveal(
              'Preparando tu plan',
              textAlign: TextAlign.center,
              style: text.headlineMedium,
            ),
            const SizedBox(height: 26),
            for (final (i, item) in _processingItems.indexed)
              Center(
                child: SizedBox(
                  width: 270,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 7),
                    child: Row(
                      children: [
                        SizedBox.square(
                          dimension: 24,
                          child: AnimatedSwitcher(
                            duration: HelpyMotion.of(
                              context,
                              HelpyMotion.quick,
                            ),
                            transitionBuilder: (child, animation) =>
                                ScaleTransition(scale: animation, child: child),
                            child: i < done
                                ? Icon(
                                    CupertinoIcons.checkmark_circle_fill,
                                    key: const ValueKey(true),
                                    size: 22,
                                    color: c.success,
                                  )
                                : Icon(
                                    CupertinoIcons.circle,
                                    key: const ValueKey(false),
                                    size: 22,
                                    color: c.border,
                                  ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: AnimatedDefaultTextStyle(
                            duration: HelpyMotion.of(
                              context,
                              HelpyMotion.quick,
                            ),
                            style: text.bodyLarge!.copyWith(
                              color: i < done ? c.ink : c.inkFaint,
                            ),
                            child: Text(item),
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

  Widget _buildResults() {
    final c = HelpyTokens.of(context);
    final text = Theme.of(context).textTheme;
    final tdee = _previewProfile.tdee.round();
    final diff = _planCalories - tdee;
    final insight = _planInsight;

    return ListView(
      controller: _scrollCtrl,
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
      children: [
        LetterReveal('Tu plan está listo', style: text.headlineLarge),
        const SizedBox(height: 6),
        Reveal(
          order: 1,
          child: Text(
            _formatGoalDate(),
            style: text.bodyLarge?.copyWith(color: c.inkSoft),
          ),
        ),
        const SizedBox(height: 24),
        Reveal(
          order: 2,
          child: AppCard(
            padding: const EdgeInsets.fromLTRB(18, 18, 18, 20),
            child: Column(
              children: [
                CountUp(_planCalories, style: text.displayMedium),
                Text(
                  'kcal al día',
                  style: text.bodyLarge?.copyWith(color: c.inkSoft),
                ),
                const SizedBox(height: 12),
                Text(
                  diff.abs() < 40
                      ? 'Lo mismo que gastas: $tdee kcal.'
                      : '${diff.abs()} kcal ${diff < 0 ? 'menos' : 'más'} de las $tdee que gastas.',
                  textAlign: TextAlign.center,
                  style: text.bodyMedium,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Reveal(
          order: 3,
          child: GroupedSurface(
            children: [
              _planRow(
                'Ajustar calorías',
                _planCalories,
                'kcal',
                c.accent,
                min: 1200,
                max: 5500,
                step: 10,
                onSaved: (v) => _planCalories = v,
              ),
              _planRow(
                'Proteína',
                _planProtein,
                'g',
                c.protein,
                min: 40,
                max: 350,
                onSaved: (v) => _planProtein = v,
              ),
              _planRow(
                'Carbos',
                _planCarbs,
                'g',
                c.carbs,
                min: 20,
                max: 650,
                onSaved: (v) => _planCarbs = v,
              ),
              _planRow(
                'Grasas',
                _planFat,
                'g',
                c.fat,
                min: 25,
                max: 250,
                onSaved: (v) => _planFat = v,
              ),
            ],
          ),
        ),
        if (insight != null) ...[
          const SizedBox(height: AppSpacing.section),
          const SectionHeader('Por qué este plan'),
          const SizedBox(height: 10),
          Reveal(
            order: 4,
            child: AppCard(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(insight.summary, style: text.bodyLarge),
                  if (insight.rhythmNote.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Text(insight.rhythmNote, style: text.bodyMedium),
                  ],
                  for (final tip in insight.keyTips)
                    Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            CupertinoIcons.checkmark_alt,
                            size: 19,
                            color: c.success,
                          ),
                          const SizedBox(width: 10),
                          Expanded(child: Text(tip, style: text.bodyMedium)),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _planRow(
    String label,
    int value,
    String unit,
    Color color, {
    required int min,
    required int max,
    int step = 1,
    required ValueChanged<int> onSaved,
  }) => HelpyRow(
    leading: DecoratedBox(
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(2),
      ),
      child: const SizedBox(width: 4, height: 24),
    ),
    title: label,
    value: '$value $unit',
    onTap: () => _editPlanValue(
      title: label,
      unit: unit,
      value: value,
      min: min,
      max: max,
      step: step,
      onSaved: onSaved,
    ),
  );
}

/// Opción de un paso: blanca, y grafito al elegirla.
class _ChoiceCard extends StatelessWidget {
  const _ChoiceCard({
    this.icon,
    this.leading,
    required this.title,
    this.subtitle,
    this.multiple = false,
    required this.selected,
    required this.onTap,
  });

  final IconData? icon;
  final Widget? leading;
  final String title;
  final String? subtitle;

  /// Muestra la casilla vacía para indicar que se pueden elegir varias.
  final bool multiple;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = HelpyTokens.of(context);
    final text = Theme.of(context).textTheme;
    final ink = selected ? c.onAccent : c.ink;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Semantics(
        button: true,
        selected: selected,
        child: TactileTap(
          child: AnimatedContainer(
            duration: HelpyMotion.of(context, HelpyMotion.quick),
            curve: HelpyMotion.easeOut,
            clipBehavior: Clip.antiAlias,
            decoration: ShapeDecoration(
              color: selected ? c.accent : c.surface,
              shape: AppRadius.shape(AppRadius.lg),
            ),
            child: Material(
              type: MaterialType.transparency,
              child: InkWell(
                onTap: () {
                  HapticFeedback.selectionClick();
                  onTap();
                },
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 64),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 12,
                    ),
                    child: IconTheme.merge(
                      data: IconThemeData(color: ink, size: 25),
                      child: Row(
                        children: [
                          SizedBox(width: 28, child: leading ?? Icon(icon)),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  title,
                                  style: text.titleMedium?.copyWith(color: ink),
                                ),
                                if (subtitle case final value?)
                                  Text(
                                    value,
                                    style: text.bodyMedium?.copyWith(
                                      color: selected
                                          ? c.onAccent.withValues(alpha: 0.75)
                                          : c.inkSoft,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          if (selected)
                            const Icon(
                              CupertinoIcons.checkmark_circle_fill,
                              size: 22,
                            )
                          else if (multiple)
                            Icon(
                              CupertinoIcons.circle,
                              size: 22,
                              color: c.inkFaint.withValues(alpha: 0.6),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Cuatro barras que crecen con el nivel de actividad.
class _LevelBars extends StatelessWidget {
  const _LevelBars({required this.level});

  final int level;

  @override
  Widget build(BuildContext context) {
    final color = IconTheme.of(context).color!;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        for (var i = 0; i < 4; i++) ...[
          if (i > 0) const SizedBox(width: 3),
          Container(
            width: 4.5,
            height: 8.0 + i * 5,
            decoration: BoxDecoration(
              color: color.withValues(alpha: i <= level ? 1 : 0.22),
              borderRadius: BorderRadius.circular(2.5),
            ),
          ),
        ],
      ],
    );
  }
}

class _Wheel extends StatelessWidget {
  const _Wheel({
    super.key,
    required this.controller,
    required this.count,
    required this.label,
    required this.onChanged,
  });

  final FixedExtentScrollController controller;
  final int count;
  final String Function(int) label;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) => CupertinoPicker.builder(
    scrollController: controller,
    itemExtent: _WheelCard.extent,
    squeeze: 1.1,
    diameterRatio: 1.5,
    selectionOverlay: null,
    childCount: count,
    onSelectedItemChanged: onChanged,
    itemBuilder: (_, i) => Center(
      child: Text(
        label(i),
        maxLines: 1,
        softWrap: false,
        style: Theme.of(context).textTheme.titleLarge?.copyWith(
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
    ),
  );
}

/// Ruedas alineadas sobre una misma banda de selección.
class _WheelCard extends StatelessWidget {
  const _WheelCard({required this.labels, required this.wheels, this.flex});

  static const extent = 42.0;

  final List<String> labels;
  final List<_Wheel> wheels;
  final List<int>? flex;

  @override
  Widget build(BuildContext context) {
    final c = HelpyTokens.of(context);
    final text = Theme.of(context).textTheme;
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.2,
      child: AppCard(
        padding: const EdgeInsets.fromLTRB(12, 16, 12, 10),
        child: Column(
          children: [
            Row(
              children: [
                for (final (i, label) in labels.indexed)
                  Expanded(
                    flex: flex?[i] ?? 1,
                    child: Text(
                      label,
                      textAlign: TextAlign.center,
                      style: text.labelMedium,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            SizedBox(
              height: 190,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Container(
                    height: extent,
                    decoration: ShapeDecoration(
                      color: c.tint,
                      shape: AppRadius.shape(12),
                    ),
                  ),
                  Row(
                    children: [
                      for (final (i, wheel) in wheels.indexed)
                        Expanded(flex: flex?[i] ?? 1, child: wheel),
                    ],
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

class _RulerTick extends StatelessWidget {
  const _RulerTick({required this.index, required this.kilograms});

  final int index;
  final int kilograms;

  @override
  Widget build(BuildContext context) {
    final c = HelpyTokens.of(context);
    final major = index % 10 == 0;
    return Column(
      children: [
        SizedBox(
          height: 58,
          child: Align(
            alignment: Alignment.topCenter,
            child: Container(
              width: major ? 2 : 1.4,
              height: major
                  ? 40
                  : index % 5 == 0
                  ? 28
                  : 18,
              decoration: BoxDecoration(
                color: major ? c.inkSoft : c.inkFaint.withValues(alpha: 0.45),
                borderRadius: BorderRadius.circular(1),
              ),
            ),
          ),
        ),
        if (major)
          SizedBox(
            height: 22,
            child: OverflowBox(
              maxWidth: 60,
              child: Text(
                '$kilograms',
                textScaler: TextScaler.noScaling,
                style: Theme.of(context).textTheme.labelMedium,
              ),
            ),
          ),
      ],
    );
  }
}
