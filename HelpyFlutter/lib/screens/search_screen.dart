import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/food_log.dart';
import '../models/food_result.dart';
import '../providers/app_provider.dart';
import '../services/food_rag_engine.dart';
import '../services/food_search_service.dart';
import '../theme/app_colors.dart';
import '../widgets/common_widgets.dart';
import '../widgets/food_icons.dart';
import 'food_editor.dart';
import 'scan_screen.dart';

enum _SearchScope {
  all,
  dishes,
  packaged,
  recent,
  basics,
  protein,
  carbs,
  produce,
  dairy,
}

class SearchScreen extends StatefulWidget {
  const SearchScreen({
    super.key,
    required this.day,
    this.findProducts,
    this.initialMealType,
    this.selectIngredient = false,
  });

  final DateTime day;
  final Future<List<FoodResult>> Function(String)? findProducts;
  final String? initialMealType;
  final bool selectIngredient;

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final _search = TextEditingController();
  Timer? _debounce;
  Iterable<({FoodResult food, List<String> aliases})> _staples = const [];
  List<({FoodResult food, List<String> aliases})> _dishes = const [];
  Map<String, FoodResult> _barcodes = const {};
  List<FoodResult> _products = const [];
  List<FoodResult> _cachedMatches = const [];
  String _lastMatchSig = '';
  String _debouncedQuery = '';
  _SearchScope _scope = _SearchScope.all;
  String? _notice;
  bool _loading = false;
  int _request = 0;

  @override
  void initState() {
    super.initState();
    _loadCatalog();
  }

  Future<void> _loadCatalog() async {
    try {
      final local = await FoodSearchService.loadCatalog();
      if (!mounted) return;
      setState(() {
        _staples = local.values.where((row) => row.food.serving == '100 g');
        _dishes = FoodRagEngine.catalogDishes(local);
      });
    } catch (_) {
      if (mounted) setState(() => _notice = 'Catálogo local no disponible.');
      return;
    }
    // Load 7,642+ packaged barcodes asynchronously so staples/dishes appear immediately.
    FoodSearchService.loadVerifiedBarcodes()
        .then((barcodes) {
          if (mounted && barcodes.isNotEmpty) {
            setState(() => _barcodes = barcodes);
          }
        })
        .catchError((_) {});
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    super.dispose();
  }

  void _edited() {
    _debounce?.cancel();
    final raw = _search.text.trim();
    _request++;
    _products = const [];
    _loading = false;
    _notice = null;
    if (raw.isEmpty) {
      _debouncedQuery = '';
      _lastMatchSig = '';
      setState(() {});
      return;
    }
    setState(() {});
    _debounce = Timer(const Duration(milliseconds: 120), () {
      if (!mounted) return;
      setState(() {
        _debouncedQuery = _search.text.trim();
        _lastMatchSig = '';
      });
    });
  }

  Future<void> _submit() async {
    final query = _search.text.trim();
    if (query.length < 2 || _loading) return;
    FocusScope.of(context).unfocus();
    final request = ++_request;
    setState(() {
      _loading = true;
      _notice = null;
    });
    try {
      final service = FoodSearchService.instance;
      final allDigits = RegExp(r'^\d+$').hasMatch(query);
      List<FoodResult> products;
      if (allDigits) {
        final ean = normalizeRetailBarcode(query);
        final upc = normalizeRetailBarcode(query, upce: true);
        final code = ean ?? upc;
        if (code == null) {
          if (mounted && request == _request) {
            setState(() => _notice = 'Revisa los dígitos del código.');
          }
          return;
        }
        var result = await service.byBarcode(code);
        if (result == null && upc != null && upc != code) {
          result = await service.byBarcode(upc);
        }
        products = [?result];
      } else {
        products = await (widget.findProducts ?? service.search)(query);
      }
      if (!mounted || request != _request) return;
      setState(() {
        _products = products;
        if (products.isEmpty) _notice = 'No hubo coincidencias en el catálogo.';
      });
    } catch (error) {
      if (!mounted || request != _request) return;
      final message = error is FormatException
          ? error.message.replaceAll('Open Food Facts', 'el catálogo en línea')
          : 'No pudimos consultar el catálogo en línea. Inténtalo de nuevo.';
      setState(() => _notice = message);
    } finally {
      if (mounted && request == _request) setState(() => _loading = false);
    }
  }

