import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/food_log.dart';
import '../models/food_result.dart';
import '../services/food_rag_engine.dart';
import '../services/food_search_service.dart';
import '../theme/app_colors.dart';

/// Autor y licencia de una foto de alimento.
typedef FoodPhotoCredit = ({
  String title,
  String author,
  String license,
  String source,
});

/// Fotos de alimentos incluidas en la app (`assets/foods/`).
///
/// Varios alimentos comparten foto cuando se ven igual; el que no tiene una
/// fiel a él se queda con el símbolo de su grupo.
abstract final class FoodPhotos {
  static Map<String, String> _files = const {};
  static final _byName = <String, String?>{};

  /// Avisa a las imágenes ya pintadas cuando termina la carga.
  static final loaded = ValueNotifier<bool>(false);
  static Future<void>? _loading;

  static Future<void> load() => _loading ??= _read();

  static Future<void> _read() async {
    try {
      await FoodSearchService.loadCatalog();
      final raw = await rootBundle.loadString('assets/foods/index.json');
      _files = (jsonDecode(raw) as Map).cast<String, String>();
      _byName.clear();
    } catch (_) {
      // Sin el índice quedan los símbolos por grupo.
    }
    loaded.value = true;
  }

  static Future<List<FoodPhotoCredit>> credits() async {
    final raw = await rootBundle.loadString('assets/foods/credits.json');
    return [
      for (final row in (jsonDecode(raw) as List).cast<Map>())
        (
          title: row['title'] as String,
          author: row['author'] as String,
          license: row['license'] as String,
          source: row['source'] as String,
        ),
    ];
  }

  static String? _asset(String? id) {
    final file = _files[id];
    return file == null ? null : 'assets/foods/$file.webp';
  }

  /// Foto del alimento: por identificador, por su nombre y, en una mezcla
  /// escrita a mano, por el ingrediente que más pesa en el plato. Un plato del
  /// catálogo solo usa su propia foto: la de un ingrediente confundiría.
  static String? find({
    String? id,
    required String name,
    List<FoodIngredient> ingredients = const [],
  }) {
    if (_asset(id) case final asset?) return asset;
    if (_files.isEmpty || (id?.startsWith('dish:') ?? false)) return null;
    return _byName.putIfAbsent('$name|${ingredients.length}', () {
      final catalog = FoodSearchService.catalogNow;
      if (catalog == null) return null;
      final known = FoodRagEngine.leadingIdFor(name, catalog);
      if (_asset(known) case final asset?) return asset;
      if (known?.startsWith('dish:') ?? false) return null;
      final main = [...ingredients]
        ..sort(
          (a, b) => b.caloriesFor(b.grams).compareTo(a.caloriesFor(a.grams)),
        );
      for (final item in main) {
        if (_asset(item.foodId) case final asset?) return asset;
      }
      return null;
    });
  }
}

/// Imagen cuadrada de un alimento: la foto de la persona, la del producto o la
/// de la app, y un símbolo sobrio de su grupo si no hay ninguna.
class FoodImage extends StatefulWidget {
  const FoodImage({
    super.key,
    this.id,
    required this.name,
    this.group,
    this.ingredients = const [],
    this.photo,
    this.imageUrl,
    this.barcode,
    this.size = 48,
    this.radius,
  });

  FoodImage.result(
    FoodResult food, {
    super.key,
    this.photo,
    this.size = 48,
    this.radius,
  }) : id = food.id,
       name = food.name,
       group = food.group,
       ingredients = food.ingredients,
       imageUrl = food.imageUrl,
       barcode = food.barcode;

  FoodImage.ingredient(
    FoodIngredient item, {
    super.key,
    this.size = 40,
    this.radius,
  }) : id = item.foodId,
       name = item.name,
       group = null,
       ingredients = const [],
       photo = null,
       barcode = null,
       imageUrl = null;

  FoodImage.log(
    FoodLog log, {
    super.key,
    this.photo,
    this.size = 52,
    this.radius,
  }) : id = null,
       name = log.name,
       group = null,
       ingredients = log.ingredients,
       barcode = null,
       imageUrl = null;

