import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/food_log.dart';
import '../models/food_result.dart';
import '../providers/app_provider.dart';
import '../theme/app_colors.dart';
import '../widgets/common_widgets.dart';

Future<bool> openFoodEditor(
  BuildContext context,
  DateTime day, {
  FoodResult? food,
  String? initialName,
  Uint8List? photo,
  String? initialMealType,
}) async {
  return await Navigator.of(context).push<bool>(
        MaterialPageRoute(
          builder: (_) => FoodEditor(
            day: day,
            food: food,
            initialName: initialName,
            photo: photo,
            initialMealType: initialMealType,
          ),
        ),
      ) ??
      false;
}

class FoodEditor extends StatefulWidget {
  const FoodEditor({
    super.key,
    required this.day,
    this.food,
    this.initialName,
    this.photo,
    this.initialMealType,
  });

  final DateTime day;
  final FoodResult? food;
  final String? initialName;
  final Uint8List? photo;
  final String? initialMealType;

  @override
  State<FoodEditor> createState() => _FoodEditorState();
}

class _FoodEditorState extends State<FoodEditor> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(
    text: widget.food?.name ?? widget.initialName,
  );
  late final _portion = TextEditingController(text: _byWeight ? '100' : '1');
  final _calories = TextEditingController();
  final _protein = TextEditingController();
  final _carbs = TextEditingController();
  final _fat = TextEditingController();
  late String _mealType =
      widget.initialMealType ?? defaultMealTypeForTime(DateTime.now());
  bool _busy = false;
  bool _manualOverride = false;

  bool get _byWeight =>
      widget.food?.serving == '100 g' || widget.food?.serving == '100 ml';
  double? _number(String? raw) =>
      double.tryParse((raw ?? '').trim().replaceAll(',', '.'));
  String _fmt(double v) => v == v.roundToDouble() ? '${v.round()}' : '$v';

  @override
  void initState() {
    super.initState();
    _applyPortion();
    _portion.addListener(_applyPortion);
    _protein.addListener(_refreshVisual);
    _carbs.addListener(_refreshVisual);
    _fat.addListener(_refreshVisual);
    _calories.addListener(_refreshVisual);
  }

  void _refreshVisual() {
    if (mounted) setState(() {});
  }

  void _applyPortion() {
    final amount = _number(_portion.text);
    final food = widget.food;
    if (amount == null ||
        !amount.isFinite ||
        amount <= 0 ||
        amount > (_byWeight ? 2000 : 20) ||
        food == null) {
      return;
    }
    final totals = food.forPortion(amount);
    _calories.text = '${totals.calories}';
    _protein.text = '${totals.protein}';
    _carbs.text = '${totals.carbs}';
    _fat.text = '${totals.fat}';
  }

  void _stepPortion(double delta) {
    final current = _number(_portion.text) ?? (_byWeight ? 100 : 1);
    final next = (current + delta).clamp(_byWeight ? 10.0 : 0.25, 2000.0);
    _portion.text = _fmt(double.parse(next.toStringAsFixed(2)));
  }

  @override
  void dispose() {
    _portion.removeListener(_applyPortion);
    _protein.removeListener(_refreshVisual);
    _carbs.removeListener(_refreshVisual);
    _fat.removeListener(_refreshVisual);
    _calories.removeListener(_refreshVisual);
    for (final controller in [
      _name,
      _portion,
      _calories,
      _protein,
      _carbs,
      _fat,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (_busy || !_form.currentState!.validate()) return;
    final provider = context.read<AppProvider>();
    final now = DateTime.now();
    final date = isSameDay(widget.day, now)
        ? now
        : DateTime(widget.day.year, widget.day.month, widget.day.day, 12);
    setState(() => _busy = true);
    try {
      await provider.addFood(
        _name.text.trim(),
        _number(_calories.text)!.round(),
        _number(_protein.text)?.round() ?? 0,
        _number(_carbs.text)?.round() ?? 0,
        _number(_fat.text)?.round() ?? 0,
        at: date,
        photo: widget.photo,
        mealType: _mealType,
      );
      if (mounted) Navigator.pop(context, true);
    } catch (_) {
      if (!mounted) return;
      setState(() => _busy = false);
      showToast(
        context,
        'No se pudo guardar el alimento. Inténtalo de nuevo.',
        error: true,
      );
    }
  }

  Widget _field(
    TextEditingController controller,
    String label,
    double max, {
    bool isRequired = false,
    double min = 0,
    Color? indicator,
  }) => TextFormField(
    controller: controller,
    keyboardType: const TextInputType.numberWithOptions(decimal: true),
    decoration: InputDecoration(
      labelText: label,
      prefixIcon: indicator == null
          ? null
          : Padding(
              padding: const EdgeInsets.only(left: 14, right: 8),
              child: Icon(Icons.circle, size: 10, color: indicator),
            ),
      prefixIconConstraints: indicator == null
          ? null
          : const BoxConstraints(minWidth: 28, minHeight: 20),
    ),
    validator: (raw) {
      if (!isRequired && (raw?.trim().isEmpty ?? true)) return null;
      final value = _number(raw);
      return value == null || !value.isFinite || value < min || value > max
          ? 'Ingresa un valor entre ${_fmt(min)} y ${_fmt(max)}.'
          : null;
    },
  );

  static String _nutritionHighlight(
    double pKcal,
    double cKcal,
    double fKcal,
    double total,
  ) {
    if (total <= 0) return 'Balanceado';
    if (pKcal / total >= 0.30) return 'Alto en proteína';
    if (cKcal / total >= 0.55) return 'Fuente de carbohidratos';
    if (fKcal / total >= 0.55) return 'Grasas saludables';
    return 'Balanceado';
  }

  @override
  Widget build(BuildContext context) {
    final c = HelpyTokens.of(context);
    final food = widget.food;
    final isEstimate = food?.source?.startsWith('Estimación') ?? false;
    final portionLabel = _byWeight
        ? 'Cantidad (${food!.serving!.split(' ').last})'
        : 'Porciones';
    final presets = _byWeight
        ? const [
            (label: '50 g', value: 50.0),
            (label: '100 g', value: 100.0),
            (label: '150 g', value: 150.0),
            (label: '200 g', value: 200.0),
          ]
        : const [
            (label: '0,5×', value: 0.5),
            (label: '1×', value: 1.0),
            (label: '1,5×', value: 1.5),
            (label: '2×', value: 2.0),
          ];

    final pVal = (_number(_protein.text) ?? 0).clamp(0.0, 2000.0);
    final cVal = (_number(_carbs.text) ?? 0).clamp(0.0, 2000.0);
    final fVal = (_number(_fat.text) ?? 0).clamp(0.0, 2000.0);
    final pKcal = pVal * 4;
    final cKcal = cVal * 4;
    final fKcal = fVal * 9;
    final totalMacroKcal = pKcal + cKcal + fKcal;
    final energyVal = (_number(_calories.text) ?? totalMacroKcal).round();

    final ingredientLines =
        food?.details
            ?.split('\n')
            .map((line) => line.trim())
            .where((line) => line.isNotEmpty)
            .toList() ??
        const [];
    final text = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Confirmar alimento')),
      body: SafeArea(
        top: false,
        child: ResponsiveBody(
          child: Form(
            key: _form,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 36),
              children: [
                if (widget.photo case final photo?) ...[
                  ClipRRect(
                    borderRadius: BorderRadius.circular(20),
                    child: Stack(
                      children: [
                        Image.memory(
                          photo,
                          width: double.infinity,
                          height: 176,
                          fit: BoxFit.cover,
                          semanticLabel: 'Foto del alimento',
                        ),
                        if (isEstimate)
                          Positioned(
                            top: 12,
                            left: 12,
                            child: PillBadge(
                              label: 'Estimación visual',
                              icon: Icons.auto_awesome_outlined,
                              background: c.accent,
                              foreground: c.onAccent,
                              borderColor: c.border,
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                ],
                if (food != null) ...[
                  AppCard(
                    color: isEstimate ? c.warningFill : c.tint,
                    borderColor: isEstimate
                        ? c.warning.withValues(alpha: 0.3)
                        : c.border,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(
                              isEstimate
                                  ? Icons.visibility_outlined
                                  : Icons.tune_rounded,
                              size: 18,
                              color: isEstimate ? c.warning : c.accent,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                isEstimate
                                    ? 'Estimación visual orientativa'
                                    : 'Resumen de la porción',
                                style: TextStyle(
                                  fontWeight: FontWeight.w800,
                                  color: isEstimate ? c.warning : c.accent,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          isEstimate
                              ? '${food.calories.round()} kcal aproximadas (${food.serving ?? 'porción'}). Es una estimación visual orientativa: revisa la porción y los valores antes de guardar.'
                              : '${food.calories.round()} kcal por ${food.serving ?? 'porción'}${food.brand != null && food.brand!.isNotEmpty ? ' · ${food.brand}' : ''}. Ajusta la cantidad antes de guardar.',
                          style: TextStyle(
                            color: isEstimate ? c.warning : c.inkSoft,
                          ),
                        ),
                        if (ingredientLines.isNotEmpty) ...[
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: [
                              for (final line in ingredientLines)
                                DecoratedBox(
                                  decoration: BoxDecoration(
                                    color: c.surface,
                                    borderRadius: BorderRadius.circular(999),
                                    border: Border.all(color: c.border),
                                  ),
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 5,
                                    ),
                                    child: Text(
                                      line,
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                        color: c.ink,
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                ],
                if (food == null || _manualOverride) ...[
                  TextFormField(
                    controller: _name,
                    decoration: const InputDecoration(
                      labelText: 'Nombre del alimento',
                    ),
                    maxLength: 100,
                    validator: (value) => (value?.trim().isEmpty ?? true)
                        ? 'Ingresa un nombre.'
                        : null,
                  ),
                  const SizedBox(height: 10),
                ] else ...[
                  Text(food.name, style: text.headlineSmall),
                  const SizedBox(height: 12),
                ],
                if (totalMacroKcal > 0) ...[
                  BezelCard(
                    outerColor: c.bezelOuter,
                    outerBorderColor: c.border,
                    color: c.surface,
                    innerBorderColor: c.border,
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Balance de energía',
                                    style: TextStyle(
                                      color: c.inkSoft,
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  PillBadge(
                                    label: _nutritionHighlight(
                                      pKcal,
                                      cKcal,
                                      fKcal,
                                      totalMacroKcal,
                                    ),
                                    background: c.tint,
                                    foreground: c.accent,
                                  ),
                                ],
                              ),
                            ),
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.baseline,
                              textBaseline: TextBaseline.alphabetic,
                              children: [
                                Text(
                                  '$energyVal',
                                  style: TextStyle(
                                    color: c.ink,
                                    fontSize: 28,
                                    height: 1.0,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: -0.9,
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  'kcal',
                                  style: TextStyle(
                                    color: c.inkSoft,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            Expanded(
                              child: _EditorMacroRing(
                                label: 'Proteínas',
                                grams: pVal.round(),
                                ratio: pKcal / totalMacroKcal,
                                color: c.protein,
                                iconWidget: ProteinMeatIcon(
                                  size: 13,
                                  color: c.protein,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: _EditorMacroRing(
                                label: 'Carbos',
                                grams: cVal.round(),
                                ratio: cKcal / totalMacroKcal,
                                color: c.carbs,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: _EditorMacroRing(
                                label: 'Grasas',
                                grams: fVal.round(),
                                ratio: fKcal / totalMacroKcal,
                                color: c.fat,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(999),
                          child: SizedBox(
                            height: 6,
                            child: Row(
                              children: [
                                if (pKcal > 0)
                                  Expanded(
                                    flex: pKcal.round().clamp(1, 10000),
                                    child: ColoredBox(color: c.protein),
                                  ),
                                if (cKcal > 0)
                                  Expanded(
                                    flex: cKcal.round().clamp(1, 10000),
                                    child: ColoredBox(color: c.carbs),
                                  ),
                                if (fKcal > 0)
                                  Expanded(
                                    flex: fKcal.round().clamp(1, 10000),
                                    child: ColoredBox(color: c.fat),
                                  ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 12,
                          runSpacing: 4,
                          children: [
                            _LegendPct(
                              'Proteínas',
                              (pKcal * 100 / totalMacroKcal).round(),
                              c.protein,
                            ),
                            _LegendPct(
                              'Carbos',
                              (cKcal * 100 / totalMacroKcal).round(),
                              c.carbs,
                            ),
                            _LegendPct(
                              'Grasas',
                              (fKcal * 100 / totalMacroKcal).round(),
                              c.fat,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                ],
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text('Momento del día', style: text.titleMedium),
                ),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final slot in kMealSlots)
                      ChoiceChip(
                        avatar: Icon(
                          slot.icon,
                          size: 16,
                          color: _mealType == slot.id ? c.onAccent : c.inkSoft,
                        ),
                        label: Text(slot.label),
                        selected: _mealType == slot.id,
                        onSelected: (_) => setState(() => _mealType = slot.id),
                      ),
                  ],
                ),
                const SizedBox(height: 14),
                if (food != null) ...[
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      IconButton.outlined(
                        tooltip: 'Reducir cantidad',
                        onPressed: () => _stepPortion(_byWeight ? -25 : -0.5),
                        icon: const Icon(Icons.remove_rounded),
                        style: IconButton.styleFrom(
                          minimumSize: const Size.square(50),
                          side: BorderSide(color: c.border),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _field(
                          _portion,
                          portionLabel,
                          _byWeight ? 2000 : 20,
                          min: .1,
                          isRequired: true,
                        ),
                      ),
                      const SizedBox(width: 8),
                      IconButton.outlined(
                        tooltip: 'Aumentar cantidad',
                        onPressed: () => _stepPortion(_byWeight ? 25 : 0.5),
                        icon: const Icon(Icons.add_rounded),
                        style: IconButton.styleFrom(
                          minimumSize: const Size.square(50),
                          side: BorderSide(color: c.border),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Builder(
                    builder: (context) {
                      final sliderMin = _byWeight ? 25.0 : 0.5;
                      final sliderMax = _byWeight ? 500.0 : 4.0;
                      final sliderVal = (_number(_portion.text) ?? sliderMin)
                          .clamp(sliderMin, sliderMax)
                          .toDouble();
                      return Slider(
                        value: sliderVal,
                        min: sliderMin,
                        max: sliderMax,
                        divisions: _byWeight ? 19 : 7,
                        label: _fmt(sliderVal),
                        onChanged: (v) => _portion.text = _fmt(
                          double.parse(v.toStringAsFixed(2)),
                        ),
                      );
                    },
                  ),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (final preset in presets)
                        ChoiceChip(
                          label: Text(preset.label),
                          selected:
                              (_number(_portion.text) ?? -1) == preset.value,
                          onSelected: (_) => _portion.text = _fmt(preset.value),
                        ),
                    ],
                  ),
                  const SizedBox(height: 14),
                ],
                ActionPillButton(
                  label: _busy
                      ? 'Guardando…'
                      : 'Agregar a ${mealSlotFor(_mealType).label}',
                  busy: _busy,
                  icon: Icons.add_rounded,
                  onPressed: _busy ? null : _save,
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Valores de la porción',
                        style: text.titleMedium,
                      ),
                    ),
                    if (food != null && !_manualOverride)
                      TextButton.icon(
                        onPressed: () => setState(() => _manualOverride = true),
                        icon: const Icon(Icons.tune_rounded, size: 16),
                        label: const Text('Ajustar valores'),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                if (food != null && !_manualOverride) ...[
                  Row(
                    children: [
                      Expanded(
                        child: _MacroChipBox(
                          'Energía',
                          energyVal,
                          c.accent,
                          unit: 'kcal',
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _MacroChipBox(
                          'Proteínas',
                          pVal.round(),
                          c.protein,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: _MacroChipBox('Carbos', cVal.round(), c.carbs),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _MacroChipBox('Grasas', fVal.round(), c.fat),
                      ),
                    ],
                  ),
                ] else ...[
                  LayoutBuilder(
                    builder: (context, limits) {
                      final grid =
                          limits.maxWidth >= 330 &&
                          MediaQuery.textScalerOf(context).scale(16) < 23;
                      final column = grid
                          ? (limits.maxWidth - 12) / 2
                          : limits.maxWidth;
                      return Wrap(
                        spacing: 12,
                        runSpacing: 12,
                        children: [
                          for (final field in [
                            _field(
                              _calories,
                              'Energía (kcal)',
                              10000,
                              isRequired: true,
                              indicator: c.accent,
                            ),
                            _field(
                              _protein,
                              'Proteínas (g)',
                              2000,
                              indicator: c.protein,
                            ),
                            _field(
                              _carbs,
                              'Carbohidratos (g)',
                              2000,
                              indicator: c.carbs,
                            ),
                            _field(_fat, 'Grasas (g)', 2000, indicator: c.fat),
                          ])
                            SizedBox(width: column, child: field),
                        ],
                      );
                    },
                  ),
                  if (food == null) ...[
                    const SizedBox(height: 8),
                    Text(
                      'Los macronutrientes son opcionales.',
                      style: TextStyle(color: c.inkSoft),
                    ),
                  ],
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _EditorMacroRing extends StatelessWidget {
  const _EditorMacroRing({
    required this.label,
    required this.grams,
    required this.ratio,
    required this.color,
    this.iconWidget,
  });

  final String label;
  final int grams;
  final double ratio;
  final Color color;
  final Widget? iconWidget;

  @override
  Widget build(BuildContext context) {
    final c = HelpyTokens.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        CircularProgressRing(
          progress: ratio.clamp(0.0, 1.0),
          size: 56,
          strokeWidth: 5,
          color: color,
          trackColor: color.withValues(alpha: 0.14),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Padding(
              padding: const EdgeInsets.all(6),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ?iconWidget,
                  Text(
                    '${grams}g',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: c.ink,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w600,
            color: c.inkSoft,
          ),
        ),
      ],
    );
  }
}

class _LegendPct extends StatelessWidget {
  const _LegendPct(this.label, this.percent, this.color);

  final String label;
  final int percent;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final c = HelpyTokens.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.circle, size: 8, color: color),
        const SizedBox(width: 5),
        Text(
          '$label $percent%',
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: c.inkSoft,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}

class _MacroChipBox extends StatelessWidget {
  const _MacroChipBox(this.label, this.value, this.color, {this.unit = 'g'});

  final String label;
  final int value;
  final Color color;
  final String unit;

  @override
  Widget build(BuildContext context) {
    final c = HelpyTokens.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: c.tint,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: c.border),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 10),
        child: Column(
          children: [
            Text(
              '$value $unit',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: color,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
            const SizedBox(height: 2),
            Text(label, style: TextStyle(fontSize: 11.5, color: c.inkSoft)),
          ],
        ),
      ),
    );
  }
}
