import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../models/food_log.dart';
import '../models/food_result.dart';
import '../models/portion_draft.dart';
import '../providers/app_provider.dart';
import '../services/food_rag_engine.dart';
import '../services/food_search_service.dart';
import '../services/gemini_service.dart';
import '../theme/app_colors.dart';
import '../widgets/common_widgets.dart';
import '../widgets/food_image.dart';
import 'food_editor.dart';
import 'scan_screen.dart';

enum _Scope {
  all('Todos'),
  recent('Recientes'),
  dishes('Platos', {'platos', 'sopas'}),
  protein('Proteínas', {
    'carnes',
    'aves',
    'pescados',
    'huevos',
    'proteínas vegetales',
    'suplementos',
  }),
  carbs('Carbos', {'cereales', 'panes', 'tubérculos', 'menestras'}),
  fruit('Frutas', {'frutas'}),
  vegetables('Verduras', {'verduras'}),
  dairy('Lácteos', {'lácteos'}),
  drinks('Bebidas', {'bebidas'}),
  sweets('Dulces y snacks', {'dulces', 'snacks', 'frutos secos'}),
  packaged('Envasados');

  const _Scope(this.label, [this.groups = const {}]);

  final String label;
  final Set<String> groups;
}

typedef _Section = ({String title, List<_Hit> hits});

/// Fila de resultados: el alimento con la cantidad que se añadiría.
class _Hit {
  _Hit(this.food, {this.isRecent = false});

  final FoodResult food;
  final bool isRecent;
  late final PortionDraft draft = FoodRagEngine.draftFor(food);

  String get key =>
      '${food.barcode ?? food.id ?? food.name}|${food.brand ?? ''}|$isRecent';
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
  final _scroll = ScrollController();
  Timer? _debounce;
  Iterable<({FoodResult food, List<String> aliases})> _staples = const [];
  List<({FoodResult food, List<String> aliases})> _dishes = const [];
  Map<String, FoodResult> _barcodes = const {};
  List<FoodResult> _products = const [];

  /// Comida completa entendida en el texto: "2 huevos con palta y café".
  FoodResult? _meal;
  String _query = '';
  var _scope = _Scope.all;
  String? _notice;
  bool _loading = false;
  bool _thinking = false;
  int _request = 0;

  /// Alimentos ya añadidos sin salir de la búsqueda.
  final _added = <String>{};
  String? _adding;

  List<_Section> _sections = const [];
  Object? _sectionsFor;

