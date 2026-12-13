import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/food_result.dart';
import '../providers/app_provider.dart';
import '../services/food_search_service.dart';
import '../theme/app_colors.dart';
import '../widgets/common_widgets.dart';
import 'food_editor.dart';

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
    final local = await FoodSearchService.loadCatalog();
    if (mounted) setState(() => _staples = local.values);
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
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
            ? 'No encontramos productos con información completa.'
            : null;
      });
    } catch (_) {
      if (!mounted || request != _request) return;
      setState(
        () =>
            _status = 'El catálogo en línea no respondió. Inténtalo de nuevo.',
      );
    } finally {
      if (mounted && request == _request) setState(() => _loading = false);
    }
  }

  Future<void> _edit([FoodResult? result]) async {
    final saved = await openFoodEditor(context, widget.day, result);
    if (saved && mounted) Navigator.pop(context, true);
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
    final foods = [
      ...recent.values,
      ...FoodSearchService.localSearch(query, _staples),
      ..._products,
    ];
    return Scaffold(
      appBar: AppBar(title: const Text('Buscar alimentos')),
      body: SafeArea(
        top: false,
        child: ResponsiveBody(
          child: ListView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.fromLTRB(22, 12, 22, 32),
            children: [
              TextField(
                controller: _search,
                textInputAction: TextInputAction.search,
                onSubmitted: (_) => _searchOnline(),
                onChanged: (_) => setState(() {
                  _request++;
                  _products = const [];
                  _loading = false;
                  _status = null;
                }),
                decoration: const InputDecoration(
                  labelText: 'Alimento o marca',
                  prefixIcon: Icon(Icons.search_rounded),
                ),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: _search.text.trim().length < 2 || _loading
                    ? null
                    : _searchOnline,
                icon: const Icon(Icons.public_rounded, size: 18),
                label: const Text('Buscar en Open Food Facts'),
              ),
              TextButton.icon(
                onPressed: () => _edit(),
                icon: const Icon(Icons.edit_outlined, size: 18),
                label: const Text('Ingresar manualmente'),
              ),
              if (_loading) const LinearProgressIndicator(),
              if (_status case final status?)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  child: Text(status, style: const TextStyle(color: inkSoft)),
                ),
              const SizedBox(height: 16),
              for (final food in foods)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: ListTile(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18),
                    ),
                    tileColor: surface,
                    onTap: () => _edit(food),
                    title: Text(
                      food.name,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    subtitle: Text([?food.brand, ?food.source].join(' · ')),
                    trailing: Text(
                      '${food.calories.round()} kcal / ${food.serving}',
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
