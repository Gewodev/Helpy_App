import 'dart:async';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/app_provider.dart';
import '../services/fatsecret_service.dart';
import '../models/food_result.dart';
import '../theme/app_colors.dart';

class SearchScreen extends StatefulWidget {
  final VoidCallback? onNavigateScan;

  const SearchScreen({super.key, this.onNavigateScan});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final _controller = TextEditingController();
  List<FoodResult> _results = [];
  bool _isLoading = false;
  Timer? _debounce;

  @override
  void dispose() {
    _controller.dispose();
    _debounce?.cancel();
    super.dispose();
  }

  void _onSearchChanged(String query) {
    _debounce?.cancel();
    if (query.trim().length > 2) {
      _debounce = Timer(const Duration(milliseconds: 400), () async {
        setState(() => _isLoading = true);
        final results = await FatSecretService.instance.searchFood(query);
        if (mounted) {
          setState(() {
            _results = results;
            _isLoading = false;
          });
        }
      });
    } else {
      setState(() {
        _results = [];
        _isLoading = false;
      });
    }
  }

  void _showFoodDetailSheet(BuildContext context, FoodResult food) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return _FoodDetailSheet(
          food: food,
          onAdd: (cals, p, c, f) {
            context.read<AppProvider>().addFood(food.name, cals, p, c, f);
            Navigator.pop(context); // Close bottom sheet
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('"${food.name}" agregado con éxito'),
                backgroundColor: iosGreen,
                duration: const Duration(seconds: 2),
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: iosBgLight,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // iOS Header
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Buscar',
                    style: TextStyle(
                      fontSize: 34,
                      fontWeight: FontWeight.w800,
                      color: darkText,
                      letterSpacing: -1,
                    ),
                  ),
                  if (widget.onNavigateScan != null)
                    GestureDetector(
                      onTap: widget.onNavigateScan,
                      child: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: iosBlue.withValues(alpha: 0.08),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(CupertinoIcons.camera_fill, color: iosBlue, size: 20),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 16),

              // Search Text Field Cupertino-style
              Container(
                decoration: BoxDecoration(
                  color: lightGraySurface.withValues(alpha: 0.4),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: TextField(
                  controller: _controller,
                  onChanged: _onSearchChanged,
                  style: const TextStyle(fontSize: 16, color: darkText),
                  decoration: InputDecoration(
                    hintText: 'Buscar alimentos...',
                    hintStyle: const TextStyle(color: mediumGray),
                    prefixIcon: const Icon(CupertinoIcons.search, color: mediumGray, size: 20),
                    suffixIcon: _controller.text.isNotEmpty
                        ? GestureDetector(
                            onTap: () {
                              _controller.clear();
                              _onSearchChanged('');
                            },
                            child: const Icon(CupertinoIcons.clear_thick_circled, color: mediumGray, size: 18),
                          )
                        : null,
                    border: InputBorder.none,
                    filled: false,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  ),
                ),
              ),
              const SizedBox(height: 20),

              // Search Results List
              Expanded(
                child: _isLoading
                    ? const Center(
                        child: CupertinoActivityIndicator(radius: 14),
                      )
                    : _results.isEmpty && _controller.text.trim().length > 2
                        ? Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Icon(CupertinoIcons.search, size: 44, color: mediumGray),
                                const SizedBox(height: 12),
                                Text(
                                  'No se encontraron resultados para "${_controller.text}"',
                                  style: const TextStyle(color: mediumGray, fontSize: 15),
                                  textAlign: TextAlign.center,
                                ),
                              ],
                            ),
                          )
                        : ListView.separated(
                            physics: const BouncingScrollPhysics(),
                            itemCount: _results.length,
                            separatorBuilder: (context, index) => const SizedBox(height: 10),
                            itemBuilder: (context, idx) {
                              final food = _results[idx];
                              return _foodListItem(food);
                            },
                          ),
              ),
            ],
          ),
        ),
      ),
      // Floating button to quickly scan food
      floatingActionButton: widget.onNavigateScan != null
          ? FloatingActionButton.extended(
              onPressed: widget.onNavigateScan,
              backgroundColor: darkText,
              foregroundColor: pureWhite,
              elevation: 4,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
              icon: const Icon(CupertinoIcons.camera_viewfinder),
              label: const Text('Escanear Plato', style: TextStyle(fontWeight: FontWeight.bold)),
            )
          : null,
    );
  }

  Widget _foodListItem(FoodResult food) {
    return GestureDetector(
      onTap: () => _showFoodDetailSheet(context, food),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: iosCardLight,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: pureBlack.withValues(alpha: 0.04)),
          boxShadow: [
            BoxShadow(
              color: pureBlack.withValues(alpha: 0.01),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    food.name,
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: darkText),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${food.calories} kcal • 1 Porción',
                    style: const TextStyle(color: secondaryDarkText, fontSize: 13, fontWeight: FontWeight.w500),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: iosBlue.withValues(alpha: 0.08),
                shape: BoxShape.circle,
              ),
              child: const Icon(CupertinoIcons.add, color: iosBlue, size: 16),
            ),
          ],
        ),
      ),
    );
  }
}

