import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../models/food_log.dart';
import '../models/food_result.dart';
import '../models/portion_draft.dart';
import '../providers/app_provider.dart';
import '../services/food_rag_engine.dart';
import '../services/food_search_service.dart';
import '../theme/app_colors.dart';
import '../widgets/common_widgets.dart';
import '../widgets/food_image.dart';
import '../widgets/ingredient_sheet.dart';
import '../widgets/nutrition_widgets.dart';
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
      CupertinoPageRoute<bool>(
        fullscreenDialog: true,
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

/// De dónde salen los valores de un alimento creado a mano.
enum _ManualBasis { portion, per100, recipe }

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
  final _scroll = ScrollController();

  /// `null` mientras se escriben a mano los valores de la etiqueta.
  late PortionDraft? _draft = _firstDraft();
  late final _name = TextEditingController(
    text: widget.food?.name ?? widget.log?.name ?? widget.initialName ?? '',
  );
  late final _portion = TextEditingController(
    text: formatAmount(_draft?.amount ?? 1),
  );
  final _manual = [for (var i = 0; i < 4; i++) TextEditingController()];
  final _manualAmount = TextEditingController(text: '1');

  late String _mealType =
      widget.initialMealType ??
      widget.log?.mealType ??
      defaultMealTypeForTime(DateTime.now());
  var _basis = _ManualBasis.portion;
  Uint8List? _pickedPhoto;
  late bool _editingName =
      _isManual ||
      RegExp(
        'etiqueta|escanead',
        caseSensitive: false,
      ).hasMatch(widget.food?.name ?? '');
  bool _touched = false;
  bool _busy = false;

  bool get _isManual => widget.food == null && widget.log == null;
  bool get _isNew => widget.log == null;
  Uint8List? get _photo => _pickedPhoto ?? widget.photo;

  PortionDraft? _firstDraft() {
    if (widget.log case final log?) return FoodRagEngine.draftForLog(log);
    if (widget.food case final food?) return FoodRagEngine.draftFor(food);
    return null;
  }

  @override
  void initState() {
    super.initState();
    if (FoodSearchService.catalogNow == null) _loadCatalog();
  }

  /// Sin el catálogo listo el plato entra sin receta: se completa al cargar,
  /// salvo que la persona ya haya cambiado algo.
  Future<void> _loadCatalog() async {
    try {
      await FoodSearchService.loadCatalog();
    } catch (_) {
      return;
    }
    if (!mounted || _touched || _isManual) return;
    setState(() {
      _draft = _firstDraft();
      _syncPortion();
    });
  }

  @override
  void dispose() {
    _scroll.dispose();
    for (final controller in [_name, _portion, _manualAmount, ..._manual]) {
      controller.dispose();
    }
    super.dispose();
  }

  void _syncPortion() {
    final draft = _draft;
    if (draft != null) _portion.text = formatAmount(draft.amount);
  }

  void _change(VoidCallback action) => setState(() {
    _touched = true;
    action();
    _syncPortion();
  });

  void _typed(String raw) {
    final value = parseAmount(raw);
    final draft = _draft;
    if (draft == null || !draft.isValidAmount(value)) return;
    setState(() {
      _touched = true;
      draft.setAmount(value!);
    });
  }

  // Valores escritos a mano ---------------------------------------------------

  double _manualValue(int index) => parseAmount(_manual[index].text) ?? 0;

  double get _energyFromMacros =>
      _manualValue(1) * 4 + _manualValue(2) * 4 + _manualValue(3) * 9;

  Nutrition get _manualTotals {
    final amount = parseAmount(_manualAmount.text) ?? 0;
    final factor = _basis == _ManualBasis.per100 ? amount / 100 : amount;
    final typed = parseAmount(_manual[0].text);
    return (
      calories: (typed ?? _energyFromMacros) * factor,
      protein: _manualValue(1) * factor,
      carbs: _manualValue(2) * factor,
      fat: _manualValue(3) * factor,
    );
  }

  Nutrition get _totals => _draft?.nutrition ?? _manualTotals;

  void _setBasis(_ManualBasis next) => setState(() {
    _basis = next;
    _draft = next == _ManualBasis.recipe ? PortionDraft.recipe() : null;
    _manualAmount.text = next == _ManualBasis.per100 ? '100' : '1';
    _syncPortion();
  });

  // Acciones ------------------------------------------------------------------

  Future<FoodResult?> _pickFood() {
    FocusScope.of(context).unfocus();
    return Navigator.of(context).push<FoodResult>(
      CupertinoPageRoute(
        fullscreenDialog: true,
        builder: (_) => SearchScreen(day: widget.day, selectIngredient: true),
      ),
    );
  }

  Future<void> _addIngredient() async {
    final food = await _pickFood();
    if (!mounted || food == null) return;
    if (food.ingredients.isNotEmpty) {
      _change(() => food.ingredients.forEach(_draft!.addIngredient));
      return;
    }
    final item = _asIngredient(food);
    final grams = await showIngredientSheet(context, item, adding: true);
    if (!mounted || grams == null) return;
    _change(() => _draft!.addIngredient(item.confirmed(grams)));
  }

  /// Un alimento buscado, con su medida más habitual ya puesta.
  static FoodIngredient _asIngredient(FoodResult food) {
    if (food.isPerWeight) {
      return food.asIngredient(resolveCoherentUnits(food).first.grams);
    }
    const grams = PortionDraft.unknownPortionGrams;
    return FoodIngredient(
      foodId: food.id,
      name: food.name,
      grams: grams,
      caloriesPer100g: food.calories * 100 / grams,
      proteinPer100g: food.protein * 100 / grams,
      carbsPer100g: food.carbs * 100 / grams,
      fatPer100g: food.fat * 100 / grams,
      needsConfirmation: true,
    );
  }

  Future<void> _editIngredient(int index) async {
    final item = _draft!.items[index];
    final grams = await showIngredientSheet(context, item);
    if (!mounted || grams == null) return;
    _change(() => _draft!.setIngredientGrams(index, grams));
  }

  Future<void> _swapIngredient(int index) async {
    final food = await _pickFood();
    if (!mounted || food == null || food.ingredients.length > 1) return;
    final grams = _draft!.items[index].grams;
    _change(
      () => _draft!.replaceIngredient(
        index,
        (food.ingredients.firstOrNull ?? _asIngredient(food)).confirmed(grams),
      ),
    );
  }

  Future<void> _ingredientOptions(int index) async {
    final item = _draft!.items[index];
    final action = await showHelpyOptions<String>(
      context,
      title: item.name,
      options: const {
        'edit': 'Editar cantidad',
        'swap': 'Cambiar por otro',
        'remove': 'Quitar ingrediente',
      },
    );
    if (!mounted || action == null) return;
    switch (action) {
      case 'edit':
        await _editIngredient(index);
      case 'swap':
        await _swapIngredient(index);
      case 'remove':
        _change(() => _draft!.removeIngredient(index));
    }
  }

  Future<void> _pickPhoto() async {
    final source = await showHelpyOptions<String>(
      context,
      title: 'Foto del alimento',
      options: {
        'camera': 'Tomar foto',
        'gallery': 'Elegir de la galería',
        if (_pickedPhoto != null) 'none': 'Quitar foto',
      },
    );
    if (!mounted || source == null) return;
    if (source == 'none') {
      setState(() => _pickedPhoto = null);
      return;
    }
    try {
      final file = await ImagePicker().pickImage(
        source: source == 'camera' ? ImageSource.camera : ImageSource.gallery,
        maxWidth: 640,
        imageQuality: 80,
        requestFullMetadata: false,
      );
      final bytes = await file?.readAsBytes();
      if (mounted && bytes != null) setState(() => _pickedPhoto = bytes);
    } catch (_) {
      if (mounted) {
        showToast(context, 'No se pudo abrir la foto.', error: true);
      }
    }
  }

  Future<void> _save() async {
    if (_busy) return;
    if (!_form.currentState!.validate()) {
      showToast(context, 'Revisa los datos marcados.', error: true);
      return;
    }
    final draft = _draft;
    if (draft != null && draft.isRecipe && draft.items.isEmpty) {
      showToast(context, 'Añade al menos un ingrediente.', error: true);
      return;
    }
    final provider = context.read<AppProvider>();
    final original = widget.log;
    final totals = _totals;
    final typedName = _name.text.trim();
    final name = typedName.isNotEmpty
        ? typedName
        : (widget.food?.name ?? 'Alimento');
    final ingredients = draft != null
        ? draft.savedIngredients
        : _basis == _ManualBasis.per100
        ? [
            FoodIngredient(
              name: name,
              grams: parseAmount(_manualAmount.text)!,
              caloriesPer100g:
                  parseAmount(_manual[0].text) ?? _energyFromMacros,
              proteinPer100g: _manualValue(1),
              carbsPer100g: _manualValue(2),
              fatPer100g: _manualValue(3),
            ),
          ]
        : const <FoodIngredient>[];
    setState(() => _busy = true);
    try {
      if (original == null) {
        // Guarda solo la miniatura compacta (192 px); SQLite purga automáticamente
        // las miniaturas más antiguas al superar el límite LRU (40 fotos, <1 MB).
        await provider.addFood(
          name,
          totals.calories.round(),
          totals.protein.round(),
          totals.carbs.round(),
          totals.fat.round(),
          at: logTimeFor(widget.day, _mealType),
          photo: _photo,
          mealType: _mealType,
          ingredients: ingredients,
        );
      } else {
        await provider.updateFoodPortion(
          FoodLog(
            id: original.id,
            name: name,
            calories: totals.calories.round(),
            protein: totals.protein.round(),
            carbs: totals.carbs.round(),
            fat: totals.fat.round(),
            mealType: _mealType,
            timestamp: original.timestamp,
            hasPhoto: original.hasPhoto,
            ingredients: ingredients,
          ),
        );
      }
      HapticFeedback.lightImpact();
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

  // Interfaz ------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final c = HelpyTokens.of(context);
    final text = Theme.of(context).textTheme;
    final draft = _draft;
    final unresolved = widget.food?.unresolved ?? const <String>[];
    var order = 0;
    return Scaffold(
      bottomNavigationBar: _SaveBar(
        label: _busy
            ? 'Guardando…'
            : _isNew
            ? 'Agregar comida'
            : 'Guardar cambios',
        busy: _busy,
        onPressed: _save,
      ),
      body: Form(
        key: _form,
        child: HelpyScrollPage(
          controller: _scroll,
          leading: CircleIconButton(
            icon: CupertinoIcons.xmark,
            tooltip: 'Cerrar',
            iconSize: 17,
            onPressed: () => Navigator.maybePop(context),
          ),
          center: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              _isManual
                  ? 'Crear alimento'
                  : _isNew
                  ? 'Confirmar alimento'
                  : 'Editar porción',
              style: text.titleLarge,
            ),
          ),
          trailing: _isNew && widget.photo == null
              ? CircleIconButton(
                  icon: CupertinoIcons.camera,
                  tooltip: _photo == null ? 'Agregar foto' : 'Cambiar foto',
                  onPressed: _pickPhoto,
                )
              : null,
          children: [
            const SizedBox(height: 8),
            Reveal(order: order++, child: _header(text, c)),
            if (_isManual) ...[
              const SizedBox(height: 14),
              Reveal(
                order: order++,
                child: HelpySegmented<_ManualBasis>(
                  value: _basis,
                  onChanged: _setBasis,
                  options: const {
                    _ManualBasis.portion: 'Por porción',
                    _ManualBasis.per100: 'Por 100 g',
                    _ManualBasis.recipe: 'Receta',
                  },
                ),
              ),
            ],
            if (unresolved.isNotEmpty) ...[
              const SizedBox(height: 14),
              _Notice(
                'No se reconoció ${_list(unresolved)}. Añádelo como '
                'ingrediente si quieres que cuente.',
              ),
            ],
            const SizedBox(height: 16),
            if (draft == null)
              Reveal(order: order++, child: _manualFields())
            else if (!draft.isRecipe || draft.items.isNotEmpty)
              Reveal(
                order: order++,
                child: QuantityCard(
                  draft: draft,
                  controller: _portion,
                  onTyped: _typed,
                  onStep: (direction) => _change(() => draft.step(direction)),
                  onUnit: (unit) => _change(() => draft.selectUnit(unit)),
                ),
              ),
            const SizedBox(height: 14),
            Reveal(
              order: order++,
              child: NutritionCard(values: _totals, note: _goalNote(context)),
            ),
            if (draft != null) ...[
              const SizedBox(height: AppSpacing.section),
              Reveal(order: order++, child: _ingredients(draft)),
            ],
            const SizedBox(height: AppSpacing.section),
            const SectionHeader('Momento del día'),
            const SizedBox(height: 10),
            HelpySegmented<String>(
              value: _mealType,
              onChanged: (value) => setState(() => _mealType = value),
              options: {for (final slot in kMealSlots) slot.id: slot.label},
            ),
          ],
        ),
      ),
    );
  }

  static String _list(List<String> words) {
    final quoted = [for (final word in words.take(3)) '"$word"'];
    return quoted.length == 1
        ? quoted.single
        : '${quoted.sublist(0, quoted.length - 1).join(', ')} ni ${quoted.last}';
  }

  /// Lo que queda de la meta del día después de guardar.
  String? _goalNote(BuildContext context) {
    final left = context.select<AppProvider, int?>(
      (app) => app.ready ? app.remainingCaloriesForDay(widget.day) : null,
    );
    if (left == null) return null;
    final after = left + (widget.log?.calories ?? 0) - _totals.calories.round();
    return after >= 0
        ? 'Te quedarán $after kcal del día'
        : 'Pasarás tu meta del día por ${-after} kcal';
  }

  Widget _header(TextTheme text, HelpyTokens c) {
    final food = widget.food;
    final photo = _photo;
    final brand = food?.brand?.trim() ?? '';
    final nameField = TextFormField(
      controller: _name,
      autofocus: !_isManual && _editingName && widget.food == null,
      textCapitalization: TextCapitalization.sentences,
      inputFormatters: [LengthLimitingTextInputFormatter(100)],
      textInputAction: TextInputAction.done,
      onFieldSubmitted: (_) {
        if (!_isManual && _name.text.trim().isNotEmpty) {
          setState(() => _editingName = false);
        }
      },
      decoration: const InputDecoration(labelText: 'Nombre del alimento'),
      validator: (value) =>
          (value?.trim().isEmpty ?? true) ? 'Ingresa un nombre.' : null,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (photo != null) ...[
          ClipRSuperellipse(
            borderRadius: BorderRadius.circular(AppRadius.xl),
            child: AspectRatio(
              aspectRatio: 16 / 10,
              child: Image.memory(
                photo,
                fit: BoxFit.cover,
                gaplessPlayback: true,
                semanticLabel: 'Foto del alimento',
              ),
            ),
          ),
          const SizedBox(height: 16),
        ],
        if (_editingName)
          nameField
        else
          Row(
            children: [
              if (photo == null) ...[
                if (widget.log case final log?)
                  _LogPhoto(log)
                else
                  FoodImage.result(food!, size: 84, radius: AppRadius.lg),
                const SizedBox(width: 16),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _name.text,
                      maxLines: 4,
                      overflow: TextOverflow.ellipsis,
                      style: text.headlineMedium,
                    ),
                    if (brand.isNotEmpty &&
                        !_name.text.toLowerCase().contains(
                          brand.toLowerCase(),
                        )) ...[
                      const SizedBox(height: 2),
                      Text(brand, style: text.bodyMedium),
                    ],
                  ],
                ),
              ),
              CircleIconButton(
                icon: CupertinoIcons.pencil,
                tooltip: 'Editar nombre',
                size: 34,
                iconSize: 17,
                onPressed: () => setState(() => _editingName = true),
              ),
            ],
          ),
      ],
    );
  }

  Widget _manualFields() {
    String? number(String? raw, double max) {
      if (raw?.trim().isEmpty ?? true) return null;
      final value = parseAmount(raw);
      return value == null || !value.isFinite || value < 0 || value > max
          ? 'Entre 0 y ${formatAmount(max)}'
          : null;
    }

    Widget field(int index, String label, {double max = 1000}) => TextFormField(
      controller: _manual[index],
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      textInputAction: TextInputAction.next,
      onChanged: (_) => setState(() {}),
      decoration: InputDecoration(
        labelText: label,
        suffixText: index == 0 ? null : 'g',
        contentPadding: index == 0
            ? null
            : const EdgeInsets.symmetric(horizontal: 12, vertical: 15),
      ),
      validator: (raw) {
        if (index == 0 &&
            (raw?.trim().isEmpty ?? true) &&
            _energyFromMacros <= 0) {
          return 'Escribe las calorías o los macros.';
        }
        return number(raw, max);
      },
    );

    final typed = parseAmount(_manual[0].text);
    final expected = _energyFromMacros;
    final hint = expected <= 0
        ? null
        : typed == null
        ? 'Con tus macros salen ${expected.round()} kcal.'
        : (typed - expected).abs() > 20 + expected * .2
        ? 'Con esos macros serían unas ${expected.round()} kcal. '
              'Revisa si falta algún dato.'
        : null;
    final per100 = _basis == _ManualBasis.per100;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          field(0, 'Energía (kcal)', max: per100 ? 950 : 6000),
          const SizedBox(height: 10),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final (i, label) in const [
                'Proteína',
                'Carbos',
                'Grasas',
              ].indexed) ...[
                if (i > 0) const SizedBox(width: 8),
                Expanded(child: field(i + 1, label, max: per100 ? 100 : 1000)),
              ],
            ],
          ),
          const SizedBox(height: 10),
          TextFormField(
            controller: _manualAmount,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              labelText: per100
                  ? 'Cuánto comiste (g)'
                  : 'Cuántas porciones comiste',
            ),
            validator: (raw) {
              final value = parseAmount(raw);
              final max = per100 ? 5000.0 : 20.0;
              return value == null || value <= 0 || value > max
                  ? 'Ingresa un valor entre 0.1 y ${formatAmount(max)}.'
                  : null;
            },
          ),
          if (hint != null) ...[
            const SizedBox(height: 10),
            Text(hint, style: Theme.of(context).textTheme.bodySmall),
          ],
        ],
      ),
    );
  }

  Widget _ingredients(PortionDraft draft) {
    final add = CircleIconButton(
      icon: CupertinoIcons.plus,
      tooltip: 'Añadir ingrediente',
      size: 34,
      iconSize: 17,
      onPressed: _addIngredient,
    );
    if (!draft.isRecipe) {
      return GroupedSurface(
        children: [
          HelpyRow(
            leading: const Icon(CupertinoIcons.plus_circle, size: 24),
            title: 'Añadir algo más',
            subtitle: 'Azúcar, mantequilla, salsa, guarnición…',
            onTap: _addIngredient,
          ),
        ],
      );
    }
    final items = draft.items;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader('Ingredientes de la porción', action: add),
        const SizedBox(height: 6),
        if (items.isEmpty)
          HelpyEmptyState(
            icon: CupertinoIcons.square_list,
            title: 'Arma tu receta',
            message:
                'Añade cada ingrediente con sus gramos y la suma se calcula sola.',
            actionLabel: 'Añadir ingrediente',
            onAction: _addIngredient,
          )
        else
          GroupedSurface(
            dividerIndent: 70,
            children: [
              for (var i = 0; i < items.length; i++)
                _IngredientRow(
                  key: ValueKey('${items[i].foodId ?? items[i].name}-$i'),
                  item: items[i],
                  onTap: () => _editIngredient(i),
                  onOptions: () => _ingredientOptions(i),
                ),
            ],
          ),
      ],
    );
  }
}

