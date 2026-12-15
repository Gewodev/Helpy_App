import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/user_profile.dart';
import '../providers/app_provider.dart';
import '../providers/auth_provider.dart';
import '../theme/app_colors.dart';
import '../widgets/common_widgets.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key, this.editing = false});

  final bool editing;

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  static const _stepCount = 5;

  static const _goals = [
    (
      value: 'Bajar Grasa',
      subtitle: 'Déficit ligero protegiendo masa muscular.',
      icon: Icons.trending_down_rounded,
    ),
    (
      value: 'Recomposición Corporal',
      subtitle: 'Reduce grasa y gana músculo con proteína alta.',
      icon: Icons.auto_awesome_rounded,
    ),
    (
      value: 'Mantener Peso',
      subtitle: 'Energía equilibrada para tu rutina diaria.',
      icon: Icons.balance_rounded,
    ),
    (
      value: 'Aumentar Masa Muscular',
      subtitle: 'Superávit controlado para ganar fuerza.',
      icon: Icons.fitness_center_rounded,
    ),
    (
      value: UserProfile.teenGoal,
      subtitle: 'De 16 a 18 años. Mejora tu fuerza y técnica mientras creces.',
      icon: Icons.spa_outlined,
    ),
  ];

  static const _sportOptions = [
    'Fuerza y fitness',
    'Calistenia / Casa',
    'Running / Cardio',
    'Fútbol / Equipo',
    'Ciclismo',
    'Natación',
    'Baloncesto',
    'Vóley',
    'Artes marciales',
    'Yoga',
    'Pilates',
    'Mixto',
  ];

  static const _equipmentOptions = {
    'chair': 'Silla',
    'backpack': 'Mochila',
    'bands': 'Ligas',
    'dumbbells': 'Mancuernas',
    'pullupBar': 'Barra fija',
    'gym': 'Gimnasio',
  };

  static const _activities = [
    (value: 'Sedentario', subtitle: 'Poco movimiento diario o trabajo sentado'),
    (
      value: 'Ligeramente Activo',
      subtitle: 'Caminatas cortas o 1–2 días activos',
    ),
    (value: 'Moderadamente Activo', subtitle: 'Entreno 3–4 días por semana'),
    (value: 'Muy Activo', subtitle: 'Entreno 5–6 días con intensidad'),
    (
      value: 'Extremadamente Activo',
      subtitle: 'Deporte diario exigente o trabajo físico',
    ),
  ];

  final _weightCtrl = TextEditingController();
  final _heightCtrl = TextEditingController();
  final _scrollCtrl = ScrollController();

  int _step = 0;
  int _age = 26;
  double _weight = 70.0;
  double _height = 170.0;
  double? _targetWeight;
  double _weeklyRate = 0.5;
  String? _sex;
  String _goal = 'Mantener Peso';
  String _activity = 'Ligeramente Activo';
  final _sports = <String>{'Fuerza y fitness'};
  final _equipment = <String>{};
  int _weeklyDays = 3;
  String? _stepError;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    if (widget.editing) {
      final app = context.read<AppProvider>();
      final profile = app.profile;
      _age = profile.age.round().clamp(16, 120);
      _weight = profile.weight.clamp(25.0, 350.0);
      _height = profile.height.clamp(100.0, 250.0);
      _targetWeight = profile.targetWeight;
      _weeklyRate = profile.weeklyRate;
      _sex = profile.sex;
      _sports
        ..clear()
        ..addAll(app.sports);
      _equipment.addAll(app.trainingEquipment);
      _weeklyDays = app.weeklyTrainingDays;
      if (profile.isTeenPlan) {
        _goal = UserProfile.teenGoal;
      } else if (_goals.any((g) => g.value == profile.mainGoal)) {
        _goal = profile.mainGoal;
      }
      if (_activities.any((a) => a.value == profile.activityLevel)) {
        _activity = profile.activityLevel;
      }
    }
    _weightCtrl.text = _formatWeight(_weight);
    _heightCtrl.text = _height.round().toString();
  }

  @override
  void dispose() {
    _weightCtrl.dispose();
    _heightCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  String _formatWeight(double value) =>
      value % 1 == 0 ? value.round().toString() : value.toStringAsFixed(1);

  bool get _teen => _age < 18 || (_age == 18 && _goal == UserProfile.teenGoal);
  int get _maxAge => _goal == UserProfile.teenGoal ? 18 : 120;

  void _setAge(int age) => setState(() {
    _age = age;
    _stepError = null;
    if (age < 18) {
      _goal = UserProfile.teenGoal;
      _targetWeight = null;
    } else if (age > 18 && _goal == UserProfile.teenGoal) {
      _goal = 'Mantener Peso';
    }
  });

  double? _parseNum(String raw) =>
      double.tryParse(raw.trim().replaceAll(',', '.'));

  double _defaultTargetForGoal(String goal) => switch (goal) {
    'Bajar Grasa' => (_weight - 5.0).clamp(35.0, 340.0),
    'Recomposición Corporal' => (_weight - 1.5).clamp(35.0, 340.0),
    'Aumentar Masa Muscular' => (_weight + 4.0).clamp(35.0, 340.0),
    _ => _weight,
  };

  double _clampTarget(double value) {
    if (_goal == 'Bajar Grasa') {
      return value.clamp(35.0, (_weight - 1.0).clamp(35.0, 340.0));
    }
    if (_goal == 'Aumentar Masa Muscular') {
      return value.clamp((_weight + 1.0).clamp(35.0, 340.0), 340.0);
    }
    if (_goal == 'Recomposición Corporal') {
      return value.clamp(35.0, 340.0);
    }
    return _weight;
  }

  UserProfile get _previewProfile => UserProfile(
    age: _age.toDouble(),
    weight: _weight.clamp(25.0, 350.0),
    height: _height.clamp(100.0, 250.0),
    sex: _sex ?? 'M',
    mainGoal: _teen ? UserProfile.teenGoal : _goal,
    activityLevel: _activity,
    targetWeight: _teen || _goal == 'Mantener Peso'
        ? null
        : _clampTarget(_targetWeight ?? _defaultTargetForGoal(_goal)),
    weeklyRate: _weeklyRate,
  );

  void _setWeight(double next, {bool updateText = true}) {
    final clamped = next.clamp(25.0, 350.0);
    setState(() {
      _weight = (clamped * 2).round() / 2;
      if (_targetWeight != null) {
        _targetWeight = _clampTarget(_targetWeight!);
      }
      _stepError = null;
    });
    if (updateText) {
      _weightCtrl.text = _formatWeight(_weight);
    }
  }

  void _setHeight(double next, {bool updateText = true}) {
    final clamped = next.clamp(100.0, 250.0);
    setState(() {
      _height = clamped.roundToDouble();
      _stepError = null;
    });
    if (updateText) {
      _heightCtrl.text = _height.round().toString();
    }
  }

  void _back() {
    FocusScope.of(context).unfocus();
    if (_step > 0) {
      _scrollCtrl.jumpTo(0);
      setState(() {
        _step--;
        _stepError = null;
      });
    }
  }

  Future<void> _next() async {
    FocusScope.of(context).unfocus();
    if (_step == 1 && _sex == null) {
      setState(() {
        _stepError = 'Selecciona Femenino o Masculino para ajustar el cálculo.';
      });
      return;
    }
    if (_step == 2) {
      final w = _parseNum(_weightCtrl.text);
      final h = _parseNum(_heightCtrl.text);
      if (w == null || !w.isFinite || w < 25 || w > 350) {
        setState(
          () => _stepError = 'Ingresa un peso válido entre 25 y 350 kg.',
        );
        return;
      }
      if (h == null || !h.isFinite || h < 100 || h > 250) {
        setState(
          () => _stepError = 'Ingresa una altura válida entre 100 y 250 cm.',
        );
        return;
      }
      _weight = w;
      _height = h;
    }
    if (_step == 3 && _sports.isEmpty) {
      setState(() => _stepError = 'Elige al menos un deporte o actividad.');
      return;
    }
    if (_step < _stepCount - 1) {
      _scrollCtrl.jumpTo(0);
      setState(() {
        _step++;
        _stepError = null;
      });
      return;
    }
    await _submit();
  }

  Future<void> _submit() async {
    if (_busy || _sex == null) return;
    final provider = context.read<AppProvider>();
    final data = _previewProfile;
    setState(() => _busy = true);
    try {
      await provider.saveTrainingSetup(
        sports: _sports.toList(),
        weeklyDays: _weeklyDays,
        equipment: Set.of(_equipment),
      );
      await provider.saveProfile(data);
      if (mounted && widget.editing) Navigator.pop(context);
    } catch (_) {
      if (mounted) {
        showToast(
          context,
          'No se pudo guardar el perfil. Inténtalo de nuevo.',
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

  Widget _stepBody(HelpyTokens c) {
    switch (_step) {
      case 0:
        final target = _teen || _goal == 'Mantener Peso'
            ? null
            : _clampTarget(_targetWeight ?? _defaultTargetForGoal(_goal));
        final weeks = _previewProfile.estimatedWeeksToGoal;
        return Column(
          key: const ValueKey('step-0'),
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const PageTitle(
              'Tu objetivo',
              subtitle: 'Personalizamos tu meta diaria según lo que buscas.',
            ),
            if (!widget.editing && context.read<AuthProvider>().backup != null)
              TextButton.icon(
                onPressed: _busy ? null : _restoreBackup,
                icon: const Icon(Icons.cloud_download_outlined),
                label: const Text('Recuperar mi copia privada'),
              ),
            const SizedBox(height: 16),
            for (final option in _goals) ...[
              _SelectableOptionCard(
                icon: option.icon,
                title: option.value,
                subtitle: option.subtitle,
                selected: _goal == option.value,
                onTap: () => setState(() {
                  _goal = option.value;
                  if (_goal == UserProfile.teenGoal && _age > 18) _age = 17;
                  _targetWeight = option.value == 'Mantener Peso'
                      ? null
                      : _defaultTargetForGoal(option.value);
                  _stepError = null;
                }),
              ),
              const SizedBox(height: 10),
            ],
            if (target != null) ...[
              const SizedBox(height: 4),
              AppCard(
                color: c.tint,
                padding: const EdgeInsets.all(14),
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
                                'Peso objetivo',
                                style: TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w800,
                                  color: c.ink,
                                ),
                              ),
                              Text(
                                weeks == null
                                    ? 'Ajusta tu meta en kg'
                                    : 'Plazo estimado: ~$weeks sem',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: c.inkSoft,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton.outlined(
                          onPressed: () => setState(
                            () => _targetWeight = _clampTarget(target - 0.5),
                          ),
                          style: IconButton.styleFrom(
                            minimumSize: const Size.square(34),
                            padding: EdgeInsets.zero,
                          ),
                          icon: const Icon(Icons.remove_rounded, size: 17),
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                          child: Text(
                            '${_formatWeight(target)} kg',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: c.ink,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ),
                        IconButton.outlined(
                          onPressed: () => setState(
                            () => _targetWeight = _clampTarget(target + 0.5),
                          ),
                          style: IconButton.styleFrom(
                            minimumSize: const Size.square(34),
                            padding: EdgeInsets.zero,
                          ),
                          icon: const Icon(Icons.add_rounded, size: 17),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'Ritmo semanal',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: c.inkSoft,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        for (final pace in [
                          (val: 0.25, label: '0,25 kg · Suave'),
                          (val: 0.5, label: '0,5 kg · Óptimo'),
                          (val: 0.75, label: '0,75 kg · Intenso'),
                        ])
                          ChoiceChip(
                            label: Text(pace.label),
                            selected: (_weeklyRate - pace.val).abs() < 0.05,
                            onSelected: (_) =>
                                setState(() => _weeklyRate = pace.val),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ],
        );
      case 1:
        return Column(
          key: const ValueKey('step-1'),
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const PageTitle(
              'Perfil base',
              subtitle: 'Sexo de referencia y edad para la fórmula metabólica.',
            ),
            const SizedBox(height: 18),
            LayoutBuilder(
              builder: (_, box) {
                final sideBySide = box.maxWidth >= 260;
                final female = _SexChoiceCard(
                  label: 'Femenino',
                  icon: Icons.female_rounded,
                  selected: _sex == 'F',
                  onTap: () => setState(() {
                    _sex = 'F';
                    _stepError = null;
                  }),
                );
                final male = _SexChoiceCard(
                  label: 'Masculino',
                  icon: Icons.male_rounded,
                  selected: _sex == 'M',
                  onTap: () => setState(() {
                    _sex = 'M';
                    _stepError = null;
                  }),
                );
                if (sideBySide) {
                  return Row(
                    children: [
                      Expanded(child: female),
                      const SizedBox(width: 10),
                      Expanded(child: male),
                    ],
                  );
                }
                return Column(
                  children: [female, const SizedBox(height: 10), male],
                );
              },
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
                          'Edad',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: c.inkSoft,
                          ),
                        ),
                      ),
                      Text(
                        '$_age años',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          color: c.ink,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Slider(
                    value: _age.toDouble(),
                    min: 16,
                    max: _maxAge.toDouble(),
                    activeColor: c.accent,
                    inactiveColor: c.tint,
                    onChanged: (v) => _setAge(v.round()),
                  ),
                  Row(
                    children: [
                      OutlinedButton(
                        onPressed: _age <= 16 ? null : () => _setAge(_age - 1),
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(44, 40),
                          padding: EdgeInsets.zero,
                        ),
                        child: const Tooltip(
                          message: 'Reducir edad',
                          child: Icon(Icons.remove_rounded),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          '16 – $_maxAge años',
                          textAlign: TextAlign.center,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 12, color: c.inkSoft),
                        ),
                      ),
                      const SizedBox(width: 8),
                      OutlinedButton(
                        onPressed: _age >= _maxAge
                            ? null
                            : () => _setAge(_age + 1),
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(44, 40),
                          padding: EdgeInsets.zero,
                        ),
                        child: const Tooltip(
                          message: 'Aumentar edad',
                          child: Icon(Icons.add_rounded),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        );
      case 2:
        final bmi = _previewProfile.bmi;
        return Column(
          key: const ValueKey('step-2'),
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const PageTitle(
              'Tus medidas',
              subtitle: 'Ajusta con los controles o escribe el valor exacto.',
            ),
            const SizedBox(height: 16),
            _InteractiveMeasureCard(
              title: 'Peso',
              unit: 'kg',
              valueLabel: '${_formatWeight(_weight)} kg',
              controller: _weightCtrl,
              sliderValue: _weight.clamp(35.0, 180.0),
              minSlider: 35,
              maxSlider: 180,
              decimal: true,
              onSliderChanged: (v) => _setWeight(v),
              onMinus: () => _setWeight(_weight - 0.5),
              onPlus: () => _setWeight(_weight + 0.5),
              onTextChanged: (raw) {
                final v = _parseNum(raw);
                if (v != null && v.isFinite && v >= 25 && v <= 350) {
                  setState(() {
                    _weight = v;
                    _stepError = null;
                  });
                }
              },
            ),
            const SizedBox(height: 12),
            _InteractiveMeasureCard(
              title: 'Altura',
              unit: 'cm',
              valueLabel: '${_height.round()} cm',
              controller: _heightCtrl,
              sliderValue: _height.clamp(130.0, 220.0),
              minSlider: 130,
              maxSlider: 220,
              decimal: false,
              onSliderChanged: (v) => _setHeight(v),
              onMinus: () => _setHeight(_height - 1),
              onPlus: () => _setHeight(_height + 1),
              onTextChanged: (raw) {
                final v = _parseNum(raw);
                if (v != null && v.isFinite && v >= 100 && v <= 250) {
                  setState(() {
                    _height = v;
                    _stepError = null;
                  });
                }
              },
            ),
            const SizedBox(height: 12),
            AppCard(
              color: c.tint,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                children: [
                  Icon(
                    Icons.monitor_weight_outlined,
                    size: 20,
                    color: c.accent,
                  ),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Text(
                      'IMC estimado',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                  Flexible(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerRight,
                      child: Text(
                        '${bmi.toStringAsFixed(1)} · ${_previewProfile.bmiCategory}',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: c.accent,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
      case 3:
        return Column(
          key: const ValueKey('step-3'),
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const PageTitle(
              'Deporte y frecuencia',
              subtitle: 'Elige todos los deportes o actividades que practicas.',
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                for (final sport in {..._sportOptions, ..._sports})
                  FilterChip(
                    label: Text(sport),
                    selected: _sports.contains(sport),
                    onSelected: (selected) => setState(() {
                      if (selected) {
                        _sports.add(sport);
                      } else {
                        _sports.remove(sport);
                      }
                      _stepError = null;
                    }),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            AppCard(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Días por semana',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: c.inkSoft,
                      ),
                    ),
                  ),
                  IconButton.outlined(
                    tooltip: 'Reducir días de entrenamiento',
                    onPressed: _weeklyDays <= 1
                        ? null
                        : () => setState(() => _weeklyDays--),
                    style: IconButton.styleFrom(
                      minimumSize: const Size.square(34),
                      padding: EdgeInsets.zero,
                    ),
                    icon: const Icon(Icons.remove_rounded, size: 17),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    child: Text(
                      '$_weeklyDays d',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: c.ink,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                  IconButton.outlined(
                    tooltip: 'Aumentar días de entrenamiento',
                    onPressed: _weeklyDays >= 7
                        ? null
                        : () => setState(() => _weeklyDays++),
                    style: IconButton.styleFrom(
                      minimumSize: const Size.square(34),
                      padding: EdgeInsets.zero,
                    ),
                    icon: const Icon(Icons.add_rounded, size: 17),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            const PageTitle(
              'Nivel de actividad',
              subtitle: 'Describe cuánto te mueves en una semana normal.',
            ),
            const SizedBox(height: 12),
            for (final item in _activities) ...[
              _SelectableOptionCard(
                icon: Icons.directions_run_rounded,
                title: item.value,
                subtitle: item.subtitle,
                selected: _activity == item.value,
                compact: true,
                onTap: () => setState(() {
                  _activity = item.value;
                  _stepError = null;
                }),
              ),
              const SizedBox(height: 8),
            ],
          ],
        );
      default:
        final preview = _previewProfile;
        return Column(
          key: const ValueKey('step-4'),
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const PageTitle(
              'Equipo disponible',
              subtitle:
                  'Marca lo que puedes usar para entrenar. Puedes continuar sin equipo.',
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                for (final item in _equipmentOptions.entries)
                  FilterChip(
                    label: Text(item.value),
                    selected: _equipment.contains(item.key),
                    onSelected: (selected) => setState(() {
                      if (selected) {
                        _equipment.add(item.key);
                      } else {
                        _equipment.remove(item.key);
                      }
                    }),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            if (_teen)
              const AppCard(
                child: Text(
                  'Tu plan acompaña tu etapa de crecimiento con comidas regulares, actividad que disfrutes y descanso. Puedes llevar un diario de tus comidas y entrenos.',
                ),
              )
            else
              BezelCard(
                outerColor: c.bezelOuter,
                outerBorderColor: c.border,
                color: c.surface,
                innerBorderColor: c.border,
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Meta diaria estimada',
                            style: TextStyle(
                              color: c.inkSoft,
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        const LogoMark(size: 20),
                      ],
                    ),
                    const SizedBox(height: 6),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        children: [
                          Text(
                            '${preview.targetCalories}',
                            style: TextStyle(
                              color: c.ink,
                              fontSize: 34,
                              height: 1.0,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -1.0,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                          const SizedBox(width: 5),
                          Text(
                            'kcal / día',
                            style: TextStyle(
                              color: c.inkSoft,
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      children: [
                        PillBadge(label: 'TMB ${preview.bmr.round()} kcal'),
                        PillBadge(label: 'Gasto ${preview.tdee.round()} kcal'),
                        if (preview.targetWeight != null)
                          PillBadge(
                            label:
                                'Meta ${_formatWeight(preview.targetWeight!)} kg${preview.estimatedWeeksToGoal != null ? ' · ~${preview.estimatedWeeksToGoal} sem' : ''}',
                            background: c.tint,
                            foreground: c.lime,
                          ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: _PlanMacroChip(
                            label: 'Proteína',
                            grams: preview.proteinGoal,
                            color: c.protein,
                            iconWidget: ProteinMeatIcon(
                              size: 14,
                              color: c.protein,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: _PlanMacroChip(
                            label: 'Carbos',
                            grams: preview.carbsGoal,
                            color: c.carbs,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: _PlanMacroChip(
                            label: 'Grasas',
                            grams: preview.fatGoal,
                            color: c.fat,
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
  }

  @override
  Widget build(BuildContext context) {
    final c = HelpyTokens.of(context);
    final header = Padding(
      padding: const EdgeInsets.fromLTRB(22, 12, 22, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 4,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (!widget.editing) ...[
                    const LogoMark(size: 32),
                    const SizedBox(width: 8),
                  ],
                  Text(
                    'Paso ${_step + 1} de $_stepCount',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: c.inkSoft,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
              if (!widget.editing)
                TextButton(
                  style: TextButton.styleFrom(
                    minimumSize: Size.zero,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 4,
                    ),
                  ),
                  onPressed: _busy
                      ? null
                      : () async {
                          try {
                            await context.read<AuthProvider>().logout();
                          } catch (_) {
                            if (context.mounted) {
                              showToast(
                                context,
                                'No se pudo cerrar la sesión.',
                                error: true,
                              );
                            }
                          }
                        },
                  child: const Text('Volver a inicio'),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              for (var i = 0; i < _stepCount; i++) ...[
                if (i > 0) const SizedBox(width: 6),
                Expanded(
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 220),
                    height: 5,
                    decoration: BoxDecoration(
                      color: i <= _step ? c.accent : c.tint,
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );

    return Scaffold(
      appBar: widget.editing
          ? AppBar(title: const Text('Editar perfil'))
          : null,
      body: SafeArea(
        top: !widget.editing,
        child: ResponsiveBody(
          child: Column(
            children: [
              header,
              Expanded(
                child: ListView(
                  controller: _scrollCtrl,
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: const EdgeInsets.fromLTRB(22, 8, 22, 20),
                  children: [
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 200),
                      child: _stepBody(c),
                    ),
                    if (_stepError case final error?) ...[
                      const SizedBox(height: 12),
                      Semantics(
                        liveRegion: true,
                        child: AppCard(
                          color: c.dangerFill,
                          borderColor: c.danger.withValues(alpha: 0.4),
                          padding: const EdgeInsets.all(12),
                          child: Text(
                            error,
                            style: TextStyle(color: c.danger, fontSize: 13),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(22, 6, 22, 16),
                child: Row(
                  children: [
                    if (_step > 0) ...[
                      Expanded(
                        flex: 2,
                        child: OutlinedButton(
                          onPressed: _busy ? null : _back,
                          child: const Text('Anterior'),
                        ),
                      ),
                      const SizedBox(width: 10),
                    ],
                    Expanded(
                      flex: 3,
                      child: FilledButton(
                        onPressed: _busy ? null : _next,
                        child: Text(
                          _busy
                              ? 'Guardando…'
                              : _step < _stepCount - 1
                              ? 'Continuar'
                              : 'Guardar perfil',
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

class _SelectableOptionCard extends StatelessWidget {
  const _SelectableOptionCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onTap,
    this.compact = false,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final bool selected;
  final VoidCallback onTap;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final c = HelpyTokens.of(context);
    return AppCard(
      color: selected ? c.tint : c.surface,
      borderColor: selected ? c.accent : c.border,
      padding: EdgeInsets.symmetric(
        horizontal: 14,
        vertical: compact ? 11 : 14,
      ),
      onTap: onTap,
      child: Row(
        children: [
          DecoratedBox(
            decoration: BoxDecoration(
              color: selected ? c.accent : c.tint,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Padding(
              padding: EdgeInsets.all(compact ? 8 : 10),
              child: Icon(
                icon,
                size: compact ? 18 : 21,
                color: selected ? c.onAccent : c.accent,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                    color: c.ink,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: TextStyle(fontSize: 12.5, color: c.inkSoft),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Icon(
            selected
                ? Icons.check_circle_rounded
                : Icons.radio_button_unchecked_rounded,
            color: selected ? c.accent : c.border,
            size: 20,
          ),
        ],
      ),
    );
  }
}

class _SexChoiceCard extends StatelessWidget {
  const _SexChoiceCard({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = HelpyTokens.of(context);
    return AppCard(
      color: selected ? c.tint : c.surface,
      borderColor: selected ? c.accent : c.border,
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
      onTap: onTap,
      child: Column(
        children: [
          Icon(icon, size: 28, color: selected ? c.lime : c.accent),
          const SizedBox(height: 6),
          Text(
            label,
            style: TextStyle(
              fontSize: 14.5,
              fontWeight: FontWeight.w700,
              color: c.ink,
            ),
          ),
        ],
      ),
    );
  }
}

class _InteractiveMeasureCard extends StatelessWidget {
  const _InteractiveMeasureCard({
    required this.title,
    required this.unit,
    required this.valueLabel,
    required this.controller,
    required this.sliderValue,
    required this.minSlider,
    required this.maxSlider,
    required this.decimal,
    required this.onSliderChanged,
    required this.onMinus,
    required this.onPlus,
    required this.onTextChanged,
  });

  final String title;
  final String unit;
  final String valueLabel;
  final TextEditingController controller;
  final double sliderValue;
  final double minSlider;
  final double maxSlider;
  final bool decimal;
  final ValueChanged<double> onSliderChanged;
  final VoidCallback onMinus;
  final VoidCallback onPlus;
  final ValueChanged<String> onTextChanged;

  @override
  Widget build(BuildContext context) {
    final c = HelpyTokens.of(context);
    return AppCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: c.inkSoft,
                  ),
                ),
              ),
              Text(
                valueLabel,
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: c.ink,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Slider(
            value: sliderValue,
            min: minSlider,
            max: maxSlider,
            activeColor: c.accent,
            inactiveColor: c.tint,
            onChanged: onSliderChanged,
          ),
          Row(
            children: [
              OutlinedButton(
                onPressed: onMinus,
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(46, 46),
                  padding: EdgeInsets.zero,
                ),
                child: Tooltip(
                  message: 'Reducir $title',
                  child: const Icon(Icons.remove_rounded),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TextField(
                  controller: controller,
                  keyboardType: TextInputType.numberWithOptions(
                    decimal: decimal,
                  ),
                  textAlign: TextAlign.center,
                  onChanged: onTextChanged,
                  decoration: InputDecoration(
                    labelText: '$title ($unit)',
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 12,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              OutlinedButton(
                onPressed: onPlus,
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(46, 46),
                  padding: EdgeInsets.zero,
                ),
                child: Tooltip(
                  message: 'Aumentar $title',
                  child: const Icon(Icons.add_rounded),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PlanMacroChip extends StatelessWidget {
  const _PlanMacroChip({
    required this.label,
    required this.grams,
    required this.color,
    this.iconWidget,
  });

  final String label;
  final int grams;
  final Color color;
  final Widget? iconWidget;

  @override
  Widget build(BuildContext context) {
    final c = HelpyTokens.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: c.tint,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: c.border),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (iconWidget != null) ...[
                  iconWidget!,
                  const SizedBox(width: 4),
                ],
                Flexible(
                  child: Text(
                    '${grams}g',
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: c.ink,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 2),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
