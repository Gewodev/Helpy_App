import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/food_result.dart';
import '../providers/app_provider.dart';
import '../services/food_search_service.dart';
import '../widgets/common_widgets.dart';
import 'food_editor.dart';
import 'scan_screen.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key, required this.day});
  final DateTime day;
  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final _search = TextEditingController();
  final _catalog = FoodSearchService.instance;
  Iterable<({FoodResult food, List<String> aliases})> _staples = const [];
  List<FoodResult> _products = const [];
  String? _status;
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
      if (mounted) {
        setState(() => _status = 'El catálogo local no está disponible.');
      }
    }
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _resetResults() {
    setState(() {
      _request++;
      _products = const [];
      _loading = false;
      _status = null;
    });
  }

  Future<void> _searchOnline() async {
    final query = _search.text.trim();
    if (query.length < 2 || _loading) return;
    FocusScope.of(context).unfocus();
    final request = ++_request;
    setState(() {
      _loading = true;
      _status = null;
      _products = const [];
    });
    try {
      final foods = await _catalog.search(query);
      if (!mounted || request != _request) return;
      setState(() {
        _products = foods;
        _status = foods.isEmpty
            ? 'No encontramos productos con datos completos.'
            : null;
      });
    } catch (_) {
      if (!mounted || request != _request) return;
      setState(
        () => _status =
            'El catálogo en línea no respondió. Puedes volver a buscar.',
      );
    } finally {
      if (mounted && request == _request) setState(() => _loading = false);
    }
  }

  Future<void> _edit([FoodResult? result]) async {
    final saved = await openFoodEditor(context, widget.day, result);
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
    final query = _search.text.trim().toLowerCase();
    final recent = <String, FoodResult>{};
    for (final food in context.watch<AppProvider>().recentFoods) {
      final name = food.name.toLowerCase();
      if (!name.contains(query)) continue;
      recent.putIfAbsent(
        name,
        () => FoodResult(
          name: food.name,
          source: 'Tu diario',
          serving: 'porción registrada',
          calories: food.calories.toDouble(),
          protein: food.protein.toDouble(),
          carbs: food.carbs.toDouble(),
          fat: food.fat.toDouble(),
        ),
      );
      if (recent.length == 4) break;
    }
    final staples = FoodSearchService.localSearch(query, _staples);
    final text = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Añadir alimento'),
        actions: [
          IconButton(
            tooltip: 'Escanear',
            onPressed: _scan,
            icon: const Icon(Icons.qr_code_scanner_rounded),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        top: false,
        child: ResponsiveBody(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
                child: TextField(
                  controller: _search,
                  textInputAction: TextInputAction.search,
                  onSubmitted: (_) => _searchOnline(),
                  onChanged: (_) => _resetResults(),
                  decoration: InputDecoration(
                    hintText: 'Alimento o marca',
                    prefixIcon: const Icon(Icons.search_rounded),
                    suffixIcon: _search.text.isEmpty
                        ? null
                        : IconButton(
                            tooltip: 'Borrar búsqueda',
                            onPressed: () {
                              _search.clear();
                              _resetResults();
                            },
                            icon: const Icon(Icons.close_rounded),
                          ),
                  ),
                ),
              ),
              Expanded(
                child: ListView(
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
                  children: [
                    Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        TextButton.icon(
                          onPressed: query.length < 2 || _loading
                              ? null
                              : _searchOnline,
                          icon: const Icon(Icons.public_rounded, size: 17),
                          label: const Text('Buscar en línea'),
                        ),
                        TextButton.icon(
                          onPressed: () => _edit(),
                          icon: const Icon(Icons.edit_outlined, size: 17),
                          label: const Text('Registro manual'),
                        ),
                      ],
                    ),
                    if (_loading) const LinearProgressIndicator(),
                    if (_status case final message?)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        child: Semantics(
                          liveRegion: true,
                          child: Text(message, style: text.bodyMedium),
                        ),
                      ),
                    if (_products.isNotEmpty)
                      _ResultGroup(
                        title: 'Open Food Facts',
                        results: _products,
                        onSelect: _edit,
                      ),
                    if (recent.isNotEmpty)
                      _ResultGroup(
                        title: 'Recientes',
                        results: recent.values.toList(),
                        onSelect: _edit,
                      ),
                    if (staples.isNotEmpty)
                      _ResultGroup(
                        title: 'Catálogo sin conexión',
                        results: staples,
                        onSelect: _edit,
                      ),
                    if (query.isNotEmpty &&
                        staples.isEmpty &&
                        recent.isEmpty &&
                        _products.isEmpty &&
                        !_loading &&
                        _status == null)
                      const Padding(
                        padding: EdgeInsets.only(top: 16),
                        child: Text(
                          'No hay coincidencias locales. Prueba el catálogo en línea o ingresa el alimento.',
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

class _ResultGroup extends StatelessWidget {
  const _ResultGroup({
    required this.title,
    required this.results,
    required this.onSelect,
  });
  final String title;
  final List<FoodResult> results;
  final ValueChanged<FoodResult> onSelect;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: text.titleMedium),
          const SizedBox(height: 8),
          AppCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                for (var i = 0; i < results.length; i++) ...[
                  if (i > 0) const Divider(indent: 16, endIndent: 16),
                  _FoodSearchRow(
                    food: results[i],
                    onTap: () => onSelect(results[i]),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _FoodSearchRow extends StatelessWidget {
  const _FoodSearchRow({required this.food, required this.onTap});
  final FoodResult food;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => ListTile(
    onTap: onTap,
    contentPadding: const EdgeInsets.symmetric(horizontal: 15, vertical: 3),
    title: Text(food.name, style: const TextStyle(fontWeight: FontWeight.w600)),
    subtitle: Text(
      [
        if (food.brand case final brand? when brand.isNotEmpty) brand,
        '${food.calories.round()} kcal por ${food.serving ?? 'porción'}',
      ].join(' · '),
    ),
    trailing: const Icon(
      Icons.add_circle_outline_rounded,
      semanticLabel: 'Añadir',
    ),
  );
}
