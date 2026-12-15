import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/food_log.dart';
import '../models/food_result.dart';
import '../providers/app_provider.dart';
import '../theme/app_colors.dart';
import '../widgets/common_widgets.dart';
import 'search_screen.dart';

Future<bool> openFoodEditor(
  BuildContext context,
  DateTime day, {
  FoodResult? food,
  String? initialName,
  Uint8List? photo,
  String? initialMealType,
  FoodLog? log,
}) async =>
    await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => FoodEditor(
          day: day,
          food: food,
          initialName: initialName,
          photo: photo,
          initialMealType: initialMealType,
          log: log,
        ),
      ),
    ) ??
    false;

class FoodEditor extends StatefulWidget {
  const FoodEditor({
    super.key,
    required this.day,
    this.food,
    this.initialName,
    this.photo,
    this.initialMealType,
    this.log,
  });

  final DateTime day;
  final FoodResult? food;
  final String? initialName;
  final Uint8List? photo;
  final String? initialMealType;
  final FoodLog? log;

  @override
  State<FoodEditor> createState() => _FoodEditorState();
}

class _FoodEditorState extends State<FoodEditor> {
  final _form = GlobalKey<FormState>();
  late final _food = widget.food ?? _foodFromLog(widget.log);
  late final _name = TextEditingController(text: widget.initialName);
  late final _portion = TextEditingController(text: _byWeight ? '100' : '1');
  final _calories = TextEditingController();
  final _protein = TextEditingController();
  final _carbs = TextEditingController();
  final _fat = TextEditingController();
  late String? _selectedMealType =
      widget.initialMealType ?? widget.log?.mealType;
  late final _ingredients = [
    for (final ingredient in _food?.ingredients ?? const <FoodIngredient>[])
      (food: ingredient, grams: ingredient.grams),
  ];

  bool _busy = false;
  late double _amount = _byWeight ? 100 : 1;
  bool get _byWeight => _food?.serving == '100 g' || _food?.serving == '100 ml';
  double get _maxAmount => _byWeight ? 2000 : 20;
  double get _minAmount => _byWeight ? 1 : .1;

  static FoodResult? _foodFromLog(FoodLog? log) => log == null
      ? null
      : FoodResult(
          name: log.name,
          calories: log.calories.toDouble(),
          protein: log.protein.toDouble(),
          carbs: log.carbs.toDouble(),
          fat: log.fat.toDouble(),
        );

  static double? _number(String? raw) =>
      double.tryParse((raw ?? '').trim().replaceAll(',', '.'));

  static String _fmt(double value) =>
      value.toStringAsFixed(2).replaceFirst(RegExp(r'\.?0+$'), '');

  String? _validateNumber(
    String? raw, {
    required double max,
    double min = 0,
    bool required = false,
  }) {
    if (!required && (raw?.trim().isEmpty ?? true)) return null;
    final value = _number(raw);
    if (value == null || !value.isFinite || value < min || value > max) {
      return 'Ingresa un valor entre ${_fmt(min)} y ${_fmt(max)}.';
    }
    return null;
  }

  ({double calories, double protein, double carbs, double fat}) get _totals {
    final food = _food;
    final hasBase = food != null && food.ingredients.isEmpty;
    final scale = _byWeight ? _amount / 100 : _amount;
    var calories = hasBase ? food.calories * scale : 0.0;
    var protein = hasBase ? food.protein * scale : 0.0;
    var carbs = hasBase ? food.carbs * scale : 0.0;
    var fat = hasBase ? food.fat * scale : 0.0;
    for (final item in _ingredients) {
      calories += item.food.caloriesFor(item.grams);
      protein += item.food.proteinFor(item.grams);
      carbs += item.food.carbsFor(item.grams);
      fat += item.food.fatFor(item.grams);
    }
    return (calories: calories, protein: protein, carbs: carbs, fat: fat);
  }

