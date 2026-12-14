import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/food_result.dart';
import '../providers/app_provider.dart';
import '../services/food_search_service.dart';
import '../theme/app_colors.dart';
import '../widgets/common_widgets.dart';
import 'food_editor.dart';
import 'scan_screen.dart';

enum _SearchScope { all, recent, basics }

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key, required this.day, this.findProducts});

  final DateTime day;
  final Future<List<FoodResult>> Function(String)? findProducts;

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final _search = TextEditingController();
  Iterable<({FoodResult food, List<String> aliases})> _staples = const [];
  List<FoodResult> _products = const [];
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
      if (mounted) setState(() => _staples = local.values);
    } catch (_) {
      if (mounted) setState(() => _notice = 'Catálogo local no disponible.');
    }
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _edited() => setState(() {
    _request++;
    _products = const [];
    _loading = false;
    _notice = null;
  });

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
      setState(
        () => _notice = error is FormatException
            ? error.message
            : 'No pudimos consultar el catálogo. Inténtalo de nuevo.',
      );
    } finally {
      if (mounted && request == _request) setState(() => _loading = false);
    }
  }

  Future<void> _edit([FoodResult? result]) async {
    final saved = await openFoodEditor(
      context,
      widget.day,
      food: result,
      initialName: _search.text.trim(),
    );
    if (saved && mounted) Navigator.pop(context, true);
  }

  Future<void> _scan() async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => ScanScreen(day: widget.day)),
    );
    if (saved == true && mounted) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final query = _search.text.trim();
    final seenRecent = <String>{};
    final recent = <FoodResult>[];
    for (final log in context.watch<AppProvider>().recentFoods.take(80)) {
      final key = FoodSearchService.normalizeQuery(log.name);
      if (key.isEmpty || !seenRecent.add(key)) continue;
      recent.add(
        FoodResult(
          name: log.name,
          serving: 'porción',
          calories: log.calories.toDouble(),
          protein: log.protein.toDouble(),
          carbs: log.carbs.toDouble(),
          fat: log.fat.toDouble(),
        ),
      );
    }

    final includeRecent = _scope != _SearchScope.basics;
    final includeBasics = _scope != _SearchScope.recent;
    final matches = <String, FoodResult>{};
    for (final food in [
      if (includeRecent)
        ...FoodSearchService.localSearch(
          query,
          recent.map((food) => (food: food, aliases: const <String>[])),
        ).take(8),
      if (includeBasics)
        ...FoodSearchService.localSearch(
          query,
          _staples,
        ).take(query.isEmpty ? 12 : 24),
      if (_scope == _SearchScope.all) ..._products,
    ]) {
      matches.putIfAbsent(
        FoodSearchService.normalizeQuery('${food.name} ${food.brand ?? ''}'),
        () => food,
      );
    }
    final text = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Buscar alimento')),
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
                          labelText: 'Alimento, marca o código',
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
                    const SizedBox(width: 8),
                    IconButton.filledTonal(
                      tooltip: 'Escanear o tomar foto',
                      onPressed: _scan,
                      style: IconButton.styleFrom(
                        minimumSize: const Size.square(50),
                        backgroundColor: fill,
                        foregroundColor: accent,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      icon: const Icon(Icons.qr_code_scanner_rounded),
                    ),
                  ],
                ),
              ),
              SizedBox(
                height: 40,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  children: [
                    for (final option in [
                      (scope: _SearchScope.all, label: 'Todos'),
                      (scope: _SearchScope.recent, label: 'Recientes'),
                      (scope: _SearchScope.basics, label: 'Básicos'),
                    ])
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(option.label),
                          selected: _scope == option.scope,
                          onSelected: (_) =>
                              setState(() => _scope = option.scope),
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
                child: ListView(
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
                  children: [
                    if (matches.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                query.isEmpty
                                    ? 'Sugeridos para ti'
                                    : 'Resultados',
                                style: text.titleMedium,
                              ),
                            ),
                            Text(
                              '${matches.length}',
                              style: const TextStyle(
                                color: inkSoft,
                                fontWeight: FontWeight.w700,
                                fontFeatures: [FontFeature.tabularFigures()],
                              ),
                            ),
                          ],
                        ),
                      ),
                    for (final food in matches.values) ...[
                      _FoodSearchRow(food: food, onTap: () => _edit(food)),
                      const SizedBox(height: 10),
                    ],
                    if (_notice case final notice?)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        child: Semantics(
                          liveRegion: true,
                          child: AppCard(
                            color: warningFill,
                            padding: const EdgeInsets.all(14),
                            child: Text(
                              notice,
                              style: const TextStyle(color: warning),
                            ),
                          ),
                        ),
                      )
                    else if (query.isNotEmpty && matches.isEmpty && !_loading)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 12),
                        child: Text(
                          'Pulsa la lupa para ampliar la búsqueda en el catálogo completo.',
                        ),
                      ),
                    const SizedBox(height: 4),
                    AppCard(
                      color: fill,
                      onTap: _edit,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      child: Row(
                        children: [
                          const DecoratedBox(
                            decoration: BoxDecoration(
                              color: surface,
                              shape: BoxShape.circle,
                            ),
                            child: Padding(
                              padding: EdgeInsets.all(8),
                              child: Icon(
                                Icons.edit_outlined,
                                color: accent,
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
                          const Icon(
                            Icons.chevron_right_rounded,
                            color: accent,
                          ),
                        ],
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

class _FoodSearchRow extends StatelessWidget {
  const _FoodSearchRow({required this.food, required this.onTap});

  final FoodResult food;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  food.name,
                  style: text.titleMedium,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 3),
                Text(
                  [
                    if (food.brand case final brand? when brand.isNotEmpty)
                      brand,
                    food.serving ?? 'porción',
                  ].join(' · '),
                  style: text.bodyMedium,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 10,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    PillBadge(label: '${food.calories.round()} kcal'),
                    Text(
                      'P ${food.protein.round()}g · C ${food.carbs.round()}g · G ${food.fat.round()}g',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: inkSoft,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          DecoratedBox(
            decoration: const BoxDecoration(
              color: fill,
              shape: BoxShape.circle,
            ),
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: const Icon(
                Icons.add_rounded,
                semanticLabel: 'Añadir',
                color: accent,
                size: 20,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