  final String? id;
  final String name;
  final String? group;
  final List<FoodIngredient> ingredients;
  final Uint8List? photo;
  final String? imageUrl;

  /// Producto envasado: su foto se pide al servidor si no llegó con él.
  final String? barcode;
  final double size;
  final double? radius;

  @override
  State<FoodImage> createState() => _FoodImageState();
}

class _FoodImageState extends State<FoodImage> {
  @override
  void initState() {
    super.initState();
    if (!FoodPhotos.loaded.value) FoodPhotos.load();
    _findProductPhoto();
  }

  @override
  void didUpdateWidget(covariant FoodImage old) {
    super.didUpdateWidget(old);
    if (old.barcode != widget.barcode || old.imageUrl != widget.imageUrl) {
      _productUrl = null;
      _findProductPhoto();
    }
  }

  String? _productUrl;

  Future<void> _findProductPhoto() async {
    final code = widget.barcode;
    if (code == null || widget.photo != null) return;
    if (widget.imageUrl?.startsWith('https://') ?? false) return;
    final url = await FoodSearchService.resolveProductImageUrl(code);
    if (mounted && url != null && code == widget.barcode) {
      setState(() => _productUrl = url);
    }
  }

  @override
  Widget build(BuildContext context) {
    final pixels = (widget.size * MediaQuery.devicePixelRatioOf(context))
        .round();
    return ExcludeSemantics(
      child: ClipRSuperellipse(
        borderRadius: BorderRadius.circular(widget.radius ?? widget.size * .27),
        child: SizedBox.square(
          dimension: widget.size,
          child: switch ((widget.photo, widget.imageUrl ?? _productUrl)) {
            (final Uint8List photo, _) => Image.memory(
              photo,
              fit: BoxFit.cover,
              cacheWidth: pixels * 2,
              gaplessPlayback: true,
              errorBuilder: (_, _, _) => _own(pixels),
            ),
            (_, final String url) when url.startsWith('https://') => ColoredBox(
              color: Colors.white,
              child: Image.network(
                url,
                fit: BoxFit.contain,
                cacheWidth: pixels,
                gaplessPlayback: true,
                loadingBuilder: (_, child, progress) =>
                    progress == null ? child : _symbol(),
                errorBuilder: (_, _, _) => _own(pixels),
              ),
            ),
            _ => _own(pixels),
          },
        ),
      ),
    );
  }

  Widget _own(int pixels) => ValueListenableBuilder(
    valueListenable: FoodPhotos.loaded,
    builder: (_, _, _) {
      final asset = FoodPhotos.find(
        id: widget.id,
        name: widget.name,
        ingredients: widget.ingredients,
      );
      if (asset == null) return _symbol();
      return Image.asset(
        asset,
        fit: BoxFit.cover,
        cacheWidth: pixels < 240 ? pixels : null,
        filterQuality: FilterQuality.medium,
        gaplessPlayback: true,
        errorBuilder: (_, _, _) => _symbol(),
      );
    },
  );

  Widget _symbol() {
    final c = HelpyTokens.of(context);
    return ColoredBox(
      color: c.tint,
      child: Icon(
        _symbolFor(widget.group),
        size: widget.size * .46,
        color: c.inkSoft,
      ),
    );
  }

  static IconData _symbolFor(String? group) => switch (group) {
    'bebidas' => Icons.local_drink_outlined,
    'frutas' || 'verduras' => Icons.eco_outlined,
    'pescados' => Icons.set_meal_outlined,
    'carnes' || 'aves' => Icons.kebab_dining_outlined,
    'huevos' => Icons.egg_outlined,
    'panes' || 'cereales' => Icons.bakery_dining_outlined,
    'dulces' => Icons.cookie_outlined,
    'sopas' => Icons.soup_kitchen_outlined,
    'snacks' => Icons.fastfood_outlined,
    'suplementos' => Icons.fitness_center_rounded,
    'grasas' || 'salsas' || 'condimentos' => Icons.water_drop_outlined,
    _ => Icons.restaurant_rounded,
  };
}