  void _changePortion(String value) {
    final amount = _number(value);
    if (amount == null ||
        !amount.isFinite ||
        amount < _minAmount ||
        amount > _maxAmount ||
        amount == _amount) {
      return;
    }
    setState(() {
      for (var i = 0; i < _ingredients.length; i++) {
        final item = _ingredients[i];
        _ingredients[i] = (
          food: item.food,
          grams: item.grams * amount / _amount,
        );
      }
      _amount = amount;
    });
  }

  void _stepPortion(double delta) {
    final value = _fmt((_amount + delta).clamp(_minAmount, _maxAmount));
    _portion.text = value;
    _changePortion(value);
  }

  Future<double?> _chooseGrams(
    String name,
    double initial, {
    required bool adding,
  }) {
    final form = GlobalKey<FormState>();
    var value = initial;
    return showDialog<double>(
      context: context,
      builder: (dialog) {
        void save() {
          if (form.currentState!.validate()) Navigator.pop(dialog, value);
        }

        return AlertDialog(
          title: Text(name),
          content: Form(
            key: form,
            child: TextFormField(
              initialValue: _fmt(initial),
              autofocus: true,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              textInputAction: TextInputAction.done,
              decoration: const InputDecoration(labelText: 'Cantidad (g)'),
              onChanged: (raw) => value = _number(raw) ?? initial,
              onFieldSubmitted: (_) => save(),
              validator: (raw) =>
                  _validateNumber(raw, min: .01, max: 30000, required: true),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialog),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: save,
              child: Text(adding ? 'Añadir a la porción' : 'Guardar cantidad'),
            ),
          ],
        );
      },
    );
  }

  Future<void> _editIngredient(int index) async {
    final item = _ingredients[index];
    final grams = await _chooseGrams(item.food.name, item.grams, adding: false);
    if (!mounted || grams == null) return;
    setState(() => _ingredients[index] = (food: item.food, grams: grams));
  }

  Future<void> _addIngredient() async {
    FocusScope.of(context).unfocus();
    final food = await Navigator.of(context).push<FoodResult>(
      MaterialPageRoute(
        builder: (_) => SearchScreen(day: widget.day, selectIngredient: true),
      ),
    );
    if (!mounted || food == null) return;
    final grams = await _chooseGrams(food.name, 100, adding: true);
    if (!mounted || grams == null) return;
    setState(() {
      _ingredients.add((
        food: FoodIngredient(
          name: food.name,
          grams: grams,
          caloriesPer100g: food.calories,
          proteinPer100g: food.protein,
          carbsPer100g: food.carbs,
          fatPer100g: food.fat,
        ),
        grams: grams,
      ));
    });
  }

  @override
  void dispose() {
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
    final food = _food;
    final original = widget.log;
    final totals = _totals;
    final calories = (food == null ? _number(_calories.text)! : totals.calories)
        .round();
    final protein =
        (food == null ? _number(_protein.text) ?? 0 : totals.protein).round();
    final carbs = (food == null ? _number(_carbs.text) ?? 0 : totals.carbs)
        .round();
    final fat = (food == null ? _number(_fat.text) ?? 0 : totals.fat).round();
    final now = DateTime.now();
    final date = isSameDay(widget.day, now)
        ? now
        : DateTime(widget.day.year, widget.day.month, widget.day.day, 12);
    final mealType = _selectedMealType ?? defaultMealTypeForTime(date);
    setState(() => _busy = true);
    try {
      if (original == null) {
        await provider.addFood(
          food?.name ?? _name.text.trim(),
          calories,
          protein,
          carbs,
          fat,
          at: date,
          photo: widget.photo,
          mealType: mealType,
        );
      } else {
        await provider.updateFoodPortion(
          FoodLog(
            id: original.id,
            name: original.name,
            calories: calories,
            protein: protein,
            carbs: carbs,
            fat: fat,
            mealType: mealType,
            timestamp: original.timestamp,
            hasPhoto: original.hasPhoto,
          ),
        );
      }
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
    bool required = false,
  }) => TextFormField(
    controller: controller,
    keyboardType: const TextInputType.numberWithOptions(decimal: true),
    decoration: InputDecoration(labelText: label),
    validator: (raw) => _validateNumber(raw, max: max, required: required),
  );

  Color _mealSlotColor(String? slotId, HelpyTokens c) => switch (slotId) {
    'desayuno' => const Color(0xFFD97706),
    'almuerzo' => const Color(0xFF059669),
    'merienda' => const Color(0xFF2563EB),
    'cena' => const Color(0xFF4F46E5),
    _ => c.inkSoft,
  };

  @override
  Widget build(BuildContext context) {
    final c = HelpyTokens.of(context);
    final text = Theme.of(context).textTheme;
    final food = _food;
    final log = widget.log;
    final activeSlot = _selectedMealType == null
        ? null
        : mealSlotFor(_selectedMealType!);
    final slotColor = _mealSlotColor(activeSlot?.id, c);
    final isEstimate = food?.source?.startsWith('Estimación') ?? false;
    final portionLabel = _byWeight
        ? 'Cantidad (${food!.serving!.split(' ').last})'
        : 'Porciones';
    final totals = _totals;

    return Scaffold(
      appBar: AppBar(
        title: Text(log == null ? 'Confirmar alimento' : 'Editar porción'),
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Align(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: kMaxContentWidth),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 6, 20, 12),
              child: Row(
                children: [
                  Expanded(
                    child: ActionPillButton(
                      label: _busy
                          ? 'Guardando…'
                          : log != null
                          ? 'Guardar cambios'
                          : activeSlot == null
                          ? 'Agregar comida'
                          : 'Agregar a ${activeSlot.label}',
                      busy: _busy,
                      icon: log == null
                          ? Icons.add_rounded
                          : Icons.check_rounded,
                      onPressed: _busy ? null : _save,
                    ),
                  ),
                  const SizedBox(width: 10),
                  PopupMenuButton<String>(
                    tooltip: 'Momento del día',
                    enabled: !_busy,
                    initialValue: activeSlot?.id,
                    onSelected: (value) => setState(
                      () => _selectedMealType = value.isEmpty ? null : value,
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
                            ],
                          ),
                        ),
                      if (activeSlot != null && log == null) ...[
                        const PopupMenuDivider(),
                        const PopupMenuItem<String>(
                          value: '',
                          child: Text('Automático'),
                        ),
                      ],
                    ],
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: activeSlot == null
                            ? c.tint
                            : slotColor.withValues(alpha: .14),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: activeSlot == null
                              ? c.border
                              : slotColor.withValues(alpha: .45),
                        ),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 14,
                        ),
                        child: Row(
                          children: [
                            Icon(
                              activeSlot?.icon ?? Icons.schedule_rounded,
                              size: 19,
                              color: slotColor,
                            ),
                            Icon(
                              Icons.keyboard_arrow_down_rounded,
                              size: 18,
                              color: slotColor,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
      body: SafeArea(
        top: false,
        bottom: false,
        child: ResponsiveBody(
          child: Form(
            key: _form,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 20),
              children: [
                if (widget.photo case final photo?) ...[
                  ClipRRect(
                    borderRadius: BorderRadius.circular(20),
                    child: Image.memory(
                      photo,
                      width: double.infinity,
                      height: 200,
                      fit: BoxFit.cover,
                      semanticLabel: 'Foto del alimento',
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
                if (food == null) ...[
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
                  _field(_calories, 'Energía (kcal)', 10000, required: true),
                  const SizedBox(height: 10),
                  _field(_protein, 'Proteínas (g)', 2000),
                  const SizedBox(height: 10),
                  _field(_carbs, 'Carbohidratos (g)', 2000),
                  const SizedBox(height: 10),
                  _field(_fat, 'Grasas (g)', 2000),
                ] else ...[
                  Text(food.name, style: text.headlineSmall),
                  if (isEstimate)
                    Text(
                      'Estimación',
                      style: text.labelMedium?.copyWith(color: c.warning),
                    ),
                  if (food.brand case final brand? when brand.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      brand,
                      style: text.bodyMedium?.copyWith(color: c.inkSoft),
                    ),
                  ],
                  const SizedBox(height: 16),
                  _PortionNutrition(
                    calories: totals.calories.round(),
                    protein: totals.protein.round(),
                    carbs: totals.carbs.round(),
                    fat: totals.fat.round(),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      IconButton.outlined(
                        tooltip: 'Reducir cantidad',
                        onPressed: _amount <= _minAmount
                            ? null
                            : () => _stepPortion(_byWeight ? -25 : -.25),
                        icon: const Icon(Icons.remove_rounded),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextFormField(
                          controller: _portion,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          decoration: InputDecoration(labelText: portionLabel),
                          onChanged: _changePortion,
                          validator: (raw) => _validateNumber(
                            raw,
                            min: _minAmount,
                            max: _maxAmount,
                            required: true,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      IconButton.outlined(
                        tooltip: 'Aumentar cantidad',
                        onPressed: _amount >= _maxAmount
                            ? null
                            : () => _stepPortion(_byWeight ? 25 : .25),
                        icon: const Icon(Icons.add_rounded),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Ingredientes de la porción',
                          style: text.titleMedium,
                        ),
                      ),
                      IconButton.filledTonal(
                        tooltip: 'Añadir ingrediente',
                        onPressed: _busy ? null : _addIngredient,
                        icon: const Icon(Icons.add_rounded),
                      ),
                    ],
                  ),
                  if (_ingredients.isNotEmpty)
                    GroupedSurface(
                      children: [
                        for (final (index, item) in _ingredients.indexed)
                          ListTile(
                            contentPadding: const EdgeInsets.only(
                              left: 14,
                              right: 4,
                            ),
                            title: Text(item.food.name),
                            subtitle: Text(
                              [
                                '${_fmt(item.grams)} g',
                                '${item.food.caloriesFor(item.grams).round()} kcal',
                                if (item.food.needsConfirmation)
                                  'Por confirmar',
                              ].join(' · '),
                            ),
                            onTap: () => _editIngredient(index),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  tooltip:
                                      'Editar cantidad de ${item.food.name}',
                                  onPressed: _busy
                                      ? null
                                      : () => _editIngredient(index),
                                  icon: const Icon(
                                    Icons.edit_outlined,
                                    size: 19,
                                  ),
                                ),
                                IconButton(
                                  tooltip:
                                      'Quitar ${item.food.name} de la porción',
                                  onPressed: _busy
                                      ? null
                                      : () => setState(
                                          () => _ingredients.removeAt(index),
                                        ),
                                  icon: Icon(
                                    Icons.remove_circle_outline_rounded,
                                    size: 20,
                                    color: c.inkSoft,
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PortionNutrition extends StatelessWidget {
  const _PortionNutrition({
    required this.calories,
    required this.protein,
    required this.carbs,
    required this.fat,
  });

  final int calories;
  final int protein;
  final int carbs;
  final int fat;

  @override
  Widget build(BuildContext context) {
    final c = HelpyTokens.of(context);
    final text = Theme.of(context).textTheme;
    return AppCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Valores de la porción',
            style: text.labelLarge?.copyWith(color: c.inkSoft),
          ),
          const SizedBox(height: 4),
          Text.rich(
            TextSpan(
              text: '$calories ',
              style: text.headlineMedium?.copyWith(
                fontWeight: FontWeight.w800,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
              children: [TextSpan(text: 'kcal', style: text.bodyMedium)],
            ),
          ),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final macro in [
                (
                  name: 'Proteínas',
                  grams: protein,
                  color: c.protein,
                  icon: ProteinMeatIcon(size: 17, color: c.protein),
                ),
                (
                  name: 'Carbos',
                  grams: carbs,
                  color: c.carbs,
                  icon: Icon(Icons.grain_rounded, size: 17, color: c.carbs),
                ),
                (
                  name: 'Grasas',
                  grams: fat,
                  color: c.fat,
                  icon: Icon(Icons.water_drop_outlined, size: 17, color: c.fat),
                ),
              ])
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      macro.icon,
                      const SizedBox(height: 3),
                      Text(
                        '${macro.grams} g',
                        style: text.titleMedium?.copyWith(color: macro.color),
                      ),
                      Text(
                        macro.name,
                        style: text.labelMedium?.copyWith(color: c.inkSoft),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
