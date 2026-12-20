import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../models/user_profile.dart';
import '../providers/app_provider.dart';
import '../providers/auth_provider.dart';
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
  static const _stepCount = 9;

  static const _goals = [
    (
      value: 'Bajar Grasa',
      subtitle: 'Déficit sostenible protegiendo masa muscular.',
      icon: Icons.trending_down_rounded,
    ),
    (
      value: 'Recomposición Corporal',
      subtitle: 'Reduce grasa y gana músculo manteniendo peso estable.',
      icon: Icons.auto_awesome_rounded,
    ),
    (
      value: 'Mantener Peso',
      subtitle: 'Energía equilibrada para tu rendimiento diario.',
      icon: Icons.balance_rounded,
    ),
    (
      value: 'Aumentar Masa Muscular',
      subtitle: 'Superávit controlado para ganar fuerza y volumen.',
      icon: Icons.fitness_center_rounded,
    ),
    (
      value: UserProfile.teenGoal,
      subtitle: 'De 16 a 18 años. Crece con energía, técnica y fuerza.',
      icon: Icons.spa_outlined,
    ),
  ];

  static const _activities = [
    (
      value: 'Sedentario',
      subtitle: 'Poco movimiento diario o trabajo sentado',
      icon: Icons.chair_outlined,
    ),
    (
      value: 'Ligeramente Activo',
      subtitle: 'Caminatas frecuentes o 1–2 días activos',
      icon: Icons.directions_walk_rounded,
    ),
    (
      value: 'Moderadamente Activo',
      subtitle: 'Entrenamiento 3–4 días por semana',
      icon: Icons.directions_run_rounded,
    ),
    (
      value: 'Muy Activo',
      subtitle: 'Entrenamiento 5–6 días con intensidad',
      icon: Icons.bolt_rounded,
    ),
    (
      value: 'Extremadamente Activo',
      subtitle: 'Deporte exigente diario o trabajo físico',
      icon: Icons.local_fire_department_outlined,
    ),
  ];

  static const _equipmentBlocks = [
    (
      key: 'bodyweight',
      label: 'Solo peso corporal',
      subtitle: 'Entrena sin equipo',
      icon: Icons.accessibility_new_rounded,
    ),
    (
      key: 'dumbbells',
      label: 'Mancuernas',
      subtitle: 'Pesas libres en casa',
      icon: Icons.fitness_center_rounded,
    ),
    (
      key: 'jump_rope',
      label: 'Salta soga',
      subtitle: 'Cardio y agilidad',
      icon: Icons.loop_rounded,
    ),
    (
      key: 'bands',
      label: 'Bandas / Ligas',
      subtitle: 'Resistencia elástica',
      icon: Icons.all_inclusive_rounded,
    ),
    (
      key: 'chair',
      label: 'Silla / Banco',
      subtitle: 'Fondos y búlgaras',
      icon: Icons.chair_alt_rounded,
    ),
    (
      key: 'pullupBar',
      label: 'Barra fija',
      subtitle: 'Dominadas y core',
      icon: Icons.horizontal_rule_rounded,
    ),
    (
      key: 'backpack',
      label: 'Mochila con peso',
      subtitle: 'Carga progresiva',
      icon: Icons.backpack_outlined,
    ),
    (
      key: 'gym',
      label: 'Gimnasio completo',
      subtitle: 'Máquinas y barras',
      icon: Icons.sports_gymnastics_rounded,
    ),
  ];

  static const _processingSteps = [
    'Calculando gasto energético basal…',
    'Validando ritmo semanal y margen seguro…',
    'Distribuyendo proteínas, carbohidratos y grasas…',
    'Preparando tu plan diario en Helpy…',
  ];

  final _weightCtrl = TextEditingController();
  final _heightCtrl = TextEditingController();
  final _scrollCtrl = ScrollController();

  _OnboardingPhase _phase = _OnboardingPhase.wizard;
  int _processingIndex = 0;

  int _step = 0;
  String? _sex;
  int _age = 24;
  double _weight = 70.0;
  double _height = 170.0;
  String _goal = 'Mantener Peso';
  double? _targetWeight;
  double _weeklyRate = 0.0;
  DietType _dietType = DietType.variada;
  String _activity = 'Moderadamente Activo';
  int _weeklyDays = 4;
  final _equipment = <String>{'bodyweight'};
  int _mealsPerDay = 3;
  int _sleepHours = 7;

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
      _age = profile.age.round().clamp(13, 90);
      _weight = profile.weight.clamp(30.0, 220.0);
      _height = profile.height.clamp(120.0, 230.0);
      _goal = _goals.any((g) => g.value == profile.mainGoal)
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
      if (app.hasCustomNutritionPlan) {
        _planCustomized = true;
        _planCalories = app.targetCalories;
        _planProtein = app.proteinGoal;
        _planCarbs = app.carbsGoal;
        _planFat = app.fatGoal;
      }
    }
    _weightCtrl.text = _formatNum(_weight);
    _heightCtrl.text = _formatNum(_height);
  }

  @override
  void dispose() {
    _weightCtrl.dispose();
    _heightCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  bool _isZeroRateGoal(String goal) =>
      goal == 'Mantener Peso' ||
      goal == 'Recomposición Corporal' ||
      goal == UserProfile.teenGoal;

  bool get _isLoseGoal => _goal == 'Bajar Grasa';
  bool get _isGainGoal => _goal == 'Aumentar Masa Muscular';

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

  void _selectGoal(String goal) {
    HapticFeedback.selectionClick();
    setState(() {
      _goal = goal;
      if (_isZeroRateGoal(goal)) {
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
    final coherentRate = _isZeroRateGoal(_goal) ? 0.0 : _weeklyRate;
    final double? coherentTarget = _isZeroRateGoal(_goal)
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
      mainGoal: _goal,
      activityLevel: _activity,
      targetWeight: coherentTarget,
      weeklyRate: coherentRate,
    );
  }

  void _syncCalculatedPlan() {
    final calc = _previewProfile.macrosForDiet(_dietType);
    _planCalories = math.max(1400, calc.calories);
    _planProtein = math.max(60, calc.protein);
    _planCarbs = math.max(50, calc.carbs);
    _planFat = math.max(35, calc.fat);
    _planCustomized = false;
  }

  Future<void> _next() async {
    HapticFeedback.selectionClick();
    if (_step == 0 && _sex == null) {
      setState(
        () => _stepError =
            'Selecciona tu sexo biológico para estimar tu gasto calórico.',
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
        setState(
          () =>
              _stepError = 'Ingresa una estatura realista entre 120 y 230 cm.',
        );
        return;
      }
      _weight = w;
      _height = h;
      // Re-clamp target weight coherently after biometric change.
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
      await Future<void>.delayed(const Duration(milliseconds: 340));
    }
    if (!mounted) return;
    setState(() => _phase = _OnboardingPhase.results);
    if (_scrollCtrl.hasClients) _scrollCtrl.jumpTo(0);
  }

  Future<void> _submitFinalPlan() async {
    if (_busy || _sex == null) return;
    final provider = context.read<AppProvider>();
    final data = _previewProfile;
    final cleanedEquipment = Set<String>.of(_equipment)..remove('bodyweight');
    setState(() => _busy = true);
    try {
      await provider.saveTrainingSetup(
        sports: const ['Fuerza y fitness'],
        weeklyDays: _weeklyDays,
        equipment: cleanedEquipment,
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

  Future<void> _restoreBackup() async {
    final backup = context.read<AuthProvider>().backup;
    if (backup == null || _busy) return;
    final app = context.read<AppProvider>();
    setState(() => _busy = true);
    try {
      if (await backup.restore()) {
        await app.retryLoad();
      } else if (mounted) {
        showToast(context, 'Todavía no tienes una copia guardada.');
      }
    } catch (_) {
      if (mounted) {
        showToast(
          context,
          'No se pudo recuperar una copia en este dispositivo.',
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
      builder: (ctx) {
        final c = HelpyTokens.of(ctx);
        return AlertDialog(
          backgroundColor: c.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
          ),
          title: Text('Editar $title'),
          content: TextField(
            controller: ctrl,
            autofocus: true,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            decoration: InputDecoration(
              suffixText: unit,
              helperText: 'Rango permitido: $min – $max $unit',
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () {
                final parsed = int.tryParse(ctrl.text.trim());
                if (parsed == null) return;
                Navigator.pop(ctx, parsed.clamp(min, max));
              },
              child: const Text('Guardar'),
            ),
          ],
        );
      },
    );
    ctrl.dispose();
    if (result != null && mounted) {
      setState(() {
        _planCustomized = true;
        onSaved(result);
      });
    }
  }

  Widget _buildStepContent(HelpyTokens c, TextTheme text) {
    switch (_step) {
      case 0:
        return _buildSexStep(c, text);
      case 1:
        return _buildAgeStep(c, text);
      case 2:
        return _buildBodyMetricsStep(c, text);
      case 3:
        return _buildGoalStep(c, text);
      case 4:
        return _buildTargetAndRateStep(c, text);
      case 5:
        return _buildDietStep(c, text);
      case 6:
        return _buildActivityStep(c, text);
      case 7:
        return _buildEquipmentStep(c, text);
      default:
        return _buildRoutineStep(c, text);
    }
  }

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
          style: text.bodyMedium?.copyWith(color: c.inkSoft, height: 1.45),
        ),
      ],
    );
  }

  Widget _buildSexStep(HelpyTokens c, TextTheme text) {
    final auth = context.watch<AuthProvider>();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _stepHeader(
          text,
          c,
          '¿Cuál es tu sexo biológico?',
          'Lo usamos únicamente para calcular con precisión tu gasto calórico basal.',
        ),
        const SizedBox(height: 28),
        for (final option in [
          (code: 'M', label: 'Masculino', icon: Icons.male_rounded),
          (code: 'F', label: 'Femenino', icon: Icons.female_rounded),
        ]) ...[
          _SelectableBlockCard(
            title: option.label,
            icon: option.icon,
            selected: _sex == option.code,
            onTap: () => setState(() {
              _sex = option.code;
              _stepError = null;
            }),
          ),
          const SizedBox(height: 12),
        ],
        if (!widget.editing &&
            auth.cloudEnabled &&
            auth.cloudUserId != null) ...[
          const SizedBox(height: 16),
          TextButton.icon(
            onPressed: _busy ? null : _restoreBackup,
            icon: const Icon(Icons.cloud_download_outlined, size: 18),
            label: const Text('Restaurar mi copia guardada'),
          ),
        ],
      ],
    );
  }

  Widget _buildAgeStep(HelpyTokens c, TextTheme text) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _stepHeader(
          text,
          c,
          '¿Cuántos años tienes?',
          'Tu edad ajusta el metabolismo basal y los límites saludables de tu plan.',
        ),
        const SizedBox(height: 36),
        AppCard(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
          child: Column(
            children: [
              Text(
                '$_age',
                style: text.displayLarge?.copyWith(
                  fontSize: 64,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -2.0,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              Text('años', style: text.titleMedium?.copyWith(color: c.inkSoft)),
              const SizedBox(height: 22),
              Slider(
                value: _age.toDouble(),
                min: 13,
                max: 90,
                divisions: 77,
                onChanged: (v) => setState(() => _age = v.round()),
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  IconButton.outlined(
                    onPressed: _age > 13 ? () => setState(() => _age--) : null,
                    icon: const Icon(Icons.remove_rounded),
                  ),
                  const SizedBox(width: 24),
                  IconButton.outlined(
                    onPressed: _age < 90 ? () => setState(() => _age++) : null,
                    icon: const Icon(Icons.add_rounded),
                  ),
                ],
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
          'Tu peso y estatura actual',
          'Validamos rangos reales para calcular tu IMC y gasto energético con precisión.',
        ),
        const SizedBox(height: 24),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _weightCtrl,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                style: text.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
                decoration: const InputDecoration(
                  labelText: 'Peso actual',
                  suffixText: 'kg',
                  helperText: '30 – 220 kg',
                ),
                onChanged: (raw) {
                  final v = _parseNum(raw);
                  if (v != null && v >= 30 && v <= 220) {
                    setState(() {
                      _weight = v;
                      _stepError = null;
                    });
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
                style: text.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
                decoration: const InputDecoration(
                  labelText: 'Estatura',
                  suffixText: 'cm',
                  helperText: '120 – 230 cm',
                ),
                onChanged: (raw) {
                  final v = _parseNum(raw);
                  if (v != null && v >= 120 && v <= 230) {
                    setState(() {
                      _height = v;
                      _stepError = null;
                    });
                  }
                },
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),
        AppCard(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Índice de Masa Corporal (IMC)',
                      style: text.labelLarge?.copyWith(color: c.inkSoft),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: info.color.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      info.label,
                      style: TextStyle(
                        color: info.color,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                bmi.toStringAsFixed(1),
                style: text.displaySmall?.copyWith(
                  fontWeight: FontWeight.w800,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              const SizedBox(height: 14),
              LayoutBuilder(
                builder: (context, constraints) {
                  final x = (constraints.maxWidth * info.marker).clamp(
                    6.0,
                    constraints.maxWidth - 6.0,
                  );
                  return Column(
                    children: [
                      SizedBox(
                        height: 22,
                        child: Stack(
                          clipBehavior: Clip.none,
                          alignment: Alignment.centerLeft,
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(999),
                              child: const SizedBox(
                                height: 10,
                                child: Row(
                                  children: [
                                    Expanded(
                                      flex: 18,
                                      child: ColoredBox(
                                        color: Color(0xFF3B82F6),
                                      ),
                                    ),
                                    Expanded(
                                      flex: 25,
                                      child: ColoredBox(
                                        color: Color(0xFF16A34A),
                                      ),
                                    ),
                                    Expanded(
                                      flex: 20,
                                      child: ColoredBox(
                                        color: Color(0xFFD97706),
                                      ),
                                    ),
                                    Expanded(
                                      flex: 37,
                                      child: ColoredBox(
                                        color: Color(0xFFDC2626),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            Positioned(
                              left: x - 7,
                              child: Container(
                                width: 14,
                                height: 18,
                                decoration: BoxDecoration(
                                  color: c.accent,
                                  borderRadius: BorderRadius.circular(999),
                                  border: Border.all(
                                    color: c.surface,
                                    width: 2.5,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 6),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          for (final mark in const [
                            '18.5',
                            '25.0',
                            '30.0',
                            '35+',
                          ])
                            Flexible(
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(mark, style: text.labelSmall),
                              ),
                            ),
                        ],
                      ),
                    ],
                  );
                },
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildGoalStep(HelpyTokens c, TextTheme text) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _stepHeader(
          text,
          c,
          '¿Cuál es tu meta principal?',
          'Definirá el balance energético y la estrategia nutricional de tu plan.',
        ),
        const SizedBox(height: 22),
        for (final g in _goals) ...[
          _SelectableBlockCard(
            title: g.value,
            subtitle: g.subtitle,
            icon: g.icon,
            selected: _goal == g.value,
            onTap: () => _selectGoal(g.value),
          ),
          const SizedBox(height: 10),
        ],
        const SizedBox(height: 6),
        Builder(
          builder: (_) {
            final preview = _previewProfile;
            final macros = preview.macrosForDiet(_dietType);
            final isRecomp = _goal == 'Recomposición Corporal';
            final isMaintain = _goal == 'Mantener Peso';
            final isTeen = _goal == UserProfile.teenGoal;
            final targetKg =
                _targetWeight ?? (_isLoseGoal ? _weight - 5.0 : _weight + 4.0);
            final rateText = isRecomp
                ? 'Peso estable · Proteína alta (${macros.protein} g/día)'
                : isTeen
                ? 'Enfoque saludable · Crecimiento y energía'
                : isMaintain
                ? 'Peso estable · 0.0 kg / semana'
                : 'Meta sugerida: ${targetKg.toStringAsFixed(1)} kg · ${_isLoseGoal ? '-' : '+'}${_weeklyRate.toStringAsFixed(2)} kg/sem';
            return AppCard(
              color: c.tint,
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  Icon(Icons.auto_graph_rounded, size: 20, color: c.accent),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Estimación inicial · ${macros.calories} kcal/día',
                          style: text.titleSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          rateText,
                          style: text.bodySmall?.copyWith(color: c.inkSoft),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _buildTargetAndRateStep(HelpyTokens c, TextTheme text) {
    if (_isZeroRateGoal(_goal)) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _stepHeader(
            text,
            c,
            'Ritmo de cambio semanal',
            'Tu objetivo seleccionado prioriza estabilidad y calidad corporal.',
          ),
          const SizedBox(height: 28),
          AppCard(
            padding: const EdgeInsets.all(22),
            child: Column(
              children: [
                Icon(Icons.balance_rounded, size: 42, color: c.accent),
                const SizedBox(height: 14),
                Text(
                  '0.0 kg / semana',
                  style: text.headlineMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  _goal == 'Recomposición Corporal'
                      ? 'Mantendremos tu peso corporal estable mientras priorizamos proteína alta y entrenamiento de fuerza para reducir grasa y ganar músculo.'
                      : 'Mantendremos tus calorías en equilibrio para sostener tu energía y rendimiento diario.',
                  textAlign: TextAlign.center,
                  style: text.bodyMedium?.copyWith(color: c.inkSoft),
                ),
              ],
            ),
          ),
        ],
      );
    }

    final minTarget = _isLoseGoal
        ? math.max(35.0, _weight - 35.0)
        : math.min(220.0, _weight + 1.0);
    final maxTarget = _isLoseGoal
        ? math.max(35.0, _weight - 1.0)
        : math.min(220.0, _weight + 25.0);
    final safeMaxTarget = math.max(minTarget + 1.0, maxTarget);
    final target = (_targetWeight ?? (_isLoseGoal ? _weight - 5 : _weight + 4))
        .clamp(minTarget, safeMaxTarget);
    final diffKg = (target - _weight).abs();

    final minRate = _isLoseGoal ? 0.25 : 0.15;
    final maxRate = _isLoseGoal ? 1.0 : 0.5;
    final rate = _weeklyRate.clamp(minRate, maxRate);
    final weeks = rate > 0 ? (diffKg / rate).ceil() : 0;
    final assessment = _previewProfile.evaluateGoalIntensity();

    final riskColor = switch (assessment.level) {
      GoalIntensityLevel.gentle => const Color(0xFF3B82F6),
      GoalIntensityLevel.optimal => const Color(0xFF16A34A),
      GoalIntensityLevel.demanding => const Color(0xFFD97706),
      GoalIntensityLevel.aggressive => const Color(0xFFDC2626),
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _stepHeader(
          text,
          c,
          'Peso objetivo y velocidad',
          _isLoseGoal
              ? 'Elige un peso menor al actual y un ritmo sostenible.'
              : 'Elige un peso mayor al actual para ganar masa con poca grasa.',
        ),
        const SizedBox(height: 20),
        AppCard(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Peso objetivo',
                      style: text.labelLarge,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '${target.toStringAsFixed(1)} kg',
                    style: text.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
              Slider(
                value: target,
                min: minTarget,
                max: safeMaxTarget,
                onChanged: (v) =>
                    setState(() => _targetWeight = (v * 2).round() / 2.0),
              ),
              Text(
                '${_isLoseGoal ? '-' : '+'}${diffKg.toStringAsFixed(1)} kg respecto a tu peso actual (${_formatNum(_weight)} kg)',
                style: text.bodySmall?.copyWith(color: c.inkSoft),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        AppCard(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Ritmo semanal',
                      style: text.labelLarge,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: riskColor.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          assessment.label,
                          maxLines: 1,
                          style: TextStyle(
                            color: riskColor,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                '${rate.toStringAsFixed(2)} kg / semana · ~$weeks semanas',
                style: text.titleLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              Slider(
                value: rate,
                min: minRate,
                max: maxRate,
                divisions: _isLoseGoal ? 15 : 7,
                onChanged: (v) => setState(() => _weeklyRate = v),
              ),
              const SizedBox(height: 8),
              // Viability & risk visual bar
              ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: SizedBox(
                  height: 8,
                  child: Row(
                    children: [
                      Expanded(
                        child: ColoredBox(
                          color: assessment.level == GoalIntensityLevel.gentle
                              ? const Color(0xFF3B82F6)
                              : c.border,
                        ),
                      ),
                      const SizedBox(width: 3),
                      Expanded(
                        child: ColoredBox(
                          color: assessment.level == GoalIntensityLevel.optimal
                              ? const Color(0xFF16A34A)
                              : c.border,
                        ),
                      ),
                      const SizedBox(width: 3),
                      Expanded(
                        child: ColoredBox(
                          color:
                              assessment.level == GoalIntensityLevel.demanding
                              ? const Color(0xFFD97706)
                              : c.border,
                        ),
                      ),
                      const SizedBox(width: 3),
                      Expanded(
                        child: ColoredBox(
                          color:
                              assessment.level == GoalIntensityLevel.aggressive
                              ? const Color(0xFFDC2626)
                              : c.border,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Text(
                assessment.detail,
                style: text.bodySmall?.copyWith(color: c.inkSoft, height: 1.4),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildDietStep(HelpyTokens c, TextTheme text) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _stepHeader(
          text,
          c,
          '¿Qué estilo de alimentación prefieres?',
          'Ajustamos automáticamente la proporción de proteína, carbos y grasas.',
        ),
        const SizedBox(height: 20),
        for (final diet in DietType.values) ...[
          _SelectableBlockCard(
            title: diet.label,
            subtitle: diet.description,
            icon: Icons.restaurant_menu_rounded,
            selected: _dietType == diet,
            onTap: () => setState(() => _dietType = diet),
          ),
          const SizedBox(height: 10),
        ],
      ],
    );
  }

  Widget _buildActivityStep(HelpyTokens c, TextTheme text) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _stepHeader(
          text,
          c,
          'Tu nivel de actividad semanal',
          'Selecciona cuánto te mueves y cuántos días entrenarás.',
        ),
        const SizedBox(height: 20),
        for (final item in _activities) ...[
          _SelectableBlockCard(
            title: item.value,
            subtitle: item.subtitle,
            icon: item.icon,
            selected: _activity == item.value,
            onTap: () => setState(() => _activity = item.value),
          ),
          const SizedBox(height: 10),
        ],
        const SizedBox(height: 12),
        AppCard(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Días de entrenamiento por semana',
                style: text.titleSmall?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  for (var d = 1; d <= 7; d++)
                    Expanded(
                      child: Padding(
                        padding: EdgeInsets.only(right: d < 7 ? 6 : 0),
                        child: GestureDetector(
                          onTap: () => setState(() => _weeklyDays = d),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 160),
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            decoration: BoxDecoration(
                              color: _weeklyDays == d ? c.accent : c.tint,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              '$d',
                              style: TextStyle(
                                color: _weeklyDays == d ? c.onAccent : c.ink,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ),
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

  Widget _buildEquipmentStep(HelpyTokens c, TextTheme text) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _stepHeader(
          text,
          c,
          '¿Con qué materiales entrenas?',
          'Selecciona todos los bloques que tengas disponibles para adaptar tus rutinas.',
        ),
        const SizedBox(height: 20),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: _equipmentBlocks.length,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: 0.92,
          ),
          itemBuilder: (_, index) {
            final eq = _equipmentBlocks[index];
            final selected = _equipment.contains(eq.key);
            return GestureDetector(
              onTap: () {
                HapticFeedback.selectionClick();
                setState(() {
                  if (eq.key == 'bodyweight') {
                    _equipment
                      ..clear()
                      ..add('bodyweight');
                  } else {
                    _equipment.remove('bodyweight');
                    if (!_equipment.add(eq.key)) _equipment.remove(eq.key);
                    if (_equipment.isEmpty) _equipment.add('bodyweight');
                  }
                });
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: selected ? c.accent : c.surface,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: selected ? c.accent : c.border,
                    width: selected ? 1.8 : 1,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 30,
                          height: 30,
                          decoration: BoxDecoration(
                            color: selected
                                ? c.onAccent.withValues(alpha: 0.14)
                                : c.tint,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Icon(
                            eq.icon,
                            size: 17,
                            color: selected ? c.onAccent : c.ink,
                          ),
                        ),
                        const Spacer(),
                        if (selected)
                          Icon(
                            Icons.check_circle_rounded,
                            size: 20,
                            color: c.onAccent,
                          ),
                      ],
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          eq.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: text.titleSmall?.copyWith(
                            color: selected ? c.onAccent : c.ink,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          eq.subtitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: text.bodySmall?.copyWith(
                            color: selected
                                ? c.onAccent.withValues(alpha: 0.78)
                                : c.inkSoft,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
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
          'Comidas al día y descanso',
          'Último paso antes de generar tu plan diario personalizado.',
        ),
        const SizedBox(height: 24),
        AppCard(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Comidas al día',
                style: text.titleMedium?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  for (var m = 2; m <= 6; m++)
                    Expanded(
                      child: Padding(
                        padding: EdgeInsets.only(right: m < 6 ? 8 : 0),
                        child: GestureDetector(
                          onTap: () => setState(() => _mealsPerDay = m),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 160),
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            decoration: BoxDecoration(
                              color: _mealsPerDay == m ? c.accent : c.tint,
                              borderRadius: BorderRadius.circular(14),
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              '$m',
                              style: TextStyle(
                                color: _mealsPerDay == m ? c.onAccent : c.ink,
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        AppCard(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Horas de sueño promedio',
                      style: text.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '$_sleepHours h',
                    style: text.titleLarge?.copyWith(
                      fontWeight: FontWeight.w800,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Slider(
                value: _sleepHours.toDouble(),
                min: 5,
                max: 10,
                divisions: 5,
                onChanged: (v) => setState(() => _sleepHours = v.round()),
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
              width: 84,
              height: 84,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  SizedBox.square(
                    dimension: 84,
                    child: CircularProgressIndicator(
                      value: progress,
                      strokeWidth: 4,
                      color: c.accent,
                      backgroundColor: c.border,
                    ),
                  ),
                  const LogoMark(size: 54),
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
    final monthlyKg = _isZeroRateGoal(_goal)
        ? 0.0
        : (_isLoseGoal ? -_weeklyRate : _weeklyRate) * 4.0;
    final monthlyLabel = monthlyKg == 0
        ? '0.0 kg / mes (estable)'
        : '${monthlyKg > 0 ? '+' : ''}${monthlyKg.toStringAsFixed(1)} kg / mes';

    return ListView(
      controller: _scrollCtrl,
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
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
          'Basado en tu biometría, objetivo ($_goal) y estilo ${_dietType.label}. Toca cualquier cifra si deseas ajustarla.',
          style: text.bodyMedium?.copyWith(color: c.inkSoft),
        ),
        const SizedBox(height: 20),
        AppCard(
          onTap: () => _openMacroEditorDialog(
            title: 'calorías diarias',
            unit: 'kcal',
            initialValue: _planCalories,
            min: 1200,
            max: 5500,
            onSaved: (v) => _planCalories = v,
          ),
          padding: const EdgeInsets.all(22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Objetivo calórico diario',
                      style: text.labelLarge?.copyWith(color: c.inkSoft),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Icon(Icons.edit_outlined, size: 18, color: c.inkFaint),
                ],
              ),
              const SizedBox(height: 8),
              Text.rich(
                TextSpan(
                  text: '$_planCalories ',
                  style: text.displayMedium?.copyWith(
                    fontWeight: FontWeight.w900,
                    letterSpacing: -1.4,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                  children: [
                    TextSpan(
                      text: 'kcal',
                      style: text.titleLarge?.copyWith(color: c.inkSoft),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              PillBadge(
                label: 'Proyección: $monthlyLabel',
                background: c.tint,
                foreground: c.ink,
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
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
        const SizedBox(height: 16),
        AppCard(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Expanded(
                child: _MiniSummaryStat(
                  label: 'Entrenos',
                  value: '$_weeklyDays d/sem',
                ),
              ),
              Expanded(
                child: _MiniSummaryStat(
                  label: 'Comidas',
                  value: '$_mealsPerDay /día',
                ),
              ),
              Expanded(
                child: _MiniSummaryStat(
                  label: 'Descanso',
                  value: '$_sleepHours h',
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = HelpyTokens.of(context);
    final text = Theme.of(context).textTheme;
    final progress = (_step + 1) / _stepCount;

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
                      onPressed: _busy ? null : _back,
                      icon: const Icon(Icons.arrow_back_rounded),
                    )
                  : null,
              title: _phase == _OnboardingPhase.wizard
                  ? ClipRRect(
                      borderRadius: BorderRadius.circular(999),
                      child: LinearProgressIndicator(
                        value: progress,
                        minHeight: 6,
                        color: c.accent,
                        backgroundColor: c.border,
                      ),
                    )
                  : const Text('Tu plan'),
              actions: [
                if (_phase == _OnboardingPhase.wizard)
                  Padding(
                    padding: const EdgeInsets.only(right: 16),
                    child: Center(
                      child: Text(
                        '${_step + 1}/$_stepCount',
                        style: text.labelMedium?.copyWith(
                          color: c.inkSoft,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
      bottomNavigationBar: _phase == _OnboardingPhase.processing
          ? null
          : SafeArea(
              top: false,
              child: Align(
                heightFactor: 1,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: kMaxContentWidth),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                    child: _phase == _OnboardingPhase.results
                        ? ActionPillButton(
                            label: _busy
                                ? 'Guardando…'
                                : widget.editing
                                ? 'Guardar cambios'
                                : 'Empezar a usar Helpy',
                            busy: _busy,
                            icon: Icons.arrow_forward_rounded,
                            onPressed: _busy ? null : _submitFinalPlan,
                          )
                        : ActionPillButton(
                            label: _step == _stepCount - 1
                                ? 'Calcular mi plan'
                                : 'Continuar',
                            icon: Icons.arrow_forward_rounded,
                            onPressed: _busy ? null : _next,
                          ),
                  ),
                ),
              ),
            ),
      body: SafeArea(
        top: _phase == _OnboardingPhase.processing,
        bottom: false,
        child: ResponsiveBody(
          child: switch (_phase) {
            _OnboardingPhase.processing => _buildProcessing(c, text),
            _OnboardingPhase.results => _buildResults(c, text),
            _OnboardingPhase.wizard => ListView(
              controller: _scrollCtrl,
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
              children: [
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 220),
                  child: KeyedSubtree(
                    key: ValueKey(_step),
                    child: _buildStepContent(c, text),
                  ),
                ),
                if (_stepError != null) ...[
                  const SizedBox(height: 14),
                  Text(
                    _stepError!,
                    style: text.bodyMedium?.copyWith(
                      color: c.danger,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ],
            ),
          },
        ),
      ),
    );
  }
}

class _SelectableBlockCard extends StatelessWidget {
  const _SelectableBlockCard({
    required this.title,
    required this.icon,
    required this.selected,
    required this.onTap,
    this.subtitle,
  });

  final String title;
  final String? subtitle;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = HelpyTokens.of(context);
    final text = Theme.of(context).textTheme;
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        decoration: BoxDecoration(
          color: selected ? c.accent : c.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: selected ? c.accent : c.border,
            width: selected ? 1.8 : 1,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: selected ? c.onAccent.withValues(alpha: 0.14) : c.tint,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, size: 22, color: selected ? c.onAccent : c.ink),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: text.titleMedium?.copyWith(
                      color: selected ? c.onAccent : c.ink,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  if (subtitle != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      subtitle!,
                      style: text.bodySmall?.copyWith(
                        color: selected
                            ? c.onAccent.withValues(alpha: 0.8)
                            : c.inkSoft,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            Icon(
              selected
                  ? Icons.check_circle_rounded
                  : Icons.radio_button_unchecked_rounded,
              size: 22,
              color: selected ? c.onAccent : c.border,
            ),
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
    final text = Theme.of(context).textTheme;
    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          icon,
          const SizedBox(height: 8),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              '${grams}g',
              maxLines: 1,
              style: text.titleLarge?.copyWith(
                color: color,
                fontWeight: FontWeight.w800,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              label,
              maxLines: 1,
              style: text.labelMedium?.copyWith(color: c.inkSoft),
            ),
          ),
        ],
      ),
    );
  }
}

class _MiniSummaryStat extends StatelessWidget {
  const _MiniSummaryStat({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final c = HelpyTokens.of(context);
    final text = Theme.of(context).textTheme;
    return Column(
      children: [
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            value,
            maxLines: 1,
            style: text.titleMedium?.copyWith(
              fontWeight: FontWeight.w800,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
        const SizedBox(height: 2),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            label,
            maxLines: 1,
            style: text.labelSmall?.copyWith(color: c.inkSoft),
          ),
        ),
      ],
    );
  }
}