class _FoodDetailSheet extends StatefulWidget {
  final FoodResult food;
  final void Function(int, int, int, int) onAdd;

  const _FoodDetailSheet({
    required this.food,
    required this.onAdd,
  });

  @override
  State<_FoodDetailSheet> createState() => _FoodDetailSheetState();
}

class _FoodDetailSheetState extends State<_FoodDetailSheet> {
  double _portionSize = 1.0;

  @override
  Widget build(BuildContext context) {
    final f = widget.food;
    final baseCals = f.calories;
    final baseP = f.protein;
    final baseC = f.carbs;
    final baseF = f.fat;

    final currentCals = (baseCals * _portionSize).toInt();
    final currentP = (baseP * _portionSize).toInt();
    final currentC = (baseC * _portionSize).toInt();
    final currentF = (baseF * _portionSize).toInt();

    return Container(
      decoration: const BoxDecoration(
        color: iosBgLight,
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(24),
          topRight: Radius.circular(24),
        ),
      ),
      padding: EdgeInsets.fromLTRB(20, 8, 20, MediaQuery.of(context).padding.bottom + 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Drag Handle
          Center(
            child: Container(
              width: 36,
              height: 5,
              decoration: BoxDecoration(
                color: mediumGray.withValues(alpha: 0.3),
                borderRadius: BorderRadius.circular(2.5),
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Food name
          Text(
            f.name,
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: darkText, letterSpacing: -0.5),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 6),
          const Text(
            'Información Nutricional',
            style: TextStyle(color: secondaryDarkText, fontSize: 14, fontWeight: FontWeight.w500),
          ),
          const SizedBox(height: 20),

          // Metrics grid
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _metricPill('Calorías', '$currentCals', 'kcal', colorCalories),
              _metricPill('Proteínas', '${currentP}g', 'P', macroProtein),
              _metricPill('Carbs', '${currentC}g', 'C', macroCarbs),
              _metricPill('Grasas', '${currentF}g', 'G', macroFat),
            ],
          ),
          const SizedBox(height: 24),

          // Portion Selector
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: iosCardLight,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: pureBlack.withValues(alpha: 0.04)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Porciones',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: darkText),
                ),
                Row(
                  children: [
                    GestureDetector(
                      onTap: _portionSize > 0.5 ? () => setState(() => _portionSize -= 0.5) : null,
                      child: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: _portionSize > 0.5 ? lightGraySurface : lightGraySurface.withValues(alpha: 0.3),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          CupertinoIcons.minus,
                          color: _portionSize > 0.5 ? darkText : mediumGray,
                          size: 16,
                        ),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Text(
                      _portionSize.toStringAsFixed(1),
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: darkText),
                    ),
                    const SizedBox(width: 14),
                    GestureDetector(
                      onTap: () => setState(() => _portionSize += 0.5),
                      child: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: const BoxDecoration(
                          color: lightGraySurface,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          CupertinoIcons.add,
                          color: darkText,
                          size: 16,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          // Confirm button
          SizedBox(
            width: double.infinity,
            height: 52,
            child: ElevatedButton(
              onPressed: () => widget.onAdd(currentCals, currentP, currentC, currentF),
              style: ElevatedButton.styleFrom(
                backgroundColor: iosBlue,
                foregroundColor: pureWhite,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
              child: const Text('Confirmar y Agregar', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            ),
          ),
          const SizedBox(height: 8),
          
          // Cancel text button
          SizedBox(
            width: double.infinity,
            child: TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancelar', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _metricPill(String label, String value, String unit, Color color) {
    return Container(
      width: 78,
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
      decoration: BoxDecoration(
        color: iosCardLight,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: pureBlack.withValues(alpha: 0.04)),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: color),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: const TextStyle(fontSize: 11, color: secondaryDarkText, fontWeight: FontWeight.w600),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