  bool get _picking => widget.selectIngredient;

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
        _staples = local.values.where((row) => row.food.isPerWeight);
        _dishes = FoodRagEngine.catalogDishes(local);
      });
    } catch (_) {
      if (mounted) setState(() => _notice = 'Catálogo local no disponible.');
      return;
    }
    // Los envasados tardan más: los alimentos frescos ya se pueden buscar.
    try {
      final barcodes = await FoodSearchService.loadVerifiedBarcodes();
      if (mounted && barcodes.isNotEmpty) setState(() => _barcodes = barcodes);
    } catch (_) {
      // Sin ellos la búsqueda sigue con el catálogo.
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _edited() {
    _debounce?.cancel();
    _request++;
    setState(() {
      _products = const [];
      _loading = false;
      _thinking = false;
      _notice = null;
      _meal = null;
    });
    if (_scroll.hasClients) _scroll.jumpTo(0);
    if (_search.text.trim().isEmpty) {
      setState(() => _query = '');
      return;
    }
    _debounce = Timer(const Duration(milliseconds: 120), _apply);
  }

  Future<void> _apply() async {
    if (!mounted) return;
    final query = _search.text.trim();
    setState(() => _query = query);
    if (_picking) return;
    final request = _request;
    final meal = await _readMeal(query);
    if (mounted && request == _request) setState(() => _meal = meal);
  }

  static final _quantity = RegExp(
    r'\d|[½¼¾]|\b(un|una|uno|medio|media|dos|tres|cuatro|cinco|seis|doble|par|docena|taza|tazas|vaso|vasos|plato|cucharada|cucharadas|porcion|porción|gramos|sin)\b',
    caseSensitive: false,
  );

  /// Solo interesa cuando el texto describe una comida, no un nombre suelto.
  static Future<FoodResult?> _readMeal(String query) async {
    if (RegExp(r'^[\d\s]+$').hasMatch(query) || !query.contains(' ')) {
      return null;
    }
    try {
      final meal = await FoodRagEngine.instance.analyzePrompt(query);
      if (meal == null) return null;
      final several = meal.id == null && meal.ingredients.length > 1;
      return several || _quantity.hasMatch(query) ? meal : null;
    } catch (_) {
      return null;
    }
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
      final List<FoodResult> products;
      if (RegExp(r'^[\d\s-]+$').hasMatch(query)) {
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
        if (products.isEmpty) {
          _notice = 'No hay más productos con ese nombre en línea.';
        }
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

  /// Pide a la IA lo que el teléfono no pudo entender del todo.
  Future<void> _askAi() async {
    if (_thinking) return;
    FocusScope.of(context).unfocus();
    final request = ++_request;
    setState(() => _thinking = true);
    final meal = await GeminiService.instance.analyzeMealText(_query);
    if (!mounted || request != _request) return;
    setState(() => _thinking = false);
    if (meal == null) {
      showToast(
        context,
        'No se pudo calcular ahora. Prueba con menos palabras o créalo a mano.',
        error: true,
      );
      return;
    }
    await _open(meal);
  }

  Future<void> _open([FoodResult? food]) async {
    final saved = await openFoodEditor(
      context,
      widget.day,
      food: food,
      initialName: food == null ? _search.text.trim() : null,
      initialMealType: widget.initialMealType,
    );
    if (saved && mounted) Navigator.pop(context, true);
  }

  /// Añade la porción que muestra la fila y deja seguir añadiendo.
  Future<void> _quickAdd(_Hit hit) async {
    if (_adding != null) return;
    setState(() => _adding = hit.key);
    final at = logTimeFor(widget.day, widget.initialMealType);
    final totals = hit.draft.nutrition;
    try {
      await context.read<AppProvider>().addFood(
        hit.food.name,
        totals.calories.round(),
        totals.protein.round(),
        totals.carbs.round(),
        totals.fat.round(),
        at: at,
        mealType: widget.initialMealType ?? defaultMealTypeForTime(at),
        ingredients: hit.draft.savedIngredients,
      );
      if (!mounted) return;
      HapticFeedback.lightImpact();
      setState(() {
        _adding = null;
        _added.add(hit.key);
      });
      showToast(
        context,
        '${hit.food.name}: ${totals.calories.round()} kcal añadidas',
      );
    } catch (_) {
      if (!mounted) return;
      setState(() => _adding = null);
      showToast(context, 'No se pudo guardar el alimento.', error: true);
    }
  }

  void _choose(_Hit hit) =>
      _picking ? Navigator.pop(context, hit.food) : _open(hit.food);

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

  // Resultados ----------------------------------------------------------------

  /// Lo último registrado, una vez por nombre y con la cantidad que tuvo.
  static List<FoodResult> _recents(List<FoodLog> logs) {
    final seen = <String>{};
    return [
      for (final log in logs)
        if (FoodSearchService.normalizeQuery(log.name) case final key
            when key.isNotEmpty && seen.add(key))
          FoodResult(
            name: log.name,
            serving: 'porción',
            calories: log.calories.toDouble(),
            protein: log.protein.toDouble(),
            carbs: log.carbs.toDouble(),
            fat: log.fat.toDouble(),
            ingredients: log.ingredients,
          ),
    ];
  }

  List<_Section> _compute(List<FoodLog> logs) {
    final sig = (
      _query,
      _scope,
      _staples,
      _dishes,
      _barcodes,
      _products,
      logs.length,
      logs.firstOrNull?.id,
    );
    if (sig == _sectionsFor) return _sections;
    _sectionsFor = sig;
    return _sections = _build(logs);
  }

  List<_Section> _build(List<FoodLog> logs) {
    final query = _query;
    final seen = <String>{};
    List<_Hit> hits(
      Iterable<FoodResult> foods,
      int limit, {
      bool isRecent = false,
    }) => [
      for (final food in foods)
        if (seen.add(
          FoodSearchService.normalizeQuery(
            '${food.name} ${food.brand ?? ''}'.trim(),
          ),
        ))
          _Hit(food, isRecent: isRecent),
    ].take(limit).toList();
    List<_Section> clean(List<_Section> sections) => [
      for (final section in sections)
        if (section.hits.isNotEmpty) section,
    ];

    final recent = _picking ? const <FoodResult>[] : _recents(logs);
    final groups = _scope.groups;
    final foods = [
      if (!_picking) ..._dishes,
      ..._staples,
    ].where((row) => groups.isEmpty || groups.contains(row.food.group));

    if (query.isEmpty) {
      return clean(switch (_scope) {
        _Scope.all when _picking => [
          (
            title: 'Ingredientes',
            hits: hits(_staples.map((row) => row.food), 60),
          ),
        ],
        _Scope.all => [
          (title: 'Recientes', hits: hits(recent, 8, isRecent: true)),
          (
            title: 'Platos de casa',
            hits: hits(_dishes.map((row) => row.food), 12),
          ),
          (title: 'Básicos', hits: hits(_staples.map((row) => row.food), 20)),
        ],
        _Scope.recent => [
          (title: 'Recientes', hits: hits(recent, 40, isRecent: true)),
        ],
        _Scope.packaged => [
          (title: 'Productos envasados', hits: hits(_localProducts, 40)),
        ],
        _ => [
          (title: _scope.label, hits: hits(foods.map((row) => row.food), 400)),
        ],
      });
    }

    final own = FoodSearchService.rankedSearch(
      query,
      recent.map((food) => (food: food, aliases: const <String>[])),
    ).where((row) => row.rank < FoodSearchService.typoRank);
    final ranked = _scope == _Scope.packaged || _scope == _Scope.recent
        ? const <({FoodResult food, int rank})>[]
        : FoodSearchService.rankedSearch(query, foods);
    final guessed =
        ranked.isNotEmpty && ranked.first.rank >= FoodSearchService.typoRank;
    final products = _scope == _Scope.all || _scope == _Scope.packaged
        ? [
            ..._products.where((food) => !_picking || food.isPerWeight),
            ...FoodSearchService.searchLocalBarcodes(
              query,
              _barcodes,
              limit: 35,
            ),
          ]
        : const <FoodResult>[];
    final sections = <_Section>[
      if (_scope == _Scope.all || _scope == _Scope.recent)
        (
          title: 'Recientes',
          hits: hits(
            own.map((row) => row.food),
            _scope == _Scope.recent ? 40 : 3,
            isRecent: true,
          ),
        ),
      (
        title: guessed ? 'Quizás buscabas' : 'Alimentos y platos',
        hits: hits(ranked.map((row) => row.food), guessed ? 6 : 30),
      ),
    ];
    final packaged = (title: 'Productos envasados', hits: hits(products, 40));
    // Lo encontrado en línea va antes que una simple corrección.
    guessed && _products.isNotEmpty
        ? sections.insert(sections.length - 1, packaged)
        : sections.add(packaged);
    return clean(sections);
  }

  /// Envasados del Perú primero.
  Iterable<FoodResult> get _localProducts => [
    ..._barcodes.values.where((f) => f.barcode?.startsWith('775') ?? false),
    ..._barcodes.values.where((f) => !(f.barcode?.startsWith('775') ?? false)),
  ];

  // Interfaz ------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final logs = _picking
        ? const <FoodLog>[]
        : context.select<AppProvider, List<FoodLog>>(
            (app) => app.recentFoods.take(120).toList(),
          );
    final sections = _compute(logs);
    final text = Theme.of(context).textTheme;
    final query = _search.text.trim();
    final slot = widget.initialMealType;
    final bottom = MediaQuery.paddingOf(context).bottom;
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: ResponsiveBody(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.page,
                ),
                child: HelpyTopBar(
                  leading: CircleIconButton(
                    icon: CupertinoIcons.chevron_back,
                    tooltip: MaterialLocalizations.of(
                      context,
                    ).backButtonTooltip,
                    onPressed: () =>
                        Navigator.maybePop(context, _added.isNotEmpty),
                  ),
                  center: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          _picking ? 'Añadir ingrediente' : 'Buscar alimento',
                          style: text.titleLarge,
                        ),
                        if (slot != null)
                          Text(
                            mealSlotFor(slot).label,
                            style: text.labelMedium,
                          ),
                      ],
                    ),
                  ),
                  trailing: _picking
                      ? null
                      : CircleIconButton(
                          icon: CupertinoIcons.camera_viewfinder,
                          iconSize: 22,
                          prominent: true,
                          tooltip: 'Escanear o tomar foto',
                          onPressed: _scan,
                        ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.page,
                  6,
                  AppSpacing.page,
                  10,
                ),
                child: _SearchField(
                  controller: _search,
                  hint: _picking
                      ? 'Ingrediente o marca'
                      : 'Alimento, marca, código o tu comida entera',
                  busy: _loading,
                  onChanged: _edited,
                  onSubmit: _submit,
                ),
              ),
              _ScopeBar(
                scopes: [
                  for (final scope in _Scope.values)
                    if (!_picking ||
                        scope != _Scope.dishes && scope != _Scope.recent)
                      scope,
                ],
                selected: _scope,
                onSelected: (scope) {
                  if (_scroll.hasClients) _scroll.jumpTo(0);
                  setState(() => _scope = scope);
                },
              ),
              const SizedBox(height: 4),
              Expanded(
                child: CustomScrollView(
                  controller: _scroll,
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  slivers: [
                    if (_meal case final meal?)
                      _box(
                        _MealCard(
                          meal: meal,
                          thinking: _thinking,
                          onTap: () => _open(meal),
                          onAskAi: _askAi,
                        ),
                      ),
                    for (final section in sections) ...[
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(
                          AppSpacing.page,
                          14,
                          AppSpacing.page,
                          8,
                        ),
                        sliver: SliverToBoxAdapter(
                          child: SectionHeader(section.title),
                        ),
                      ),
                      SliverPadding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.page,
                        ),
                        sliver: SliverList.separated(
                          itemCount: section.hits.length,
                          separatorBuilder: (_, _) => const SizedBox(height: 8),
                          itemBuilder: (_, i) {
                            final hit = section.hits[i];
                            return _FoodRow(
                              key: ValueKey(hit.key),
                              hit: hit,
                              picking: _picking,
                              added: _added.contains(hit.key),
                              busy: _adding == hit.key,
                              onTap: () => _choose(hit),
                              onAdd: () =>
                                  _picking ? _choose(hit) : _quickAdd(hit),
                            );
                          },
                        ),
                      ),
                    ],
                    if (_notice case final notice?)
                      _box(
                        Semantics(
                          liveRegion: true,
                          child: Text(
                            notice,
                            textAlign: TextAlign.center,
                            style: text.bodyMedium,
                          ),
                        ),
                      ),
                    if (sections.isEmpty &&
                        query.isEmpty &&
                        _staples.isNotEmpty)
                      _box(
                        HelpyEmptyState(
                          icon: CupertinoIcons.clock,
                          title: _scope == _Scope.recent
                              ? 'Aún no hay recientes'
                              : 'Nada por aquí',
                          message:
                              'Lo que registres aparecerá aquí para repetirlo '
                              'con un toque.',
                        ),
                      ),
                    if (query.length >= 2 || !_picking)
                      _box(
                        _MoreOptions(
                          query: query,
                          picking: _picking,
                          loading: _loading,
                          searched: _products.isNotEmpty || _notice != null,
                          thinking: _thinking,
                          onSearchOnline: _submit,
                          onAskAi:
                              _meal == null &&
                                  query.contains(' ') &&
                                  GeminiService.instance.canEstimateText
                              ? _askAi
                              : null,
                          onCreate: _open,
                        ),
                      ),
                    SliverToBoxAdapter(child: SizedBox(height: bottom + 24)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  static Widget _box(Widget child) => SliverPadding(
    padding: const EdgeInsets.fromLTRB(AppSpacing.page, 12, AppSpacing.page, 0),
    sliver: SliverToBoxAdapter(child: child),
  );
}