  Future<void> _edit([FoodResult? result]) async {
    final saved = await openFoodEditor(
      context,
      widget.day,
      food: result,
      initialName: result == null ? _search.text.trim() : null,
      initialMealType: widget.initialMealType,
    );
    if (saved && mounted) Navigator.pop(context, true);
  }

  bool _quickAdding = false;

  Future<void> _quickAdd(FoodResult result) async {
    if (_quickAdding || _loading) return;
    setState(() => _quickAdding = true);
    final provider = context.read<AppProvider>();
    final now = DateTime.now();
    final at = isSameDay(widget.day, now)
        ? now
        : DateTime(widget.day.year, widget.day.month, widget.day.day, 12);
    final amount = (result.serving == '100 g' || result.serving == '100 ml')
        ? 100.0
        : 1.0;
    final totals = result.forPortion(amount);
    try {
      await provider.addFood(
        result.name,
        totals.calories,
        totals.protein,
        totals.carbs,
        totals.fat,
        at: at,
        mealType: widget.initialMealType ?? defaultMealTypeForTime(at),
        ingredients: [
          for (final ing in result.ingredients)
            FoodIngredient(
              name: ing.name,
              grams:
                  ing.grams *
                  (result.serving == '100 g' || result.serving == '100 ml'
                      ? amount / 100
                      : amount),
              caloriesPer100g: ing.caloriesPer100g,
              proteinPer100g: ing.proteinPer100g,
              carbsPer100g: ing.carbsPer100g,
              fatPer100g: ing.fatPer100g,
              role: ing.role,
              needsConfirmation: ing.needsConfirmation,
            ),
        ],
      );
      if (mounted) Navigator.pop(context, true);
    } catch (_) {
      if (!mounted) return;
      setState(() => _quickAdding = false);
      showToast(context, 'No se pudo guardar el alimento.', error: true);
    }
  }

  static bool _matchesCategory(_SearchScope scope, FoodResult food) {
    if (scope == _SearchScope.all ||
        scope == _SearchScope.dishes ||
        scope == _SearchScope.packaged ||
        scope == _SearchScope.recent ||
        scope == _SearchScope.basics) {
      return true;
    }
    final text = FoodSearchService.normalizeQuery(
      '${food.name} ${food.brand ?? ''}',
    );
    switch (scope) {
      case _SearchScope.protein:
        final proteinRatio = food.calories <= 0
            ? 0.0
            : (food.protein * 4) / food.calories;
        return proteinRatio >= 0.30 ||
            const [
              'pollo',
              'pavo',
              'atun',
              'huevo',
              'res',
              'carne',
              'salmon',
              'cerdo',
              'tofu',
              'pescado',
              'merluza',
              'camaron',
              'pechuga',
              'lenteja',
            ].any(text.contains);
      case _SearchScope.carbs:
        final carbRatio = food.calories <= 0
            ? 0.0
            : (food.carbs * 4) / food.calories;
        return carbRatio >= 0.50 ||
            const [
              'arroz',
              'avena',
              'pan',
              'pasta',
              'papa',
              'camote',
              'quinoa',
              'tortilla',
              'fideo',
              'cereal',
            ].any(text.contains);
      case _SearchScope.produce:
        return const [
          'manzana',
          'platano',
          'banano',
          'naranja',
          'fresa',
          'arandano',
          'palta',
          'aguacate',
          'tomate',
          'lechuga',
          'espinaca',
          'brocoli',
          'zanahoria',
          'pepino',
          'verdura',
          'ensalada',
          'cebolla',
          'pimiento',
          'fruta',
        ].any(text.contains);
      case _SearchScope.dairy:
        return const [
          'leche',
          'yogur',
          'yogurt',
          'queso',
          'requeson',
          'kefir',
          'mantequilla',
        ].any(text.contains);
      case _SearchScope.all:
      case _SearchScope.dishes:
      case _SearchScope.packaged:
      case _SearchScope.recent:
      case _SearchScope.basics:
        return true;
    }
  }

