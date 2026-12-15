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
  late String? _selectedMealType = widget.initialMealType;
  bool _busy = false;
  bool _manualOverride = false;
  final Set<int> _excludedIngredients = <int>{};
  late final List<double> _baseIngredientGrams = [
    for (final ing in widget.food?.ingredients ?? const <FoodIngredient>[])
      ing.grams,
  ];
  late List<double> _ingredientGrams = List<double>.from(_baseIngredientGrams);

  List<String> get _ingredientLines =>
      widget.food?.details
          ?.split('\n')
          .map((line) => line.trim())
          .where((line) => line.isNotEmpty)
          .toList() ??
      const [];

  List<FoodIngredient> get _structuredIngredients =>
      widget.food?.ingredients ?? const [];

  bool get _byWeight =>
      widget.food?.serving == '100 g' || widget.food?.serving == '100 ml';
  double? _number(String? raw) =>
      double.tryParse((raw ?? '').trim().replaceAll(',', '.'));
  String _fmt(double v) => v == v.roundToDouble() ? '${v.round()}' : '$v';

  Color _mealSlotColor(String? slotId, HelpyTokens c) => switch (slotId) {
    'desayuno' => const Color(0xFFD97706),
    'almuerzo' => const Color(0xFF059669),
    'merienda' => const Color(0xFF2563EB),
    'cena' => const Color(0xFF4F46E5),
    _ => c.inkSoft,
  };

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

  double _activeIngredientRatio(List<String> lines) {
    if (lines.isEmpty || _excludedIngredients.isEmpty) return 1.0;
    var totalKcal = 0.0;
    var activeKcal = 0.0;
    var totalGrams = 0.0;
    var activeGrams = 0.0;
    var activeCount = 0;
    for (var i = 0; i < lines.length; i++) {
      final parsed = _parseIngredientLine(lines[i]);
      final excluded = _excludedIngredients.contains(i);
      if (parsed.kcal != null) {
        totalKcal += parsed.kcal!;
        if (!excluded) activeKcal += parsed.kcal!;
      }
      if (parsed.grams != null) {
        totalGrams += parsed.grams!;
        if (!excluded) activeGrams += parsed.grams!;
      }
      if (!excluded) activeCount++;
    }
    if (totalKcal > 0) return (activeKcal / totalKcal).clamp(0.0, 1.0);
    if (totalGrams > 0) return (activeGrams / totalGrams).clamp(0.0, 1.0);
    return (activeCount / lines.length).clamp(0.0, 1.0);
  }

  void _recomputeFromStructuredIngredients() {
    final structured = _structuredIngredients;
    if (structured.isEmpty) return;
    var kcal = 0.0;
    var prot = 0.0;
    var carb = 0.0;
    var f = 0.0;
    for (var i = 0; i < structured.length; i++) {
      if (_excludedIngredients.contains(i)) continue;
      final ing = structured[i];
      final g = _ingredientGrams[i];
      kcal += ing.caloriesFor(g);
      prot += ing.proteinFor(g);
      carb += ing.carbsFor(g);
      f += ing.fatFor(g);
    }
    _calories.text = '${kcal.round()}';
    _protein.text = _fmt(double.parse(prot.toStringAsFixed(1)));
    _carbs.text = _fmt(double.parse(carb.toStringAsFixed(1)));
    _fat.text = _fmt(double.parse(f.toStringAsFixed(1)));
  }

  void _stepStructuredIngredient(int index, double delta) {
    if (index < 0 || index >= _ingredientGrams.length) return;
    setState(() {
      _excludedIngredients.remove(index);
      _ingredientGrams[index] = (_ingredientGrams[index] + delta).clamp(
        1.0,
        1500.0,
      );
      _manualOverride = false;
      _recomputeFromStructuredIngredients();
    });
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
    if (food.ingredients.isNotEmpty) {
      final scale = _byWeight
          ? (amount / 100.0).clamp(0.1, 20.0)
          : amount.clamp(0.25, 20.0);
      _ingredientGrams = [
        for (final base in _baseIngredientGrams) base * scale,
      ];
      _recomputeFromStructuredIngredients();
      return;
    }
    final totals = food.forPortion(amount);
    final ratio = _activeIngredientRatio(_ingredientLines);
    _calories.text = '${(totals.calories * ratio).round()}';
    _protein.text = _fmt(
      double.parse((totals.protein * ratio).toStringAsFixed(1)),
    );
    _carbs.text = _fmt(double.parse((totals.carbs * ratio).toStringAsFixed(1)));
    _fat.text = _fmt(double.parse((totals.fat * ratio).toStringAsFixed(1)));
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
        mealType: _selectedMealType ?? defaultMealTypeForTime(date),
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

  static ({String name, double? grams, int? kcal, bool needsConfirmation})
  _parseIngredientLine(String raw) {
    var line = raw.trim();
    final needsConfirm = line.contains('(por confirmar)');
    line = line.replaceAll('(por confirmar)', '').trim();
    final parts = line.split('·').map((p) => p.trim()).toList();
    final name = parts.isNotEmpty ? parts.first : line;
    double? grams;
    int? kcal;
    for (final p in parts.skip(1)) {
      final gm = RegExp(
        r'^(\d+(?:[.,]\d+)?)\s*g$',
        caseSensitive: false,
      ).firstMatch(p);
      if (gm != null) {
        grams = double.tryParse(gm.group(1)!.replaceAll(',', '.'));
      }
      final km = RegExp(
        r'^(\d+(?:[.,]\d+)?)\s*kcal$',
        caseSensitive: false,
      ).firstMatch(p);
      if (km != null) {
        kcal = double.tryParse(km.group(1)!.replaceAll(',', '.'))?.round();
      }
    }
    return (
      name: name,
      grams: grams,
      kcal: kcal,
      needsConfirmation: needsConfirm,
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = HelpyTokens.of(context);
    final food = widget.food;
    final isEstimate = food?.source?.startsWith('Estimación') ?? false;
    final currentAmount = _number(_portion.text) ?? (_byWeight ? 100.0 : 1.0);
    final portionScale = _byWeight
        ? (currentAmount / 100.0).clamp(0.1, 20.0)
        : currentAmount.clamp(0.25, 20.0);
    final portionLabel = _byWeight
        ? 'Cantidad (${food!.serving!.split(' ').last})'
        : 'Porciones';
    final presets = _byWeight
        ? const [
            (label: '50 g', value: 50.0),
            (label: '100 g', value: 100.0),
            (label: '150 g', value: 150.0),
            (label: '250 g', value: 250.0),
            (label: '400 g', value: 400.0),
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

    final ingredientLines = _ingredientLines;
    final activeIngredientsCount =
        ingredientLines.length -
        _excludedIngredients.where((i) => i < ingredientLines.length).length;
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
                  if (food.description case final desc?) ...[
                    const SizedBox(height: 6),
                    Text(
                      desc,
                      style: text.bodyMedium?.copyWith(color: c.inkSoft),
                    ),
                  ],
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
                      final sliderMax = _byWeight ? 800.0 : 4.0;
                      final sliderVal = (_number(_portion.text) ?? sliderMin)
                          .clamp(sliderMin, sliderMax)
                          .toDouble();
                      return Slider(
                        value: sliderVal,
                        min: sliderMin,
                        max: sliderMax,
                        divisions: _byWeight ? 31 : 14,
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
                if (_structuredIngredients.isNotEmpty) ...[
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: SectionHeader(
                      'Ingredientes de la porción',
                      trailing: _excludedIngredients.isEmpty
                          ? '${_structuredIngredients.length}'
                          : '${_structuredIngredients.length - _excludedIngredients.where((i) => i < _structuredIngredients.length).length}/${_structuredIngredients.length}',
                    ),
                  ),
                  GroupedSurface(
                    children: [
                      for (final (idx, ing) in _structuredIngredients.indexed)
                        Builder(
                          builder: (context) {
                            final excluded = _excludedIngredients.contains(idx);
                            final g = _ingredientGrams[idx];
                            final gramsRounded = g.round();
                            final ingKcal = ing.caloriesFor(g).round();
                            final ingP = ing.proteinFor(g).round();
                            final ingC = ing.carbsFor(g).round();
                            final ingF = ing.fatFor(g).round();
                            final step = g <= 35 ? 5.0 : 15.0;
                            return Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 11,
                              ),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  InkWell(
                                    borderRadius: BorderRadius.circular(12),
                                    onTap: () {
                                      setState(() {
                                        if (excluded) {
                                          _excludedIngredients.remove(idx);
                                        } else {
                                          _excludedIngredients.add(idx);
                                        }
                                        _manualOverride = false;
                                        _recomputeFromStructuredIngredients();
                                      });
                                    },
                                    child: Padding(
                                      padding: const EdgeInsets.only(
                                        right: 8,
                                        top: 2,
                                        bottom: 2,
                                      ),
                                      child: Icon(
                                        excluded
                                            ? Icons
                                                  .remove_circle_outline_rounded
                                            : Icons.check_circle_rounded,
                                        size: 20,
                                        color: excluded ? c.inkFaint : c.accent,
                                      ),
                                    ),
                                  ),
                                  Expanded(
                                    child: InkWell(
                                      onTap: () {
                                        setState(() {
                                          if (excluded) {
                                            _excludedIngredients.remove(idx);
                                          } else {
                                            _excludedIngredients.add(idx);
                                          }
                                          _manualOverride = false;
                                          _recomputeFromStructuredIngredients();
                                        });
                                      },
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Wrap(
                                            spacing: 6,
                                            runSpacing: 4,
                                            crossAxisAlignment:
                                                WrapCrossAlignment.center,
                                            children: [
                                              Text(
                                                ing.name,
                                                style: text.titleMedium
                                                    ?.copyWith(
                                                      fontSize: 14,
                                                      color: excluded
                                                          ? c.inkSoft
                                                          : c.ink,
                                                      decoration: excluded
                                                          ? TextDecoration
                                                                .lineThrough
                                                          : null,
                                                    ),
                                              ),
                                              if (!excluded &&
                                                  ing.role == 'Condimento')
                                                PillBadge(
                                                  label: 'Condimento',
                                                  background: c.tint,
                                                  foreground: c.inkSoft,
                                                ),
                                              if (!excluded &&
                                                  ing.needsConfirmation)
                                                PillBadge(
                                                  label: 'Por confirmar',
                                                  background: c.warningFill,
                                                  foreground: c.warning,
                                                ),
                                            ],
                                          ),
                                          const SizedBox(height: 3),
                                          Text(
                                            excluded
                                                ? 'Excluido de la porción'
                                                : '$ingKcal kcal · P $ingP g · C $ingC g · G $ingF g',
                                            style: TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.w600,
                                              color: excluded
                                                  ? c.inkFaint
                                                  : c.inkSoft,
                                              fontFeatures: const [
                                                FontFeature.tabularFigures(),
                                              ],
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  DecoratedBox(
                                    decoration: BoxDecoration(
                                      color: c.tint,
                                      borderRadius: BorderRadius.circular(10),
                                      border: Border.all(color: c.border),
                                    ),
                                    child: ConstrainedBox(
                                      constraints: const BoxConstraints(
                                        maxWidth: 112,
                                      ),
                                      child: FittedBox(
                                        fit: BoxFit.scaleDown,
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            IconButton(
                                              tooltip: 'Menos ${ing.name}',
                                              onPressed: gramsRounded <= 5
                                                  ? null
                                                  : () =>
                                                        _stepStructuredIngredient(
                                                          idx,
                                                          -step,
                                                        ),
                                              visualDensity:
                                                  VisualDensity.compact,
                                              constraints:
                                                  const BoxConstraints.tightFor(
                                                    width: 26,
                                                    height: 28,
                                                  ),
                                              padding: EdgeInsets.zero,
                                              icon: const Icon(
                                                Icons.remove_rounded,
                                                size: 15,
                                              ),
                                            ),
                                            Text(
                                              '$gramsRounded g',
                                              style: TextStyle(
                                                fontSize: 12.5,
                                                fontWeight: FontWeight.w800,
                                                color: excluded
                                                    ? c.inkFaint
                                                    : c.ink,
                                                decoration: excluded
                                                    ? TextDecoration.lineThrough
                                                    : null,
                                                fontFeatures: const [
                                                  FontFeature.tabularFigures(),
                                                ],
                                              ),
                                            ),
                                            IconButton(
                                              tooltip: 'Más ${ing.name}',
                                              onPressed: () =>
                                                  _stepStructuredIngredient(
                                                    idx,
                                                    step,
                                                  ),
                                              visualDensity:
                                                  VisualDensity.compact,
                                              constraints:
                                                  const BoxConstraints.tightFor(
                                                    width: 26,
                                                    height: 28,
                                                  ),
                                              padding: EdgeInsets.zero,
                                              icon: const Icon(
                                                Icons.add_rounded,
                                                size: 15,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                    ],
                  ),
                  const SizedBox(height: 14),
                ] else if (ingredientLines.isNotEmpty) ...[
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: SectionHeader(
                      'Ingredientes de la porción',
                      trailing: _excludedIngredients.isEmpty
                          ? '${ingredientLines.length}'
                          : '$activeIngredientsCount/${ingredientLines.length}',
                    ),
                  ),
                  GroupedSurface(
                    children: [
                      for (final (idx, rawLine) in ingredientLines.indexed)
                        Builder(
                          builder: (context) {
                            final parsed = _parseIngredientLine(rawLine);
                            final excluded = _excludedIngredients.contains(idx);
                            final scaledGrams = parsed.grams == null
                                ? null
                                : (parsed.grams! * portionScale).round();
                            final scaledKcal = parsed.kcal == null
                                ? null
                                : (parsed.kcal! * portionScale).round();
                            return InkWell(
                              onTap: () {
                                setState(() {
                                  if (excluded) {
                                    _excludedIngredients.remove(idx);
                                  } else {
                                    _excludedIngredients.add(idx);
                                  }
                                  _manualOverride = false;
                                  _applyPortion();
                                });
                              },
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 11,
                                ),
                                child: Row(
                                  children: [
                                    Icon(
                                      excluded
                                          ? Icons.remove_circle_outline_rounded
                                          : Icons.check_circle_rounded,
                                      size: 18,
                                      color: excluded ? c.inkFaint : c.accent,
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            parsed.name,
                                            style: text.titleMedium?.copyWith(
                                              fontSize: 14,
                                              color: excluded
                                                  ? c.inkSoft
                                                  : c.ink,
                                              decoration: excluded
                                                  ? TextDecoration.lineThrough
                                                  : null,
                                            ),
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                          if (!excluded &&
                                              parsed.needsConfirmation) ...[
                                            const SizedBox(height: 4),
                                            PillBadge(
                                              label: 'Por confirmar',
                                              background: c.warningFill,
                                              foreground: c.warning,
                                            ),
                                          ],
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.end,
                                      children: [
                                        if (scaledGrams != null)
                                          Text(
                                            '$scaledGrams g',
                                            style: TextStyle(
                                              fontSize: 13.5,
                                              fontWeight: FontWeight.w800,
                                              color: excluded
                                                  ? c.inkFaint
                                                  : c.ink,
                                              decoration: excluded
                                                  ? TextDecoration.lineThrough
                                                  : null,
                                              fontFeatures: const [
                                                FontFeature.tabularFigures(),
                                              ],
                                            ),
                                          ),
                                        if (scaledKcal != null)
                                          Text(
                                            excluded
                                                ? 'Excluido'
                                                : '$scaledKcal kcal',
                                            style: TextStyle(
                                              fontSize: 11.5,
                                              fontWeight: FontWeight.w600,
                                              color: excluded
                                                  ? c.inkFaint
                                                  : c.inkSoft,
                                              fontFeatures: const [
                                                FontFeature.tabularFigures(),
                                              ],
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
                  ),
                  const SizedBox(height: 14),
                ],
                Row(
                  children: [
                    Expanded(
                      child: ActionPillButton(
                        label: _busy
                            ? 'Guardando…'
                            : (_selectedMealType == null
                                  ? 'Agregar comida'
                                  : 'Agregar a ${mealSlotFor(_selectedMealType!).label}'),
                        busy: _busy,
                        icon: Icons.add_rounded,
                        onPressed: _busy ? null : _save,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Builder(
                      builder: (context) {
                        final slotColor = _mealSlotColor(_selectedMealType, c);
                        final activeSlot = _selectedMealType == null
                            ? null
                            : mealSlotFor(_selectedMealType!);
                        return PopupMenuButton<String>(
                          tooltip: 'Momento del día',
                          onSelected: (value) => setState(
                            () => _selectedMealType = value == '__auto__'
                                ? null
                                : value,
                          ),
                          itemBuilder: (_) => [
                            for (final slot in kMealSlots)
                              PopupMenuItem<String>(
                                value: slot.id,
                                child: Row(
                                  children: [
                                    Icon(
                                      slot.icon,
                                      size: 18,
                                      color: _mealSlotColor(slot.id, c),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(child: Text(slot.label)),
                                    if (_selectedMealType == slot.id)
                                      Icon(
                                        Icons.check_rounded,
                                        size: 16,
                                        color: _mealSlotColor(slot.id, c),
                                      ),
                                  ],
                                ),
                              ),
                            if (_selectedMealType != null) ...[
                              const PopupMenuDivider(),
                              const PopupMenuItem<String>(
                                value: '__auto__',
                                child: Text('Sin etiqueta (automático)'),
                              ),
                            ],
                          ],
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              color: activeSlot == null
                                  ? c.tint
                                  : slotColor.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: activeSlot == null
                                    ? c.border
                                    : slotColor.withValues(alpha: 0.45),
                              ),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 14,
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    activeSlot?.icon ?? Icons.schedule_rounded,
                                    size: 19,
                                    color: slotColor,
                                  ),
                                  const SizedBox(width: 4),
                                  Icon(
                                    Icons.keyboard_arrow_down_rounded,
                                    size: 18,
                                    color: slotColor,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ],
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