/// Campo de búsqueda de iOS: lupa, texto y borrar.
class _SearchField extends StatelessWidget {
  const _SearchField({
    required this.controller,
    required this.hint,
    required this.busy,
    required this.onChanged,
    required this.onSubmit,
  });

  final TextEditingController controller;
  final String hint;
  final bool busy;
  final VoidCallback onChanged;
  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context) {
    final c = HelpyTokens.of(context);
    final empty = controller.text.isEmpty;
    return TextField(
      controller: controller,
      textInputAction: TextInputAction.search,
      inputFormatters: [LengthLimitingTextInputFormatter(200)],
      onSubmitted: (_) => onSubmit(),
      onChanged: (_) => onChanged(),
      decoration: InputDecoration(
        hintText: hint,
        hintMaxLines: 1,
        fillColor: c.surface,
        contentPadding: const EdgeInsets.symmetric(vertical: 13),
        prefixIcon: busy
            ? const CupertinoActivityIndicator(radius: 9)
            : IconButton(
                tooltip: 'Buscar alimentos',
                onPressed: controller.text.trim().length < 2 ? null : onSubmit,
                icon: const Icon(CupertinoIcons.search, size: 20),
              ),
        suffixIcon: empty
            ? null
            : IconButton(
                tooltip: 'Borrar búsqueda',
                onPressed: () {
                  controller.clear();
                  onChanged();
                },
                icon: Icon(
                  CupertinoIcons.clear_circled_solid,
                  size: 19,
                  color: c.inkFaint,
                ),
              ),
      ),
    );
  }
}

