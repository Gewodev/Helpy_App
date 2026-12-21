import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../models/food_log.dart';
import '../models/food_result.dart';
import '../providers/app_provider.dart';
import '../services/food_rag_engine.dart';
import '../services/food_search_service.dart';
import '../theme/app_colors.dart';
import '../widgets/common_widgets.dart';
import '../widgets/food_icons.dart';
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
      PageRouteBuilder<bool>(
        transitionDuration: const Duration(milliseconds: 300),
        reverseTransitionDuration: const Duration(milliseconds: 220),
        pageBuilder: (_, _, _) => FoodEditor(
          day: day,
          food: food,
          initialName: initialName,
          photo: photo,
          initialMealType: initialMealType,
          log: log,
        ),
        transitionsBuilder: (_, animation, _, child) {
          final curved = CurvedAnimation(
            parent: animation,
            curve: Curves.easeOutCubic,
          );
          return SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0, 0.12),
              end: Offset.zero,
            ).animate(curved),
            child: FadeTransition(opacity: curved, child: child),
          );
        },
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
  late final _name = TextEditingController(
    text: widget.food?.name ?? widget.log?.name ?? widget.initialName ?? '',
  );
  late bool _useWeightUnit = _initialByWeight;
  late String _selectedUnitId = resolveCoherentUnits(_food)
      .firstWhere(
        (u) => u.isWeight == _initialByWeight,
        orElse: () => resolveCoherentUnits(_food).first,
      )
      .id;
  late final _portion = TextEditingController(
    text: _initialByWeight
        ? '100'
        : _fmt((_food?.detectedCount ?? 1).toDouble()),
  );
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
  final Set<int> _expandedIndices = <int>{};

  Uint8List? _pickedPhoto;
  bool _isCompoundManual = false;
  bool _manualByGrams = true;
  bool _shareCommunity = true;
  bool _editingTitle = false;
  bool _busy = false;
  late double _amount = _initialByWeight
      ? 100
      : (_food?.detectedCount ?? 1).toDouble();
  double get _detectedBaseCount {
    final count = _food?.detectedCount;
    return (count != null && count > 0) ? count.toDouble() : 1.0;
  }

  Uint8List? get _effectivePhoto => _pickedPhoto ?? widget.photo;

  bool get _initialByWeight =>
      _food?.serving == '100 g' || _food?.serving == '100 ml';
  String get _weightUnitLabel => _food?.serving == '100 ml' ? 'ml' : 'g';
  bool get _isCompositeDish =>
      (_food?.ingredients.isNotEmpty ?? false) || _ingredients.isNotEmpty;
  bool get _canSwitchUnit =>
      _food != null && (_initialByWeight || _ingredients.isNotEmpty);
  double get _referenceGrams {
    if (_initialByWeight) return 100;
    final sum = _ingredients.fold<double>(0, (acc, item) => acc + item.grams);
    return sum > 0 ? sum : 250;
  }

  double get _maxAmount => _useWeightUnit ? 3000 : 20;
  double get _minAmount => _useWeightUnit ? 1 : .1;

  static FoodResult? _foodFromLog(FoodLog? log) => log == null
      ? null
      : FoodResult(
          name: log.name,
          calories: log.calories.toDouble(),
          protein: log.protein.toDouble(),
          carbs: log.carbs.toDouble(),
          fat: log.fat.toDouble(),
          ingredients: log.ingredients,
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
    final baseCount = _detectedBaseCount;
    final scale = _initialByWeight
        ? (_useWeightUnit ? _amount / 100 : _amount)
        : (_useWeightUnit ? _amount / _referenceGrams : _amount / baseCount);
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

  @override
  void initState() {
    super.initState();
    final detectedUnit = _food?.detectedUnit;
    if (detectedUnit != null && !_initialByWeight) {
      final units = resolveCoherentUnits(_food);
      final match = units
          .where(
            (u) =>
                u.id == detectedUnit ||
                u.label.toLowerCase().contains(detectedUnit),
          )
          .firstOrNull;
      if (match != null) _selectedUnitId = match.id;
    }
    if (_ingredients.isEmpty && _food != null) {
      _tryHydrateCompositeIngredients(_food);
    }
  }

  Future<void> _tryHydrateCompositeIngredients(FoodResult baseFood) async {
    try {
      final catalog = await FoodSearchService.loadCatalog();
      final hydrated = FoodRagEngine.hydrateDishIfComposite(baseFood, catalog);
      if (!mounted || hydrated.ingredients.isEmpty || _ingredients.isNotEmpty) {
        return;
      }
      final scale = _useWeightUnit ? (_amount / 100.0) : _amount;
      setState(() {
        for (final ing in hydrated.ingredients) {
          _ingredients.add((food: ing, grams: ing.grams * scale));
        }
      });
    } catch (_) {}
  }

  void _toggleUnit(bool toWeight) {
    if (toWeight == _useWeightUnit) return;
    setState(() {
      if (toWeight) {
        final next = _initialByWeight
            ? (_amount * 100).clamp(1.0, 3000.0)
            : _referenceGrams.clamp(1.0, 3000.0);
        _useWeightUnit = true;
        _amount = next;
      } else {
        final next = _initialByWeight ? (_amount / 100).clamp(0.1, 20.0) : 1.0;
        _useWeightUnit = false;
        _amount = next;
      }
      _portion.text = _fmt(_amount);
    });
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
            SizedBox(
              width: double.maxFinite,
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(dialog),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(0, 44),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Text('Cancelar'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton(
                      onPressed: save,
                      style: FilledButton.styleFrom(
                        minimumSize: const Size(0, 44),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: Text(
                        adding ? 'Añadir' : 'Guardar',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                ],
              ),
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
    final resolvedName = _name.text.trim().isNotEmpty
        ? _name.text.trim()
        : (food?.name ?? 'Alimento');
    final savedIngredients = [
      for (final item in _ingredients)
        FoodIngredient(
          name: item.food.name,
          grams: item.grams,
          caloriesPer100g: item.food.caloriesPer100g,
          proteinPer100g: item.food.proteinPer100g,
          carbsPer100g: item.food.carbsPer100g,
          fatPer100g: item.food.fatPer100g,
          role: item.food.role,
          needsConfirmation: item.food.needsConfirmation,
        ),
    ];
    setState(() => _busy = true);
    try {
      if (original == null) {
        // Guarda solo la miniatura compacta (192 px); SQLite purga automáticamente
        // las miniaturas más antiguas al superar el límite LRU (40 fotos, <1 MB).
        await provider.addFood(
          resolvedName,
          calories,
          protein,
          carbs,
          fat,
          at: date,
          photo: _effectivePhoto,
          mealType: mealType,
          ingredients: savedIngredients,
        );
      } else {
        await provider.updateFoodPortion(
          FoodLog(
            id: original.id,
            name: resolvedName,
            calories: calories,
            protein: protein,
            carbs: carbs,
            fat: fat,
            mealType: mealType,
            timestamp: original.timestamp,
            hasPhoto: original.hasPhoto,
            ingredients: savedIngredients,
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

  @override
  Widget build(BuildContext context) {
    final c = HelpyTokens.of(context);
    final text = Theme.of(context).textTheme;
    final food = _food;
    final log = widget.log;
    final activeSlot = _selectedMealType == null
        ? null
        : mealSlotFor(_selectedMealType!);
    final portionLabel = _useWeightUnit
        ? 'Cantidad ($_weightUnitLabel)'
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
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 14),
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
                              Icon(slot.icon, size: 18, color: c.accent),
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
                        color: activeSlot == null ? c.tint : c.accent,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: activeSlot == null ? c.border : c.accent,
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
                              color: activeSlot == null ? c.ink : c.onAccent,
                            ),
                            Icon(
                              Icons.keyboard_arrow_down_rounded,
                              size: 18,
                              color: activeSlot == null ? c.ink : c.onAccent,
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
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 56),
              children: [
                if (_effectivePhoto case final photo?) ...[
                  ClipRRect(
                    borderRadius: BorderRadius.circular(22),
                    child: Image.memory(
                      photo,
                      width: double.infinity,
                      height: 190,
                      fit: BoxFit.cover,
                      semanticLabel: 'Foto del alimento',
                    ),
                  ),
                  const SizedBox(height: 18),
                ],
                if (food == null) ...[
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: _name,
                          decoration: const InputDecoration(
                            labelText: 'Nombre del alimento',
                          ),
                          maxLength: 100,
                          validator: (value) => (value?.trim().isEmpty ?? true)
                              ? 'Ingresa un nombre.'
                              : null,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: IconButton.filledTonal(
                          tooltip: _shareCommunity
                              ? 'Apto para catálogo comunitario tras 7 días'
                              : 'Solo personal',
                          onPressed: () => setState(
                            () => _shareCommunity = !_shareCommunity,
                          ),
                          style: IconButton.styleFrom(
                            backgroundColor: _shareCommunity
                                ? c.carbs.withValues(alpha: 0.16)
                                : c.tint,
                            minimumSize: const Size(44, 44),
                            padding: EdgeInsets.zero,
                          ),
                          icon: Icon(
                            _shareCommunity
                                ? Icons.star_rounded
                                : Icons.star_outline_rounded,
                            color: _shareCommunity ? c.carbs : c.inkSoft,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  SegmentedButton<bool>(
                    showSelectedIcon: false,
                    segments: const [
                      ButtonSegment(value: false, label: Text('Simple')),
                      ButtonSegment(value: true, label: Text('Compuesto')),
                    ],
                    selected: {_isCompoundManual},
                    onSelectionChanged: (v) =>
                        setState(() => _isCompoundManual = v.single),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: () async {
                      final src = await showModalBottomSheet<ImageSource>(
                        context: context,
                        showDragHandle: true,
                        builder: (sheet) => SafeArea(
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(18, 4, 18, 20),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                ListTile(
                                  leading: const Icon(
                                    Icons.photo_camera_outlined,
                                  ),
                                  title: const Text('Tomar foto'),
                                  onTap: () =>
                                      Navigator.pop(sheet, ImageSource.camera),
                                ),
                                ListTile(
                                  leading: const Icon(
                                    Icons.photo_library_outlined,
                                  ),
                                  title: const Text('Elegir de la galería'),
                                  onTap: () =>
                                      Navigator.pop(sheet, ImageSource.gallery),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                      if (src == null || !mounted) return;
                      final file = await ImagePicker().pickImage(
                        source: src,
                        maxWidth: 480,
                        imageQuality: 78,
                        requestFullMetadata: false,
                      );
                      if (file == null || !mounted) return;
                      final bytes = await file.readAsBytes();
                      if (mounted) {
                        setState(
                          () => _pickedPhoto = Uint8List.fromList(bytes),
                        );
                      }
                    },
                    icon: const Icon(Icons.add_a_photo_outlined, size: 17),
                    label: Text(
                      _effectivePhoto == null ? 'Agregar foto' : 'Cambiar foto',
                    ),
                  ),
                  const SizedBox(height: 10),
                  SegmentedButton<bool>(
                    showSelectedIcon: false,
                    segments: const [
                      ButtonSegment(value: false, label: Text('Por porción')),
                      ButtonSegment(value: true, label: Text('Por 100 g')),
                    ],
                    selected: {_manualByGrams},
                    onSelectionChanged: (v) =>
                        setState(() => _manualByGrams = v.single),
                  ),
                  if (_isCompoundManual) ...[
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      onPressed: () async {
                        final picked = await Navigator.of(context)
                            .push<FoodResult>(
                              MaterialPageRoute(
                                builder: (_) => SearchScreen(
                                  day: widget.day,
                                  selectIngredient: true,
                                ),
                              ),
                            );
                        if (picked == null || !mounted) return;
                        setState(() {
                          _ingredients.add((
                            food: FoodIngredient(
                              name: picked.name,
                              grams: 100,
                              caloriesPer100g: picked.calories.toDouble(),
                              proteinPer100g: picked.protein.toDouble(),
                              carbsPer100g: picked.carbs.toDouble(),
                              fatPer100g: picked.fat.toDouble(),
                            ),
                            grams: 100,
                          ));
                          final kcalSum = _ingredients.fold<double>(
                            0,
                            (a, i) => a + i.food.caloriesFor(i.grams),
                          );
                          final pSum = _ingredients.fold<double>(
                            0,
                            (a, i) => a + i.food.proteinFor(i.grams),
                          );
                          final cSum = _ingredients.fold<double>(
                            0,
                            (a, i) => a + i.food.carbsFor(i.grams),
                          );
                          final fSum = _ingredients.fold<double>(
                            0,
                            (a, i) => a + i.food.fatFor(i.grams),
                          );
                          _calories.text = kcalSum.round().toString();
                          _protein.text = pSum.round().toString();
                          _carbs.text = cSum.round().toString();
                          _fat.text = fSum.round().toString();
                        });
                      },
                      icon: const Icon(Icons.add_rounded, size: 18),
                      label: const Text('Agregar ingrediente'),
                    ),
                    if (_ingredients.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      GroupedSurface(
                        children: [
                          for (var i = 0; i < _ingredients.length; i++)
                            ListTile(
                              dense: true,
                              onTap: () async {
                                final g = await _chooseGrams(
                                  _ingredients[i].food.name,
                                  _ingredients[i].grams,
                                  adding: false,
                                );
                                if (!mounted || g == null) return;
                                setState(() {
                                  _ingredients[i] = (
                                    food: _ingredients[i].food,
                                    grams: g,
                                  );
                                  _calories.text = _ingredients
                                      .fold<double>(
                                        0,
                                        (a, x) =>
                                            a + x.food.caloriesFor(x.grams),
                                      )
                                      .round()
                                      .toString();
                                  _protein.text = _ingredients
                                      .fold<double>(
                                        0,
                                        (a, x) =>
                                            a + x.food.proteinFor(x.grams),
                                      )
                                      .round()
                                      .toString();
                                  _carbs.text = _ingredients
                                      .fold<double>(
                                        0,
                                        (a, x) => a + x.food.carbsFor(x.grams),
                                      )
                                      .round()
                                      .toString();
                                  _fat.text = _ingredients
                                      .fold<double>(
                                        0,
                                        (a, x) => a + x.food.fatFor(x.grams),
                                      )
                                      .round()
                                      .toString();
                                });
                              },
                              title: Text(
                                _ingredients[i].food.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13.5,
                                ),
                              ),
                              subtitle: Text(
                                '${_ingredients[i].grams.round()} g · ${_ingredients[i].food.caloriesFor(_ingredients[i].grams).round()} kcal',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: c.inkSoft,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                              ),
                              trailing: IconButton(
                                tooltip: 'Quitar ingrediente',
                                icon: Icon(
                                  Icons.delete_outline_rounded,
                                  size: 18,
                                  color: c.danger,
                                ),
                                onPressed: () => setState(() {
                                  _ingredients.removeAt(i);
                                  _calories.text = _ingredients
                                      .fold<double>(
                                        0,
                                        (a, x) =>
                                            a + x.food.caloriesFor(x.grams),
                                      )
                                      .round()
                                      .toString();
                                  _protein.text = _ingredients
                                      .fold<double>(
                                        0,
                                        (a, x) =>
                                            a + x.food.proteinFor(x.grams),
                                      )
                                      .round()
                                      .toString();
                                  _carbs.text = _ingredients
                                      .fold<double>(
                                        0,
                                        (a, x) => a + x.food.carbsFor(x.grams),
                                      )
                                      .round()
                                      .toString();
                                  _fat.text = _ingredients
                                      .fold<double>(
                                        0,
                                        (a, x) => a + x.food.fatFor(x.grams),
                                      )
                                      .round()
                                      .toString();
                                }),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ],
                  const SizedBox(height: 12),
                  _field(_calories, 'Energía (kcal)', 10000, required: true),
                  const SizedBox(height: 12),
                  _field(_protein, 'Proteínas (g)', 2000),
                  const SizedBox(height: 12),
                  _field(_carbs, 'Carbohidratos (g)', 2000),
                  const SizedBox(height: 12),
                  _field(_fat, 'Grasas (g)', 2000),
                ] else ...[
                  if (_editingTitle ||
                      food.name.toLowerCase().contains('etiqueta') ||
                      food.name.toLowerCase().contains('escanead'))
                    TextFormField(
                      controller: _name,
                      decoration: const InputDecoration(
                        labelText: 'Nombre del alimento',
                        hintText: 'Ej. Yogurt griego, Galleta integral',
                      ),
                      maxLength: 100,
                    )
                  else
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            _name.text.trim().isNotEmpty
                                ? _name.text.trim()
                                : food.name,
                            style: text.headlineMedium?.copyWith(
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.6,
                            ),
                          ),
                        ),
                        IconButton(
                          tooltip: 'Editar nombre',
                          onPressed: () => setState(() => _editingTitle = true),
                          icon: Icon(
                            Icons.edit_outlined,
                            size: 19,
                            color: c.inkSoft,
                          ),
                        ),
                      ],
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
                  const SizedBox(height: 14),
                  Builder(
                    builder: (_) {
                      final units = resolveCoherentUnits(_food);
                      final effectiveUnit = units.firstWhere(
                        (u) => u.id == _selectedUnitId,
                        orElse: () => units.first,
                      );
                      return AppCard(
                        borderRadius: 18,
                        padding: const EdgeInsets.fromLTRB(10, 10, 10, 10),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Expanded(
                              flex: 3,
                              child: Row(
                                children: [
                                  IconButton.outlined(
                                    tooltip: 'Reducir cantidad',
                                    style: IconButton.styleFrom(
                                      minimumSize: const Size.square(34),
                                      fixedSize: const Size.square(34),
                                      padding: EdgeInsets.zero,
                                      side: BorderSide(color: c.border),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                    ),
                                    onPressed: _amount <= _minAmount
                                        ? null
                                        : () => _stepPortion(
                                            _useWeightUnit ? -25 : -.25,
                                          ),
                                    icon: const Icon(
                                      Icons.remove_rounded,
                                      size: 16,
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                  Expanded(
                                    child: TextFormField(
                                      controller: _portion,
                                      textAlign: TextAlign.center,
                                      style: text.titleMedium?.copyWith(
                                        fontFamily: 'Inter',
                                        fontWeight: FontWeight.w800,
                                        fontFeatures: const [
                                          FontFeature.tabularFigures(),
                                        ],
                                      ),
                                      keyboardType:
                                          const TextInputType.numberWithOptions(
                                            decimal: true,
                                          ),
                                      decoration: InputDecoration(
                                        labelText: portionLabel,
                                        labelStyle: const TextStyle(
                                          fontSize: 11,
                                        ),
                                        contentPadding:
                                            const EdgeInsets.symmetric(
                                              horizontal: 4,
                                              vertical: 8,
                                            ),
                                        isDense: true,
                                      ),
                                      onChanged: _changePortion,
                                      validator: (raw) => _validateNumber(
                                        raw,
                                        min: _minAmount,
                                        max: _maxAmount,
                                        required: true,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                  IconButton.outlined(
                                    tooltip: 'Aumentar cantidad',
                                    style: IconButton.styleFrom(
                                      minimumSize: const Size.square(34),
                                      fixedSize: const Size.square(34),
                                      padding: EdgeInsets.zero,
                                      side: BorderSide(color: c.border),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                    ),
                                    onPressed: _amount >= _maxAmount
                                        ? null
                                        : () => _stepPortion(
                                            _useWeightUnit ? 25 : .25,
                                          ),
                                    icon: const Icon(
                                      Icons.add_rounded,
                                      size: 16,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            Flexible(
                              flex: 2,
                              child: PopupMenuButton<String>(
                                tooltip: 'Cambiar unidad de medida',
                                position: PopupMenuPosition.under,
                                color: c.surface,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16),
                                  side: BorderSide(color: c.border),
                                ),
                                onSelected: (picked) {
                                  if (!mounted) return;
                                  final unit = units.firstWhere(
                                    (u) => u.id == picked,
                                    orElse: () => units.first,
                                  );
                                  if (!_canSwitchUnit && !unit.isWeight) return;
                                  setState(() => _selectedUnitId = unit.id);
                                  if (unit.isWeight) {
                                    _toggleUnit(true);
                                  } else {
                                    _toggleUnit(false);
                                    if (_initialByWeight) {
                                      final ratio = unit.grams / 100.0;
                                      setState(() {
                                        _amount = ratio;
                                        _portion.text = _fmt(_amount);
                                      });
                                    }
                                  }
                                },
                                itemBuilder: (_) => [
                                  for (final unit in units)
                                    PopupMenuItem<String>(
                                      value: unit.id,
                                      child: Row(
                                        children: [
                                          Icon(
                                            unit.isWeight
                                                ? Icons.scale_outlined
                                                : Icons.straighten_rounded,
                                            size: 16,
                                            color: unit.id == effectiveUnit.id
                                                ? c.accent
                                                : c.inkSoft,
                                          ),
                                          const SizedBox(width: 8),
                                          Expanded(
                                            child: Text(
                                              unit.isWeight
                                                  ? unit.label
                                                  : '${unit.label} (≈${unit.grams.round()} g)',
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                fontSize: 13.5,
                                                fontWeight:
                                                    unit.id == effectiveUnit.id
                                                    ? FontWeight.w700
                                                    : FontWeight.w500,
                                                color: c.ink,
                                              ),
                                            ),
                                          ),
                                          if (unit.id == effectiveUnit.id)
                                            Icon(
                                              Icons.check_rounded,
                                              size: 16,
                                              color: c.accent,
                                            ),
                                        ],
                                      ),
                                    ),
                                ],
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 8,
                                  ),
                                  decoration: BoxDecoration(
                                    color: c.tint,
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(color: c.border),
                                  ),
                                  child: Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          effectiveUnit.label,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontFamily: 'Inter',
                                            fontSize: 12.5,
                                            fontWeight: FontWeight.w700,
                                            color: c.ink,
                                          ),
                                        ),
                                      ),
                                      Icon(
                                        Icons.keyboard_arrow_down_rounded,
                                        size: 17,
                                        color: c.inkSoft,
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
                  if (_isCompositeDish) ...[
                    const SizedBox(height: 22),
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Ingredientes de la porción',
                                style: text.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Toca un ingrediente para ver sus macros',
                                style: text.bodySmall?.copyWith(
                                  color: c.inkSoft,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton.filledTonal(
                          tooltip: 'Añadir ingrediente',
                          onPressed: _busy ? null : _addIngredient,
                          icon: const Icon(Icons.add_rounded),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    if (_ingredients.isNotEmpty)
                      GroupedSurface(
                        children: [
                          for (final (index, item) in _ingredients.indexed)
                            _ExpandableIngredientTile(
                              name: item.food.name,
                              gramsLabel: '${_fmt(item.grams)} g',
                              calories: item.food
                                  .caloriesFor(item.grams)
                                  .round(),
                              protein: item.food.proteinFor(item.grams),
                              carbs: item.food.carbsFor(item.grams),
                              fat: item.food.fatFor(item.grams),
                              needsConfirmation: item.food.needsConfirmation,
                              expanded: _expandedIndices.contains(index),
                              busy: _busy,
                              onToggle: () => setState(() {
                                if (!_expandedIndices.add(index)) {
                                  _expandedIndices.remove(index);
                                }
                              }),
                              onEdit: () => _editIngredient(index),
                              onRemove: () => setState(() {
                                _expandedIndices.remove(index);
                                _ingredients.removeAt(index);
                              }),
                            ),
                        ],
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

class _ExpandableIngredientTile extends StatelessWidget {
  const _ExpandableIngredientTile({
    required this.name,
    required this.gramsLabel,
    required this.calories,
    required this.protein,
    required this.carbs,
    required this.fat,
    required this.needsConfirmation,
    required this.expanded,
    required this.busy,
    required this.onToggle,
    required this.onEdit,
    required this.onRemove,
  });

  final String name;
  final String gramsLabel;
  final int calories;
  final double protein;
  final double carbs;
  final double fat;
  final bool needsConfirmation;
  final bool expanded;
  final bool busy;
  final VoidCallback onToggle;
  final VoidCallback onEdit;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final c = HelpyTokens.of(context);
    final text = Theme.of(context).textTheme;
    return InkWell(
      onTap: onToggle,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 10, 6, 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                if (buildExactFoodIcon(name, size: 32) case final icon?) ...[
                  icon,
                  const SizedBox(width: 10),
                ],
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              name,
                              style: text.titleSmall?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          const SizedBox(width: 4),
                          Icon(
                            expanded
                                ? Icons.keyboard_arrow_up_rounded
                                : Icons.keyboard_arrow_down_rounded,
                            size: 18,
                            color: c.inkFaint,
                          ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        [
                          gramsLabel,
                          '$calories kcal',
                          if (needsConfirmation) 'Por confirmar',
                        ].join(' · '),
                        style: text.bodySmall?.copyWith(color: c.inkSoft),
                      ),
                    ],
                  ),
                ),
                PopupMenuButton<String>(
                  tooltip: 'Opciones para $name',
                  enabled: !busy,
                  position: PopupMenuPosition.under,
                  color: c.surface,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                    side: BorderSide(color: c.border),
                  ),
                  icon: Icon(
                    Icons.more_horiz_rounded,
                    size: 20,
                    color: c.inkSoft,
                  ),
                  onSelected: (action) {
                    if (action == 'edit') onEdit();
                    if (action == 'remove') onRemove();
                  },
                  itemBuilder: (_) => [
                    PopupMenuItem<String>(
                      value: 'edit',
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.edit_outlined, size: 17, color: c.ink),
                          const SizedBox(width: 8),
                          const Flexible(
                            child: Text(
                              'Editar cantidad',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                    PopupMenuItem<String>(
                      value: 'remove',
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.delete_outline_rounded,
                            size: 17,
                            color: c.danger,
                          ),
                          const SizedBox(width: 8),
                          Flexible(
                            child: Text(
                              'Quitar ingrediente',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(color: c.danger),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
            AnimatedCrossFade(
              duration: const Duration(milliseconds: 200),
              crossFadeState: expanded
                  ? CrossFadeState.showSecond
                  : CrossFadeState.showFirst,
              firstChild: const SizedBox.shrink(),
              secondChild: Padding(
                padding: const EdgeInsets.only(top: 10, right: 8, bottom: 2),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: c.tint,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      _MiniMacroBadge(
                        icon: MacroDrumstickIcon(size: 14, color: c.protein),
                        label: '${protein.toStringAsFixed(1)} g prot',
                      ),
                      _MiniMacroBadge(
                        icon: MacroWheatIcon(size: 14, color: c.carbs),
                        label: '${carbs.toStringAsFixed(1)} g carb',
                      ),
                      _MiniMacroBadge(
                        icon: MacroAvocadoIcon(size: 14, color: c.fat),
                        label: '${fat.toStringAsFixed(1)} g gras',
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
}

class _MiniMacroBadge extends StatelessWidget {
  const _MiniMacroBadge({required this.icon, required this.label});

  final Widget icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final c = HelpyTokens.of(context);
    return Expanded(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          icon,
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: c.ink,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ],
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
    final pKcal = protein * 4.0;
    final cKcal = carbs * 4.0;
    final fKcal = fat * 9.0;
    final totalMacroKcal = pKcal + cKcal + fKcal;
    final pShare = totalMacroKcal > 0 ? pKcal / totalMacroKcal : 0.34;
    final cShare = totalMacroKcal > 0 ? cKcal / totalMacroKcal : 0.33;
    final fShare = totalMacroKcal > 0 ? fKcal / totalMacroKcal : 0.33;

    final macros = [
      (
        name: 'Proteínas',
        grams: protein,
        share: totalMacroKcal > 0 ? pShare : 0.0,
        color: c.protein,
        icon: MacroDrumstickIcon(size: 16, color: c.protein),
      ),
      (
        name: 'Carbos',
        grams: carbs,
        share: totalMacroKcal > 0 ? cShare : 0.0,
        color: c.carbs,
        icon: MacroWheatIcon(size: 16, color: c.carbs),
      ),
      (
        name: 'Grasas',
        grams: fat,
        share: totalMacroKcal > 0 ? fShare : 0.0,
        color: c.fat,
        icon: MacroAvocadoIcon(size: 16, color: c.fat),
      ),
    ];

    return AppCard(
      borderRadius: 20,
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Valores de la porción',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: text.labelLarge?.copyWith(
                    color: c.inkSoft,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              MacroFlameIcon(size: 18, color: c.accent),
            ],
          ),
          const SizedBox(height: 6),
          Text.rich(
            TextSpan(
              text: '$calories ',
              style: text.displaySmall?.copyWith(
                fontFamily: 'Inter',
                fontWeight: FontWeight.w700,
                letterSpacing: -1.0,
                color: c.ink,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
              children: [
                TextSpan(
                  text: 'kcal',
                  style: text.titleMedium?.copyWith(
                    color: c.inkSoft,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: SizedBox(
              height: 6,
              child: Row(
                children: [
                  Expanded(
                    flex: (pShare * 100).round().clamp(1, 100),
                    child: ColoredBox(color: c.protein),
                  ),
                  const SizedBox(width: 2),
                  Expanded(
                    flex: (cShare * 100).round().clamp(1, 100),
                    child: ColoredBox(color: c.carbs),
                  ),
                  const SizedBox(width: 2),
                  Expanded(
                    flex: (fShare * 100).round().clamp(1, 100),
                    child: ColoredBox(color: c.fat),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              for (final macro in macros)
                Expanded(
                  child: Column(
                    children: [
                      CircularProgressRing(
                        progress: macro.share.clamp(0.0, 1.0),
                        size: 58,
                        strokeWidth: 5,
                        color: macro.color,
                        trackColor: macro.color.withValues(alpha: 0.14),
                        child: macro.icon,
                      ),
                      const SizedBox(height: 8),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          '${macro.grams} g',
                          style: TextStyle(
                            fontFamily: 'Inter',
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: c.ink,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${macro.name} · ${(macro.share * 100).round()}%',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w500,
                          color: c.inkSoft,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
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