  Future<void> _scan() async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => ScanScreen(
          day: widget.day,
          initialMealType: widget.initialMealType,
          initialAction: ScanEntryAction.capture,
        ),
      ),
    );
    if (saved == true && mounted) Navigator.pop(context, true);
  }

  List<FoodResult> _computeMatches({
    required String query,
    required bool isPicker,
    required List<FoodLog> recentLogs,
  }) {
    final sig =
        '$query|${_scope.index}|$isPicker|${_staples.length}|${_dishes.length}|${_barcodes.length}|${_products.length}|${recentLogs.length}';
    if (sig == _lastMatchSig) return _cachedMatches;
    final seenRecent = <String>{};
    final recent = <FoodResult>[];
    for (final log in recentLogs) {
      final key = FoodSearchService.normalizeQuery(log.name);
      if (key.isEmpty || !seenRecent.add(key)) continue;
      var hydratedIngredients = log.ingredients;
      if (hydratedIngredients.isEmpty) {
        for (final dish in _dishes) {
          if (FoodSearchService.normalizeQuery(dish.food.name) == key) {
            hydratedIngredients = dish.food.ingredients;
            break;
          }
        }
      }
      recent.add(
        FoodResult(
          name: log.name,
          serving: 'porción',
          calories: log.calories.toDouble(),
          protein: log.protein.toDouble(),
          carbs: log.carbs.toDouble(),
          fat: log.fat.toDouble(),
          ingredients: hydratedIngredients,
        ),
      );
    }

    final includeRecent =
        _scope != _SearchScope.basics &&
        _scope != _SearchScope.dishes &&
        _scope != _SearchScope.packaged;
    final includeDishes =
        !isPicker &&
        (_scope == _SearchScope.all || _scope == _SearchScope.dishes);
    final includeBasics =
        _scope != _SearchScope.recent &&
        _scope != _SearchScope.dishes &&
        _scope != _SearchScope.packaged;
    final includePackaged =
        _scope == _SearchScope.all ||
        _scope == _SearchScope.packaged ||
        _scope == _SearchScope.protein ||
        _scope == _SearchScope.carbs ||
        _scope == _SearchScope.produce ||
        _scope == _SearchScope.dairy;
    final localPackaged = (includePackaged && query.length >= 2)
        ? FoodSearchService.searchLocalBarcodes(query, _barcodes, limit: 35)
        : (includePackaged && _scope == _SearchScope.packaged)
        ? _barcodes.values
              .where(
                (f) => (f.source?.contains('PE') ?? false) || (f.brand != null),
              )
              .take(40)
              .toList()
        : const <FoodResult>[];
    final matches = <String, FoodResult>{};
    for (final food in [
      if (includeRecent)
        ...FoodSearchService.localSearch(
          query,
          recent.map((food) => (food: food, aliases: const <String>[])),
        ).where((food) => _matchesCategory(_scope, food)).take(8),
      if (includeDishes && (query.isNotEmpty || _scope == _SearchScope.dishes))
        ...FoodSearchService.localSearch(
          query,
          _dishes,
        ).take(query.isEmpty ? 20 : 12),
      if (includeBasics)
        ...FoodSearchService.localSearch(query, _staples)
            .where((food) => _matchesCategory(_scope, food))
            .take(query.isEmpty ? 20 : 28),
      if (includePackaged) ...localPackaged,
      if (includeDishes && query.isEmpty && _scope == _SearchScope.all)
        ..._dishes.take(8).map((entry) => entry.food),
      if (includePackaged) ..._products,
    ]) {
      if (!_matchesCategory(_scope, food)) continue;
      if (isPicker && food.serving != '100 g' && food.serving != '100 ml') {
        continue;
      }
      final key = FoodSearchService.normalizeQuery(
        '${food.name} ${food.brand ?? ''}',
      );
      final nameOnlyKey = FoodSearchService.normalizeQuery(food.name);
      final dedupeKey = (food.brand == null || food.brand!.trim().isEmpty)
          ? nameOnlyKey
          : key;
      final existing = matches[dedupeKey];
      if (existing == null ||
          (existing.ingredients.isEmpty && food.ingredients.isNotEmpty) ||
          (existing.ingredients.isEmpty == food.ingredients.isEmpty &&
              existing.serving == 'porción' &&
              food.serving == '100 g')) {
        matches[dedupeKey] = food;
      }
    }
    _lastMatchSig = sig;
    return _cachedMatches = matches.values.toList(growable: false);
  }

  @override
  Widget build(BuildContext context) {
    final query = _search.text.trim();
    final filterQuery = _debouncedQuery.isEmpty && query.isEmpty
        ? ''
        : (_debouncedQuery.isNotEmpty ? _debouncedQuery : query);
    final isPicker = widget.selectIngredient;
    final recentLogs = isPicker
        ? const <FoodLog>[]
        : context.select<AppProvider, List<FoodLog>>(
            (app) => app.recentFoods.take(80).toList(),
          );
    final matchList = _computeMatches(
      query: filterQuery,
      isPicker: isPicker,
      recentLogs: recentLogs,
    );
    final c = HelpyTokens.of(context);
    final text = Theme.of(context).textTheme;
    final canShowSuggestions = query.isEmpty && _scope == _SearchScope.all;
    final slot = widget.initialMealType == null
        ? null
        : mealSlotFor(widget.initialMealType!);

    return Scaffold(
      appBar: AppBar(
        title: Text(isPicker ? 'Añadir ingrediente' : 'Buscar alimento'),
        actions: [
          if (slot != null)
            Padding(
              padding: const EdgeInsets.only(right: 16),
              child: PillBadge(
                label: slot.label,
                background: c.tint,
                foreground: c.accent,
              ),
            ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: ResponsiveBody(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 10),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _search,
                        maxLength: 100,
                        textInputAction: TextInputAction.search,
                        onSubmitted: (_) => _submit(),
                        onChanged: (_) => _edited(),
                        decoration: InputDecoration(
                          labelText: isPicker
                              ? 'Ingrediente o marca'
                              : 'Alimento, marca o código',
                          counterText: '',
                          prefixIcon: IconButton(
                            tooltip: 'Buscar alimentos',
                            onPressed: query.length < 2 || _loading
                                ? null
                                : _submit,
                            icon: const Icon(Icons.search_rounded),
                          ),
                          suffixIcon: query.isEmpty
                              ? null
                              : IconButton(
                                  tooltip: 'Borrar búsqueda',
                                  onPressed: () {
                                    _search.clear();
                                    _edited();
                                  },
                                  icon: const Icon(
                                    Icons.close_rounded,
                                    size: 20,
                                  ),
                                ),
                        ),
                      ),
                    ),
                    if (!isPicker) ...[
                      const SizedBox(width: 8),
                      IconButton.filledTonal(
                        tooltip: 'Escanear o tomar foto',
                        onPressed: _scan,
                        style: IconButton.styleFrom(
                          minimumSize: const Size.square(50),
                          backgroundColor: c.tint,
                          foregroundColor: c.accent,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                            side: BorderSide(color: c.border),
                          ),
                        ),
                        icon: const Icon(Icons.photo_camera_outlined),
                      ),
                    ],
                  ],
                ),
              ),
              SizedBox(
                height: MediaQuery.textScalerOf(context).scale(14) + 36,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  children: [
                    for (final option in [
                      (
                        scope: _SearchScope.all,
                        label: 'Todos',
                        icon: Icons.apps_rounded,
                      ),
                      if (!isPicker)
                        (
                          scope: _SearchScope.dishes,
                          label: 'Platos',
                          icon: Icons.restaurant_rounded,
                        ),
                      (
                        scope: _SearchScope.protein,
                        label: 'Proteínas',
                        icon: Icons.set_meal_rounded,
                      ),
                      (
                        scope: _SearchScope.carbs,
                        label: 'Carbos',
                        icon: Icons.bakery_dining_rounded,
                      ),
                      (
                        scope: _SearchScope.packaged,
                        label: 'Empaquetados',
                        icon: Icons.inventory_2_outlined,
                      ),
                      if (!isPicker)
                        (
                          scope: _SearchScope.basics,
                          label: 'Básicos',
                          icon: Icons.kitchen_outlined,
                        ),
                      if (!isPicker)
                        (
                          scope: _SearchScope.recent,
                          label: 'Recientes',
                          icon: Icons.history_rounded,
                        ),
                      (
                        scope: _SearchScope.produce,
                        label: 'Frutas y verduras',
                        icon: Icons.eco_outlined,
                      ),
                      (
                        scope: _SearchScope.dairy,
                        label: 'Lácteos',
                        icon: Icons.local_drink_outlined,
                      ),
                    ])
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 180),
                          curve: Curves.easeOutCubic,
                          decoration: BoxDecoration(
                            color: _scope == option.scope
                                ? c.accent
                                : c.surface,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: _scope == option.scope
                                  ? c.accent
                                  : c.border,
                            ),
                          ),
                          child: Material(
                            color: Colors.transparent,
                            child: InkWell(
                              borderRadius: BorderRadius.circular(14),
                              onTap: () =>
                                  setState(() => _scope = option.scope),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 13,
                                  vertical: 8,
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      option.icon,
                                      size: 16,
                                      color: _scope == option.scope
                                          ? c.onAccent
                                          : c.inkSoft,
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      option.label,
                                      style: text.labelLarge?.copyWith(
                                        color: _scope == option.scope
                                            ? c.onAccent
                                            : c.ink,
                                        fontWeight: _scope == option.scope
                                            ? FontWeight.w700
                                            : FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              if (_loading)
                const LinearProgressIndicator(
                  semanticsLabel: 'Buscando alimentos',
                ),
              Expanded(
                child: CustomScrollView(
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  slivers: [
                    if (matchList.isNotEmpty &&
                        (canShowSuggestions || query.isNotEmpty))
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(20, 4, 20, 10),
                        sliver: SliverToBoxAdapter(
                          child: SectionHeader(
                            canShowSuggestions
                                ? (isPicker
                                      ? 'Ingredientes'
                                      : 'Sugeridos para ti')
                                : 'Resultados',
                          ),
                        ),
                      ),
                    if (matchList.isNotEmpty)
                      SliverPadding(
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        sliver: SliverList.builder(
                          itemCount: matchList.length,
                          itemBuilder: (_, idx) {
                            final food = matchList[idx];
                            return _FoodSearchRow(
                              key: ValueKey(
                                food.barcode ??
                                    '${food.name}|${food.brand ?? ''}|${food.serving ?? ''}',
                              ),
                              food: food,
                              busy: _quickAdding,
                              onTap: () => isPicker
                                  ? Navigator.pop(context, food)
                                  : _edit(food),
                              onQuickAdd: () => isPicker
                                  ? Navigator.pop(context, food)
                                  : _quickAdd(food),
                            );
                          },
                        ),
                      ),
                    if (_notice case final notice?)
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(20, 10, 20, 10),
                        sliver: SliverToBoxAdapter(
                          child: Semantics(
                            liveRegion: true,
                            child: AppCard(
                              color: c.warningFill,
                              borderColor: c.warning.withValues(alpha: 0.35),
                              padding: const EdgeInsets.all(14),
                              child: Text(
                                notice,
                                style: TextStyle(color: c.warning),
                              ),
                            ),
                          ),
                        ),
                      ),
                    if (!isPicker)
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(20, 6, 20, 28),
                        sliver: SliverToBoxAdapter(
                          child: AppCard(
                            color: c.tint,
                            onTap: _edit,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 12,
                            ),
                            child: Row(
                              children: [
                                DecoratedBox(
                                  decoration: BoxDecoration(
                                    color: c.surface,
                                    shape: BoxShape.circle,
                                  ),
                                  child: Padding(
                                    padding: const EdgeInsets.all(8),
                                    child: Icon(
                                      Icons.edit_outlined,
                                      color: c.accent,
                                      size: 20,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Text(
                                    query.isEmpty
                                        ? 'Crear alimento'
                                        : 'Crear «$query»',
                                    style: text.titleMedium,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                Icon(
                                  Icons.chevron_right_rounded,
                                  color: c.accent,
                                ),
                              ],
                            ),
                          ),
                        ),
                      )
                    else
                      const SliverToBoxAdapter(child: SizedBox(height: 28)),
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

class _FoodLeadingVisual extends StatefulWidget {
  const _FoodLeadingVisual({required this.food});

  final FoodResult food;

  @override
  State<_FoodLeadingVisual> createState() => _FoodLeadingVisualState();
}

class _FoodLeadingVisualState extends State<_FoodLeadingVisual> {
  String? _resolvedUrl;

  @override
  void initState() {
    super.initState();
    _maybeResolve();
  }

  @override
  void didUpdateWidget(covariant _FoodLeadingVisual oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.food.barcode != widget.food.barcode ||
        oldWidget.food.imageUrl != widget.food.imageUrl) {
      _resolvedUrl = null;
      _maybeResolve();
    }
  }

  void _maybeResolve() {
    final direct = widget.food.imageUrl;
    if (direct != null && direct.startsWith('https://')) return;
    final code = widget.food.barcode;
    if (code == null || code.isEmpty) return;
    FoodSearchService.resolveProductImageUrl(code).then((url) {
      if (mounted && url != null && _resolvedUrl != url) {
        setState(() => _resolvedUrl = url);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = HelpyTokens.of(context);
    final imgUrl =
        (widget.food.imageUrl != null &&
            widget.food.imageUrl!.startsWith('https://'))
        ? widget.food.imageUrl
        : _resolvedUrl;
    final exactIcon = buildExactFoodIcon(widget.food.name, size: 46);
    if (imgUrl != null) {
      return Padding(
        padding: const EdgeInsets.only(right: 12),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: SizedBox.square(
            dimension: 46,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: c.tint,
                border: Border.all(color: c.border.withValues(alpha: 0.7)),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Image.network(
                imgUrl,
                width: 46,
                height: 46,
                cacheWidth: 120,
                fit: BoxFit.cover,
                headers: const {'User-Agent': 'HelpyApp/1.0'},
                errorBuilder: (_, _, _) => exactIcon ?? const SizedBox.shrink(),
              ),
            ),
          ),
        ),
      );
    }
    if (exactIcon == null) return const SizedBox.shrink();
    return Padding(padding: const EdgeInsets.only(right: 12), child: exactIcon);
  }
}

class _FoodSearchRow extends StatelessWidget {
  const _FoodSearchRow({
    super.key,
    required this.food,
    required this.onTap,
    required this.onQuickAdd,
    this.busy = false,
  });

  final FoodResult food;
  final VoidCallback onTap;
  final VoidCallback onQuickAdd;
  final bool busy;

  @override
  Widget build(BuildContext context) {
    final c = HelpyTokens.of(context);
    final text = Theme.of(context).textTheme;
    final units = resolveCoherentUnits(food);
    final primaryUnit = units.first;
    final unitHint = food.ingredients.isNotEmpty
        ? '${primaryUnit.label} · ${food.ingredients.length} ing.'
        : (food.brand != null && food.brand!.isNotEmpty
              ? '${food.brand} · ${primaryUnit.label}'
              : '${food.serving ?? primaryUnit.label} · ${primaryUnit.label}');
    final isCustom = food.isCustom;
    final goldBorder = const Color(0xFFD97706).withValues(alpha: 0.45);
    final goldFill = const Color(0xFFF59E0B).withValues(alpha: 0.06);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: AppCard(
        borderRadius: 16,
        color: isCustom ? Color.alphaBlend(goldFill, c.surface) : c.surface,
        borderColor: isCustom ? goldBorder : null,
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
        onTap: onTap,
        child: Row(
          children: [
            _FoodLeadingVisual(food: food),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    food.name,
                    style: text.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 3),
                  Text(
                    unitHint,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: c.inkSoft,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (food.ingredients.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      food.ingredients.take(3).map((i) => i.name).join(', '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 11, color: c.inkFaint),
                    ),
                  ],
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 10,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          MacroFlameIcon(size: 13.5, color: c.ink),
                          const SizedBox(width: 3),
                          Flexible(
                            child: Text(
                              '${food.calories.round()} kcal',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w800,
                                color: c.ink,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          MacroDrumstickIcon(size: 12, color: c.protein),
                          const SizedBox(width: 3),
                          Text(
                            '${food.protein.round()}g',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: c.inkSoft,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ],
                      ),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          MacroWheatIcon(size: 12, color: c.carbs),
                          const SizedBox(width: 3),
                          Text(
                            '${food.carbs.round()}g',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: c.inkSoft,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ],
                      ),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          MacroAvocadoIcon(size: 12, color: c.fat),
                          const SizedBox(width: 3),
                          Text(
                            '${food.fat.round()}g',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: c.inkSoft,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Material(
              color: isCustom
                  ? const Color(0xFFF59E0B).withValues(alpha: 0.14)
                  : c.tint,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(11),
                side: BorderSide(color: isCustom ? goldBorder : c.border),
              ),
              clipBehavior: Clip.antiAlias,
              child: IconButton(
                tooltip: 'Añadir ${food.name}',
                onPressed: busy ? null : onQuickAdd,
                constraints: const BoxConstraints.tightFor(
                  width: 38,
                  height: 38,
                ),
                padding: EdgeInsets.zero,
                icon: Icon(Icons.add_rounded, size: 20, color: c.ink),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