class _ScopeBar extends StatelessWidget {
  const _ScopeBar({
    required this.scopes,
    required this.selected,
    required this.onSelected,
  });

  final List<_Scope> scopes;
  final _Scope selected;
  final ValueChanged<_Scope> onSelected;

  @override
  Widget build(BuildContext context) {
    final c = HelpyTokens.of(context);
    final text = Theme.of(context).textTheme;
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page),
      child: Row(
        children: [
          for (final scope in scopes)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: Semantics(
                button: true,
                selected: scope == selected,
                child: TactileTap(
                  child: Material(
                    color: scope == selected ? c.accent : c.surface,
                    shape: const StadiumBorder(),
                    clipBehavior: Clip.antiAlias,
                    animationDuration: HelpyMotion.quick,
                    child: InkWell(
                      onTap: () {
                        HapticFeedback.selectionClick();
                        onSelected(scope);
                      },
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(minHeight: 38),
                        child: Center(
                          widthFactor: 1,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 15,
                              vertical: 7,
                            ),
                            child: Text(
                              scope.label,
                              style: text.titleSmall?.copyWith(
                                color: scope == selected ? c.onAccent : c.ink,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Resultado de leer una comida escrita en una frase.
class _MealCard extends StatelessWidget {
  const _MealCard({
    required this.meal,
    required this.thinking,
    required this.onTap,
    required this.onAskAi,
  });

  final FoodResult meal;
  final bool thinking;
  final VoidCallback onTap;
  final VoidCallback onAskAi;

  @override
  Widget build(BuildContext context) {
    final c = HelpyTokens.of(context);
    final text = Theme.of(context).textTheme;
    final missing = meal.unresolved;
    return AppCard(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              FoodImage.result(meal, size: 56),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Tu comida',
                      style: text.labelMedium?.copyWith(color: c.inkSoft),
                    ),
                    Text(
                      meal.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: text.titleLarge,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              _Kcal(meal.calories),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            [
              for (final item in meal.ingredients.take(6))
                '${item.name} ${item.grams.round()} g',
              if (meal.ingredients.length > 6)
                '${meal.ingredients.length - 6} más',
            ].join(' · '),
            style: text.bodySmall,
          ),
          if (missing.isNotEmpty) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Sin reconocer: ${missing.take(3).join(', ')}',
                    style: text.bodySmall?.copyWith(color: c.warning),
                  ),
                ),
                if (GeminiService.instance.canEstimateText)
                  TextButton(
                    onPressed: thinking ? null : onAskAi,
                    child: Text(thinking ? 'Calculando…' : 'Completar con IA'),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _Kcal extends StatelessWidget {
  const _Kcal(this.value);

  final double value;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Semantics(
      label: '${value.round()} kilocalorías',
      excludeSemantics: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '${value.round()}',
            style: text.titleLarge?.copyWith(
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          Text('kcal', style: text.labelSmall),
        ],
      ),
    );
  }
}

class _FoodRow extends StatelessWidget {
  const _FoodRow({
    super.key,
    required this.hit,
    required this.picking,
    required this.added,
    required this.busy,
    required this.onTap,
    required this.onAdd,
  });

  final _Hit hit;
  final bool picking;
  final bool added;
  final bool busy;
  final VoidCallback onTap;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final c = HelpyTokens.of(context);
    final text = Theme.of(context).textTheme;
    final food = hit.food;
    final draft = hit.draft;
    final values = draft.nutrition;
    final brand = food.brand?.trim() ?? '';
    final showsBrand =
        brand.isNotEmpty &&
        !food.name.toLowerCase().contains(brand.toLowerCase());
    return AppCard(
      onTap: onTap,
      borderRadius: AppRadius.lg,
      padding: const EdgeInsets.fromLTRB(12, 10, 8, 10),
      child: Row(
        children: [
          FoodImage.result(food, size: 52),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  food.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: text.titleMedium,
                ),
                const SizedBox(height: 1),
                Text(
                  '${showsBrand ? '$brand · ' : ''}${_portion(draft)}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: text.bodySmall,
                ),
                Text(
                  'P ${values.protein.round()} · C ${values.carbs.round()} · '
                  'G ${values.fat.round()}',
                  semanticsLabel:
                      '${values.protein.round()} gramos de proteína, '
                      '${values.carbs.round()} de carbohidratos, '
                      '${values.fat.round()} de grasa',
                  style: text.bodySmall?.copyWith(
                    color: c.inkFaint,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          _Kcal(values.calories),
          const SizedBox(width: 2),
          if (picking)
            const SizedBox(width: 8)
          else
            CircleIconButton(
              icon: added ? CupertinoIcons.checkmark_alt : CupertinoIcons.plus,
              tooltip: 'Añadir ${food.name}',
              size: 36,
              iconSize: 18,
              color: added ? c.success.withValues(alpha: .16) : c.tint,
              onPressed: busy ? null : onAdd,
            ),
        ],
      ),
    );
  }

  /// "1 unidad · 60 g", "150 g" o "1 porción".
  static String _portion(PortionDraft draft) {
    final unit = draft.unit;
    final amount = formatAmount(draft.amount);
    final grams = '${draft.grams.round()} ${draft.weightLabel}';
    if (unit.isWeight) return grams;
    final label = draft.amount > 1 ? pluralUnit(unit.label) : unit.label;
    final count = '$amount ${label.toLowerCase()}';
    return draft.hasGrams ? '$count · $grams' : count;
  }
}

/// Salidas cuando la lista no tiene lo que se busca.
class _MoreOptions extends StatelessWidget {
  const _MoreOptions({
    required this.query,
    required this.picking,
    required this.loading,
    required this.searched,
    required this.thinking,
    required this.onSearchOnline,
    required this.onAskAi,
    required this.onCreate,
  });

  final String query;
  final bool picking;
  final bool loading;
  final bool searched;
  final bool thinking;
  final VoidCallback onSearchOnline;
  final VoidCallback? onAskAi;
  final VoidCallback onCreate;

  @override
  Widget build(BuildContext context) {
    final rows = [
      if (query.length >= 2 && !searched)
        HelpyRow(
          leading: const Icon(CupertinoIcons.globe, size: 22),
          title: loading ? 'Buscando en línea…' : 'Buscar más productos',
          subtitle: 'Marcas y envasados de todo el mundo',
          onTap: loading ? null : onSearchOnline,
        ),
      if (onAskAi case final ask?)
        HelpyRow(
          leading: const Icon(CupertinoIcons.sparkles, size: 22),
          title: thinking ? 'Calculando…' : 'Calcular con IA',
          subtitle: 'Separa los ingredientes de lo que escribiste',
          onTap: thinking ? null : ask,
        ),
      if (!picking)
        HelpyRow(
          leading: const Icon(CupertinoIcons.square_pencil, size: 22),
          title: query.isEmpty ? 'Crear alimento' : 'Crear «$query»',
          onTap: onCreate,
        ),
    ];
    if (rows.isEmpty) return const SizedBox.shrink();
    return AppCard(
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          for (final (i, row) in rows.indexed) ...[
            if (i > 0)
              Divider(
                height: .7,
                indent: 52,
                color: HelpyTokens.of(context).border,
              ),
            row,
          ],
        ],
      ),
    );
  }
}
