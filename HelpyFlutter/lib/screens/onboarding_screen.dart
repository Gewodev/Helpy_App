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
  static const _goals = [
    (
      value: 'Bajar Grasa',
      subtitle: 'Déficit ligero protegiendo masa muscular.',
      icon: Icons.trending_down_rounded,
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
  ];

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

  int _step = 0;
  int _age = 26;
  double _weight = 70.0;
  double _height = 170.0;
  String? _sex;
  String _goal = 'Mantener Peso';
  String _activity = 'Ligeramente Activo';
  String? _stepError;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    if (widget.editing) {
      final profile = context.read<AppProvider>().profile;
      _age = profile.age.round().clamp(18, 120);
      _weight = profile.weight.clamp(25.0, 350.0);
      _height = profile.height.clamp(100.0, 250.0);
      _sex = profile.sex;
      if (_goals.any((g) => g.value == profile.mainGoal)) {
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
    super.dispose();
  }

  String _formatWeight(double value) =>
      value % 1 == 0 ? value.round().toString() : value.toStringAsFixed(1);

  double? _parseNum(String raw) =>
      double.tryParse(raw.trim().replaceAll(',', '.'));

  UserProfile get _previewProfile => UserProfile(
    age: _age.toDouble(),
    weight: _weight.clamp(25.0, 350.0),
    height: _height.clamp(100.0, 250.0),
    sex: _sex ?? 'M',
    mainGoal: _goal,
    activityLevel: _activity,
  );

  void _setWeight(double next, {bool updateText = true}) {
    final clamped = next.clamp(25.0, 350.0);
    setState(() {
      _weight = (clamped * 2).round() / 2;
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
    if (_step < 3) {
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
    final data = UserProfile(
      age: _age.toDouble(),
      weight: _weight,
      height: _height,
      sex: _sex!,
      mainGoal: _goal,
      activityLevel: _activity,
    );
    setState(() => _busy = true);
    try {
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

  Widget _stepBody() {
    switch (_step) {
      case 0:
        return Column(
          key: const ValueKey('step-0'),
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const PageTitle(
              'Tu objetivo',
              subtitle: 'Personalizamos tu meta diaria según lo que buscas.',
            ),
            const SizedBox(height: 18),
            for (final option in _goals) ...[
              _SelectableOptionCard(
                icon: option.icon,
                title: option.value,
                subtitle: option.subtitle,
                selected: _goal == option.value,
                onTap: () => setState(() {
                  _goal = option.value;
                  _stepError = null;
                }),
              ),
              const SizedBox(height: 10),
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
                      const Expanded(
                        child: Text(
                          'Edad',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: inkSoft,
                          ),
                        ),
                      ),
                      Text(
                        '$_age años',
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          color: ink,
                          fontFeatures: [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Slider(
                    value: _age.toDouble(),
                    min: 18,
                    max: 120,
                    activeColor: accent,
                    inactiveColor: fill,
                    onChanged: (v) => setState(() {
                      _age = v.round();
                      _stepError = null;
                    }),
                  ),
                  Row(
                    children: [
                      OutlinedButton(
                        onPressed: _age <= 18
                            ? null
                            : () => setState(() => _age--),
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
                      const Expanded(
                        child: Text(
                          '18 – 120 años',
                          textAlign: TextAlign.center,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 12, color: inkSoft),
                        ),
                      ),
                      const SizedBox(width: 8),
                      OutlinedButton(
                        onPressed: _age >= 120
                            ? null
                            : () => setState(() => _age++),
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
              color: fill,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                children: [
                  const Icon(
                    Icons.monitor_weight_outlined,
                    size: 20,
                    color: accent,
                  ),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Text(
                      'IMC estimado',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                  Text(
                    bmi.toStringAsFixed(1),
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: accent,
                      fontFeatures: [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
      default:
        final preview = _previewProfile;
        return Column(
          key: const ValueKey('step-3'),
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const PageTitle(
              'Nivel de actividad',
              subtitle: 'Define cuánta energía consumes en una semana normal.',
            ),
            const SizedBox(height: 16),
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
            const SizedBox(height: 10),
            AppCard(
              color: accent,
              borderColor: accent,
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
                            color: surface.withValues(alpha: 0.85),
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      const HelpySmileMark(size: 20, color: lime),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '${preview.targetCalories} kcal',
                    style: const TextStyle(
                      color: surface,
                      fontSize: 30,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.8,
                      fontFeatures: [FontFeature.tabularFigures()],
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Proteínas ${preview.proteinGoal} g · Carbos ${preview.carbsGoal} g · Grasas ${preview.fatGoal} g',
                    style: TextStyle(
                      color: lime.withValues(alpha: 0.95),
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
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
                    'Paso ${_step + 1} de 4',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: inkSoft,
                      fontFeatures: [FontFeature.tabularFigures()],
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
              for (var i = 0; i < 4; i++) ...[
                if (i > 0) const SizedBox(width: 6),
                Expanded(
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 220),
                    height: 5,
                    decoration: BoxDecoration(
                      color: i <= _step ? accent : fill,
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
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: const EdgeInsets.fromLTRB(22, 8, 22, 20),
                  children: [
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 200),
                      child: _stepBody(),
                    ),
                    if (_stepError case final error?) ...[
                      const SizedBox(height: 12),
                      Semantics(
                        liveRegion: true,
                        child: AppCard(
                          color: warningFill,
                          borderColor: danger.withValues(alpha: 0.35),
                          padding: const EdgeInsets.all(12),
                          child: Text(
                            error,
                            style: const TextStyle(color: danger, fontSize: 13),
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
                              : _step < 3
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
  Widget build(BuildContext context) => AppCard(
    color: selected ? fill : surface,
    borderColor: selected ? accent : line,
    padding: EdgeInsets.symmetric(horizontal: 14, vertical: compact ? 11 : 14),
    onTap: onTap,
    child: Row(
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            color: selected ? accent : fill,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Padding(
            padding: EdgeInsets.all(compact ? 8 : 10),
            child: Icon(
              icon,
              size: compact ? 18 : 21,
              color: selected ? lime : accent,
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
                style: const TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: const TextStyle(fontSize: 12.5, color: inkSoft),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        Icon(
          selected
              ? Icons.check_circle_rounded
              : Icons.radio_button_unchecked_rounded,
          color: selected ? accent : line,
          size: 20,
        ),
      ],
    ),
  );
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
  Widget build(BuildContext context) => AppCard(
    color: selected ? accent : surface,
    borderColor: selected ? accent : line,
    padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
    onTap: onTap,
    child: Column(
      children: [
        Icon(icon, size: 28, color: selected ? lime : accent),
        const SizedBox(height: 6),
        Text(
          label,
          style: TextStyle(
            fontSize: 14.5,
            fontWeight: FontWeight.w700,
            color: selected ? surface : ink,
          ),
        ),
      ],
    ),
  );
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
  Widget build(BuildContext context) => AppCard(
    padding: const EdgeInsets.all(16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                title,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: inkSoft,
                ),
              ),
            ),
            Text(
              valueLabel,
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: ink,
                fontFeatures: [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Slider(
          value: sliderValue,
          min: minSlider,
          max: maxSlider,
          activeColor: accent,
          inactiveColor: fill,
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
                keyboardType: TextInputType.numberWithOptions(decimal: decimal),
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