/// Foto propia de un registro del diario o, si no tiene, la del alimento.
class _LogPhoto extends StatefulWidget {
  const _LogPhoto(this.log);

  final FoodLog log;

  @override
  State<_LogPhoto> createState() => _LogPhotoState();
}

class _LogPhotoState extends State<_LogPhoto> {
  late final Future<Uint8List?>? _photo =
      widget.log.hasPhoto && widget.log.id != null
      ? context.read<AppProvider>().foodPhoto(widget.log.id!)
      : null;

  @override
  Widget build(BuildContext context) => FutureBuilder<Uint8List?>(
    future: _photo,
    builder: (_, snapshot) => FoodImage.log(
      widget.log,
      photo: snapshot.data,
      size: 84,
      radius: AppRadius.lg,
    ),
  );
}

class _IngredientRow extends StatelessWidget {
  const _IngredientRow({
    super.key,
    required this.item,
    required this.onTap,
    required this.onOptions,
  });

  final FoodIngredient item;
  final VoidCallback onTap;
  final VoidCallback onOptions;

  @override
  Widget build(BuildContext context) {
    final c = HelpyTokens.of(context);
    final text = Theme.of(context).textTheme;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 9, 6, 9),
        child: Row(
          children: [
            FoodImage.ingredient(item, size: 42),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(item.name, style: text.titleMedium),
                  const SizedBox(height: 1),
                  Text(
                    '${_grams(item.grams)} g · '
                    '${item.caloriesFor(item.grams).round()} kcal',
                    style: text.bodySmall?.copyWith(
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                  if (item.needsConfirmation)
                    Text(
                      'Revisa esta cantidad',
                      style: text.bodySmall?.copyWith(color: c.warning),
                    ),
                ],
              ),
            ),
            CircleIconButton(
              icon: CupertinoIcons.ellipsis,
              tooltip: 'Opciones para ${item.name}',
              color: Colors.transparent,
              onPressed: onOptions,
            ),
          ],
        ),
      ),
    );
  }

  static String _grams(double value) =>
      value < 10 ? formatAmount((value * 10).round() / 10) : '${value.round()}';
}

class _Notice extends StatelessWidget {
  const _Notice(this.message);

  final String message;

  @override
  Widget build(BuildContext context) {
    final c = HelpyTokens.of(context);
    return AppCard(
      color: c.warningFill,
      padding: const EdgeInsets.all(14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(CupertinoIcons.info_circle, size: 20, color: c.warning),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(color: c.ink),
            ),
          ),
        ],
      ),
    );
  }
}

/// Botón principal fijo abajo, con el ancho del contenido.
class _SaveBar extends StatelessWidget {
  const _SaveBar({
    required this.label,
    required this.busy,
    required this.onPressed,
  });

  final String label;
  final bool busy;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => SafeArea(
    top: false,
    child: Align(
      heightFactor: 1,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: kMaxContentWidth),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.page,
            8,
            AppSpacing.page,
            12,
          ),
          child: ActionPillButton(
            label: label,
            busy: busy,
            onPressed: onPressed,
          ),
        ),
      ),
    ),
  );
}
